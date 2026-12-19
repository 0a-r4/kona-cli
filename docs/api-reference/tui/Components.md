---
order: 2
---

# Components

A component module that generates structured terminal UI strings including tables, panels, dividers, lists, trees, and badges.

## Functions

### table

Generates an ASCII/Unicode table string with column alignment and border styling.

```luau
Components.table ( options : TableOptions ) : string
```

#### Parameters

- `options : TableOptions`: A [TableOptions](../core/types.md#tableoptions) table specifying headers, row data, alignments, and border style.

#### Returns

- `string`: A newline-joined table string. Returns an empty string `""` if there are 0 columns.

#### Note

Uses `Style.visibleLength` to accurately compute widths even for cells containing ANSI color codes. Specifying `border = "none"` omits outer borders and outputs only spaces and dash (`-`) separators.

### panel

Generates a boxed panel string with an optional title and border. (`Components.box` is an alias for this function.)

```luau
Components.panel ( options : PanelOptions ) : string
```

#### Parameters

- `options : PanelOptions`: A [PanelOptions](../core/types.md#paneloptions) table specifying body content, title, border, padding, width, and alignment.

#### Returns

- `string`: The rendered panel string.

#### Note

The default border style is `"rounded"`; if `"none"` is passed, it falls back internally to `"single"`. `content` accepts either a single string (which may contain newlines) or an array of strings.

### divider

Generates a horizontal divider string with an optional label.

```luau
Components.divider ( options : DividerOptions? ) : string
```

#### Parameters

- `options : DividerOptions?`: A [DividerOptions](../core/types.md#divideroptions) table specifying the label, total width, fill character, and label alignment.

#### Returns

- `string`: The rendered single-line divider string.

#### Note

If `width` is omitted and `adapter` is provided, `adapter.getTerminalSize().columns` is used; if neither is provided, it defaults to width `40`.

### list

Generates an ordered (`1.`, `2.`) or bulleted (`•`) list string.

```luau
Components.list ( options : ListOptions ) : string
```

#### Parameters

- `options : ListOptions`: A [ListOptions](../core/types.md#listoptions) table specifying items, ordering, bullet symbol, and indentation.

#### Returns

- `string`: A list string with items joined by newlines.

#### Note

When `ordered = true`, items are numbered `1.`, `2.`, etc. By default (`false`), `bullet` (default `"•"`) is used.

### tree

Generates a Unicode or ASCII tree diagram string from a hierarchical structure ([TreeNode](../core/types.md#treenode)).

```luau
Components.tree ( options : TreeOptions ) : string
```

#### Parameters

- `options : TreeOptions`: A [TreeOptions](../core/types.md#treeoptions) table specifying the root node and whether to use ASCII mode.

#### Returns

- `string`: A tree string containing hierarchical branch connectors.

#### Note

By default (`ascii = false`), it uses `├─`, `└─`, and `│`. When `ascii = true`, it uses `|--`, `` `-- ``, and `|`.

### badge

Generates an inline badge string to highlight status.

```luau
Components.badge ( options : BadgeOptions ) : string
```

#### Parameters

- `options : BadgeOptions`: A [BadgeOptions](../core/types.md#badgeoptions) table specifying the badge text and color `variant`.

#### Returns

- `string`: The styled badge string.

#### Note

In environments where ANSI colors are disabled (`not styler.enabled`), it automatically falls back to uppercase bracketed text like `"[LABEL]"`.
