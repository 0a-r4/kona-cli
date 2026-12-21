--!strict

export type ValueType = "string" | "number" | "boolean" | "array" | "custom"

export type CustomParser<T> = (raw: string) -> (T?, string?)

export type ValidatorFn<T> = (value: T) -> (boolean, string?)

export type EnvSource = { [string]: string } | ((key: string) -> string?)

export type CompletionKind = "command" | "subcommand" | "option" | "argument" | "value" | "file" | "directory"

export type CompletionHint = "file" | "directory"

export type CompletionItem = {
	value: string,
	description: string?,
	kind: CompletionKind,
	group: string?,
}

export type CompletionSuggestion =
	| string
	| {
		value: string,
		description: string?,
		kind: CompletionKind?,
		group: string?,
	}

export type CompletionContext = {
	currentInput: string,
	previousArgument: string?,
	tokens: { string },
	cursorIndex: number,
	currentCommand: CommandNode,
	commandPath: { string },
	availableOptions: { StoredOption },
	pendingOption: StoredOption?,
	positionalIndex: number,
	currentArgument: StoredArgument?,
	passthrough: boolean,
}

export type CompletionCallback = (ctx: CompletionContext) -> { CompletionSuggestion }

export type CompletionProvider =
	| CompletionHint
	| { string }
	| CompletionCallback
	| {
		kind: "static",
		values: { CompletionSuggestion },
	}
	| {
		kind: "dynamic",
		resolve: CompletionCallback,
	}
	| {
		kind: "file" | "directory",
		extensions: { string }?,
	}

export type CompletionOptions = {
	cursorIndex: number?,
	includeHidden: boolean?,
	includeAliases: boolean?,
	customProviders: { [string]: CompletionProvider }?,
}

export type CompletionResult = {
	context: CompletionContext,
	items: { CompletionItem },
	hints: { CompletionHint },
	values: { string },
}

export type ShellType = "bash" | "zsh" | "fish" | "powershell"

export type ShellScriptOptions = {
	commandName: string?,
	completionCommand: string?,
	includeDescriptions: boolean?,
}

export type OptionConfig<T> = {
	read type: ValueType,
	read short: string?,
	read description: string?,
	read required: boolean?,
	read default: T?,
	read env: string?,
	read choices: { T }?,
	read min: number?,
	read max: number?,
	read negatable: boolean?,
	read repeatable: boolean?,
	read global: boolean?,
	read hidden: boolean?,
	read requires: { string }?,
	read conflicts: { string }?,
	read parse: CustomParser<T>?,
	read validate: ValidatorFn<T>?,
	read complete: CompletionProvider?,
}

export type ArgumentConfig<T> = {
	read type: ValueType,
	read description: string?,
	read required: boolean?,
	read variadic: boolean?,
	read default: T?,
	read choices: { T }?,
	read min: number?,
	read max: number?,
	read parse: CustomParser<T>?,
	read validate: ValidatorFn<T>?,
	read complete: CompletionProvider?,
}

export type StoredOption = {
	name: string,
	short: string?,
	description: string?,
	type: ValueType,
	required: boolean,
	default: unknown?,
	env: string?,
	choices: { unknown }?,
	min: number?,
	max: number?,
	negatable: boolean,
	repeatable: boolean,
	global: boolean,
	hidden: boolean,
	requires: { string }?,
	conflicts: { string }?,
	parse: ((raw: string) -> (unknown?, string?))?,
	validate: ((value: unknown) -> (boolean, string?))?,
	complete: CompletionProvider?,
}

export type StoredArgument = {
	name: string,
	description: string?,
	type: ValueType,
	required: boolean,
	variadic: boolean,
	default: unknown?,
	choices: { unknown }?,
	min: number?,
	max: number?,
	parse: ((raw: string) -> (unknown?, string?))?,
	validate: ((value: unknown) -> (boolean, string?))?,
	complete: CompletionProvider?,
}

export type ErrorKind =
	| "UnknownCommand"
	| "UnknownOption"
	| "MissingArgument"
	| "MissingOption"
	| "InvalidType"
	| "InvalidChoice"
	| "OutOfRange"
	| "ValidationFailed"
	| "OptionConflict"
	| "OptionRequires"
	| "UnexpectedArgument"
	| "InvalidSyntax"

export type StructuredError = {
	kind: ErrorKind,
	message: string,
	command: string?,
	target: string?,
	value: unknown?,
	hint: string?,
}

export type ParseError = StructuredError
export type ValidationError = StructuredError

export type TokenKind = "long" | "short" | "positional" | "terminator"

export type Token = {
	kind: TokenKind,
	raw: string,
	name: string?,
	value: string?,
	rest: string?,
	hasInlineValue: boolean?,
	negated: boolean?,
	index: number,
}

export type RuntimeAdapter = {
	runtimeName: string,
	capabilities: {
		ansi: boolean,
		rawMode: boolean,
		terminalResize: boolean,
		ttyDetection: boolean,
		interactiveInput: boolean,
	},
	getArgs: () -> { string },
	getEnv: (key: string) -> string?,
	cwd: () -> string,
	exit: (code: number) -> (),
	writeStdout: (text: string) -> (),
	writeStderr: (text: string) -> (),
	isStdoutTTY: () -> boolean,
	isStderrTTY: () -> boolean,
	getTerminalSize: () -> { columns: number, rows: number },
	readLine: () -> string?,
	setRawMode: (enabled: boolean) -> boolean,
	readRawByte: () -> number?,
	spawn: (fn: () -> ()) -> thread,
	wait: (seconds: number?) -> number,
}

export type CommandExample = {
	command: string,
	description: string?,
}

export type CommandMetadata = {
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
}

export type CancellationToken = {
	isCancelled: (self: CancellationToken) -> boolean,
	cancel: (self: CancellationToken, reason: string?) -> (),
	getReason: (self: CancellationToken) -> string?,
	onCancel: (self: CancellationToken, callback: (reason: string?) -> ()) -> (),
}

export type ActionContext = {
	command: CommandNode,
	parent: CommandNode?,
	rawArgs: { string },
	passthrough: { string },
	matchedPath: { string },
	getEnv: (key: string) -> string?,
}

export type ExecutionContext = ActionContext & {
	commandChain: { CommandNode },
	args: { [string]: unknown },
	options: { [string]: unknown },
	adapter: RuntimeAdapter,
	cancellation: CancellationToken,
	state: { [string]: unknown },
	exit: (code: number) -> (),
	setExitCode: (code: number) -> (),
	getExitCode: () -> number?,
	isEarlyExit: () -> boolean,
	isCancelled: () -> boolean,
	cancel: (reason: string?) -> (),
}

export type BeforeHook = (ctx: ExecutionContext) -> boolean?
export type AfterHook = (ctx: ExecutionContext) -> ()
export type ErrorHook = (err: unknown, ctx: ExecutionContext) -> number?

export type CommandNode = {
	getName: (self: CommandNode) -> string,
	getDescription: (self: CommandNode) -> string?,
	getAliases: (self: CommandNode) -> { string },
	isDefault: (self: CommandNode) -> boolean,
	isHidden: (self: CommandNode) -> boolean,
	getGroup: (self: CommandNode) -> string?,
	getVersion: (self: CommandNode) -> string?,
	getExamples: (self: CommandNode) -> { CommandExample },
	getNotes: (self: CommandNode) -> { string },
	getCustomHelp: (self: CommandNode) -> string?,
	getMetadata: (self: CommandNode) -> CommandMetadata,
	getParent: (self: CommandNode) -> CommandNode?,
	getChildren: (self: CommandNode) -> { CommandNode },
	getSubcommand: (self: CommandNode, nameOrAlias: string) -> CommandNode?,
	getOptions: (self: CommandNode) -> { StoredOption },
	getGlobalOptions: (self: CommandNode) -> { StoredOption },
	getArguments: (self: CommandNode) -> { StoredArgument },
	getPath: (self: CommandNode) -> { string },
	hasAction: (self: CommandNode) -> boolean,
	invokeAction: (self: CommandNode, args: unknown, options: unknown, ctx: ActionContext) -> (),
	getBeforeHooks: (self: CommandNode) -> { BeforeHook },
	getAfterHooks: (self: CommandNode) -> { AfterHook },
	getErrorHooks: (self: CommandNode) -> { ErrorHook },
}

export type ExecutionResult<TArgs, TOptions> = {
	ok: boolean,
	exitCode: number,
	command: CommandNode?,
	args: TArgs,
	options: TOptions,
	passthrough: { string },
	matchedPath: { string },
	errors: { StructuredError },
	cancelled: boolean,
	earlyExit: boolean,
	helpShown: boolean,
	versionShown: boolean,
	runtimeError: unknown?,
}

export type ParseResult<TArgs, TOptions> = {
	ok: boolean,
	command: CommandNode?,
	args: TArgs,
	options: TOptions,
	passthrough: { string },
	matchedPath: { string },
	errors: { StructuredError },
}

export type DefaultArgs = { [string]: unknown }
export type DefaultOptions = { [string]: unknown }

export type HasAsNode = {
	asNode: () -> CommandNode,
}

export type AnyOptionConfig = {
	read type: ValueType,
	read short: string?,
	read description: string?,
	read required: boolean?,
	read default: unknown?,
	read env: string?,
	read choices: { unknown }?,
	read min: number?,
	read max: number?,
	read negatable: boolean?,
	read repeatable: boolean?,
	read global: boolean?,
	read hidden: boolean?,
	read requires: { string }?,
	read conflicts: { string }?,
	read parse: ((raw: string) -> (unknown?, string?))?,
	read validate: ((value: never) -> (boolean, string?))?,
	read complete: CompletionProvider?,
}

export type SchemaField<T> = {
	read _value: T,
	read type: ValueType,
	read short: string?,
	read description: string?,
	read required: boolean?,
	read variadic: boolean?,
	read order: number?,
	read default: unknown?,
	read env: string?,
	read choices: { unknown }?,
	read min: number?,
	read max: number?,
	read negatable: boolean?,
	read repeatable: boolean?,
	read global: boolean?,
	read hidden: boolean?,
	read requires: { string }?,
	read conflicts: { string }?,
	read parse: ((raw: string) -> (unknown?, string?))?,
	read validate: ((value: never) -> (boolean, string?))?,
	read complete: CompletionProvider?,
}

export type function InferSchema(schema: type)
	if schema:is("nil") then
		return types.newtable()
	end
	if schema:is("union") then
		local nonNil: type? = nil
		for _, comp in schema:components() do
			if not comp:is("nil") then
				nonNil = comp
				break
			end
		end
		if nonNil ~= nil then
			schema = nonNil
		else
			return types.newtable()
		end
	end
	local out = types.newtable()
	if schema:is("table") then
		for k, prop in schema:properties() do
			local propType = prop.read
			if propType and propType:is("table") then
				local valProp = propType:readproperty(types.singleton("_value"))
				if valProp then
					out:setproperty(k, valProp)
				end
			end
		end
	end
	return out
end

export type function InferCommandArgs(cfg: type)
	if cfg:is("nil") then
		return types.newtable()
	end
	if cfg:is("union") then
		local nonNil: type? = nil
		for _, comp in cfg:components() do
			if not comp:is("nil") then
				nonNil = comp
				break
			end
		end
		if nonNil ~= nil then
			cfg = nonNil
		else
			return types.newtable()
		end
	end
	if cfg:is("table") then
		local prop = cfg:readproperty(types.singleton("arguments"))
		if prop then
			return InferSchema(prop)
		end
	end
	return types.newtable()
end

export type function InferCommandOptions(cfg: type)
	if cfg:is("nil") then
		return types.newtable()
	end
	if cfg:is("union") then
		local nonNil: type? = nil
		for _, comp in cfg:components() do
			if not comp:is("nil") then
				nonNil = comp
				break
			end
		end
		if nonNil ~= nil then
			cfg = nonNil
		else
			return types.newtable()
		end
	end
	if cfg:is("table") then
		local prop = cfg:readproperty(types.singleton("options"))
		if prop then
			return InferSchema(prop)
		end
	end
	return types.newtable()
end

export type function InferCustomField(cfg: type)
	local function unwrapOptional(t: type): type
		if t:is("union") then
			for _, comp in t:components() do
				if not comp:is("nil") then
					return comp
				end
			end
		end
		return t
	end

	local function isPresentNonFalse(t: type?): boolean
		if t == nil or t:is("nil") then
			return false
		end
		local u = unwrapOptional(t)
		if u:is("singleton") and u:value() == false then
			return false
		end
		return true
	end

	local function isPresentNonNil(t: type?): boolean
		if t == nil or t:is("nil") then
			return false
		end
		if t:is("union") then
			for _, comp in t:components() do
				if comp:is("nil") then
					return false
				end
			end
		end
		return true
	end

	local tbl = unwrapOptional(cfg)
	if not tbl:is("table") then
		return types.unknown
	end

	local parseProp = tbl:readproperty(types.singleton("parse"))
	local valType: type = types.unknown
	if parseProp and parseProp:is("function") then
		local retPack = parseProp:returns()
		if retPack.head and #retPack.head >= 1 then
			local firstRet = retPack.head[1]
			if firstRet:is("union") then
				local nonNil: { type } = {}
				for _, comp in firstRet:components() do
					if not comp:is("nil") then
						table.insert(nonNil, comp)
					end
				end
				if #nonNil == 1 then
					valType = nonNil[1]
				elseif #nonNil > 1 then
					valType = types.unionof(table.unpack(nonNil))
				end
			else
				valType = firstRet
			end
		end
	end

	local variadicProp = tbl:readproperty(types.singleton("variadic"))
	if isPresentNonFalse(variadicProp) then
		local arr = types.newtable()
		arr:setindexer(types.number, valType)
		return arr
	end

	local reqProp = tbl:readproperty(types.singleton("required"))
	local defProp = tbl:readproperty(types.singleton("default"))
	local isGuaranteed = isPresentNonFalse(reqProp) or isPresentNonNil(defProp)

	local repeatableProp = tbl:readproperty(types.singleton("repeatable"))
	if isPresentNonFalse(repeatableProp) then
		local arr = types.newtable()
		arr:setindexer(types.number, valType)
		if isGuaranteed then
			return arr
		end
		return types.unionof(arr, types.singleton(nil))
	end

	if isGuaranteed then
		return valType
	end
	return types.unionof(valType, types.singleton(nil))
end

export type CommandConfig<TArgs, TOpts> = {
	read version: string?,
	read description: string?,
	read aliases: { string }?,
	read default: boolean?,
	read hidden: boolean?,
	read group: string?,
	read examples: { CommandExample }?,
	read notes: { string }?,
	read customHelp: string?,
	read arguments: TArgs?,
	read options: TOpts?,
}

export type AnyArgumentConfig = {
	read type: ValueType,
	read description: string?,
	read required: boolean?,
	read variadic: boolean?,
	read order: number?,
	read default: unknown?,
	read choices: { unknown }?,
	read min: number?,
	read max: number?,
	read parse: ((raw: string) -> (unknown?, string?))?,
	read validate: ((value: never) -> (boolean, string?))?,
	read complete: CompletionProvider?,
}

export type ExecuteOptions = {
	cancellation: CancellationToken?,
	autoExit: boolean?,
}

export type Subcommand = {
	-- Metadata
	name: (self: Subcommand, name: string) -> Subcommand,
	description: (self: Subcommand, desc: string) -> Subcommand,
	alias: (self: Subcommand, ...string) -> Subcommand,
	default: (self: Subcommand, isDefault: boolean?) -> Subcommand,
	hidden: (self: Subcommand, isHidden: boolean?) -> Subcommand,
	group: (self: Subcommand, groupName: string) -> Subcommand,
	version: (self: Subcommand, ver: string) -> Subcommand,
	example: (self: Subcommand, commandText: string, description: string?) -> Subcommand,
	note: (self: Subcommand, noteText: string) -> Subcommand,
	customHelp: (self: Subcommand, helpText: string) -> Subcommand,

	-- Hierarchy
	subcommand: (self: Subcommand, child: CommandNode | HasAsNode) -> Subcommand,
	command: (self: Subcommand, name: string) -> Subcommand,
	addCommand: (self: Subcommand, name: string, configure: (sub: Subcommand) -> ()) -> Subcommand,

	-- Arguments & Options
	option: (self: Subcommand, name: string, config: AnyOptionConfig) -> Subcommand,
	argument: (self: Subcommand, name: string, config: AnyArgumentConfig) -> Subcommand,

	-- Handler & Lifecycle Hooks
	action: (
		self: Subcommand,
		handler: (args: DefaultArgs, options: DefaultOptions, ctx: ExecutionContext) -> ()
	) -> Subcommand,
	before: (self: Subcommand, hook: BeforeHook) -> Subcommand,
	after: (self: Subcommand, hook: AfterHook) -> Subcommand,
	onError: (self: Subcommand, hook: ErrorHook) -> Subcommand,

	-- Execution & Parsing
	parse: (self: Subcommand, rawArgs: { string }, env: EnvSource?) -> ParseResult<DefaultArgs, DefaultOptions>,
	run: (
		self: Subcommand,
		adapterOrArgs: (RuntimeAdapter | { string })?,
		envOrOptions: (EnvSource | ExecuteOptions)?
	) -> ExecutionResult<DefaultArgs, DefaultOptions>,

	-- Introspection
	getName: (self: Subcommand) -> string,
	getDescription: (self: Subcommand) -> string?,
	getAliases: (self: Subcommand) -> { string },
	isDefault: (self: Subcommand) -> boolean,
	isHidden: (self: Subcommand) -> boolean,
	getGroup: (self: Subcommand) -> string?,
	getVersion: (self: Subcommand) -> string?,
	getExamples: (self: Subcommand) -> { CommandExample },
	getNotes: (self: Subcommand) -> { string },
	getCustomHelp: (self: Subcommand) -> string?,
	getMetadata: (self: Subcommand) -> CommandMetadata,
	getParent: (self: Subcommand) -> CommandNode?,
	getChildren: (self: Subcommand) -> { CommandNode },
	getSubcommand: (self: Subcommand, nameOrAlias: string) -> CommandNode?,
	getOptions: (self: Subcommand) -> { StoredOption },
	getGlobalOptions: (self: Subcommand) -> { StoredOption },
	getArguments: (self: Subcommand) -> { StoredArgument },
	getPath: (self: Subcommand) -> { string },
	hasAction: (self: Subcommand) -> boolean,
	invokeAction: (self: Subcommand, args: unknown, options: unknown, ctx: ActionContext) -> (),
	getBeforeHooks: (self: Subcommand) -> { BeforeHook },
	getAfterHooks: (self: Subcommand) -> { AfterHook },
	getErrorHooks: (self: Subcommand) -> { ErrorHook },
	asNode: () -> CommandNode,
}

export type Command<TArgs, TOptions> = {
	-- Metadata
	name: (self: Command<TArgs, TOptions>, name: string) -> Command<TArgs, TOptions>,
	description: (self: Command<TArgs, TOptions>, desc: string) -> Command<TArgs, TOptions>,
	alias: (self: Command<TArgs, TOptions>, ...string) -> Command<TArgs, TOptions>,
	default: (self: Command<TArgs, TOptions>, isDefault: boolean?) -> Command<TArgs, TOptions>,
	hidden: (self: Command<TArgs, TOptions>, isHidden: boolean?) -> Command<TArgs, TOptions>,
	group: (self: Command<TArgs, TOptions>, groupName: string) -> Command<TArgs, TOptions>,
	version: (self: Command<TArgs, TOptions>, ver: string) -> Command<TArgs, TOptions>,
	example: (self: Command<TArgs, TOptions>, commandText: string, description: string?) -> Command<TArgs, TOptions>,
	note: (self: Command<TArgs, TOptions>, noteText: string) -> Command<TArgs, TOptions>,
	customHelp: (self: Command<TArgs, TOptions>, helpText: string) -> Command<TArgs, TOptions>,

	-- Hierarchy
	subcommand: (self: Command<TArgs, TOptions>, child: CommandNode | HasAsNode) -> Command<TArgs, TOptions>,
	command: (self: Command<TArgs, TOptions>, name: string) -> Subcommand,
	addCommand: (
		self: Command<TArgs, TOptions>,
		name: string,
		configure: (sub: Subcommand) -> ()
	) -> Command<TArgs, TOptions>,

	-- Arguments & Options
	option: (
		self: Command<TArgs, TOptions>,
		name: string,
		config: AnyOptionConfig
	) -> Command<TArgs, TOptions>,
	argument: (
		self: Command<TArgs, TOptions>,
		name: string,
		config: AnyArgumentConfig
	) -> Command<TArgs, TOptions>,

	-- Handler & Lifecycle Hooks
	action: (
		self: Command<TArgs, TOptions>,
		handler: (args: TArgs, options: TOptions, ctx: ExecutionContext) -> ()
	) -> Command<TArgs, TOptions>,
	before: (self: Command<TArgs, TOptions>, hook: BeforeHook) -> Command<TArgs, TOptions>,
	after: (self: Command<TArgs, TOptions>, hook: AfterHook) -> Command<TArgs, TOptions>,
	onError: (self: Command<TArgs, TOptions>, hook: ErrorHook) -> Command<TArgs, TOptions>,

	-- Execution & Parsing
	parse: (
		self: Command<TArgs, TOptions>,
		rawArgs: { string },
		env: EnvSource?
	) -> ParseResult<TArgs, TOptions>,
	run: (
		self: Command<TArgs, TOptions>,
		adapterOrArgs: (RuntimeAdapter | { string })?,
		envOrOptions: (EnvSource | ExecuteOptions)?
	) -> ExecutionResult<TArgs, TOptions>,

	-- Introspection (CommandNode compatible)
	getName: (self: Command<TArgs, TOptions>) -> string,
	getDescription: (self: Command<TArgs, TOptions>) -> string?,
	getAliases: (self: Command<TArgs, TOptions>) -> { string },
	isDefault: (self: Command<TArgs, TOptions>) -> boolean,
	isHidden: (self: Command<TArgs, TOptions>) -> boolean,
	getGroup: (self: Command<TArgs, TOptions>) -> string?,
	getVersion: (self: Command<TArgs, TOptions>) -> string?,
	getExamples: (self: Command<TArgs, TOptions>) -> { CommandExample },
	getNotes: (self: Command<TArgs, TOptions>) -> { string },
	getCustomHelp: (self: Command<TArgs, TOptions>) -> string?,
	getMetadata: (self: Command<TArgs, TOptions>) -> CommandMetadata,
	getParent: (self: Command<TArgs, TOptions>) -> CommandNode?,
	getChildren: (self: Command<TArgs, TOptions>) -> { CommandNode },
	getSubcommand: (self: Command<TArgs, TOptions>, nameOrAlias: string) -> CommandNode?,
	getOptions: (self: Command<TArgs, TOptions>) -> { StoredOption },
	getGlobalOptions: (self: Command<TArgs, TOptions>) -> { StoredOption },
	getArguments: (self: Command<TArgs, TOptions>) -> { StoredArgument },
	getPath: (self: Command<TArgs, TOptions>) -> { string },
	hasAction: (self: Command<TArgs, TOptions>) -> boolean,
	invokeAction: (self: Command<TArgs, TOptions>, args: unknown, options: unknown, ctx: ActionContext) -> (),
	getBeforeHooks: (self: Command<TArgs, TOptions>) -> { BeforeHook },
	getAfterHooks: (self: Command<TArgs, TOptions>) -> { AfterHook },
	getErrorHooks: (self: Command<TArgs, TOptions>) -> { ErrorHook },
	asNode: () -> CommandNode,
}

return table.freeze({})
