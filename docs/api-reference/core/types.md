---
order: 3
---

# Types Reference

A specification of all exported (`export type`) structures and option tables across the Kona framework (`src/core/Types.luau`, `src/adapters/`, `src/tui/`).

## Core & Command Types

### ValueType

```luau
export type ValueType = "string" | "number" | "boolean" | "array" | "custom"
```

### CustomParser

```luau
export type CustomParser<T> = (raw: string) -> (T?, string?)
```

### ValidatorFn

```luau
export type ValidatorFn<T> = (value: T) -> (boolean, string?)
```

### EnvSource

```luau
export type EnvSource = { [string]: string } | ((key: string) -> string?)
```

### OptionConfig / AnyOptionConfig

```luau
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
```

### SchemaField / CommandConfig

```luau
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
```

### ArgumentConfig / AnyArgumentConfig

```luau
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
```

### StoredOption

```luau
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
```

### StoredArgument

```luau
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
```

### ErrorKind

```luau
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
```

### StructuredError

`ParseError` and `ValidationError` are type aliases for `StructuredError`.

```luau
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
```

### TokenKind

```luau
export type TokenKind = "long" | "short" | "positional" | "terminator"
```

### Token

```luau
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
```

### CommandExample

```luau
export type CommandExample = {
	command: string,
	description: string?,
}
```

### CommandMetadata

```luau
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
```

### ParseResult

```luau
export type ParseResult<TArgs, TOptions> = {
	ok: boolean,
	command: CommandNode?,
	args: TArgs,
	options: TOptions,
	passthrough: { string },
	matchedPath: { string },
	errors: { StructuredError },
}
```

### DefaultArgs

```luau
export type DefaultArgs = { [string]: unknown }
export type DefaultOptions = { [string]: unknown }
```

### HasAsNode

```luau
export type HasAsNode = {
	asNode: () -> CommandNode,
}
```

### CommandNode

```luau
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
```

### Subcommand / Command

```luau
export type Subcommand = {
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
	subcommand: (self: Subcommand, child: CommandNode | HasAsNode) -> Subcommand,
	command: (self: Subcommand, name: string) -> Subcommand,
	addCommand: (self: Subcommand, name: string, configure: (sub: Subcommand) -> ()) -> Subcommand,
	option: (self: Subcommand, name: string, config: AnyOptionConfig) -> Subcommand,
	argument: (self: Subcommand, name: string, config: AnyArgumentConfig) -> Subcommand,
	action: (self: Subcommand, handler: (args: DefaultArgs, options: DefaultOptions, ctx: ExecutionContext) -> ()) -> Subcommand,
	before: (self: Subcommand, hook: BeforeHook) -> Subcommand,
	after: (self: Subcommand, hook: AfterHook) -> Subcommand,
	onError: (self: Subcommand, hook: ErrorHook) -> Subcommand,
	parse: (self: Subcommand, rawArgs: { string }, env: EnvSource?) -> ParseResult<DefaultArgs, DefaultOptions>,
	run: (self: Subcommand, adapterOrArgs: (RuntimeAdapter | { string })?, envOrOptions: (EnvSource | ExecuteOptions)?) -> ExecutionResult<DefaultArgs, DefaultOptions>,
	-- CommandNode-compatible inspection methods + asNode: () -> CommandNode
	asNode: () -> CommandNode,
}

export type Command<TArgs, TOptions> = {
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
	subcommand: (self: Command<TArgs, TOptions>, child: CommandNode | HasAsNode) -> Command<TArgs, TOptions>,
	command: (self: Command<TArgs, TOptions>, name: string) -> Subcommand,
	addCommand: (self: Command<TArgs, TOptions>, name: string, configure: (sub: Subcommand) -> ()) -> Command<TArgs, TOptions>,
	option: (self: Command<TArgs, TOptions>, name: string, config: AnyOptionConfig) -> Command<TArgs, TOptions>,
	argument: (self: Command<TArgs, TOptions>, name: string, config: AnyArgumentConfig) -> Command<TArgs, TOptions>,
	action: (self: Command<TArgs, TOptions>, handler: (args: TArgs, options: TOptions, ctx: ExecutionContext) -> ()) -> Command<TArgs, TOptions>,
	before: (self: Command<TArgs, TOptions>, hook: BeforeHook) -> Command<TArgs, TOptions>,
	after: (self: Command<TArgs, TOptions>, hook: AfterHook) -> Command<TArgs, TOptions>,
	onError: (self: Command<TArgs, TOptions>, hook: ErrorHook) -> Command<TArgs, TOptions>,
	parse: (self: Command<TArgs, TOptions>, rawArgs: { string }, env: EnvSource?) -> ParseResult<TArgs, TOptions>,
	run: (self: Command<TArgs, TOptions>, adapterOrArgs: (RuntimeAdapter | { string })?, envOrOptions: (EnvSource | ExecuteOptions)?) -> ExecutionResult<TArgs, TOptions>,
	-- CommandNode-compatible inspection methods + asNode: () -> CommandNode
	asNode: () -> CommandNode,
}
```

### ValidatorInput / ValidatorOutput

```luau
export type ValidatorInput = {
	commandName: string,
	options: { StoredOption },
	arguments: { StoredArgument },
	rawOptionValues: { [string]: unknown },
	providedOptions: { [string]: boolean },
	rawArgValues: { [string]: unknown },
	providedArgs: { [string]: boolean },
	env: EnvSource?,
}

export type ValidatorOutput = {
	ok: boolean,
	args: { [string]: unknown },
	options: { [string]: unknown },
	errors: { ValidationError },
}
```

## Execution & Completion Types

### CancellationToken

```luau
export type CancellationToken = {
	isCancelled: (self: CancellationToken) -> boolean,
	cancel: (self: CancellationToken, reason: string?) -> (),
	getReason: (self: CancellationToken) -> string?,
	onCancel: (self: CancellationToken, callback: (reason: string?) -> ()) -> (),
}
```

### ActionContext

```luau
export type ActionContext = {
	command: CommandNode,
	parent: CommandNode?,
	rawArgs: { string },
	passthrough: { string },
	matchedPath: { string },
	getEnv: (key: string) -> string?,
}
```

### ContextInit

```luau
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
```

### ExecutionContext

```luau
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
```

### BeforeHook / AfterHook / ErrorHook

```luau
export type BeforeHook = (ctx: ExecutionContext) -> boolean?
export type AfterHook = (ctx: ExecutionContext) -> ()
export type ErrorHook = (err: unknown, ctx: ExecutionContext) -> number?
```

### ExecuteOptions

```luau
export type ExecuteOptions = {
	cancellation: CancellationToken?,
	autoExit: boolean?,
}
```

### ExecutionResult

```luau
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
```

### CompletionKind / CompletionHint / CompletionItem / CompletionSuggestion

```luau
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
```

### CompletionContext / CompletionCallback / CompletionProvider / CompletionOptions / CompletionResult

```luau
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
	| { kind: "static", values: { CompletionSuggestion } }
	| { kind: "dynamic", resolve: CompletionCallback }
	| { kind: "file" | "directory", extensions: { string }? }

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
```

### ShellType / ShellScriptOptions / AttachCompletionOptions

```luau
export type ShellType = "bash" | "zsh" | "fish" | "powershell"

export type ShellScriptOptions = {
	commandName: string?,
	completionCommand: string?,
	includeDescriptions: boolean?,
}

export type AttachCompletionOptions = {
	completionCommand: string?,
	scriptCommand: string?,
	includeDescriptions: boolean?,
	hideScriptCommand: boolean?,
}
```

## Runtime Adapter Types

### RuntimeName / CapabilityName / RuntimeCapabilities / PartialCapabilities / TerminalSize

```luau
export type RuntimeName = "lute" | "lune" | "mock" | string

export type CapabilityName = "ansi" | "rawMode" | "terminalResize" | "ttyDetection" | "interactiveInput"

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
```

### RuntimeAdapter / LuteAdapterOptions / MockAdapterOptions / MockAdapter

```luau
export type RuntimeAdapter = {
	runtimeName: RuntimeName,
	capabilities: RuntimeCapabilities,
	getArgs: () -> { string },
	getEnv: (key: string) -> string?,
	cwd: () -> string,
	exit: (code: number) -> (),
	writeStdout: (text: string) -> (),
	writeStderr: (text: string) -> (),
	isStdoutTTY: () -> boolean,
	isStderrTTY: () -> boolean,
	getTerminalSize: () -> TerminalSize,
	readLine: () -> string?,
	setRawMode: (enabled: boolean) -> boolean,
	readRawByte: () -> number?,
	spawn: (fn: () -> ()) -> thread,
	wait: (seconds: number?) -> number,
}

export type LuteAdapterOptions = {
	isStdoutTTY: boolean?,
	isStderrTTY: boolean?,
	capabilities: PartialCapabilities?,
	includeScriptArg: boolean?,
}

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

export type MockAdapter = RuntimeAdapter & {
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
```

## TUI Types

### ColorLevel / StyleName / StyleChain / ThemeRole / ThemePreset / PartialThemePreset / ThemeInput / Styler / StylerOptions

```luau
export type ColorLevel = "none" | "16" | "256" | "truecolor"

export type StyleName =
	| "reset" | "bold" | "dim" | "italic" | "underline" | "inverse" | "strikethrough"
	| "black" | "red" | "green" | "yellow" | "blue" | "magenta" | "cyan" | "white" | "gray"
	| "brightBlack" | "brightRed" | "brightGreen" | "brightYellow" | "brightBlue" | "brightMagenta" | "brightCyan" | "brightWhite"
	| "bgBlack" | "bgRed" | "bgGreen" | "bgYellow" | "bgBlue" | "bgMagenta" | "bgCyan" | "bgWhite"
	| "bgBrightBlack" | "bgBrightRed" | "bgBrightGreen" | "bgBrightYellow" | "bgBrightBlue" | "bgBrightMagenta" | "bgBrightCyan" | "bgBrightWhite"

export type StyleChain = {
	apply: (self: StyleChain, text: string) -> string,
	paint: (self: StyleChain, text: string) -> string,
	-- StyleName methods and fg256, bg256, rgb, bgRgb, hex, bgHex chaining methods
}

export type ThemeRole = "primary" | "secondary" | "success" | "warning" | "error" | "info" | "muted" | "border" | "highlight" | "title"

export type ThemePreset = {
	primary: { StyleName },
	secondary: { StyleName },
	success: { StyleName },
	warning: { StyleName },
	error: { StyleName },
	info: { StyleName },
	muted: { StyleName },
	border: { StyleName },
	highlight: { StyleName },
	title: { StyleName },
}

export type PartialThemePreset = {
	primary: { StyleName }?,
	secondary: { StyleName }?,
	success: { StyleName }?,
	warning: { StyleName }?,
	error: { StyleName }?,
	info: { StyleName }?,
	muted: { StyleName }?,
	border: { StyleName }?,
	highlight: { StyleName }?,
	title: { StyleName }?,
}

export type ThemeInput = ThemePreset | PartialThemePreset

export type Styler = {
	enabled: boolean,
	colorLevel: ColorLevel,
	theme: ThemePreset,
	chain: (self: Styler) -> StyleChain,
	style: (self: Styler, ...StyleName) -> StyleChain,
	role: (self: Styler, role: ThemeRole, text: string) -> string,
	-- bold, dim, italic, underline, inverse, strikethrough, red, green, yellow, blue, magenta, cyan, white, gray, fg256, bg256, rgb, bgRgb, hex, bgHex
}

export type StylerOptions = {
	enabled: boolean?,
	colorLevel: ColorLevel?,
	theme: ThemeInput?,
}
```

### Alignment / BorderStyle / BadgeVariant / TableOptions / PanelOptions / DividerOptions / ListOptions / TreeNode / TreeOptions / BadgeOptions

```luau
export type Alignment = "left" | "center" | "right"
export type BorderStyle = "single" | "double" | "rounded" | "ascii" | "none"
export type BadgeVariant = "default" | "info" | "success" | "warning" | "error"

export type TableOptions = {
	headers: { string }?,
	rows: { { string } },
	alignments: { Alignment }?,
	border: BorderStyle?,
	padding: number?,
	styler: Style.Styler?,
	adapter: RuntimeAdapter?,
}

export type PanelOptions = {
	content: string | { string },
	title: string?,
	border: BorderStyle?,
	padding: number?,
	width: number?,
	align: Alignment?,
	styler: Style.Styler?,
	adapter: RuntimeAdapter?,
}

export type DividerOptions = {
	label: string?,
	width: number?,
	char: string?,
	align: Alignment?,
	styler: Style.Styler?,
	adapter: RuntimeAdapter?,
}

export type ListOptions = {
	items: { string },
	ordered: boolean?,
	bullet: string?,
	indent: number?,
	styler: Style.Styler?,
	adapter: RuntimeAdapter?,
}

export type TreeNode = {
	label: string,
	children: { TreeNode }?,
}

export type TreeOptions = {
	root: TreeNode,
	ascii: boolean?,
	styler: Style.Styler?,
	adapter: RuntimeAdapter?,
}

export type BadgeOptions = {
	label: string,
	variant: BadgeVariant?,
	styler: Style.Styler?,
	adapter: RuntimeAdapter?,
}
```

### OutputStream / TerminalOptions / ResizeListener / Terminal

```luau
export type OutputStream = "stdout" | "stderr"
export type ResizeListener = (newSize: TerminalSize, previousSize: TerminalSize) -> ()
export type TerminalOptions = {
	stream: OutputStream?,
}

export type Terminal = {
	adapter: RuntimeAdapter,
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
```

### SpinnerPreset / SpinnerOptions / Spinner / ProgressBarOptions / ProgressBar / TaskState / TaskEntry / TaskStatusOptions / TaskStatus / MultiStepOptions / MultiStepProgress

```luau
export type SpinnerPreset = "dots" | "line" | "arc"
export type TaskState = "pending" | "running" | "success" | "failed" | "skipped"

export type SpinnerOptions = {
	text: string?,
	preset: SpinnerPreset?,
	frames: { string }?,
	interval: number?,
	stream: OutputStream?,
	styler: Style.Styler?,
	terminal: Terminal?,
}

export type Spinner = {
	start: (self: Spinner, text: string?) -> (),
	tick: (self: Spinner) -> (),
	setText: (self: Spinner, text: string) -> (),
	succeed: (self: Spinner, text: string?) -> (),
	fail: (self: Spinner, text: string?) -> (),
	warn: (self: Spinner, text: string?) -> (),
	info: (self: Spinner, text: string?) -> (),
	stop: (self: Spinner) -> (),
	isRunning: (self: Spinner) -> boolean,
	spinWhile: <T>(self: Spinner, work: () -> T, text: string?) -> T,
}

export type ProgressBarOptions = {
	total: number,
	width: number?,
	title: string?,
	showPercent: boolean?,
	showEta: boolean?,
	showCount: boolean?,
	completeChar: string?,
	incompleteChar: string?,
	stream: OutputStream?,
	styler: Style.Styler?,
	terminal: Terminal?,
	clock: (() -> number)?,
}

export type ProgressBar = {
	update: (self: ProgressBar, current: number, message: string?) -> (),
	increment: (self: ProgressBar, delta: number?, message: string?) -> (),
	finish: (self: ProgressBar, message: string?) -> (),
	getProgress: (self: ProgressBar) -> (number, number),
}

export type TaskEntry = {
	id: string,
	title: string,
	status: TaskState,
	detail: string?,
}

export type TaskStatusOptions = {
	stream: OutputStream?,
	styler: Style.Styler?,
	terminal: Terminal?,
}

export type TaskStatus = {
	addTask: (self: TaskStatus, id: string, title: string) -> (),
	startTask: (self: TaskStatus, id: string, detail: string?) -> (),
	completeTask: (self: TaskStatus, id: string, detail: string?) -> (),
	failTask: (self: TaskStatus, id: string, detail: string?) -> (),
	skipTask: (self: TaskStatus, id: string, detail: string?) -> (),
	getTasks: (self: TaskStatus) -> { TaskEntry },
	render: (self: TaskStatus) -> string,
}

export type MultiStepOptions = {
	steps: { string },
	stream: OutputStream?,
	styler: Style.Styler?,
	terminal: Terminal?,
}

export type MultiStepProgress = {
	start: (self: MultiStepProgress) -> (),
	next: (self: MultiStepProgress, detail: string?) -> (),
	completeCurrent: (self: MultiStepProgress, detail: string?) -> (),
	failCurrent: (self: MultiStepProgress, detail: string?) -> (),
	finish: (self: MultiStepProgress, message: string?) -> (),
	getCurrentStep: (self: MultiStepProgress) -> number,
}
```

### PromptResult / Validator / BasePromptOptions / TextPromptOptions / PasswordPromptOptions / ConfirmPromptOptions / NumberPromptOptions / SelectOption / SelectPromptOptions / MultiSelectPromptOptions / AutocompletePromptOptions

```luau
export type PromptResult<T> = { ok: true, value: T } | { ok: false, cancelled: boolean, error: string }
export type Validator<T> = (value: T) -> (boolean, string?)

export type BasePromptOptions = {
	message: string,
	required: boolean?,
	styler: Style.Styler?,
	terminal: Terminal?,
	maxAttempts: number?,
}

export type TextPromptOptions = {
	message: string,
	required: boolean?,
	default: string?,
	placeholder: string?,
	validate: ((value: string) -> (boolean, string?))?,
	styler: Style.Styler?,
	terminal: Terminal?,
	maxAttempts: number?,
}

export type PasswordPromptOptions = {
	message: string,
	required: boolean?,
	mask: string?,
	default: string?,
	validate: ((value: string) -> (boolean, string?))?,
	styler: Style.Styler?,
	terminal: Terminal?,
	maxAttempts: number?,
}

export type ConfirmPromptOptions = {
	message: string,
	default: boolean?,
	styler: Style.Styler?,
	terminal: Terminal?,
	maxAttempts: number?,
}

export type NumberPromptOptions = {
	message: string,
	required: boolean?,
	default: number?,
	min: number?,
	max: number?,
	integer: boolean?,
	validate: ((value: number) -> (boolean, string?))?,
	styler: Style.Styler?,
	terminal: Terminal?,
	maxAttempts: number?,
}

export type SelectOption<T> = {
	label: string,
	value: T,
	description: string?,
	disabled: boolean?,
}

export type SelectPromptOptions<T> = {
	message: string,
	options: { SelectOption<T> },
	default: T?,
	pageSize: number?,
	styler: Style.Styler?,
	terminal: Terminal?,
}

export type MultiSelectPromptOptions<T> = {
	message: string,
	options: { SelectOption<T> },
	default: { T }?,
	min: number?,
	max: number?,
	pageSize: number?,
	styler: Style.Styler?,
	terminal: Terminal?,
}

export type AutocompletePromptOptions<T> = {
	message: string,
	options: { SelectOption<T> },
	default: T?,
	placeholder: string?,
	pageSize: number?,
	filter: ((query: string, option: SelectOption<T>) -> boolean)?,
	styler: Style.Styler?,
	terminal: Terminal?,
}
```

