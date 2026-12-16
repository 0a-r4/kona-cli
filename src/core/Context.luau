--!strict

local Types = require("./Types")

type CancellationToken = Types.CancellationToken
type CommandNode = Types.CommandNode
type ExecutionContext = Types.ExecutionContext
type RuntimeAdapter = Types.RuntimeAdapter

export type ContextInit = {
	command: CommandNode,
	commandChain: { CommandNode }?,
	args: { [string]: unknown }?,
	options: { [string]: unknown }?,
	rawArgs: { string }?,
	passthrough: { string }?,
	matchedPath: { string }?,
	adapter: RuntimeAdapter,
	cancellation: CancellationToken?,
}

local Context = {}

local function copyStringArray(source: { string }?): { string }
	local out: { string } = {}
	if source ~= nil then
		for _, item in source do
			table.insert(out, item)
		end
	end
	return out
end

function Context.createCancellationToken(): CancellationToken
	local cancelled = false
	local cancelReason: string? = nil
	local listeners: { (reason: string?) -> () } = {}

	local token: CancellationToken
	token = {
		isCancelled = function(_self: CancellationToken): boolean
			return cancelled
		end,

		cancel = function(_self: CancellationToken, reason: string?): ()
			if cancelled then
				return
			end
			cancelled = true
			cancelReason = reason
			for _, cb in listeners do
				cb(reason)
			end
		end,

		getReason = function(_self: CancellationToken): string?
			return cancelReason
		end,

		onCancel = function(_self: CancellationToken, callback: (reason: string?) -> ()): ()
			if cancelled then
				callback(cancelReason)
			else
				table.insert(listeners, callback)
			end
		end,
	}

	return token
end

function Context.buildCommandChain(target: CommandNode): { CommandNode }
	local chain: { CommandNode } = {}
	local curr: CommandNode? = target
	while curr ~= nil do
		table.insert(chain, 1, curr)
		curr = curr:getParent()
	end
	return chain
end

function Context.new(init: ContextInit): ExecutionContext
	local cmd = init.command
	local chain = init.commandChain or Context.buildCommandChain(cmd)
	local cancellation = init.cancellation or Context.createCancellationToken()
	local adapter = init.adapter
	local exitCode: number? = nil
	local earlyExit = false
	local state: { [string]: unknown } = {}

	local ctx: ExecutionContext = {
		command = cmd,
		parent = cmd:getParent(),
		commandChain = chain,
		args = init.args or {},
		options = init.options or {},
		rawArgs = copyStringArray(init.rawArgs),
		passthrough = copyStringArray(init.passthrough),
		matchedPath = copyStringArray(init.matchedPath),
		getEnv = function(key: string): string?
			return adapter.getEnv(key)
		end,
		adapter = adapter,
		cancellation = cancellation,
		state = state,
		exit = function(code: number): ()
			exitCode = code
			earlyExit = true
		end,
		setExitCode = function(code: number): ()
			exitCode = code
		end,
		getExitCode = function(): number?
			return exitCode
		end,
		isEarlyExit = function(): boolean
			return earlyExit
		end,
		isCancelled = function(): boolean
			return cancellation:isCancelled()
		end,
		cancel = function(reason: string?): ()
			cancellation:cancel(reason)
		end,
	}

	return ctx
end

return table.freeze(Context)
