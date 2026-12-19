---
order: 3
---

# Terminal UI and Prompts

This guide covers terminal text styling (`Style`), layout components (`Components`), progress indicators (`Progress`), and interactive prompts (`Prompts`, `Select`).  
All UI modules check `isStdoutTTY()` and the `NO_COLOR` environment variable, automatically falling back to plain text when color output is not supported.

::: tip
The standalone examples below instantiate `Kona.LuteAdapter.new()` directly, but inside a real CLI's `:action(args, opts, ctx)` handler, pass **`ctx.adapter` directly** instead of creating a new one so that your commands remain testable with `MockAdapter`.
:::

## Text Styling (`Style`)

### Example
```luau
--!strict
local Kona = require("@kona")

local adapter = Kona.LuteAdapter.new()
local styler = Kona.Style.fromAdapter(adapter)

local title = styler:chain():cyan():bold():apply("Build Summary")
local okText = styler:green("PASSED")
local warnText = styler:role("warning", "1 warning")

adapter.writeStdout(`{title}: {okText} ({warnText})\n`)
```

### Terminal Output
```text
Build Summary: PASSED (1 warning)
```

## Tables, Panels, and Badges (`Components`)

Use `Components` to align structured data in a `table`, or highlight status with a `badge` or bordered `panel`.

### Example
```luau
--!strict
local Kona = require("@kona")

local adapter = Kona.LuteAdapter.new()

local badge = Kona.Components.badge({
	label = "DEPLOYED",
	variant = "success",
	adapter = adapter,
})

local summary = Kona.Components.table({
	headers = { "Service", "Version", "Status" },
	rows = {
		{ "api", "v1.2.0", "healthy" },
		{ "worker", "v1.2.0", "healthy" },
	},
	border = "rounded",
	adapter = adapter,
})

adapter.writeStdout(`{badge}\n{summary}\n`)
```

### Terminal Output
(`DEPLOYED` is rendered with a green background badge in a TTY terminal.)
```text
 DEPLOYED 
╭─────────┬─────────┬─────────╮
│ Service │ Version │ Status  │
├─────────┼─────────┼─────────┤
│ api     │ v1.2.0  │ healthy │
│ worker  │ v1.2.0  │ healthy │
╰─────────┴─────────┴─────────╯
```

## Spinners and Progress Bars (`Progress`)

Use `Progress` to display real-time progress for long-running tasks, including spinners, percentage bars, and multi-step task lists.

### Example
```luau
--!strict
local Kona = require("@kona")

local adapter = Kona.LuteAdapter.new()

local spinner = Kona.Progress.spinner(adapter, {
	text = "Fetching packages...",
	preset = "dots",
})
spinner:start()
for _ = 1, 5 do
	spinner:tick()
end
spinner:succeed("Packages fetched")

local bar = Kona.Progress.bar(adapter, { total = 3, title = "Installing" })
bar:increment(1, "core")
bar:increment(1, "tui")
bar:finish("Done")
```

### Terminal Output
```text
✔ Packages fetched
Installing [████████████████████████] 100% 3/3 Done
```

## Interactive Prompts (`Prompts`, `Select`)

Use `Prompts` and `Select` to request text input, confirmation (`y/N`), or single/multi selection during execution.  
In non-interactive environments such as pipes (`|`) or CI (`isStdoutTTY() == false`), prompts automatically return the `default` value instead of failing.

### Example
```luau
--!strict
local Kona = require("@kona")

local adapter = Kona.LuteAdapter.new()

local nameRes = Kona.Prompts.text(adapter, {
	message = "Project name",
	default = "my-app",
})

local envRes = Kona.Select.select(adapter, {
	message = "Select target environment",
	options = {
		{ label = "Staging", value = "staging" },
		{ label = "Production", value = "production" },
	},
	default = "staging",
})

local confirmRes = Kona.Prompts.confirm(adapter, {
	message = "Proceed with deployment?",
	default = false,
})

if nameRes.ok and envRes.ok and confirmRes.ok and confirmRes.value then
	adapter.writeStdout(`Deploying {nameRes.value} to {envRes.value}\n`)
else
	adapter.writeStdout("Aborted.\n")
end
```

### Terminal Output
```text
? Project name (my-app): my-service
? Select target environment
❯ Staging
  Production
? Proceed with deployment? (y/N): y
Deploying my-service to staging
```

---

Reference: [Style](../reference/Style.md), [Components](../reference/Components.md), [Progress](../reference/Progress.md), [Prompts](../reference/Prompts.md)