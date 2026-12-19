---
order: 2
---

# LuteAdapter

The default adapter that implements the [RuntimeAdapter](../core/types.md#runtimeadapter) contract using the official Lute standard library (`@std/io`, `@std/process`, `@std/task`).

## Functions

### new

Creates a [RuntimeAdapter](../core/types.md#runtimeadapter) instance that runs in the Lute runtime environment.

```luau
LuteAdapter.new ( options : LuteAdapterOptions? ) : RuntimeAdapter
```

#### Parameters

- `options : LuteAdapterOptions?`: A [LuteAdapterOptions](../core/types.md#luteadapteroptions) table for configuring forced TTY settings, capability overrides, and whether to include the script path argument.

#### Returns

- `RuntimeAdapter`: A [RuntimeAdapter](../core/types.md#runtimeadapter) instance with `runtimeName` set to `"lute"`.

#### Note

If the `NO_COLOR` environment variable is set or `TERM=dumb`, `capabilities.ansi` is initialized to `false` by default. Since the Lute stdlib does not provide native raw mode, `setRawMode` returns `false`, `readRawByte` returns `nil`, and `Select` prompts automatically fall back to line mode. `getTerminalSize` reads the `COLUMNS` and `LINES` environment variables and falls back to `80x24` when unset.

### normalizeArgs

Strips the Lute executable binary path and the first script path from the raw process arguments array, returning only the pure CLI arguments.

```luau
LuteAdapter.normalizeArgs ( rawArgs : { string }, execPath : string?, stripFirstScript : boolean? ) : { string }
```

#### Parameters

- `rawArgs : { string }`: The raw `process.args` array received from the runtime.
- `execPath : string?`: The path to the currently executing Lute binary.
- `stripFirstScript : boolean?`: Whether to remove the first `.luau` or `.lua` argument. Defaults to `true`.

#### Returns

- `{ string }`: An array of pure user CLI arguments with the executable and entrypoint script paths removed.

#### Note

Designed to return a consistent argument array for both `lute run script.luau ...` execution and single-binary executables produced by `lute compile`.
