--!strict

local io = require("@std/io")
local process = require("@std/process")
local task = require("@std/task")

local RuntimeAdapter = require("./RuntimeAdapter")

export type RuntimeAdapter = RuntimeAdapter.RuntimeAdapter
export type RuntimeCapabilities = RuntimeAdapter.RuntimeCapabilities
export type PartialCapabilities = RuntimeAdapter.PartialCapabilities
export type TerminalSize = RuntimeAdapter.TerminalSize

export type LuteAdapterOptions = {
	isStdoutTTY: boolean?,
	isStderrTTY: boolean?,
	capabilities: PartialCapabilities?,
	includeScriptArg: boolean?,
}

local function isLuaScriptPath(arg: string): boolean
	local lower = string.lower(arg)
	return string.sub(lower, -5) == ".luau" or string.sub(lower, -4) == ".lua"
end

local function isLuteBinaryPath(path: string?): boolean
	if path == nil or path == "" then
		return false
	end
	local lower = string.lower(path)
	local base = string.match(lower, "([^/\\]+)$") or lower
	return base == "lute" or base == "lute.exe"
end

local function isLuteExecutable(arg: string, execPath: string?): boolean
	if execPath ~= nil and execPath ~= "" and arg == execPath then
		return true
	end
	return isLuteBinaryPath(arg)
end

local function stripTrailingNewline(line: string): string
	if string.sub(line, -2) == "\r\n" then
		return string.sub(line, 1, -3)
	elseif string.sub(line, -1) == "\n" or string.sub(line, -1) == "\r" then
		return string.sub(line, 1, -2)
	end
	return line
end

local function parsePositiveInt(value: string?): number?
	if value == nil or value == "" then
		return nil
	end
	local parsed = tonumber(value)
	if parsed == nil or parsed <= 0 or math.floor(parsed) ~= parsed then
		return nil
	end
	return parsed
end

local function detectDefaultAnsi(env: { [string]: string }): boolean
	local noColor = env["NO_COLOR"]
	if noColor ~= nil and noColor ~= "" then
		return false
	end

	local term = env["TERM"]
	if term ~= nil and string.lower(term) == "dumb" then
		return false
	end

	return true
end

local LuteAdapterModule = {}

function LuteAdapterModule.normalizeArgs(
	rawArgs: { string },
	execPath: string?,
	stripFirstScript: boolean?
): { string }
	local startIndex = 1
	local count = #rawArgs
	local isCompiledBinary = execPath ~= nil and execPath ~= "" and not isLuteBinaryPath(execPath)

	if startIndex <= count and isLuteExecutable(rawArgs[startIndex], execPath) then
		startIndex += 1
	end

	local shouldStripScript = if stripFirstScript ~= nil then stripFirstScript else (not isCompiledBinary)
	if shouldStripScript and startIndex <= count and isLuaScriptPath(rawArgs[startIndex]) then
		startIndex += 1
	end

	local normalized: { string } = {}
	for i = startIndex, count do
		table.insert(normalized, rawArgs[i])
	end
	return normalized
end

function LuteAdapterModule.new(options: LuteAdapterOptions?): RuntimeAdapter
	local opts: LuteAdapterOptions = options or {}

	local defaultAnsi = detectDefaultAnsi(process.env)
	local capOverrides: PartialCapabilities = opts.capabilities or {}

	local capabilities = RuntimeAdapter.createCapabilities({
		ansi = if capOverrides.ansi ~= nil then capOverrides.ansi else defaultAnsi,
		rawMode = if capOverrides.rawMode ~= nil then capOverrides.rawMode else false,
		terminalResize = if capOverrides.terminalResize ~= nil then capOverrides.terminalResize else false,
		ttyDetection = if capOverrides.ttyDetection ~= nil then capOverrides.ttyDetection else false,
		interactiveInput = if capOverrides.interactiveInput ~= nil then capOverrides.interactiveInput else true,
	})

	local stripScript: boolean? = if opts.includeScriptArg == true then false else nil

	local adapter: RuntimeAdapter = {
		runtimeName = "lute",
		capabilities = capabilities,

		getArgs = function(): { string }
			local execPath = tostring(process.execPath())
			return LuteAdapterModule.normalizeArgs(process.args, execPath, stripScript)
		end,

		getEnv = function(key: string): string?
			return process.env[key]
		end,

		cwd = function(): string
			return tostring(process.cwd())
		end,

		exit = function(code: number): ()
			process.exit(code)
		end,

		writeStdout = function(text: string): ()
			io.write(text)
		end,

		writeStderr = function(text: string): ()
			io.ewrite(text)
		end,

		isStdoutTTY = function(): boolean
			if opts.isStdoutTTY ~= nil then
				return opts.isStdoutTTY
			end
			return capabilities.ansi
		end,

		isStderrTTY = function(): boolean
			if opts.isStderrTTY ~= nil then
				return opts.isStderrTTY
			end
			return capabilities.ansi
		end,

		getTerminalSize = function(): TerminalSize
			local cols = parsePositiveInt(process.env["COLUMNS"])
			local rows = parsePositiveInt(process.env["LINES"])
			return {
				columns = cols or RuntimeAdapter.DEFAULT_TERMINAL_SIZE.columns,
				rows = rows or RuntimeAdapter.DEFAULT_TERMINAL_SIZE.rows,
			}
		end,

		readLine = function(): string?
			local ok, line = pcall(io.input, nil)
			if not ok or type(line) ~= "string" then
				return nil
			end
			return stripTrailingNewline(line)
		end,

		setRawMode = function(_enabled: boolean): boolean
			-- Native raw mode is not available in Lute stdlib; fail safely.
			return false
		end,

		readRawByte = function(): number?
			-- Native raw byte reading is not available in Lute stdlib.
			return nil
		end,

		spawn = function(fn: () -> ()): thread
			return task.spawn(fn)
		end,

		wait = function(seconds: number?): number
			return task.wait(seconds)
		end,
	}

	return adapter
end

return table.freeze(LuteAdapterModule)
