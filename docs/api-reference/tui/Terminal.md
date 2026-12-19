---
order: 4
---

# Terminal

A low-level terminal control wrapper providing cursor movement, cursor visibility toggling, line and screen clearing, terminal size queries, and resize detection.

## Functions

### new

Creates a [Terminal](../core/types.md#terminal) instance bound to an adapter and output stream.

```luau
Terminal.new ( adapter : RuntimeAdapter, options : TerminalOptions? ) : Terminal
```

#### Parameters

- `adapter : RuntimeAdapter`: The [RuntimeAdapter](../core/types.md#runtimeadapter) instance to delegate I/O and TTY checks to.
- `options : TerminalOptions?`: A [TerminalOptions](../core/types.md#terminaloptions) table specifying the target stream (`"stdout"` or `"stderr"`). Defaults to `"stdout"`.

#### Returns

- `Terminal`: A [Terminal](../core/types.md#terminal) object providing stream output, cursor control, and resize listeners.

## Terminal Methods

### isTTY / supportsAnsi

Returns whether the target stream is a TTY and whether ANSI control sequences can be emitted.

```luau
Terminal:isTTY ( ) : boolean
Terminal:supportsAnsi ( ) : boolean
```

#### Returns

- `boolean`: `supportsAnsi()` returns `true` only when both `adapter.capabilities.ansi` and the target stream's `isTTY()` are `true`.

#### Note

When `supportsAnsi()` is `false`, all cursor and screen control methods below act as no-ops and emit no escape sequences.

### write / writeLine / writeStdout / writeStderr / writeErrorLine

Writes text to the configured stream or explicitly to stdout/stderr.

```luau
Terminal:write ( text : string ) : ()
Terminal:writeLine ( text : string? ) : ()
Terminal:writeStdout ( text : string ) : ()
Terminal:writeStderr ( text : string ) : ()
Terminal:writeErrorLine ( text : string? ) : ()
```

---

### Cursor Movement & Visibility

Moves the cursor relative to its current position or to absolute coordinates, and controls cursor visibility.

```luau
Terminal:moveUp ( lines : number? ) : ()
Terminal:moveDown ( lines : number? ) : ()
Terminal:moveRight ( cols : number? ) : ()
Terminal:moveLeft ( cols : number? ) : ()
Terminal:moveTo ( column : number, row : number ) : ()
Terminal:moveToColumn ( column : number ) : ()
Terminal:saveCursor ( ) : ()
Terminal:restoreCursor ( ) : ()
Terminal:hideCursor ( ) : ()
Terminal:showCursor ( ) : ()
```

When omitted, movement counts (`lines`, `cols`) default to `1`. Values less than `1` are clamped to `1`.

---

### Line & Screen Clearing

Clears the current line, or all/part of the screen.

```luau
Terminal:clearLine ( ) : ()
Terminal:clearToLineEnd ( ) : ()
Terminal:clearToLineStart ( ) : ()
Terminal:clearScreen ( ) : ()
Terminal:clearToScreenEnd ( ) : ()
Terminal:clearToScreenStart ( ) : ()
```

`clearLine()` clears the entire current line and outputs a carriage return (`\r`). `clearScreen()` clears the screen and moves the cursor to the top-left corner (`1, 1`).

---

### getSize / checkResize / onResize

Queries the current terminal size, detects resize events, and subscribes to size changes.

```luau
Terminal:getSize ( ) : TerminalSize
Terminal:checkResize ( ) : ( boolean, TerminalSize )
Terminal:onResize ( listener : ResizeListener ) : () -> ()
```

#### Returns

- `TerminalSize` / `( boolean, TerminalSize )` / `() -> ()`: `checkResize()` returns `(true, newSize)` and invokes all registered listeners if the size has changed since the last check. `onResize()` returns an unsubscribe closure that removes the listener.
