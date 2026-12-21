---
order: 3
---

# Commands, Arguments, and Options

This guide covers defining commands with the `--!strict` table-schema API (`Command.new(name, config)`), schema helpers (`Kona.string`, `Kona.number`, `Kona.boolean`, `Kona.array`, `Kona.custom`), automatic type coercion and validation rules, and building hierarchical subcommands (`forge build watch`).

::: info
When you pass a schema table to `Command.new(name, config)`, Luau automatically infers `args` and `options` inside `:action()` without manual `type` declarations or dummy callbacks. Fields with `required = true` or a `default` value are inferred as non-optional (`T`), while other fields are inferred as optional (`T?`). Calling `Command.new(name)` without a config table remains supported for dynamic/builder-style commands.
:::

## Positional and Variadic Arguments (`arguments`)

Use positional arguments when you want to accept values in order without flags (like `cp <target> <files...>`), or collect trailing arguments into an array.

Because Luau dictionary iteration order is unspecified, pass `order = 1`, `order = 2`, ... when defining multiple positional arguments. For a single argument, `order` can be omitted.

### Example
```luau
--!strict
local Kona = require("@kona")

local app = Kona.Command.new("copy", {
	arguments = {
		target = Kona.string({
			required = true,
			order = 1,
			description = "Target directory",
		}),
		files = Kona.string({
			variadic = true, -- Collect all remaining arguments into a string array
			order = 2,
			description = "Files to copy",
		}),
	},
}):action(function(args, _opts, ctx)
	ctx.adapter.writeStdout(`target={args.target}, count={#args.files}\n`)
end)

app:run()
```

### Terminal Output
```sh
$ lute run copy.luau dist a.luau b.luau c.luau
target=dist, count=3
```

::: info
You cannot add another argument after a `variadic = true` argument, place a required argument (`required = true`) after an optional one (`required = false`), or reuse the same `order` value across two arguments.
:::

---

## Options and Flags (`options`)

Use `options` in `Command.new` when you need short flags (`-p`), automatic number/boolean conversion, negated flags (`--no-color`), repeatable counts (`-vvv`), or environment variable fallbacks (`env`). Options are always listed alphabetically in `--help` output.

### Example
```luau
--!strict
local Kona = require("@kona")

local app = Kona.Command.new("serve", {
	options = {
		port = Kona.number({
			short = "p",
			default = 3000,
			min = 1,
			max = 65535,
		}),
		color = Kona.boolean({
			default = true, -- Passing --no-color resolves to false
		}),
		verbose = Kona.boolean({
			short = "v",
			repeatable = true, -- -vvv -> 3
			default = 0,
		}),
		token = Kona.string({
			required = true,
			env = "API_TOKEN", -- Read from environment variable if omitted on CLI
		}),
	},
}):action(function(_args, opts, ctx)
	ctx.adapter.writeStdout(`port={opts.port}, color={opts.color}, verbose={opts.verbose}\n`)
end)

app:run()
```

### Terminal Output
```sh
$ API_TOKEN=secret lute run serve.luau -p 8080 --no-color -vvv
port=8080, color=false, verbose=3
```

## Value Restrictions and Option Constraints (`choices`, `conflicts`, `requires`)

Use these options to restrict allowed values (`choices`), forbid incompatible options (`conflicts`), or enforce required companion options (`requires`) declaratively.

### Example
```luau
--!strict
local Kona = require("@kona")

local app = Kona.Command.new("deploy", {
	options = {
		env = Kona.string({
			default = "staging",
			choices = { "staging", "production" },
		}),
		dryRun = Kona.boolean({
			conflicts = { "force" },
		}),
		force = Kona.boolean({}),
		tag = Kona.string({
			requires = { "token" }, -- --token must also be provided when using --tag
		}),
		token = Kona.string({}),
	},
}):action(function(_args, opts, ctx)
	ctx.adapter.writeStdout(`env={opts.env}\n`)
end)

app:run()
```

### Terminal Output
```sh
$ lute run deploy.luau --env dev
Error: Invalid value 'dev' for '--env'. Allowed choices: staging, production

$ lute run deploy.luau --dryRun --force
Error: Option '--dryRun' cannot be used together with '--force'

$ lute run deploy.luau --tag v1.0.0
Error: Option '--tag' requires '--token'
```

---

## Subcommand Hierarchy (`subcommand`, `addCommand`, `global`)

Use `subcommand` (with schema-typed child commands) or `addCommand` to build multi-level subcommands like `forge build watch`, and set `global = true` to share options such as `-v` across all child commands.

### Example
```luau
--!strict
local Kona = require("@kona")

local root = Kona.Command.new("forge", {
	options = {
		verbose = Kona.boolean({
			short = "v",
			global = true, -- Automatically inherited by subcommands
			default = false,
		}),
	},
})

root:addCommand("build", function(build)
	build:description("Build the project")
		:alias("b")
		:addCommand("watch", function(watch)
			watch:description("Watch files and rebuild on changes")
				:action(function(_args, opts, ctx)
					ctx.adapter.writeStdout(`watching (verbose={opts["verbose"]})\n`)
				end)
		end)
end)

root:run()
```

### Terminal Output
```sh
$ lute run forge.luau build watch -v
watching (verbose=true)
```

---

Reference: [Command Reference](../api-reference/core/command.md)