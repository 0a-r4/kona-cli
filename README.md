# Kona

**Type-safe CLI framework for standalone Luau runtimes** (`--!strict` first, zero Roblox globals).

Kona brings `clap` / `commander`-class developer experience to standalone Luau ([Lute](https://lute.luau.org/)), combining static type inference, hierarchical command routing, rich terminal UI components, interactive prompts, shell autocompletion, and a runtime-agnostic adapter layer.

---

## Features

- **Type-Driven Command Builder**: Define arguments and options with `Command.typed<TArgs, TOptions>` so action handlers receive statically inferred types without `::` casts.
- **Full Argument & Option Parser**: Positional, required, optional, variadic (`...`), short (`-o`), combined (`-abc`), long (`--output=dist`), negatable (`--no-color`), repeatable, global options, env fallback, and `--` passthrough.
- **Validation & Diagnostics**: Type coercion, choices/enum, numeric ranges, `requires` / `conflicts`, custom validators, and Levenshtein "Did you mean...?" error hints.
- **Execution Lifecycle**: Root-to-target `before` / `after` hooks, centralized `onError` pipeline, `CancellationToken`, early exit, and async awaitable handlers.
- **Terminal UI & Interactive Prompts**: ANSI `Style` chains & themes, `Table`, `Panel`, `Divider`, `List`, `Tree`, `Badge`, `Spinner`, `ProgressBar`, `TaskStatus`, `MultiStep`, plus `Prompts` (`text`, `password`, `confirm`, `number`) and `Select` (`select`, `multiSelect`, `autocomplete`).
- **Shell Autocompletion**: Built-in `completion` & hidden `__complete` endpoints for Bash, Zsh, Fish, and PowerShell.
- **Runtime Abstraction**: Pure Luau core (`src/core/`) separated from `RuntimeAdapter` (`LuteAdapter`, `MockAdapter`, or custom adapters for Lune, etc.).

---

## Installation

### Using `lute pkg`

Add `kona` to your `pkg.luau` / `.config.luau` (or install via Lute package manager):

```luau
-- .config.luau
return {
	luau = {
		languagemode = "strict",
		aliases = {
			kona = "./lute_modules/kona/src", -- or your local path
		},
	},
}
```

### Using `pesde`

Add `kona/cli` to your `pesde.toml`:

```toml
[dependencies]
kona = { name = "kona/cli", version = "^0.1.0" }
```

Then run:

```sh
pesde install
```

---

## Quickstart

```luau
--!strict

local Kona = require("@kona")
local Command = Kona.Command

type GreetArgs = {
	name: string,
}

type GreetOptions = {
	loud: boolean,
	times: number,
}

local app = Command.typed("greet", function(_args: GreetArgs, _options: GreetOptions) end)
	:version("0.1.0")
	:description("Greet someone from the terminal")
	:argument("name", {
		type = "string",
		required = true,
		description = "Name of the person to greet",
	})
	:option("loud", {
		type = "boolean",
		short = "l",
		default = false,
		description = "Print greeting in uppercase",
	})
	:option("times", {
		type = "number",
		short = "t",
		default = 1,
		min = 1,
		max = 10,
		description = "Number of times to repeat",
	})
	:action(function(args, options, ctx)
		local msg = string.format("Hello, %s!", args.name)
		if options.loud then
			msg = string.upper(msg)
		end
		for _ = 1, options.times do
			ctx.adapter.writeStdout(msg .. "\n")
		end
	end)

app:run()
```

Run it with Lute:

```sh
lute run greet.luau World --loud --times 2
```

---

## Type-Safe Command & Option API

### Nested Subcommands & Type Witnessing

Use `Command.typed(name, witness)` to bind `TArgs` and `TOptions` to `:action(function(args, options, ctx) ... end)`. Use `:subcommand()`, `:command()`, or `:addCommand()` to build nested hierarchies:

```luau
type GlobalOptions = {
	verbose: boolean,
	config: string,
}

type WatchArgs = { entry: string }
type WatchOptions = GlobalOptions & { port: number }

local root = Command.typed("forge", function(_a: Kona.DefaultArgs, _o: GlobalOptions) end)
	:option("verbose", { type = "boolean", short = "v", global = true, default = false })
	:option("config", { type = "string", short = "c", global = true, default = "forge.toml", env = "FORGE_CONFIG" })

local build = Command.new("build"):alias("b"):group("Build")
local watch = Command.typed("watch", function(_a: WatchArgs, _o: WatchOptions) end)
	:argument("entry", { type = "string", required = true })
	:option("port", { type = "number", short = "p", default = 3000, min = 1, max = 65535 })
	:action(function(args, options, ctx)
		-- `args.entry` is `string`, `options.port` is `number`, `options.config` is `string`
		ctx.adapter.writeStdout(string.format("Watching %s on :%d\n", args.entry, options.port))
	end)

build:subcommand(watch)
root:subcommand(build)
```

### Option & Argument Validation

Options and arguments support:
- `type`: `"string" | "number" | "boolean" | "array" | "custom"`
- `required`, `default`, `variadic` (arguments), `repeatable` / `negatable` (options)
- `env`: fallback environment variable name
- `choices`: `{ T }` enum restriction
- `min` / `max`: numeric range validation
- `requires` / `conflicts`: option dependency and mutual exclusion rules
- `parse`: custom parser `(raw: string) -> (T?, string?)`
- `validate`: custom validator `(value: T) -> (boolean, string?)`

---

## Lifecycle Hooks & Execution Control

Hooks run in order from root command to target command: `before` -> `action` -> `after`. Return `false` from `before` or call `ctx.exit(code)` for early exit, or `ctx.cancel(reason)` to abort execution.

```luau
root
	:before(function(ctx: Kona.ExecutionContext): boolean?
		ctx.state["startedAt"] = os.clock()
		return nil
	end)
	:after(function(ctx: Kona.ExecutionContext): ()
		local elapsed = os.clock() - (ctx.state["startedAt"] :: number)
		ctx.adapter.writeStderr(string.format("Done in %.2fs\n", elapsed))
	end)
	:onError(function(err: unknown, ctx: Kona.ExecutionContext): number?
		ctx.adapter.writeStderr("Error: " .. tostring(err) .. "\n")
		return 1
	end)
```

---

## Terminal UI Components

All TUI utilities respect `adapter.isStdoutTTY()` and `NO_COLOR`.

### Styling & Layout Components

```luau
local styler = Kona.Style.fromAdapter(ctx.adapter)
ctx.adapter.writeStdout(styler:chain():cyan():bold():apply("Build Summary") .. "\n")

local badge = Kona.Components.badge({
	label = "DEPLOYED",
	variant = "success",
	adapter = ctx.adapter,
})

local tableText = Kona.Components.table({
	headers = { "Environment", "Tag", "Status" },
	rows = { { "production", "v1.2.0", "healthy" } },
	border = "rounded",
	adapter = ctx.adapter,
})

ctx.adapter.writeStdout(badge .. "\n" .. tableText .. "\n")
```

Available components in `Kona.Components`: `table`, `panel` (alias `box`), `divider`, `list`, `tree`, `badge`.

### Progress Indicators

```luau
-- Spinner
local spinner = Kona.Progress.spinner(ctx.adapter, { text = "Deploying...", preset = "dots" })
spinner:start()
spinner:tick()
spinner:succeed("Deployed!")

-- Progress Bar
local bar = Kona.Progress.bar(ctx.adapter, { total = #packages, title = "Installing" })
for _, pkg in packages do
	bar:increment(1, pkg)
end
bar:finish("All packages installed")
```

Also included: `Kona.Progress.taskStatus` and `Kona.Progress.multiStep`.

---

## Interactive Prompts

Interactive prompts automatically fall back to defaults (or return a structured non-interactive error) when `isStdoutTTY()` is `false`.

```luau
local res = Kona.Prompts.confirm(ctx.adapter, {
	message = "Deploy to production?",
	default = false,
})

if not res.ok or not res.value then
	ctx.adapter.writeStdout("Aborted.\n")
	return
end
```

- `Kona.Prompts`: `text`, `password`, `confirm`, `number`
- `Kona.Select`: `select`, `multiSelect`, `autocomplete`

---

## Shell Autocompletion

Attach built-in `completion` and hidden `__complete` subcommands to any root command:

```luau
Kona.ShellScripts.attach(root)
```

Users can then generate scripts or instructions for **Bash**, **Zsh**, **Fish**, or **PowerShell**:

```sh
forge completion bash
forge completion zsh --instructions
forge completion fish > ~/.config/fish/completions/forge.fish
forge completion powershell | Out-String | Invoke-Expression
```

---

## Custom `RuntimeAdapter` Guide

To support another Luau runtime (e.g. Lune) or custom embedding, implement the `Kona.RuntimeAdapter` interface and pass it to `app:run(adapter)`:

```luau
--!strict
local Kona = require("@kona")

local customAdapter: Kona.RuntimeAdapter = {
	runtimeName = "lune",
	capabilities = Kona.RuntimeAdapter.createCapabilities({
		ansi = true,
		ttyDetection = true,
		interactiveInput = true,
	}),
	getArgs = function()
		return {} -- return CLI args without runtime/script prefix
	end,
	getEnv = function(key: string): string?
		return nil
	end,
	cwd = function(): string
		return "."
	end,
	exit = function(code: number): ()
		-- runtime process exit
	end,
	writeStdout = function(text: string): () end,
	writeStderr = function(text: string): () end,
	isStdoutTTY = function(): boolean return true end,
	isStderrTTY = function(): boolean return true end,
	getTerminalSize = function(): Kona.TerminalSize
		return { columns = 80, rows = 24 }
	end,
	readLine = function(): string? return nil end,
	setRawMode = function(_enabled: boolean): boolean return false end,
	readRawByte = function(): number? return nil end,
	spawn = function(fn: () -> ()): thread
		local co = coroutine.create(fn)
		coroutine.resume(co)
		return co
	end,
	wait = function(seconds: number?): number
		return seconds or 0
	end,
}
```

---

## Testing & Demo

### Testing with `MockAdapter`

`MockAdapter` captures `stdout`, `stderr`, `exitCode`, and simulated `stdin` without spawning child processes:

```luau
local adapter = Kona.MockAdapter.new({
	args = { "deploy", "production", "--tag", "v1.0.0" },
	isTTY = true,
	stdinLines = { "y" },
})
local result = app:run(adapter)
assert(result.ok and result.exitCode == 0)
```

### Run the Demo & Test Suite

```sh
# Run the full forge demo CLI
lute run examples/forge.luau --help
lute run examples/forge.luau deploy production --yes --tag v1.0.0
lute run examples/forge.luau install kona/cli lute/std

# Run all unit & E2E tests
lute test tests/adapters.spec.luau tests/completion.spec.luau tests/core_parser.spec.luau tests/execution_help.spec.luau tests/tui_interactive.spec.luau tests/e2e_forge.spec.luau
```

