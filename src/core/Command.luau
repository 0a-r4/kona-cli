--!strict

local Types = require("./Types")
local Parser = require("./Parser")
local Executor = require("./Executor")

type ActionContext = Types.ActionContext
type AfterHook = Types.AfterHook
type AnyArgumentConfig = Types.AnyArgumentConfig
type AnyOptionConfig = Types.AnyOptionConfig
type ArgumentConfig<T> = Types.ArgumentConfig<T>
type BeforeHook = Types.BeforeHook
type Command<TArgs, TOptions> = Types.Command<TArgs, TOptions>
type CommandExample = Types.CommandExample
type CommandMetadata = Types.CommandMetadata
type CommandNode = Types.CommandNode
type DefaultArgs = Types.DefaultArgs
type DefaultOptions = Types.DefaultOptions
type EnvSource = Types.EnvSource
type ErrorHook = Types.ErrorHook
type ExecuteOptions = Types.ExecuteOptions
type ExecutionContext = Types.ExecutionContext
type ExecutionResult<TArgs, TOptions> = Types.ExecutionResult<TArgs, TOptions>
type HasAsNode = Types.HasAsNode
type InferCommandArgs<T> = Types.InferCommandArgs<T>
type InferCommandOptions<T> = Types.InferCommandOptions<T>
type OptionConfig<T> = Types.OptionConfig<T>
type ParseResult<TArgs, TOptions> = Types.ParseResult<TArgs, TOptions>
type RuntimeAdapter = Types.RuntimeAdapter
type StoredArgument = Types.StoredArgument
type StoredOption = Types.StoredOption
type Subcommand = Types.Subcommand

type CommandState = {
	name: string,
	description: string?,
	aliases: { string },
	isDefault: boolean,
	hidden: boolean,
	group: string?,
	version: string?,
	examples: { CommandExample },
	notes: { string },
	customHelp: string?,
	parent: CommandNode?,
	children: { CommandNode },
	childLookup: { [string]: CommandNode },
	options: { StoredOption },
	optionNames: { [string]: boolean },
	shortNames: { [string]: boolean },
	arguments: { StoredArgument },
	argNames: { [string]: boolean },
	actionHandler: ((args: unknown, options: unknown, ctx: ActionContext) -> ())?,
	beforeHooks: { BeforeHook },
	afterHooks: { AfterHook },
	errorHooks: { ErrorHook },
	node: CommandNode?,
}

local CommandModule = {}
local defaultAdapterFactory: (() -> RuntimeAdapter)? = nil

function CommandModule.setDefaultAdapterFactory(factory: () -> RuntimeAdapter): ()
	defaultAdapterFactory = factory
end

local function makeEnvGetter(env: EnvSource?): (key: string) -> string?
	if env == nil then
		return function(_key: string): string?
			return nil
		end
	elseif type(env) == "function" then
		return env
	else
		local envTable = env :: { [string]: string }
		return function(key: string): string?
			return envTable[key]
		end
	end
end

local function copyStringArray(arr: { string }): { string }
	local out: { string } = {}
	for _, v in arr do
		table.insert(out, v)
	end
	return out
end

local function createInlineAdapter(rawArgs: { string }, env: EnvSource?): RuntimeAdapter
	local argsCopy = copyStringArray(rawArgs)
	local envGetter = makeEnvGetter(env)
	return {
		runtimeName = "inline",
		capabilities = {
			ansi = false,
			rawMode = false,
			terminalResize = false,
			ttyDetection = false,
			interactiveInput = false,
		},
		getArgs = function(): { string }
			return copyStringArray(argsCopy)
		end,
		getEnv = envGetter,
		cwd = function(): string
			return "/"
		end,
		exit = function(_code: number): () end,
		writeStdout = function(_text: string): () end,
		writeStderr = function(_text: string): () end,
		isStdoutTTY = function(): boolean
			return false
		end,
		isStderrTTY = function(): boolean
			return false
		end,
		getTerminalSize = function(): { columns: number, rows: number }
			return { columns = 80, rows = 24 }
		end,
		readLine = function(): string?
			return nil
		end,
		setRawMode = function(_enabled: boolean): boolean
			return false
		end,
		readRawByte = function(): number?
			return nil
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
	}
end

local function copyChoices<T>(choices: { T }?): { unknown }?
	if choices == nil then
		return nil
	end
	local out: { unknown } = {}
	for _, item in choices do
		table.insert(out, item :: unknown)
	end
	return out
end

local function createNode(state: CommandState): CommandNode
	if state.node ~= nil then
		return state.node
	end

	local node: CommandNode = {
		getName = function(_self: CommandNode): string
			return state.name
		end,
		getDescription = function(_self: CommandNode): string?
			return state.description
		end,
		getAliases = function(_self: CommandNode): { string }
			return copyStringArray(state.aliases)
		end,
		isDefault = function(_self: CommandNode): boolean
			return state.isDefault
		end,
		isHidden = function(_self: CommandNode): boolean
			return state.hidden
		end,
		getGroup = function(_self: CommandNode): string?
			return state.group
		end,
		getVersion = function(_self: CommandNode): string?
			return state.version
		end,
		getExamples = function(_self: CommandNode): { CommandExample }
			local out: { CommandExample } = {}
			for _, ex in state.examples do
				table.insert(out, ex)
			end
			return out
		end,
		getNotes = function(_self: CommandNode): { string }
			return copyStringArray(state.notes)
		end,
		getCustomHelp = function(_self: CommandNode): string?
			return state.customHelp
		end,
		getMetadata = function(_self: CommandNode): CommandMetadata
			local exOut: { CommandExample } = {}
			for _, ex in state.examples do
				table.insert(exOut, ex)
			end
			return {
				name = state.name,
				description = state.description,
				aliases = copyStringArray(state.aliases),
				isDefault = state.isDefault,
				hidden = state.hidden,
				group = state.group,
				version = state.version,
				examples = exOut,
				notes = copyStringArray(state.notes),
				customHelp = state.customHelp,
			}
		end,
		getParent = function(_self: CommandNode): CommandNode?
			return state.parent
		end,
		getChildren = function(_self: CommandNode): { CommandNode }
			local out: { CommandNode } = {}
			for _, child in state.children do
				table.insert(out, child)
			end
			return out
		end,
		getSubcommand = function(_self: CommandNode, nameOrAlias: string): CommandNode?
			return state.childLookup[nameOrAlias]
		end,
		getOptions = function(_self: CommandNode): { StoredOption }
			local out: { StoredOption } = {}
			for _, opt in state.options do
				table.insert(out, opt)
			end
			return out
		end,
		getGlobalOptions = function(_self: CommandNode): { StoredOption }
			local out: { StoredOption } = {}
			for _, opt in state.options do
				if opt.global then
					table.insert(out, opt)
				end
			end
			return out
		end,
		getArguments = function(_self: CommandNode): { StoredArgument }
			local out: { StoredArgument } = {}
			for _, arg in state.arguments do
				table.insert(out, arg)
			end
			return out
		end,
		getPath = function(selfNode: CommandNode): { string }
			local path: { string } = {}
			local curr: CommandNode? = selfNode
			while curr ~= nil do
				table.insert(path, 1, curr:getName())
				curr = curr:getParent()
			end
			return path
		end,
		hasAction = function(_self: CommandNode): boolean
			return state.actionHandler ~= nil
		end,
		invokeAction = function(_self: CommandNode, args: unknown, options: unknown, ctx: ActionContext): ()
			if state.actionHandler ~= nil then
				state.actionHandler(args, options, ctx)
			end
		end,
		getBeforeHooks = function(_self: CommandNode): { BeforeHook }
			local out: { BeforeHook } = {}
			for _, h in state.beforeHooks do
				table.insert(out, h)
			end
			return out
		end,
		getAfterHooks = function(_self: CommandNode): { AfterHook }
			local out: { AfterHook } = {}
			for _, h in state.afterHooks do
				table.insert(out, h)
			end
			return out
		end,
		getErrorHooks = function(_self: CommandNode): { ErrorHook }
			local out: { ErrorHook } = {}
			for _, h in state.errorHooks do
				table.insert(out, h)
			end
			return out
		end,
	}

	state.node = node
	return node
end

local nodeToState: { [CommandNode]: CommandState } = (setmetatable({}, { __mode = "k" }) :: unknown) :: { [CommandNode]: CommandState }

local function attachChild(parentState: CommandState, childNode: CommandNode): ()
	local parentNode = createNode(parentState)
	local childName = childNode:getName()

	if parentState.childLookup[childName] ~= nil then
		error(string.format("Duplicate subcommand '%s' on command '%s'", childName, parentState.name))
	end

	for _, aliasName in childNode:getAliases() do
		if parentState.childLookup[aliasName] ~= nil then
			error(
				string.format(
					"Duplicate subcommand alias '%s' on command '%s'",
					aliasName,
					parentState.name
				)
			)
		end
	end

	if childNode:isDefault() then
		for _, existing in parentState.children do
			if existing:isDefault() then
				error(string.format("Command '%s' already has a default subcommand", parentState.name))
			end
		end
	end

	local childState = nodeToState[childNode]
	if childState ~= nil then
		childState.parent = parentNode
	end

	table.insert(parentState.children, childNode)
	parentState.childLookup[childName] = childNode
	for _, aliasName in childNode:getAliases() do
		parentState.childLookup[aliasName] = childNode
	end
end

local function createInitialState(name: string): CommandState
	if type(name) ~= "string" or name == "" then
		error("Command name must be a non-empty string")
	end

	local state: CommandState = {
		name = name,
		description = nil,
		aliases = {},
		isDefault = false,
		hidden = false,
		group = nil,
		version = nil,
		examples = {},
		notes = {},
		customHelp = nil,
		parent = nil,
		children = {},
		childLookup = {},
		options = {},
		optionNames = {},
		shortNames = {},
		arguments = {},
		argNames = {},
		actionHandler = nil,
		beforeHooks = {},
		afterHooks = {},
		errorHooks = {},
		node = nil,
	}
	local node = createNode(state)
	nodeToState[node] = state
	return state
end

local function wrapCommand<TArgs, TOptions>(state: CommandState): Command<TArgs, TOptions>
	local node = createNode(state)

	local cmd: Command<TArgs, TOptions>
	cmd = {
		name = function(self: Command<TArgs, TOptions>, newName: string): Command<TArgs, TOptions>
			if type(newName) ~= "string" or newName == "" then
				error("Command name must be a non-empty string")
			end
			state.name = newName
			return self
		end,

		description = function(self: Command<TArgs, TOptions>, desc: string): Command<TArgs, TOptions>
			state.description = desc
			return self
		end,

		alias = function(self: Command<TArgs, TOptions>, ...: string): Command<TArgs, TOptions>
			local newAliases = { ... }
			for _, a in newAliases do
				if type(a) ~= "string" or a == "" then
					error("Command alias must be a non-empty string")
				end
				table.insert(state.aliases, a)
				local parentNode = state.parent
				if parentNode ~= nil then
					local parentState = nodeToState[parentNode]
					if parentState ~= nil then
						if parentState.childLookup[a] ~= nil then
							error(
								string.format(
									"Duplicate subcommand alias '%s' on command '%s'",
									a,
									parentState.name
								)
							)
						end
						parentState.childLookup[a] = node
					end
				end
			end
			return self
		end,

		default = function(self: Command<TArgs, TOptions>, isDef: boolean?): Command<TArgs, TOptions>
			local flag = if isDef ~= nil then isDef else true
			local parentNode = state.parent
			if flag and parentNode ~= nil then
				local parentState = nodeToState[parentNode]
				if parentState ~= nil then
					for _, sibling in parentState.children do
						if sibling ~= node and sibling:isDefault() then
							error(string.format("Command '%s' already has a default subcommand", parentState.name))
						end
					end
				end
			end
			state.isDefault = flag
			return self
		end,

		hidden = function(self: Command<TArgs, TOptions>, isHid: boolean?): Command<TArgs, TOptions>
			state.hidden = if isHid ~= nil then isHid else true
			return self
		end,

		group = function(self: Command<TArgs, TOptions>, groupName: string): Command<TArgs, TOptions>
			state.group = groupName
			return self
		end,

		version = function(self: Command<TArgs, TOptions>, ver: string): Command<TArgs, TOptions>
			state.version = ver
			return self
		end,

		example = function(
			self: Command<TArgs, TOptions>,
			commandText: string,
			desc: string?
		): Command<TArgs, TOptions>
			table.insert(state.examples, {
				command = commandText,
				description = desc,
			})
			return self
		end,

		note = function(self: Command<TArgs, TOptions>, noteText: string): Command<TArgs, TOptions>
			table.insert(state.notes, noteText)
			return self
		end,

		customHelp = function(self: Command<TArgs, TOptions>, helpText: string): Command<TArgs, TOptions>
			state.customHelp = helpText
			return self
		end,

		subcommand = function(
			self: Command<TArgs, TOptions>,
			child: CommandNode | HasAsNode
		): Command<TArgs, TOptions>
			local childNode: CommandNode
			if type((child :: HasAsNode).asNode) == "function" then
				childNode = (child :: HasAsNode).asNode()
			else
				childNode = child :: CommandNode
			end
			attachChild(state, childNode)
			return self
		end,

		command = function(_self: Command<TArgs, TOptions>, subName: string): Subcommand
			local subState = createInitialState(subName)
			local subCmd = (wrapCommand(subState) :: unknown) :: Command<DefaultArgs, DefaultOptions>
			attachChild(state, subCmd.asNode())
			return (subCmd :: unknown) :: Subcommand
		end,

		addCommand = function(
			self: Command<TArgs, TOptions>,
			subName: string,
			configure: (sub: Subcommand) -> ()
		): Command<TArgs, TOptions>
			local subState = createInitialState(subName)
			local subCmd = (wrapCommand(subState) :: unknown) :: Command<DefaultArgs, DefaultOptions>
			configure((subCmd :: unknown) :: Subcommand)
			attachChild(state, subCmd.asNode())
			return self
		end,

		option = function(
			self: Command<TArgs, TOptions>,
			optName: string,
			config: AnyOptionConfig
		): Command<TArgs, TOptions>
			if type(optName) ~= "string" or optName == "" then
				error("Option name must be a non-empty string")
			end
			if state.optionNames[optName] then
				error(string.format("Duplicate option '--%s' on command '%s'", optName, state.name))
			end
			if config.short ~= nil then
				if #config.short ~= 1 then
					error(string.format("Short option '%s' must be a single character", config.short))
				end
				if state.shortNames[config.short] then
					error(string.format("Duplicate short option '-%s' on command '%s'", config.short, state.name))
				end
				state.shortNames[config.short] = true
			end
			state.optionNames[optName] = true

			local parseFn: ((raw: string) -> (unknown?, string?))? = nil
			if config.parse ~= nil then
				local userParse = config.parse
				parseFn = function(raw: string): (unknown?, string?)
					local val, err = userParse(raw)
					return val :: unknown, err
				end
			end

			local validateFn: ((value: unknown) -> (boolean, string?))? = nil
			if config.validate ~= nil then
				validateFn = (config.validate :: unknown) :: (value: unknown) -> (boolean, string?)
			end

			local stored: StoredOption = {
				name = optName,
				short = config.short,
				description = config.description,
				type = config.type,
				required = if config.required ~= nil then config.required else false,
				default = config.default :: unknown,
				env = config.env,
				choices = copyChoices(config.choices),
				min = config.min,
				max = config.max,
				negatable = if config.negatable ~= nil then config.negatable else (config.type == "boolean"),
				repeatable = if config.repeatable ~= nil then config.repeatable else false,
				global = if config.global ~= nil then config.global else false,
				hidden = if config.hidden ~= nil then config.hidden else false,
				requires = if config.requires ~= nil then copyStringArray(config.requires) else nil,
				conflicts = if config.conflicts ~= nil then copyStringArray(config.conflicts) else nil,
				parse = parseFn,
				validate = validateFn,
				complete = config.complete,
			}
			table.insert(state.options, stored)
			return self
		end,

		argument = function(
			self: Command<TArgs, TOptions>,
			argName: string,
			config: AnyArgumentConfig
		): Command<TArgs, TOptions>
			if type(argName) ~= "string" or argName == "" then
				error("Argument name must be a non-empty string")
			end
			if state.argNames[argName] then
				error(string.format("Duplicate argument '%s' on command '%s'", argName, state.name))
			end

			local isVariadic = if config.variadic ~= nil then config.variadic else false
			local isRequired = if config.required ~= nil then config.required else false

			local argCount = #state.arguments
			if argCount > 0 then
				local lastArg = state.arguments[argCount]
				if lastArg.variadic then
					error("Cannot add an argument after a variadic argument")
				end
				if isRequired and not lastArg.required then
					error("Cannot add a required argument after an optional argument")
				end
			end

			state.argNames[argName] = true

			local parseFn: ((raw: string) -> (unknown?, string?))? = nil
			if config.parse ~= nil then
				local userParse = config.parse
				parseFn = function(raw: string): (unknown?, string?)
					local val, err = userParse(raw)
					return val :: unknown, err
				end
			end

			local validateFn: ((value: unknown) -> (boolean, string?))? = nil
			if config.validate ~= nil then
				validateFn = (config.validate :: unknown) :: (value: unknown) -> (boolean, string?)
			end

			local stored: StoredArgument = {
				name = argName,
				description = config.description,
				type = config.type,
				required = isRequired,
				variadic = isVariadic,
				default = config.default :: unknown,
				choices = copyChoices(config.choices),
				min = config.min,
				max = config.max,
				parse = parseFn,
				validate = validateFn,
				complete = config.complete,
			}
			table.insert(state.arguments, stored)
			return self
		end,

		action = function(
			self: Command<TArgs, TOptions>,
			handler: (args: TArgs, options: TOptions, ctx: ExecutionContext) -> ()
		): Command<TArgs, TOptions>
			state.actionHandler = function(args: unknown, options: unknown, ctx: ActionContext)
				handler(args :: TArgs, options :: TOptions, ctx :: ExecutionContext)
			end
			return self
		end,

		before = function(self: Command<TArgs, TOptions>, hook: BeforeHook): Command<TArgs, TOptions>
			table.insert(state.beforeHooks, hook)
			return self
		end,

		after = function(self: Command<TArgs, TOptions>, hook: AfterHook): Command<TArgs, TOptions>
			table.insert(state.afterHooks, hook)
			return self
		end,

		onError = function(self: Command<TArgs, TOptions>, hook: ErrorHook): Command<TArgs, TOptions>
			table.insert(state.errorHooks, hook)
			return self
		end,

		parse = function(
			_self: Command<TArgs, TOptions>,
			rawArgs: { string },
			env: EnvSource?
		): ParseResult<TArgs, TOptions>
			local res = Parser.parse(node, rawArgs, env)
			return {
				ok = res.ok,
				command = res.command,
				args = (res.args :: unknown) :: TArgs,
				options = (res.options :: unknown) :: TOptions,
				passthrough = res.passthrough,
				matchedPath = res.matchedPath,
				errors = res.errors,
			}
		end,

		run = function(
			_self: Command<TArgs, TOptions>,
			adapterOrArgs: (RuntimeAdapter | { string })?,
			envOrOptions: (EnvSource | ExecuteOptions)?
		): ExecutionResult<TArgs, TOptions>
			local isAdapter = adapterOrArgs == nil
				or (type(adapterOrArgs) == "table" and type((adapterOrArgs :: { getArgs: unknown }).getArgs) == "function")

			if isAdapter then
				local adapter: RuntimeAdapter
				if adapterOrArgs ~= nil then
					adapter = adapterOrArgs :: RuntimeAdapter
				else
					if defaultAdapterFactory == nil then
						error("No RuntimeAdapter provided and no default adapter factory registered")
					end
					adapter = defaultAdapterFactory()
				end
				local execOpts = if type(envOrOptions) == "table" then envOrOptions :: ExecuteOptions else nil
				local res = Executor.execute(node, adapter, execOpts)
				return {
					ok = res.ok,
					exitCode = res.exitCode,
					command = res.command,
					args = (res.args :: unknown) :: TArgs,
					options = (res.options :: unknown) :: TOptions,
					passthrough = res.passthrough,
					matchedPath = res.matchedPath,
					errors = res.errors,
					cancelled = res.cancelled,
					earlyExit = res.earlyExit,
					helpShown = res.helpShown,
					versionShown = res.versionShown,
					runtimeError = res.runtimeError,
				}
			end

			local rawArgs = adapterOrArgs :: { string }
			local env = envOrOptions :: EnvSource?
			local inlineAdapter = createInlineAdapter(rawArgs, env)
			local res = Executor.execute(node, inlineAdapter, { autoExit = false })
			return {
				ok = res.ok,
				exitCode = res.exitCode,
				command = res.command,
				args = (res.args :: unknown) :: TArgs,
				options = (res.options :: unknown) :: TOptions,
				passthrough = res.passthrough,
				matchedPath = res.matchedPath,
				errors = res.errors,
				cancelled = res.cancelled,
				earlyExit = res.earlyExit,
				helpShown = res.helpShown,
				versionShown = res.versionShown,
				runtimeError = res.runtimeError,
			}
		end,

		getName = function(_self: Command<TArgs, TOptions>): string
			return node:getName()
		end,
		getDescription = function(_self: Command<TArgs, TOptions>): string?
			return node:getDescription()
		end,
		getAliases = function(_self: Command<TArgs, TOptions>): { string }
			return node:getAliases()
		end,
		isDefault = function(_self: Command<TArgs, TOptions>): boolean
			return node:isDefault()
		end,
		isHidden = function(_self: Command<TArgs, TOptions>): boolean
			return node:isHidden()
		end,
		getGroup = function(_self: Command<TArgs, TOptions>): string?
			return node:getGroup()
		end,
		getVersion = function(_self: Command<TArgs, TOptions>): string?
			return node:getVersion()
		end,
		getExamples = function(_self: Command<TArgs, TOptions>): { CommandExample }
			return node:getExamples()
		end,
		getNotes = function(_self: Command<TArgs, TOptions>): { string }
			return node:getNotes()
		end,
		getCustomHelp = function(_self: Command<TArgs, TOptions>): string?
			return node:getCustomHelp()
		end,
		getMetadata = function(_self: Command<TArgs, TOptions>): CommandMetadata
			return node:getMetadata()
		end,
		getParent = function(_self: Command<TArgs, TOptions>): CommandNode?
			return node:getParent()
		end,
		getChildren = function(_self: Command<TArgs, TOptions>): { CommandNode }
			return node:getChildren()
		end,
		getSubcommand = function(_self: Command<TArgs, TOptions>, nameOrAlias: string): CommandNode?
			return node:getSubcommand(nameOrAlias)
		end,
		getOptions = function(_self: Command<TArgs, TOptions>): { StoredOption }
			return node:getOptions()
		end,
		getGlobalOptions = function(_self: Command<TArgs, TOptions>): { StoredOption }
			return node:getGlobalOptions()
		end,
		getArguments = function(_self: Command<TArgs, TOptions>): { StoredArgument }
			return node:getArguments()
		end,
		getPath = function(_self: Command<TArgs, TOptions>): { string }
			return node:getPath()
		end,
		hasAction = function(_self: Command<TArgs, TOptions>): boolean
			return node:hasAction()
		end,
		invokeAction = function(
			_self: Command<TArgs, TOptions>,
			args: unknown,
			options: unknown,
			ctx: ActionContext
		): ()
			node:invokeAction(args, options, ctx)
		end,
		getBeforeHooks = function(_self: Command<TArgs, TOptions>): { BeforeHook }
			return node:getBeforeHooks()
		end,
		getAfterHooks = function(_self: Command<TArgs, TOptions>): { AfterHook }
			return node:getAfterHooks()
		end,
		getErrorHooks = function(_self: Command<TArgs, TOptions>): { ErrorHook }
			return node:getErrorHooks()
		end,
		asNode = function(): CommandNode
			return node
		end,
	}

	return cmd
end

type RawCommandConfig = {
	read version: string?,
	read description: string?,
	read aliases: { string }?,
	read default: boolean?,
	read hidden: boolean?,
	read group: string?,
	read examples: { CommandExample }?,
	read notes: { string }?,
	read customHelp: string?,
	read arguments: { [string]: AnyArgumentConfig }?,
	read options: { [string]: AnyOptionConfig }?,
}

type ArgumentEntry = {
	name: string,
	config: AnyArgumentConfig,
	order: number?,
}

local function applyCommandConfig(cmd: Command<DefaultArgs, DefaultOptions>, config: RawCommandConfig): ()
	if config.version ~= nil then
		cmd:version(config.version)
	end
	if config.description ~= nil then
		cmd:description(config.description)
	end
	if config.aliases ~= nil and #config.aliases > 0 then
		cmd:alias(table.unpack(config.aliases))
	end
	if config.default ~= nil then
		cmd:default(config.default)
	end
	if config.hidden ~= nil then
		cmd:hidden(config.hidden)
	end
	if config.group ~= nil then
		cmd:group(config.group)
	end
	if config.examples ~= nil then
		for _, ex in config.examples do
			cmd:example(ex.command, ex.description)
		end
	end
	if config.notes ~= nil then
		for _, n in config.notes do
			cmd:note(n)
		end
	end
	if config.customHelp ~= nil then
		cmd:customHelp(config.customHelp)
	end

	if config.arguments ~= nil then
		local entries: { ArgumentEntry } = {}
		local seenOrders: { [number]: string } = {}
		for argName, argCfg in config.arguments do
			local order = argCfg.order
			if order ~= nil then
				if type(order) ~= "number" or order ~= math.floor(order) or order < 1 then
					error(
						string.format(
							"Argument '%s' on command '%s' has invalid order '%s' (must be a positive integer)",
							argName,
							cmd:getName(),
							tostring(order)
						)
					)
				end
				local existingName = seenOrders[order]
				if existingName ~= nil then
					error(
						string.format(
							"Duplicate argument order %d on command '%s' ('%s' and '%s')",
							order,
							cmd:getName(),
							existingName,
							argName
						)
					)
				end
				seenOrders[order] = argName
			end
			table.insert(entries, {
				name = argName,
				config = argCfg,
				order = order,
			})
		end

		if #entries > 1 then
			table.sort(entries, function(a: ArgumentEntry, b: ArgumentEntry): boolean
				if a.order ~= nil and b.order ~= nil then
					return a.order < b.order
				elseif a.order ~= nil then
					return true
				elseif b.order ~= nil then
					return false
				end
				return a.name < b.name
			end)
		end

		for _, entry in entries do
			cmd:argument(entry.name, entry.config)
		end
	end

	if config.options ~= nil then
		local optNames: { string } = {}
		for optName in config.options do
			table.insert(optNames, optName)
		end
		table.sort(optNames)
		for _, optName in optNames do
			cmd:option(optName, config.options[optName])
		end
	end
end

export type NewCommandFn =
	& (<TConfig>(name: string, config: TConfig) -> Command<InferCommandArgs<TConfig>, InferCommandOptions<TConfig>>)
	& ((name: string) -> Command<DefaultArgs, DefaultOptions>)

local newCommand: NewCommandFn = (function(name: string, config: RawCommandConfig?): unknown
	local state = createInitialState(name)
	local cmd = (wrapCommand(state) :: unknown) :: Command<DefaultArgs, DefaultOptions>
	if config ~= nil then
		applyCommandConfig(cmd, config)
	end
	return cmd
end :: unknown) :: NewCommandFn

CommandModule.new = newCommand

return table.freeze(CommandModule)
