--!strict

local Types = require("./Types")
local Tokenizer = require("./Tokenizer")
local Parser = require("./Parser")
local Context = require("./Context")
local HelpGenerator = require("./HelpGenerator")
local Diagnostics = require("./Diagnostics")

type AfterHook = Types.AfterHook
type BeforeHook = Types.BeforeHook
type CommandNode = Types.CommandNode
type ErrorHook = Types.ErrorHook
type ExecuteOptions = Types.ExecuteOptions
type ExecutionContext = Types.ExecutionContext
type ExecutionResult<TArgs, TOptions> = Types.ExecutionResult<TArgs, TOptions>
type RuntimeAdapter = Types.RuntimeAdapter

local Executor = {}

local function hasCustomOption(cmd: CommandNode, longName: string, shortName: string?): boolean
	local curr: CommandNode? = cmd
	while curr ~= nil do
		local opts = if curr == cmd then curr:getOptions() else curr:getGlobalOptions()
		for _, opt in opts do
			if opt.name == longName or (shortName ~= nil and opt.short == shortName) then
				return true
			end
		end
		curr = curr:getParent()
	end
	return false
end

local function findEffectiveVersion(cmd: CommandNode, root: CommandNode): string?
	local curr: CommandNode? = cmd
	while curr ~= nil do
		local v = curr:getVersion()
		if v ~= nil then
			return v
		end
		curr = curr:getParent()
	end
	return root:getVersion()
end

local function buildOptionMaps(cmd: CommandNode): ({ [string]: Types.StoredOption }, { [string]: Types.StoredOption })
	local byLong: { [string]: Types.StoredOption } = {}
	local byShort: { [string]: Types.StoredOption } = {}

	local ancestors: { CommandNode } = {}
	local parent = cmd:getParent()
	while parent ~= nil do
		table.insert(ancestors, 1, parent)
		parent = parent:getParent()
	end

	local function register(opt: Types.StoredOption)
		byLong[opt.name] = opt
		if opt.short ~= nil then
			byShort[opt.short] = opt
		end
	end

	for _, ancestor in ancestors do
		for _, opt in ancestor:getGlobalOptions() do
			register(opt)
		end
	end

	for _, opt in cmd:getOptions() do
		register(opt)
	end

	return byLong, byShort
end

local function detectBuiltinFlags(
	root: CommandNode,
	rawArgs: { string }
): ("help" | "version" | nil, CommandNode)
	local tokens = Tokenizer.tokenize(rawArgs)
	local currentCmd = root
	local byLong, byShort = buildOptionMaps(currentCmd)
	local seenPositional = false
	local skipNext = false

	for _, tok in tokens do
		if tok.kind == "terminator" then
			break
		end

		if skipNext then
			skipNext = false
			continue
		end

		if tok.kind == "positional" then
			if not seenPositional then
				local sub = currentCmd:getSubcommand(tok.raw)
				if sub ~= nil then
					currentCmd = sub
					byLong, byShort = buildOptionMaps(currentCmd)
				else
					seenPositional = true
				end
			end
		elseif tok.kind == "long" then
			local optName = tok.name or ""
			if tok.negated ~= true then
				if optName == "help" and not hasCustomOption(currentCmd, "help", nil) then
					return "help", currentCmd
				elseif optName == "version" and not hasCustomOption(currentCmd, "version", nil) then
					if findEffectiveVersion(currentCmd, root) ~= nil then
						return "version", currentCmd
					end
				end
			end

			local opt = if tok.negated == true
				then (byLong["no-" .. optName] or byLong[optName])
				else byLong[optName]
			if opt ~= nil and not tok.hasInlineValue and opt.type ~= "boolean" and tok.negated ~= true then
				skipNext = true
			end
		elseif tok.kind == "short" then
			if tok.hasInlineValue then
				local firstChar = tok.name or ""
				if firstChar == "h" and not hasCustomOption(currentCmd, "help", "h") then
					return "help", currentCmd
				elseif firstChar == "V" and not hasCustomOption(currentCmd, "version", "V") then
					if findEffectiveVersion(currentCmd, root) ~= nil then
						return "version", currentCmd
					end
				end
			else
				local chars = (tok.name or "") .. (tok.rest or "")
				local charLen = #chars
				for pos = 1, charLen do
					local c = string.sub(chars, pos, pos)
					if c == "h" and not hasCustomOption(currentCmd, "help", "h") then
						return "help", currentCmd
					elseif c == "V" and not hasCustomOption(currentCmd, "version", "V") then
						if findEffectiveVersion(currentCmd, root) ~= nil then
							return "version", currentCmd
						end
					end
					local opt = byShort[c]
					if opt ~= nil and opt.type ~= "boolean" then
						if pos == charLen then
							skipNext = true
						end
						break
					end
				end
			end
		end
	end

	return nil, currentCmd
end

local function invokeMaybeAsync(fn: () -> unknown): (boolean, unknown)
	local ok, res = pcall(fn)
	if not ok then
		return false, res
	end
	if type(res) == "table" then
		local awaitable = res :: { await: unknown }
		if type(awaitable.await) == "function" then
			local awaitFn = awaitable.await :: (self: unknown) -> unknown
			local okAwait, awaitErr = pcall(awaitFn, res)
			if not okAwait then
				return false, awaitErr
			end
			return true, awaitErr
		end
	end
	return true, res
end

function Executor.execute(
	root: CommandNode,
	adapter: RuntimeAdapter,
	options: ExecuteOptions?
): ExecutionResult<{ [string]: unknown }, { [string]: unknown }>
	local execOpts: ExecuteOptions = options or {}
	local shouldAutoExit = if execOpts.autoExit ~= nil then execOpts.autoExit else true
	local rawArgs = adapter.getArgs()

	local function finish(result: ExecutionResult<{ [string]: unknown }, { [string]: unknown }>): ExecutionResult<{ [string]: unknown }, { [string]: unknown }>
		if shouldAutoExit then
			adapter.exit(result.exitCode)
		end
		return result
	end

	-- 1. Built-in --help / -h and --version / -V interception
	local builtinKind, targetForBuiltin = detectBuiltinFlags(root, rawArgs)
	if builtinKind == "help" then
		local helpText = HelpGenerator.generateHelp(targetForBuiltin, root)
		adapter.writeStdout(helpText)
		return finish({
			ok = true,
			exitCode = 0,
			command = targetForBuiltin,
			args = {},
			options = {},
			passthrough = {},
			matchedPath = targetForBuiltin:getPath(),
			errors = {},
			cancelled = false,
			earlyExit = false,
			helpShown = true,
			versionShown = false,
			runtimeError = nil,
		})
	elseif builtinKind == "version" then
		local ver = findEffectiveVersion(targetForBuiltin, root) or ""
		adapter.writeStdout(string.format("%s v%s\n", root:getName(), ver))
		return finish({
			ok = true,
			exitCode = 0,
			command = targetForBuiltin,
			args = {},
			options = {},
			passthrough = {},
			matchedPath = targetForBuiltin:getPath(),
			errors = {},
			cancelled = false,
			earlyExit = false,
			helpShown = false,
			versionShown = true,
			runtimeError = nil,
		})
	end

	-- 2. Parse & Validate
	local parseResult = Parser.parse(root, rawArgs, adapter.getEnv)
	local targetCmd = parseResult.command or root

	if not parseResult.ok then
		local diagText = Diagnostics.formatErrors(parseResult.errors, targetCmd, root)
		adapter.writeStderr(diagText)
		return finish({
			ok = false,
			exitCode = 1,
			command = targetCmd,
			args = parseResult.args,
			options = parseResult.options,
			passthrough = parseResult.passthrough,
			matchedPath = parseResult.matchedPath,
			errors = parseResult.errors,
			cancelled = false,
			earlyExit = false,
			helpShown = false,
			versionShown = false,
			runtimeError = nil,
		})
	end

	-- 3. Build Execution Context
	local chain = Context.buildCommandChain(targetCmd)
	local ctx: ExecutionContext = Context.new({
		command = targetCmd,
		commandChain = chain,
		args = parseResult.args,
		options = parseResult.options,
		rawArgs = rawArgs,
		passthrough = parseResult.passthrough,
		matchedPath = parseResult.matchedPath,
		adapter = adapter,
		cancellation = execOpts.cancellation,
	})

	local runtimeError: unknown? = nil
	local helpShown = false

	-- 4. Lifecycle: Before -> Action -> After
	local function runLifecycle(): ()
		-- Before hooks (root -> target)
		for _, node in chain do
			if ctx.isCancelled() or ctx.isEarlyExit() then
				return
			end
			for _, hook: BeforeHook in node:getBeforeHooks() do
				if ctx.isCancelled() or ctx.isEarlyExit() then
					return
				end
				local ok, res = invokeMaybeAsync(function(): unknown
					return hook(ctx)
				end)
				if not ok then
					runtimeError = res
					return
				end
				if res == false then
					ctx.exit(ctx.getExitCode() or 0)
					return
				end
			end
		end

		if ctx.isCancelled() or ctx.isEarlyExit() then
			return
		end

		-- Action
		if targetCmd:hasAction() then
			local ok, err = invokeMaybeAsync(function(): unknown
				targetCmd:invokeAction(parseResult.args, parseResult.options, ctx)
				return nil
			end)
			if not ok then
				runtimeError = err
				return
			end
		elseif #targetCmd:getChildren() > 0 then
			local helpText = HelpGenerator.generateHelp(targetCmd, root)
			adapter.writeStdout(helpText)
			helpShown = true
		end

		if ctx.isCancelled() or ctx.isEarlyExit() then
			return
		end

		-- After hooks (root -> target)
		for _, node in chain do
			if ctx.isCancelled() or ctx.isEarlyExit() then
				return
			end
			for _, hook: AfterHook in node:getAfterHooks() do
				if ctx.isCancelled() or ctx.isEarlyExit() then
					return
				end
				local ok, err = invokeMaybeAsync(function(): unknown
					hook(ctx)
					return nil
				end)
				if not ok then
					runtimeError = err
					return
				end
			end
		end
	end

	runLifecycle()

	-- 5. Centralized Error Hook Pipeline
	if runtimeError ~= nil then
		local handled = false
		for i = #chain, 1, -1 do
			local node = chain[i]
			for _, errHook: ErrorHook in node:getErrorHooks() do
				local okHook, hookRes = pcall(errHook, runtimeError, ctx)
				if okHook and type(hookRes) == "number" then
					ctx.setExitCode(hookRes)
					handled = true
					break
				elseif not okHook then
					adapter.writeStderr("Error in error hook: " .. tostring(hookRes) .. "\n")
				end
			end
			if handled then
				break
			end
		end

		if not handled then
			if ctx.getExitCode() == nil then
				ctx.setExitCode(1)
			end
			adapter.writeStderr("Error: " .. tostring(runtimeError) .. "\n")
		end
	end

	-- 6. Determine Final Exit Code
	local rawExitCode = ctx.getExitCode()
	local finalExitCode: number

	if rawExitCode ~= nil then
		finalExitCode = rawExitCode
	elseif ctx.isCancelled() then
		finalExitCode = 130
	elseif runtimeError ~= nil then
		finalExitCode = 1
	else
		finalExitCode = 0
	end

	return finish({
		ok = runtimeError == nil and not ctx.isCancelled(),
		exitCode = finalExitCode,
		command = targetCmd,
		args = parseResult.args,
		options = parseResult.options,
		passthrough = parseResult.passthrough,
		matchedPath = parseResult.matchedPath,
		errors = parseResult.errors,
		cancelled = ctx.isCancelled(),
		earlyExit = ctx.isEarlyExit(),
		helpShown = helpShown,
		versionShown = false,
		runtimeError = runtimeError,
	})
end

return table.freeze(Executor)
