---
order: 2
---
# Quick Start

This guide walks you through installing Kona in your project and building a basic CLI (`greet`) that handles arguments and options.

## Installation

This guide assumes you have the [Lute](https://lute.luau.org/) runtime installed. Install Kona using either **Lute's built-in package manager** or **Pesde**.

### Option 1: Using Lute (`lute pkg`)

Add Kona to your `pkg.luau` manifest:
```luau
--!strict
return {
	name = "my-cli",
	version = "0.1.0",
	dependencies = {
		kona = {
			sourceKind = "github",
			repo = "0a-r4/kona",
			rev = "v0.1.0",
		},
	},
}
```

Install the dependency:

```sh
$ lute pkg install
```

### Option 2: Using Pesde (`pesde`)

Add Kona to your `pesde.toml`:

```toml
[dependencies]
kona = { name = "kona/cli", version = "^0.1.0" }
```

Install the dependency:

```sh
$ pesde install
✔ Installed kona/cli 0.1.0
```

### Configure Module Alias (`.config.luau`)

To import Kona cleanly via `require("@kona")`, map the `@kona` alias to the installed `src` directory in `.config.luau`:

```luau
--!strict
return {
	luau = {
		languagemode = "strict",
		aliases = {
			kona = "./lute_modules/kona/src", -- Or "./luau_packages/kona/src" if using Pesde
		},
	},
}
```

## Building Your First CLI (`greet`)

### What We Are Building
A CLI program that takes a name, an optional uppercase flag, and a repeat count, then prints a greeting to the terminal.

### Writing the Code
Create a `greet.luau` file and add the following code.

```luau
--!strict
local Kona = require("@kona")

type GreetArgs = {
	name: string,
}

type GreetOptions = {
	loud: boolean,
	times: number,
}

local app = Kona.Command.typed("greet", function(_args: GreetArgs, _options: GreetOptions) end)
	:version("0.1.0")
	:description("Print a greeting message to the terminal")
	:argument("name", {
		type = "string",
		required = true,
		description = "Target name",
	})
	:option("loud", {
		type = "boolean",
		short = "l",
		default = false,
		description = "Print in uppercase",
	})
	:option("times", {
		type = "number",
		short = "t",
		default = 1,
		description = "Number of repetitions",
	})
	:action(function(args, options, ctx)
		local message = string.format("Hello, %s!", args.name)
		if options.loud then
			message = string.upper(message)
		end

		for _ = 1, options.times do
			ctx.adapter.writeStdout(message .. "\n")
		end
	end)

app:run()
```

### Terminal Output
```sh
$ lute run greet.luau World
Hello, World!

$ lute run greet.luau World --loud --times 2
HELLO, WORLD!
HELLO, WORLD!
```

## Automatic Help and Error Guidance

Kona automatically handles `--help`, `--version`, and missing-argument error messages without any extra boilerplate.

### How It Works
Since `:version()` and `:description()` are already defined in the code above, no additional setup is required.

### Terminal Output
```sh
$ lute run greet.luau --help
greet v0.1.0
Print a greeting message to the terminal

Usage:
  greet [OPTIONS] <name>

Arguments:
  <name>          Target name (required)

Options:
  -l, --loud / --no-loud  Print in uppercase (default: false)
  -t, --times <number>    Number of repetitions (default: 1)
  -h, --help              Show help information
  -V, --version           Show version information
```
```sh
$ lute run greet.luau --version
greet v0.1.0
```

Running without a required argument exits with code `1` and prints a usage hint:
```sh
$ lute run greet.luau
Error: Missing required argument '<name>'

Usage:
  greet [OPTIONS] <name>

Run 'greet --help' for more information.
```

## Building a Standalone Executable

When you are ready to distribute your CLI, use Lute's built-in compiler to bundle your script and dependencies into a single standalone binary:

```sh
$ lute compile my-cli.luau --output my-cli
```

```sh
$ ./my-cli World --loud
HELLO, WORLD!
```

---

Reference: [Command Reference](../reference/Command.md)