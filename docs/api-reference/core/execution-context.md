---
order: 2
---

# ExecutionContext & Lifecycle

API reference for [ExecutionContext](./types.md#executioncontext) passed during command execution, cancellation tokens ([CancellationToken](./types.md#cancellationtoken)), the execution engine (`Executor`), help generation (`HelpGenerator`), diagnostics (`Diagnostics`), and shell completion (`Completion`, `ShellScripts`).

## Context Functions

### createCancellationToken

Creates a [CancellationToken](./types.md#cancellationtoken) for propagating cancellation across async work and lifecycle hooks.

```luau
Context.createCancellationToken ( ) : CancellationToken
```

#### Returns

- `CancellationToken`

A cancellation token exposing `isCancelled()`, `cancel(reason?)`, `getReason()`, and `onCancel(callback)`.

#### Note

If `onCancel(callback)` is registered on an already-cancelled token, `callback(reason)` is invoked immediately.

### buildCommandChain

Builds the root-to-target path (an array of [CommandNode](./types.md#commandnode)) up to the target command node.

```luau
Context.buildCommandChain ( target : CommandNode ) : { CommandNode }
```

#### Parameters

- `target : CommandNode`

The target [CommandNode](./types.md#commandnode) to compute the path for.

#### Returns

- `{ CommandNode }`

An array with the root command as the first element and `target` as the last element.

---

### new

Creates an [ExecutionContext](./types.md#executioncontext) instance from the given initialization options.

```luau
Context.new ( init : ContextInit ) : ExecutionContext
```

#### Parameters

- `init : ContextInit`: An initialization table containing the target command, parsed `args`/`options`, `adapter`, `cancellation`, and related fields.

#### Returns

- `ExecutionContext`: The execution context object used inside handlers and hooks.

## Executor Functions

### execute

Takes a root command and an adapter to execute the full CLI lifecycle: built-in flag handling, parsing/validation, hook execution, error handling, and exit code resolution.

```luau
Executor.execute ( root : CommandNode, adapter : RuntimeAdapter, options : ExecuteOptions? ) : ExecutionResult<{ [string]: unknown }, { [string]: unknown }>
```

#### Parameters

- `root : CommandNode`: The root command node to execute.
- `adapter : RuntimeAdapter`: The [RuntimeAdapter](./types.md#runtimeadapter) instance used for reading arguments, standard I/O, and exiting.
- `options : ExecuteOptions?`: An [ExecuteOptions](./types.md#executeoptions) table specifying the `cancellation` token and whether `autoExit` is enabled (defaults to `true`).

#### Returns

- `ExecutionResult<{ [string]: unknown }, { [string]: unknown }>`: An [ExecutionResult](./types.md#executionresult) object containing execution success, exit code, parse results, error list, and cancellation/early-exit/help/version flags.

#### Note

Executes in the order `before` → `action` → `after`. Execution exits early if a `before` hook returns `false` or `ctx.exit(code)` is called. If a `before` hook returns an object matching `{ await: (self) -> unknown }`, `:await()` is automatically called to wait for completion. When an error is thrown, `onError` hooks are searched in reverse order from `target` to `root`.

## HelpGenerator & Diagnostics Functions

### generateUsage / generateHelp / toMarkdown / toManPage / collectVisibleOptions / collectVisibleChildren

Generates usage strings, terminal help, Markdown documentation, and Unix man pages for command nodes, and collects visible options/subcommands.

```luau
HelpGenerator.generateUsage ( cmd : CommandNode ) : string
HelpGenerator.generateHelp ( cmd : CommandNode, root : CommandNode? ) : string
HelpGenerator.toMarkdown ( root : CommandNode ) : string
HelpGenerator.toManPage ( root : CommandNode ) : string
HelpGenerator.collectVisibleOptions ( cmd : CommandNode ) : { StoredOption }
HelpGenerator.collectVisibleChildren ( cmd : CommandNode ) : { CommandNode }
```

`generateHelp` returns `customHelp` directly if configured; otherwise it composes the header (including version for the root command), description, Usage, grouped subcommands, arguments, options (including inherited global options and `-h`/`-V`), examples, and notes.

---

### levenshtein / suggest / formatError / formatErrors

Calculates typo similarity and formats structured errors ([StructuredError](./types.md#structurederror)).

```luau
Diagnostics.levenshtein ( a : string, b : string ) : number
Diagnostics.suggest ( input : string, candidates : { string }, maxDistance : number? ) : string?
Diagnostics.formatError ( err : StructuredError, cmd : CommandNode, root : CommandNode? ) : string
Diagnostics.formatErrors ( errors : { StructuredError }, cmd : CommandNode, root : CommandNode? ) : string
```

When `UnknownCommand` or `UnknownOption` occurs, `suggest` is used to display a `"Did you mean '...'?"` hint along with usage guidance.

## Completion & ShellScripts Functions

### static / dynamic / file / directory

Helper functions that create [CompletionProvider](./types.md#completionprovider) objects for the `complete` field on options and arguments.

```luau
Completion.static ( values : { CompletionSuggestion } ) : CompletionProvider
Completion.dynamic ( resolve : CompletionCallback ) : CompletionProvider
Completion.file ( extensions : { string }? ) : CompletionProvider
Completion.directory ( ) : CompletionProvider
```

---

### analyze / complete

Analyzes the current input tokens and cursor position, returning a [CompletionContext](./types.md#completioncontext) or candidate list ([CompletionResult](./types.md#completionresult)).

```luau
Completion.analyze ( target : CommandNode | HasAsNode, inputTokens : { string }, cursorIndex : number?, includeHidden : boolean? ) : CompletionContext
Completion.complete ( target : CommandNode | HasAsNode, inputTokens : { string }, options : CompletionOptions? ) : CompletionResult
```

---

### attach / generate / getInstructions / formatOutput

Attaches the completion endpoint (`__complete`) and shell script generator command (`completion`) to a root command, or generates shell-specific completion scripts.

```luau
ShellScripts.attach<TArgs, TOptions> ( root : Command<TArgs, TOptions> | Subcommand, options : AttachCompletionOptions? ) : Command<TArgs, TOptions> | Subcommand
ShellScripts.generate ( target : CommandNode | HasAsNode, shell : ShellType, options : ShellScriptOptions? ) : string
ShellScripts.getInstructions ( target : CommandNode | HasAsNode, shell : ShellType, options : ShellScriptOptions? ) : string
ShellScripts.formatOutput ( result : CompletionResult, includeDescriptions : boolean? ) : string
```

`ShellScripts.generate` supports `"bash"`, `"zsh"`, `"fish"`, and `"powershell"`, and raises an `error()` if an unsupported shell name is provided.

