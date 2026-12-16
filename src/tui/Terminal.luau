--!strict

local RuntimeAdapter = require("../adapters/RuntimeAdapter")

export type OutputStream = "stdout" | "stderr"
export type TerminalSize = RuntimeAdapter.TerminalSize
export type ResizeListener = (newSize: TerminalSize, previousSize: TerminalSize) -> ()

export type TerminalOptions = {
	stream: OutputStream?,
}

export type Terminal = {
	adapter: RuntimeAdapter.RuntimeAdapter,
	stream: OutputStream,
	isTTY: (self: Terminal) -> boolean,
	supportsAnsi: (self: Terminal) -> boolean,
	write: (self: Terminal, text: string) -> (),
	writeLine: (self: Terminal, text: string?) -> (),
	writeStdout: (self: Terminal, text: string) -> (),
	writeStderr: (self: Terminal, text: string) -> (),
	writeErrorLine: (self: Terminal, text: string?) -> (),
	moveUp: (self: Terminal, lines: number?) -> (),
	moveDown: (self: Terminal, lines: number?) -> (),
	moveRight: (self: Terminal, cols: number?) -> (),
	moveLeft: (self: Terminal, cols: number?) -> (),
	moveTo: (self: Terminal, column: number, row: number) -> (),
	moveToColumn: (self: Terminal, column: number) -> (),
	saveCursor: (self: Terminal) -> (),
	restoreCursor: (self: Terminal) -> (),
	hideCursor: (self: Terminal) -> (),
	showCursor: (self: Terminal) -> (),
	clearLine: (self: Terminal) -> (),
	clearToLineEnd: (self: Terminal) -> (),
	clearToLineStart: (self: Terminal) -> (),
	clearScreen: (self: Terminal) -> (),
	clearToScreenEnd: (self: Terminal) -> (),
	clearToScreenStart: (self: Terminal) -> (),
	getSize: (self: Terminal) -> TerminalSize,
	checkResize: (self: Terminal) -> (boolean, TerminalSize),
	onResize: (self: Terminal, listener: ResizeListener) -> () -> (),
}

local ESC = string.char(27)

local function clampCount(n: number?): number
	if n == nil then
		return 1
	end
	local floored = math.floor(n)
	if floored < 1 then
		return 1
	end
	return floored
end

local function clampCoord(n: number): number
	local floored = math.floor(n)
	if floored < 1 then
		return 1
	end
	return floored
end

local TerminalModule = {}

function TerminalModule.new(adapter: RuntimeAdapter.RuntimeAdapter, options: TerminalOptions?): Terminal
	local opts: TerminalOptions = options or {}
	local stream: OutputStream = opts.stream or "stdout"

	local initialSize = adapter.getTerminalSize()
	local lastKnownSize: TerminalSize = {
		columns = initialSize.columns,
		rows = initialSize.rows,
	}
	local resizeListeners: { ResizeListener } = {}

	local function writeToStream(text: string): ()
		if text == "" then
			return
		end
		if stream == "stderr" then
			adapter.writeStderr(text)
		else
			adapter.writeStdout(text)
		end
	end

	local function streamIsTTY(): boolean
		if stream == "stderr" then
			return adapter.isStderrTTY()
		end
		return adapter.isStdoutTTY()
	end

	local function canEmitAnsi(): boolean
		return adapter.capabilities.ansi and streamIsTTY()
	end

	local function emitControl(sequence: string): ()
		if canEmitAnsi() then
			writeToStream(sequence)
		end
	end


	local term: Terminal = {
		adapter = adapter,
		stream = stream,

		isTTY = function(_self: Terminal): boolean
			return streamIsTTY()
		end,

		supportsAnsi = function(_self: Terminal): boolean
			return canEmitAnsi()
		end,

		write = function(_self: Terminal, text: string): ()
			writeToStream(text)
		end,

		writeLine = function(_self: Terminal, text: string?): ()
			if text ~= nil and text ~= "" then
				writeToStream(text .. "\n")
			else
				writeToStream("\n")
			end
		end,

		writeStdout = function(_self: Terminal, text: string): ()
			adapter.writeStdout(text)
		end,

		writeStderr = function(_self: Terminal, text: string): ()
			adapter.writeStderr(text)
		end,

		writeErrorLine = function(_self: Terminal, text: string?): ()
			RuntimeAdapter.writeErrorLine(adapter, text)
		end,

		moveUp = function(_self: Terminal, lines: number?): ()
			emitControl(ESC .. "[" .. tostring(clampCount(lines)) .. "A")
		end,

		moveDown = function(_self: Terminal, lines: number?): ()
			emitControl(ESC .. "[" .. tostring(clampCount(lines)) .. "B")
		end,

		moveRight = function(_self: Terminal, cols: number?): ()
			emitControl(ESC .. "[" .. tostring(clampCount(cols)) .. "C")
		end,

		moveLeft = function(_self: Terminal, cols: number?): ()
			emitControl(ESC .. "[" .. tostring(clampCount(cols)) .. "D")
		end,

		moveTo = function(_self: Terminal, column: number, row: number): ()
			emitControl(string.format("%s[%d;%dH", ESC, clampCoord(row), clampCoord(column)))
		end,

		moveToColumn = function(_self: Terminal, column: number): ()
			emitControl(string.format("%s[%dG", ESC, clampCoord(column)))
		end,

		saveCursor = function(_self: Terminal): ()
			emitControl(ESC .. "[s")
		end,

		restoreCursor = function(_self: Terminal): ()
			emitControl(ESC .. "[u")
		end,

		hideCursor = function(_self: Terminal): ()
			emitControl(ESC .. "[?25l")
		end,

		showCursor = function(_self: Terminal): ()
			emitControl(ESC .. "[?25h")
		end,

		clearLine = function(_self: Terminal): ()
			emitControl(ESC .. "[2K\r")
		end,

		clearToLineEnd = function(_self: Terminal): ()
			emitControl(ESC .. "[0K")
		end,

		clearToLineStart = function(_self: Terminal): ()
			emitControl(ESC .. "[1K")
		end,

		clearScreen = function(_self: Terminal): ()
			emitControl(ESC .. "[2J" .. ESC .. "[H")
		end,

		clearToScreenEnd = function(_self: Terminal): ()
			emitControl(ESC .. "[0J")
		end,

		clearToScreenStart = function(_self: Terminal): ()
			emitControl(ESC .. "[1J")
		end,

		getSize = function(_self: Terminal): TerminalSize
			local size = adapter.getTerminalSize()
			return {
				columns = size.columns,
				rows = size.rows,
			}
		end,

		checkResize = function(_self: Terminal): (boolean, TerminalSize)
			local current = adapter.getTerminalSize()
			local changed = current.columns ~= lastKnownSize.columns or current.rows ~= lastKnownSize.rows
			if changed then
				local prev: TerminalSize = {
					columns = lastKnownSize.columns,
					rows = lastKnownSize.rows,
				}
				lastKnownSize = {
					columns = current.columns,
					rows = current.rows,
				}
				local nextCopy: TerminalSize = {
					columns = current.columns,
					rows = current.rows,
				}
				for _, listener in resizeListeners do
					listener(nextCopy, prev)
				end
				return true, nextCopy
			end
			return false, {
				columns = current.columns,
				rows = current.rows,
			}
		end,

		onResize = function(_self: Terminal, listener: ResizeListener): () -> ()
			table.insert(resizeListeners, listener)
			local active = true
			return function()
				if not active then
					return
				end
				active = false
				for i, item in resizeListeners do
					if item == listener then
						table.remove(resizeListeners, i)
						break
					end
				end
			end
		end,
	}

	return term
end

return table.freeze(TerminalModule)
