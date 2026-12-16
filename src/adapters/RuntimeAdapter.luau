--!strict

export type RuntimeName = "lute" | "lune" | "mock" | string

export type CapabilityName =
	| "ansi"
	| "rawMode"
	| "terminalResize"
	| "ttyDetection"
	| "interactiveInput"

export type RuntimeCapabilities = {
	ansi: boolean,
	rawMode: boolean,
	terminalResize: boolean,
	ttyDetection: boolean,
	interactiveInput: boolean,
}

export type PartialCapabilities = {
	ansi: boolean?,
	rawMode: boolean?,
	terminalResize: boolean?,
	ttyDetection: boolean?,
	interactiveInput: boolean?,
}

export type TerminalSize = {
	columns: number,
	rows: number,
}

export type RuntimeAdapter = {
	runtimeName: RuntimeName,
	capabilities: RuntimeCapabilities,

	-- Process & Args
	getArgs: () -> { string },
	getEnv: (key: string) -> string?,
	cwd: () -> string,
	exit: (code: number) -> (),

	-- Output
	writeStdout: (text: string) -> (),
	writeStderr: (text: string) -> (),
	isStdoutTTY: () -> boolean,
	isStderrTTY: () -> boolean,
	getTerminalSize: () -> TerminalSize,

	-- Input
	readLine: () -> string?,
	setRawMode: (enabled: boolean) -> boolean,
	readRawByte: () -> number?,

	-- Scheduling
	spawn: (fn: () -> ()) -> thread,
	wait: (seconds: number?) -> number,
}

local DEFAULT_TERMINAL_SIZE: TerminalSize = {
	columns = 80,
	rows = 24,
}

local DEFAULT_CAPABILITIES: RuntimeCapabilities = {
	ansi = false,
	rawMode = false,
	terminalResize = false,
	ttyDetection = false,
	interactiveInput = false,
}

local RuntimeAdapterModule = {}

RuntimeAdapterModule.DEFAULT_TERMINAL_SIZE = DEFAULT_TERMINAL_SIZE
RuntimeAdapterModule.DEFAULT_CAPABILITIES = DEFAULT_CAPABILITIES

function RuntimeAdapterModule.createCapabilities(overrides: PartialCapabilities?): RuntimeCapabilities
	if overrides == nil then
		return {
			ansi = DEFAULT_CAPABILITIES.ansi,
			rawMode = DEFAULT_CAPABILITIES.rawMode,
			terminalResize = DEFAULT_CAPABILITIES.terminalResize,
			ttyDetection = DEFAULT_CAPABILITIES.ttyDetection,
			interactiveInput = DEFAULT_CAPABILITIES.interactiveInput,
		}
	end

	return {
		ansi = if overrides.ansi ~= nil then overrides.ansi else DEFAULT_CAPABILITIES.ansi,
		rawMode = if overrides.rawMode ~= nil then overrides.rawMode else DEFAULT_CAPABILITIES.rawMode,
		terminalResize = if overrides.terminalResize ~= nil
			then overrides.terminalResize
			else DEFAULT_CAPABILITIES.terminalResize,
		ttyDetection = if overrides.ttyDetection ~= nil
			then overrides.ttyDetection
			else DEFAULT_CAPABILITIES.ttyDetection,
		interactiveInput = if overrides.interactiveInput ~= nil
			then overrides.interactiveInput
			else DEFAULT_CAPABILITIES.interactiveInput,
	}
end

function RuntimeAdapterModule.hasCapability(adapter: RuntimeAdapter, capability: CapabilityName): boolean
	if capability == "ansi" then
		return adapter.capabilities.ansi
	elseif capability == "rawMode" then
		return adapter.capabilities.rawMode
	elseif capability == "terminalResize" then
		return adapter.capabilities.terminalResize
	elseif capability == "ttyDetection" then
		return adapter.capabilities.ttyDetection
	elseif capability == "interactiveInput" then
		return adapter.capabilities.interactiveInput
	end
	return false
end

function RuntimeAdapterModule.shouldUseColor(adapter: RuntimeAdapter): boolean
	local noColor = adapter.getEnv("NO_COLOR")
	if noColor ~= nil and noColor ~= "" then
		return false
	end

	if not adapter.capabilities.ansi then
		return false
	end

	return adapter.isStdoutTTY()
end

function RuntimeAdapterModule.writeLine(adapter: RuntimeAdapter, text: string?): ()
	if text ~= nil and text ~= "" then
		adapter.writeStdout(text .. "\n")
	else
		adapter.writeStdout("\n")
	end
end

function RuntimeAdapterModule.writeErrorLine(adapter: RuntimeAdapter, text: string?): ()
	if text ~= nil and text ~= "" then
		adapter.writeStderr(text .. "\n")
	else
		adapter.writeStderr("\n")
	end
end

return table.freeze(RuntimeAdapterModule)
