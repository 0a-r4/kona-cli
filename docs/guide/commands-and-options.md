---
order: 3
---

# Commands, Arguments, and Options

This guide covers positional arguments (`:argument`), options (`:option`), automatic type coercion and validation rules, and building hierarchical subcommands (`forge build watch`).  
::: info
Using `Command.new` instead of `Command.typed` lets you write commands quickly without type definitions, accessing values inside `:action` via `opts["optionName"]`.
:::

## Positional and Variadic Arguments (`:argument`)

Use positional arguments when you want to accept values in order without flags (like `cp <target> <files...>`), or collect trailing arguments into an array.

### Example
```luau
--!strict
local Kona = require("@kona")

type CopyArgs = {
	target: string,
	files: { string },
}

local app = Kona.Command.typed("copy", function(_a: CopyArgs, _o: Kona.DefaultOptions) end)
	:argument("target", {
		type = "string",
		required = true,
		description = "Target directory",
	})
	:argument("files", {
		type = "string",
		variadic = true, -- Collect all remaining arguments into a string array
		description = "Files to copy",
	})
	:action(function(args, _opts, ctx)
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
You cannot add another argument after a `variadic = true` argument, nor place a required argument (`required = true`) after an optional one (`required = false`).
:::

---

## Options and Flags (`:option`)

Use `:option` when you need short flags (`-p`), automatic number/boolean conversion, negated flags (`--no-color`), repeatable counts (`-vvv`), or environment variable fallbacks (`env`).

### Example
```luau
--!strict
local Kona = require("@kona")

type ServerOpts = {
	port: number,
	color: boolean,
	verbose: number,
	token: string,
}

local app = Kona.Command.typed("serve", function(_a: Kona.DefaultArgs, _o: ServerOpts) end)
	:option("port", {
		type = "number",
		short = "p",
		default = 3000,
		min = 1,
		max = 65535,
	})
	:option("color", {
		type = "boolean",
		default = true, -- Passing --no-color resolves to false
	})
	:option("verbose", {
		type = "boolean",
		short = "v",
		repeatable = true, -- -vvv -> 3
	})
	:option("token", {
		type = "string",
		required = true,
		env = "API_TOKEN", -- Read from environment variable if omitted on CLI
	})
	:action(function(_args, opts, ctx)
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

local app = Kona.Command.new("deploy")
	:option("env", {
		type = "string",
		default = "staging",
		choices = { "staging", "production" },
	})
	:option("dryRun", {
		type = "boolean",
		conflicts = { "force" },
	})
	:option("force", {
		type = "boolean",
	})
	:option("tag", {
		type = "string",
		requires = { "token" }, -- --token must also be provided when using --tag
	})
	:option("token", {
		type = "string",
	})
	:action(function(_args, opts, ctx)
		ctx.adapter.writeStdout(`env={opts["env"]}\n`)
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

## Subcommand Hierarchy (`addCommand`, `global`)

Use `addCommand` to build multi-level subcommands like `forge build watch`, and set `global = true` to share options such as `-v` across all child commands.

### Example
```luau
--!strict
local Kona = require("@kona")

local root = Kona.Command.new("forge")
	:option("verbose", {
		type = "boolean",
		short = "v",
		global = true, -- Automatically inherited by subcommands
		default = false,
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

Reference: [Command Reference](../reference/Command.md)