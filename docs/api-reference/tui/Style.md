---
order: 1
---

# Style

A styling module providing ANSI color code chaining, terminal color capability detection, and semantic theme presets (`ThemePreset`).

## Functions

### detectColorLevel

Inspects the adapter's environment variables (`NO_COLOR`, `COLORTERM`, `TERM_PROGRAM`, `TERM`) and TTY status to return the supported [ColorLevel](../core/types.md#colorlevel).

```luau
Style.detectColorLevel ( adapter : RuntimeAdapter ) : ColorLevel
```

#### Parameters

- `adapter : RuntimeAdapter`: The [RuntimeAdapter](../core/types.md#runtimeadapter) instance used to detect color support.

#### Returns

- `ColorLevel`: Returns one of `"none"`, `"16"`, `"256"`, or `"truecolor"`.

#### Note

Returns `"none"` if `RuntimeAdapter.shouldUseColor(adapter)` is `false`. Returns `"truecolor"` when `COLORTERM=truecolor|24bit` or in supported terminal programs (`vscode`, `wezterm`, `iTerm.app`, etc.), `"256"` when `TERM` contains `256color`, and `"16"` otherwise.

### createTheme

Merges custom role overrides into the default theme (`Style.DEFAULT_THEME`) to produce a complete [ThemePreset](../core/types.md#themepreset).

```luau
Style.createTheme ( overrides : PartialThemePreset? ) : ThemePreset
```

#### Parameters

- `overrides : PartialThemePreset?`: A table containing arrays of [StyleName](../core/types.md#stylename) values for the theme roles to override.

#### Returns

- `ThemePreset`: A theme object populated with all 10 semantic roles (`primary`, `secondary`, `success`, `warning`, `error`, `info`, `muted`, `border`, `highlight`, `title`).

#### Note

Any role omitted from `overrides` is filled with the default style list from `Style.DEFAULT_THEME`.

### new

Creates a standalone [Styler](../core/types.md#styler) instance configured with the given options.

```luau
Style.new ( options : StylerOptions? ) : Styler
```

#### Parameters

- `options : StylerOptions?`: A [StylerOptions](../core/types.md#styleroptions) table specifying `enabled`, `colorLevel`, and `theme`.

#### Returns

- `Styler`: A [Styler](../core/types.md#styler) object providing chaining, theme role application, and shorthand color methods.

#### Note

When `enabled = false` or `colorLevel = "none"`, all style methods return the original string unmodified without inserting ANSI escape sequences.

### fromAdapter

Creates a [Styler](../core/types.md#styler) instance automatically initialized with the color level detected from the adapter.

```luau
Style.fromAdapter ( adapter : RuntimeAdapter, theme : ThemeInput? ) : Styler
```

#### Parameters

- `adapter : RuntimeAdapter`: The [RuntimeAdapter](../core/types.md#runtimeadapter) instance used to detect the color level.
- `theme : ThemeInput?`: The [ThemePreset](../core/types.md#themepreset) or [PartialThemePreset](../core/types.md#partialthemepreset) to apply.

#### Returns

- `Styler`: A [Styler](../core/types.md#styler) object with `enabled` and `colorLevel` automatically configured for the environment.

#### Note

Internally calls `Style.detectColorLevel(adapter)` and enables ANSI output only when `level ~= "none"`.

### stripAnsi

Removes all ANSI CSI escape sequences from a string and returns the plain text.

```luau
Style.stripAnsi ( text : string ) : string
```

#### Parameters

- `text : string`: The original string containing ANSI codes.

#### Returns

- `string`: The plain-text string with control sequences removed.

#### Note

Used to normalize strings when calculating table column widths or writing non-ANSI logs.

### visibleLength

Returns the visible display character length (UTF-8 based) excluding ANSI escape codes.

```luau
Style.visibleLength ( text : string ) : number
```

#### Parameters

- `text : string`: The string to measure.

#### Returns

- `number`: The character count computed with `utf8.len` after stripping ANSI codes. Falls back to byte length (`#plain`) if invalid UTF-8 bytes are present.

## Styler & StyleChain Methods

### Styler:chain / Styler:style / Styler:role

Starts an immutable style chain ([StyleChain](../core/types.md#stylechain)) or immediately applies a theme role style.

```luau
Styler:chain ( ) : StyleChain
Styler:style ( ... : StyleName ) : StyleChain
Styler:role ( role : ThemeRole, text : string ) : string
```

`Styler` also provides shorthand methods directly: `bold`, `dim`, `italic`, `underline`, `inverse`, `strikethrough`, `red`, `green`, `yellow`, `blue`, `magenta`, `cyan`, `white`, `gray`, `fg256`, `bg256`, `rgb`, `bgRgb`, `hex`, and `bgHex`.

---

### StyleChain:apply / StyleChain:paint

Wraps a string with the accumulated style codes and returns the rendered string.

```luau
StyleChain:apply ( text : string ) : string
StyleChain:paint ( text : string ) : string
```

All style methods on `StyleChain` return a new chain without mutating the existing chain. `rgb`/`bgRgb`/`hex`/`bgHex` automatically downsample to truecolor (24-bit), 256-color, or 16-color based on the active `colorLevel`.
