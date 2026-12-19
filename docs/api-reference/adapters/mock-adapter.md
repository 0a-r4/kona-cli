---
order: 3
---

# MockAdapter

A test-only adapter that controls `stdout`/`stderr` buffers, `exitCode`, and virtual `stdin` input in memory without spawning a child process.

## Functions

### new

Creates a [MockAdapter](../core/types.md#mockadapter) instance for testing.

```luau
MockAdapter.new ( options : MockAdapterOptions? ) : MockAdapter
```

#### Parameters

- `options : MockAdapterOptions?`: A [MockAdapterOptions](../core/types.md#mockadapteroptions) table specifying initial CLI arguments, environment variables, TTY state, virtual input queues, and more.

#### Returns

- `MockAdapter`: An instance implementing the full [RuntimeAdapter](../core/types.md#runtimeadapter) interface along with helper methods for test assertions.

#### Note

By default, `isTTY` is initialized to `false`, `cwd` to `"/"`, and `terminalSize` to `80x24`. In `capabilities`, `rawMode`, `terminalResize`, `ttyDetection`, and `interactiveInput` default to `true`, while `ansi` follows the `stdoutTTY` value.

## Inspection & Control Methods

In addition to all [RuntimeAdapter](../core/types.md#runtimeadapter) methods, a `MockAdapter` instance provides the following test-only methods.

### getStdout

Returns the entire accumulated standard output (`stdout`) string.

```luau
MockAdapter.getStdout ( ) : string
```

#### Returns

- `string`: The concatenated result of all strings written via `writeStdout`.

---

### getStderr

Returns the entire accumulated standard error (`stderr`) string.

```luau
MockAdapter.getStderr ( ) : string
```

#### Returns

- `string`: The concatenated result of all strings written via `writeStderr`.

---

### getStdoutLines

Returns the accumulated standard output (`stdout`) split into an array of strings by newline.

```luau
MockAdapter.getStdoutLines ( ) : { string }
```

#### Returns

- `{ string }`: Returns an empty array `{}` when there is no output, with the final trailing empty line removed.

---

### getStderrLines

Returns the accumulated standard error (`stderr`) split into an array of strings by newline.

```luau
MockAdapter.getStderrLines ( ) : { string }
```

#### Returns

- `{ string }`: Returns an empty array `{}` when there is no output, with the final trailing empty line removed.

---

### getExitCode

Returns the exit code recorded when `exit(code)` was called.

```luau
MockAdapter.getExitCode ( ) : number?
```

#### Returns

- `number?`: Returns `nil` if `exit` has never been called.

---

### hasExited

Returns whether the `exit` method has been called at least once.

```luau
MockAdapter.hasExited ( ) : boolean
```

#### Returns

- `boolean`: Returns `true` if an exit code has been recorded.

---

### isRawMode

Returns the current virtual raw mode activation state.

```luau
MockAdapter.isRawMode ( ) : boolean
```

#### Returns

- `boolean`: Returns `true` if raw mode is enabled via `setRawMode(true)`.

---

### pushStdinLine

Appends a virtual input line to the queue to be consumed sequentially by `readLine()`.

```luau
MockAdapter.pushStdinLine ( line : string ) : ()
```

#### Parameters

- `line : string`: A single line string to append to the end of the virtual `stdin` queue.

#### Returns

- `()`: Returns nothing.

---

### pushRawByte

Appends a byte value to the queue to be consumed sequentially by `readRawByte()`.

```luau
MockAdapter.pushRawByte ( byte : number ) : ()
```

#### Parameters

- `byte : number`: An ASCII/byte integer to append to the end of the virtual raw byte queue.

#### Returns

- `()`: Returns nothing.

---

### setEnv

Sets or removes a specific environment variable during a test.

```luau
MockAdapter.setEnv ( key : string, value : string? ) : ()
```

#### Parameters

- `key : string`: The environment variable key to set.
- `value : string?`: The value to assign. Passing `nil` deletes the environment variable.

#### Returns

- `()`: Returns nothing.

---

### setTerminalSize

Changes the width and height of the virtual terminal.

```luau
MockAdapter.setTerminalSize ( size : TerminalSize ) : ()
```

#### Parameters

- `size : TerminalSize`: The new [TerminalSize](../core/types.md#terminalsize) table to apply.

#### Returns

- `()`: Returns nothing.

#### Note

Used to simulate resize events when testing `Terminal:checkResize()` and `Terminal:onResize()`.

### reset

Resets the output buffers, exit code, raw mode state, and terminal size back to their initial creation state.

```luau
MockAdapter.reset ( ) : ()
```

#### Returns

- `()`: Returns nothing.

#### Note

Clears `stdoutBuffer`, `stderrBuffer`, `exitCode`, and `rawModeEnabled`, and restores the terminal size to the `initialSize` captured at creation time.
