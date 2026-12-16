--!strict

local RuntimeAdapter = require("./RuntimeAdapter")

export type RuntimeName = RuntimeAdapter.RuntimeName
export type RuntimeCapabilities = RuntimeAdapter.RuntimeCapabilities
export type PartialCapabilities = RuntimeAdapter.PartialCapabilities
export type TerminalSize = RuntimeAdapter.TerminalSize

export type MockAdapterOptions = {
	args: { string }?,
	env: { [string]: string }?,
	cwd: string?,
	isTTY: boolean?,
	isStdoutTTY: boolean?,
	isStderrTTY: boolean?,
	terminalSize: TerminalSize?,
	stdinLines: { string }?,
	rawBytes: { number }?,
	capabilities: PartialCapabilities?,
}

export type MockAdapter = RuntimeAdapter.RuntimeAdapter & {
	getStdout: () -> string,
	getStderr: () -> string,
	getStdoutLines: () -> { string },
	getStderrLines: () -> { string },
	getExitCode: () -> number?,
	hasExited: () -> boolean,
	isRawMode: () -> boolean,
	pushStdinLine: (line: string) -> (),
	pushRawByte: (byte: number) -> (),
	setEnv: (key: string, value: string?) -> (),
	setTerminalSize: (size: TerminalSize) -> (),
	reset: () -> (),
}

local function cloneArray<T>(source: { T }?): { T }
	local copy: { T } = {}
	if source ~= nil then
		for i, item in source do
			copy[i] = item
		end
	end
	return copy
end

local function cloneDict(source: { [string]: string }?): { [string]: string }
	local copy: { [string]: string } = {}
	if source ~= nil then
		for k, v in source do
			copy[k] = v
		end
	end
	return copy
end

local function splitLines(content: string): { string }
	if content == "" then
		return {}
	end
	local lines = string.split(content, "\n")
	if #lines > 0 and lines[#lines] == "" then
		table.remove(lines, #lines)
	end
	return lines
end

local MockAdapterModule = {}

function MockAdapterModule.new(options: MockAdapterOptions?): MockAdapter
	local opts: MockAdapterOptions = options or {}

	local args = cloneArray(opts.args)
	local env = cloneDict(opts.env)
	local currentCwd = opts.cwd or "/"
	local defaultTTY = if opts.isTTY ~= nil then opts.isTTY else false
	local stdoutTTY = if opts.isStdoutTTY ~= nil then opts.isStdoutTTY else defaultTTY
	local stderrTTY = if opts.isStderrTTY ~= nil then opts.isStderrTTY else defaultTTY

	local initialSize: TerminalSize = if opts.terminalSize ~= nil
		then {
			columns = opts.terminalSize.columns,
			rows = opts.terminalSize.rows,
		}
		else {
			columns = RuntimeAdapter.DEFAULT_TERMINAL_SIZE.columns,
			rows = RuntimeAdapter.DEFAULT_TERMINAL_SIZE.rows,
		}
	local currentSize: TerminalSize = {
		columns = initialSize.columns,
		rows = initialSize.rows,
	}

	local stdinQueue = cloneArray(opts.stdinLines)
	local rawByteQueue = cloneArray(opts.rawBytes)

	local stdoutBuffer: { string } = {}
	local stderrBuffer: { string } = {}
	local exitCode: number? = nil
	local rawModeEnabled = false

	local capOverrides: PartialCapabilities = opts.capabilities or {}
	local capabilities = RuntimeAdapter.createCapabilities({
		ansi = if capOverrides.ansi ~= nil then capOverrides.ansi else stdoutTTY,
		rawMode = if capOverrides.rawMode ~= nil then capOverrides.rawMode else true,
		terminalResize = if capOverrides.terminalResize ~= nil then capOverrides.terminalResize else true,
		ttyDetection = if capOverrides.ttyDetection ~= nil then capOverrides.ttyDetection else true,
		interactiveInput = if capOverrides.interactiveInput ~= nil then capOverrides.interactiveInput else true,
	})

	local adapter: MockAdapter = {
		runtimeName = "mock",
		capabilities = capabilities,

		getArgs = function(): { string }
			return cloneArray(args)
		end,

		getEnv = function(key: string): string?
			return env[key]
		end,

		cwd = function(): string
			return currentCwd
		end,

		exit = function(code: number): ()
			exitCode = code
		end,

		writeStdout = function(text: string): ()
			table.insert(stdoutBuffer, text)
		end,

		writeStderr = function(text: string): ()
			table.insert(stderrBuffer, text)
		end,

		isStdoutTTY = function(): boolean
			return stdoutTTY
		end,

		isStderrTTY = function(): boolean
			return stderrTTY
		end,

		getTerminalSize = function(): TerminalSize
			return {
				columns = currentSize.columns,
				rows = currentSize.rows,
			}
		end,

		readLine = function(): string?
			if #stdinQueue == 0 then
				return nil
			end
			return table.remove(stdinQueue, 1)
		end,

		setRawMode = function(enabled: boolean): boolean
			if not capabilities.rawMode then
				return false
			end
			rawModeEnabled = enabled
			return true
		end,

		readRawByte = function(): number?
			if #rawByteQueue == 0 then
				return nil
			end
			return table.remove(rawByteQueue, 1)
		end,

		spawn = function(fn: () -> ()): thread
			local co = coroutine.create(fn)
			local ok, err = coroutine.resume(co)
			if not ok then
				error(tostring(err))
			end
			return co
		end,

		wait = function(seconds: number?): number
			if seconds == nil or seconds < 0 then
				return 0
			end
			return seconds
		end,

		getStdout = function(): string
			return table.concat(stdoutBuffer)
		end,

		getStderr = function(): string
			return table.concat(stderrBuffer)
		end,

		getStdoutLines = function(): { string }
			return splitLines(table.concat(stdoutBuffer))
		end,

		getStderrLines = function(): { string }
			return splitLines(table.concat(stderrBuffer))
		end,

		getExitCode = function(): number?
			return exitCode
		end,

		hasExited = function(): boolean
			return exitCode ~= nil
		end,

		isRawMode = function(): boolean
			return rawModeEnabled
		end,

		pushStdinLine = function(line: string): ()
			table.insert(stdinQueue, line)
		end,

		pushRawByte = function(byte: number): ()
			table.insert(rawByteQueue, byte)
		end,

		setEnv = function(key: string, value: string?): ()
			env[key] = value
		end,

		setTerminalSize = function(size: TerminalSize): ()
			currentSize = {
				columns = size.columns,
				rows = size.rows,
			}
		end,

		reset = function(): ()
			table.clear(stdoutBuffer)
			table.clear(stderrBuffer)
			exitCode = nil
			rawModeEnabled = false
			currentSize = {
				columns = initialSize.columns,
				rows = initialSize.rows,
			}
		end,
	}

	return adapter
end

return table.freeze(MockAdapterModule)
