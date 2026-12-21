---
order: 1
---

# Command

A builder class for defining a CLI command tree and registering arguments, options, subcommands, execution handlers, and lifecycle hooks.  
Also includes specifications for the low-level parsing and validation modules: `Tokenizer`, `Parser`, and `Validator`.

## Constructors & Static Functions

### new

Creates a new [Command](./command.md) instance. When called with a `config` table, metadata, `arguments`, and `options` are registered declaratively and `TArgs`/`TOptions` are statically inferred from the schema helpers (`Kona.string`, `Kona.number`, `Kona.boolean`, `Kona.array`, `Kona.custom`). Calling `Command.new(name)` without a config table creates a command using the default dictionary types ([DefaultArgs](./types.md#defaultargs), [DefaultOptions](./types.md#defaultoptions)).

```luau
Command.new<TConfig>(name: string, config: TConfig): Command<InferCommandArgs<TConfig>, InferCommandOptions<TConfig>>
Command.new(name: string): Command<DefaultArgs, DefaultOptions>
```

#### Parameters

- `name: string`: The command name. Raises an `error()` if it is an empty string or not a string.
- `config: TConfig` *(optional)*: A [CommandConfig](./types.md#commandconfig) table supporting `version`, `description`, `aliases`, `default`, `hidden`, `group`, `examples`, `notes`, `customHelp`, `arguments`, and `options`.

#### Returns

- `Command<InferCommandArgs<TConfig>, InferCommandOptions<TConfig>>` (or `Command<DefaultArgs, DefaultOptions>` when `config` is omitted): A command instance whose `args` and `options` are automatically inferred in `:action()`, `:parse()`, and `:run()`.

#### Ordering & Validation Notes

- **Arguments (`config.arguments`)**: Because Luau dictionary order is unspecified, pass a positive integer `order` field on argument schemas when defining multiple positional arguments. Duplicate or non-positive/non-integer `order` values raise an `error()`.
- **Options (`config.options`)**: Option names are sorted alphabetically before registration and in `--help` output.

---

### Schema Helpers (`Kona.string`, `Kona.number`, `Kona.boolean`, `Kona.array`, `Kona.custom`)

Creates typed, frozen [SchemaField](./types.md#schemafield) definitions for `Command.new(name, config)`.

```luau
Kona.string(config): SchemaField<string | string? | { string } | { string }?>
Kona.number(config): SchemaField<number | number? | { number } | { number }?>
Kona.boolean(config): SchemaField<boolean | boolean? | number | number?>
Kona.array(config): SchemaField<{ string } | { string }?>
Kona.custom<TConfig>(config: TConfig): SchemaField<InferCustomField<TConfig>>
```

- Fields with `required = true` or a `default` value are inferred as non-optional (`T`).
- Fields without `required = true` or `default` are inferred as optional (`T?`).
- `variadic = true` is inferred as `{ T }`.
- `repeatable = true` on `Kona.boolean` is inferred as `number` / `number?` (count); on other types it is inferred as `{ T }` / `{ T }?`.
- Also accessible via `Kona.Schema.*`.

---

### setDefaultAdapterFactory

Registers the default [RuntimeAdapter](./types.md#runtimeadapter) factory function used when the adapter argument is omitted in `Command:run()`.

```luau
Command.setDefaultAdapterFactory(factory: () -> RuntimeAdapter): ()
```

#### Parameters

- `factory: () -> RuntimeAdapter`: A factory function returning a default adapter instance.

#### Returns

- `()`: Returns nothing.

#### Note

When loading the `require("@kona")` entrypoint, `LuteAdapter.new` is registered as the default.

## Metadata & Documentation Methods

### name / description / alias / default / hidden / group / version / example / note / customHelp

Configures command metadata and help documentation, returning `self`.

```luau
Command:name(name: string): Command<TArgs, TOptions>
Command:description(desc: string): Command<TArgs, TOptions>
Command:alias(...: string): Command<TArgs, TOptions>
Command:default(isDefault: boolean?): Command<TArgs, TOptions>
Command:hidden(isHidden: boolean?): Command<TArgs, TOptions>
Command:group(groupName: string): Command<TArgs, TOptions>
Command:version(ver: string): Command<TArgs, TOptions>
Command:example(commandText: string, description: string?): Command<TArgs, TOptions>
Command:note(noteText: string): Command<TArgs, TOptions>
Command:customHelp(helpText: string): Command<TArgs, TOptions>
```

Passing an empty string or non-string value to `name()` raises an `error()`. Passing an empty string or an alias that already exists on the parent command to `alias()` raises an `error()`. Only one subcommand under the same parent can have `default(true)`; duplicates raise an `error()`. Omitting the argument to `default()` or `hidden()` defaults to `true`.

## Hierarchy Methods

### subcommand

Attaches an existing [CommandNode](./types.md#commandnode) or [HasAsNode](./types.md#hasasnode) object as a child subcommand of the current command.

```luau
Command:subcommand(child: CommandNode | HasAsNode): Command<TArgs, TOptions>
```

#### Parameters

- `child: CommandNode | HasAsNode`: The child command or `Command` instance to attach.

#### Returns

- `Command<TArgs, TOptions>`: Returns the parent `self` for chaining.

#### Note

Raises an `error()` if the name or alias conflicts with an existing subcommand on the parent, or if another `default` child is added when one already exists.

### command

Creates a new subcommand, attaches it to the current command, and returns the created [Subcommand](./command.md) builder.

```luau
Command:command(name: string): Subcommand
```

#### Parameters

- `name: string`: The name of the subcommand to create.

#### Returns

- `Subcommand`: The newly created child command builder.

---

### addCommand

Configures and attaches a subcommand inside a callback function, returning the parent command (`self`).

```luau
Command:addCommand(name: string, configure: (sub: Subcommand) -> ()): Command<TArgs, TOptions>
```

#### Parameters

- `name: string`: The name of the subcommand to create.
- `configure: (sub: Subcommand) -> ()`: A callback function used to configure the created subcommand.

#### Returns

- `Command<TArgs, TOptions>`: Returns the parent `self` for chaining.

## Argument & Option Methods

### argument

Registers a positional argument on the command and returns the [Command](./command.md) instance.

```luau
Command:argument(name: string, config: AnyArgumentConfig): Command<TArgs, TOptions>
```

#### Parameters

- `name: string`: The argument name. Raises an `error()` if empty or already registered.
- `config: AnyArgumentConfig`: An [ArgumentConfig](./types.md#argumentconfig) table specifying type, requiredness, variadic mode, default value, and validation rules.

#### Returns

- `Command<TArgs, TOptions>`: Returns `self` for chaining.

#### Note

Raises an `error()` if another argument is registered after a variadic argument (`variadic = true`), or if a required argument (`required = true`) is registered after an optional argument (`required = false`).

### option

Registers a named option (flag or value option) on the command and returns the [Command](./command.md) instance.

```luau
Command:option(name: string, config: AnyOptionConfig): Command<TArgs, TOptions>
```

#### Parameters

- `name: string`: The long name of the option (`--<name>`). Raises an `error()` on duplicate registration.
- `config: AnyOptionConfig`: An [OptionConfig](./types.md#optionconfig) table specifying type, short alias, environment variable fallback, constraints (`requires`, `conflicts`), etc.

#### Returns

- `Command<TArgs, TOptions>`: Returns `self` for chaining.

#### Note

`short` must be exactly 1 character long and raises an `error()` if duplicated. `negatable` defaults to `true` when `type == "boolean"` and `false` otherwise.

## Handler, Lifecycle & Execution Methods

### action / before / after / onError

Registers the execution handler and lifecycle hooks, returning `self`.

```luau
Command:action(handler: (args: TArgs, options: TOptions, ctx: ExecutionContext) -> ()): Command<TArgs, TOptions>
Command:before(hook: BeforeHook): Command<TArgs, TOptions>
Command:after(hook: AfterHook): Command<TArgs, TOptions>
Command:onError(hook: ErrorHook): Command<TArgs, TOptions>
```

---

### parse

Tokenizes, parses, and validates a raw argument array without invoking the execution handler, returning a [ParseResult](./types.md#parseresult).

```luau
Command:parse(rawArgs: { string }, env: EnvSource?): ParseResult<TArgs, TOptions>
```

#### Parameters

- `rawArgs: { string }`: The CLI argument string array to parse.
- `env: EnvSource?`: An environment variable table or lookup function used for `env` fallback option resolution.

#### Returns

- `ParseResult<TArgs, TOptions>`: A [ParseResult](./types.md#parseresult) containing the matched command, converted `args`/`options`, `passthrough`, and error list.

---

### run

Executes the CLI with an adapter or raw argument array and returns an [ExecutionResult](./types.md#executionresult).

```luau
Command:run(adapterOrArgs: (RuntimeAdapter | { string })?, envOrOptions: (EnvSource | ExecuteOptions)?): ExecutionResult<TArgs, TOptions>
```

#### Parameters

- `adapterOrArgs: (RuntimeAdapter | { string })?`: A [RuntimeAdapter](./types.md#runtimeadapter) instance or a raw argument array. Uses the default adapter factory when omitted.
- `envOrOptions: (EnvSource | ExecuteOptions)?`: Pass [ExecuteOptions](./types.md#executeoptions) in adapter mode, or [EnvSource](./types.md#envsource) in argument-array mode.

#### Returns

- `ExecutionResult<TArgs, TOptions>`: An [ExecutionResult](./types.md#executionresult) containing execution status and exit code.

#### Note

When an adapter is passed (or created via the default adapter factory), `Executor.execute` runs the full lifecycle (built-in `--help`/`--version`, hooks, and error pipeline).

## Introspection Methods

`Command` and `Subcommand` instances expose all [CommandNode](./types.md#commandnode)-compatible inspection methods (`getName`, `getDescription`, `getAliases`, `isDefault`, `isHidden`, `getGroup`, `getVersion`, `getExamples`, `getNotes`, `getCustomHelp`, `getMetadata`, `getParent`, `getChildren`, `getSubcommand`, `getOptions`, `getGlobalOptions`, `getArguments`, `getPath`, `hasAction`, `invokeAction`, `getBeforeHooks`, `getAfterHooks`, `getErrorHooks`) along with `asNode()`, which returns the underlying `CommandNode`.

## Low-Level Parsing Modules

### Tokenizer.tokenize / Parser.parse / Validator.validate

Low-level tokenizing, parsing, and validation functions.

```luau
Tokenizer.tokenize(rawArgs: { string }): { Token }
Parser.parse(root: CommandNode, rawArgs: { string }, env: EnvSource?): ParseResult<{ [string]: unknown }, { [string]: unknown }>
Validator.validate(input: ValidatorInput): ValidatorOutput
```