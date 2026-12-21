<div align="center">

# Kona

**CLI Framework for Luau**

**[Quick Start](https://0a-r4.github.io/kona-cli/guide/quick_start.html) · [API Reference](https://0a-r4.github.io/kona-cli/api-reference/)**

</div>

## Features

- **Type-Safe by Design:** Automatic static type inference for `args` and `options` under `--!strict`—no manual type casts required.
- **Batteries-Included:** Nested subcommands, validation, typo suggestions, TUI components, interactive prompts, and shell completions out of the box.
- **Runtime-Agnostic & Testable:** Runs natively on **Lute**, extends to **Lune**, and supports zero-process unit testing via `MockAdapter`.


## Example

### Code

```luau
--!strict
local Kona = require("@kona")

local app = Kona.Command.new("my-cli", {
    version = "0.1.0",
    description = "CLI Framework for Luau!",
    arguments = {
        name = Kona.string({ required = true }),
    },
    options = {
        loud = Kona.boolean({ short = "l", default = false }),
    },
})
    :action(function(args, options, ctx)
        local msg = if options.loud
            then string.upper(`Hello, {args.name}!`)
            else `Hello, {args.name}!`

        ctx.adapter.writeStdout(msg .. "\n")
    end)

app:run()
```

### Terminal

```sh
$ my-cli World
Hello, World!

$ my-cli World --loud
HELLO, WORLD!

$ my-cli --version
my-cli v0.1.0

$ my-cli --help
my-cli v0.1.0
CLI Framework for Luau!

Usage:
  my-cli [OPTIONS] <name>

Arguments:
  <name>           (required)

Options:
  -l, --loud / --no-loud   (default: false)
  -h, --help              Show help information
  -V, --version           Show version information
```
