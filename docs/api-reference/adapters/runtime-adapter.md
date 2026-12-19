---
order: 1
---

# RuntimeAdapter

The runtime abstraction interface used by all core and TUI modules to access system resources (command-line arguments, environment variables, standard I/O, TTY status, and scheduling).

## Functions

### createCapabilities

Takes a partial capability table and returns a [RuntimeCapabilities](../core/types.md#runtimecapabilities) object with missing fields filled in as `false`.

```luau
RuntimeAdapter.createCapabilities ( overrides : PartialCapabilities? ) : RuntimeCapabilities
```

#### Parameters

- `overrides : PartialCapabilities?`: An optional table containing capability fields to override (`ansi`, `rawMode`, `terminalResize`, `ttyDetection`, `interactiveInput`).

#### Returns

- `RuntimeCapabilities`: A capability configuration table with all boolean fields populated.

#### Note

If `overrides` is `nil` or specific fields are omitted, the default values (`false`) from `RuntimeAdapter.DEFAULT_CAPABILITIES` are applied.

### hasCapability

Checks whether an adapter supports a specific runtime capability.

```luau
RuntimeAdapter.hasCapability ( adapter : RuntimeAdapter, capability : CapabilityName ) : boolean
```

#### Parameters

- `adapter : RuntimeAdapter`: The target [RuntimeAdapter](../core/types.md#runtimeadapter) instance to inspect.
- `capability : CapabilityName`: The [CapabilityName](../core/types.md#capabilityname) string to check.

#### Returns

- `boolean`: Returns `true` if the capability is supported, or `false` otherwise.

#### Note

Looks up the corresponding field in `adapter.capabilities` and returns `false` if an unknown capability name is passed.

### shouldUseColor

Determines whether ANSI color output should be enabled for the given adapter environment.

```luau
RuntimeAdapter.shouldUseColor ( adapter : RuntimeAdapter ) : boolean
```

#### Parameters

- `adapter : RuntimeAdapter`: The target [RuntimeAdapter](../core/types.md#runtimeadapter) instance to inspect.

#### Returns

- `boolean`: Returns `true` if color output should be used, or `false` if it should be disabled.

#### Note

Immediately returns `false` if `adapter.getEnv("NO_COLOR")` is a non-empty string or if `adapter.capabilities.ansi` is `false`; otherwise returns the result of `adapter.isStdoutTTY()`.

### writeLine

Writes text followed by a newline character (`\n`) to standard output (`stdout`).

```luau
RuntimeAdapter.writeLine ( adapter : RuntimeAdapter, text : string? ) : ()
```

#### Parameters

- `adapter : RuntimeAdapter`: The [RuntimeAdapter](../core/types.md#runtimeadapter) instance to use for output.
- `text : string?`: The string to output. If omitted or empty, only a newline character is written.

#### Returns

- `()`: Returns nothing.

#### Note

Internally calls `adapter.writeStdout` to emit the string with a trailing newline.

### writeErrorLine

Writes text followed by a newline character (`\n`) to standard error (`stderr`).

```luau
RuntimeAdapter.writeErrorLine ( adapter : RuntimeAdapter, text : string? ) : ()
```

#### Parameters

- `adapter : RuntimeAdapter`: The [RuntimeAdapter](../core/types.md#runtimeadapter) instance to use for output.
- `text : string?`: The string to write to the error stream. If omitted or empty, only a newline character is written.

#### Returns

- `()`: Returns nothing.

#### Note

Internally calls `adapter.writeStderr` to emit the string with a trailing newline.

## Constants

- `RuntimeAdapter.DEFAULT_TERMINAL_SIZE : TerminalSize` — `{ columns = 80, rows = 24 }`
- `RuntimeAdapter.DEFAULT_CAPABILITIES : RuntimeCapabilities` — Default table with all capability fields set to `false`
