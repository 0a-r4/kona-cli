---
order: 4
---

# Testing and Advanced Features

This guide covers deterministic CLI testing with `MockAdapter`, execution lifecycle hooks (`before`, `after`, `onError`), and shell autocompletion (`ShellScripts`).

## Testing Your CLI with `MockAdapter`

### When to Use It
Use `MockAdapter` when you want to verify `stdout`, `stderr`, exit codes, and simulated `stdin` input under `lute test` without spawning child processes.

### Example
Combine Lute's standard test runner (`@std/test`) with `MockAdapter` to write test cases as shown below.
```luau
--!strict
local test = require("@std/test")
local Kona = require("@kona")

test.suite("hello CLI", function(suite)
	suite:case("greets provided name", function(assert)
		local app = Kona.Command.new("hello", {
			arguments = {
				name = Kona.string({ default = "world" }),
			},
		}):action(function(args, _opts, ctx)
			ctx.adapter.writeStdout(`Hello, {args.name}!\n`)
		end)

		local mock = Kona.MockAdapter.new({
			args = { "Kona" },
		})

		-- With autoExit = false, returns the result table instead of calling process.exit()
		local result = app:run(mock, { autoExit = false })

		assert.eq(result.ok, true)
		assert.eq(result.exitCode, 0)
		assert.eq(mock.getStdout(), "Hello, Kona!\n")
	end)
end)
```

### Terminal Output
```sh
$ lute test tests/my_cli.spec.luau
PASS tests/my_cli.spec.luau
```

## Lifecycle Hooks and Error Handling (`before`, `after`, `onError`)

### When to Use It
Use `:before` and `:after` to load configuration or measure execution time around your command, and `:onError` to catch runtime errors centrally and control the exit code.

### Example
```luau
--!strict
local Kona = require("@kona")

local app = Kona.Command.new("job")
	:before(function(ctx)
		ctx.state["startedAt"] = os.clock()
		return nil -- Returning false skips the action and exits early
	end)
	:action(function(_args, _opts, ctx)
		ctx.adapter.writeStdout("Processing...\n")
	end)
	:after(function(ctx)
		local elapsed = os.clock() - (ctx.state["startedAt"] :: number)
		ctx.adapter.writeStdout(string.format("Completed in %.3fs\n", elapsed))
	end)
	:onError(function(err, ctx)
		ctx.adapter.writeStderr("Error: " .. tostring(err) .. "\n")
		return 1
	end)

-- Run with MockAdapter to inspect the execution flow without passing CLI args
app:run(Kona.MockAdapter.new({ args = {} }), { autoExit = false })
```

### Terminal Output
```text
Processing...
Completed in 0.001s
```

---

## Registering Shell Autocompletion (`ShellScripts.attach`)

Use `ShellScripts.attach` to provide `Tab` autocompletion for commands, options, and argument candidates in Bash, Zsh, Fish, and PowerShell.

### Example
```luau
--!strict
local Kona = require("@kona")

local root = Kona.Command.new("forge")
	:addCommand("deploy", function(sub)
		sub:description("Deploy service")
			:argument("env", {
				type = "string",
				complete = Kona.Completion.static({
					{ value = "staging", description = "Staging environment" },
					{ value = "production", description = "Production environment" },
				}),
			})
	end)

-- Automatically registers the completion and hidden __complete subcommands
Kona.ShellScripts.attach(root)

root:run()
```

### Terminal Output
```sh
$ lute run forge.luau completion zsh --instructions
# Add to ~/.zshrc (after compinit):
source <(forge completion zsh)
```

---

Reference: [MockAdapter Reference](../reference/MockAdapter.md), [ExecutionContext Reference](../reference/ExecutionContext.md)