---
order: 5
---

# Prompts & Select

An interactive prompt module for collecting text, password, confirmation (y/N), numeric, and single/multi/searchable selection inputs from the user.  
All functions return a [PromptResult](../core/types.md#promptresult).

## Non-TTY & Raw Mode Fallback

- **Non-interactive environment (`not adapter.capabilities.interactiveInput or not adapter.isStdoutTTY()`)**: If `options.default` is specified (or `false` for `Prompts.confirm`), immediately returns `{ ok = true, value = default }`. Without a `default`, returns `{ ok = false, cancelled = false, error = "Non-interactive environment: ..." }`. (`Select` family functions check whether `options.options` is empty before the non-interactive fallback, so passing an empty array returns a failure even if `default` is set.)
- **Environment without raw mode (`not adapter.capabilities.rawMode or not adapter.setRawMode(true)`)**: `Select` family functions automatically fall back to number/filter input (line mode) backed by `adapter.readLine()` instead of an arrow-key interface.

## Prompts Functions

### text

Reads a single-line text input and runs required and custom validation.

```luau
Prompts.text ( adapter : RuntimeAdapter, options : TextPromptOptions ) : PromptResult<string>
```

#### Parameters

- `adapter : RuntimeAdapter`: The [RuntimeAdapter](../core/types.md#runtimeadapter) instance used for I/O.
- `options : TextPromptOptions`: A [TextPromptOptions](../core/types.md#textpromptoptions) table specifying the prompt message, default value, placeholder, and validation function.

#### Returns

- `PromptResult<string>`: Returns `{ ok = true, value = string }` on success, or `{ ok = false, ... }` on cancellation (Ctrl+C/EOF) or exceeding max attempts.

---

### password

Prompts for a password while obscuring typed characters with a mask character (default `"*"`).

```luau
Prompts.password ( adapter : RuntimeAdapter, options : PasswordPromptOptions ) : PromptResult<string>
```

#### Parameters

- `adapter : RuntimeAdapter`: The [RuntimeAdapter](../core/types.md#runtimeadapter) instance used for I/O.
- `options : PasswordPromptOptions`: A [PasswordPromptOptions](../core/types.md#passwordpromptoptions) table specifying the prompt message, mask character (`mask`), default value, and validation function.

#### Returns

- `PromptResult<string>`: A [PromptResult](../core/types.md#promptresult) containing the entered password string.

#### Note

When raw mode is enabled, echoed characters are replaced with `mask` (if `mask = ""`, nothing is echoed).

### confirm

Prompts for a yes/no (`y`/`n`) boolean confirmation input.

```luau
Prompts.confirm ( adapter : RuntimeAdapter, options : ConfirmPromptOptions ) : PromptResult<boolean>
```

#### Parameters

- `adapter : RuntimeAdapter`: The [RuntimeAdapter](../core/types.md#runtimeadapter) instance used for I/O.
- `options : ConfirmPromptOptions`: A [ConfirmPromptOptions](../core/types.md#confirmpromptoptions) table specifying the prompt message and default boolean value (`default`, defaults to `false`).

#### Returns

- `PromptResult<boolean>`: Returns `true` for `y`/`yes`/`true`/`1`, `false` for `n`/`no`/`false`/`0`, and `default` on empty input.

---

### number

Reads a numeric input and validates integer constraints and min/max bounds.

```luau
Prompts.number ( adapter : RuntimeAdapter, options : NumberPromptOptions ) : PromptResult<number>
```

#### Parameters

- `adapter : RuntimeAdapter`: The [RuntimeAdapter](../core/types.md#runtimeadapter) instance used for I/O.
- `options : NumberPromptOptions`: A [NumberPromptOptions](../core/types.md#numberpromptoptions) table specifying `min`, `max`, `integer`, `validate`, etc.

#### Returns

- `PromptResult<number>`: A [PromptResult](../core/types.md#promptresult) containing the parsed and validated number.

#### Note

`NaN` and `inf` inputs are rejected. When `integer = true`, decimal inputs trigger a re-prompt.

## Select Functions

### select

Selects a single item from a list of options.

```luau
Select.select<T> ( adapter : RuntimeAdapter, options : SelectPromptOptions<T> ) : PromptResult<T>
```

#### Parameters

- `adapter : RuntimeAdapter`: The [RuntimeAdapter](../core/types.md#runtimeadapter) instance used for I/O.
- `options : SelectPromptOptions<T>`: A [SelectPromptOptions](../core/types.md#selectpromptoptions) table specifying the choices array ([SelectOption](../core/types.md#selectoption)) and default value.

#### Returns

- `PromptResult<T>`: A [PromptResult](../core/types.md#promptresult) containing the `value` field of the selected item.

#### Note

Items with `disabled = true` are automatically skipped during arrow-key navigation. Returns a failure result if `options.options` is empty.

### multiSelect

Allows checking (Space) multiple items from a list and returns them as an array.

```luau
Select.multiSelect<T> ( adapter : RuntimeAdapter, options : MultiSelectPromptOptions<T> ) : PromptResult<{ T }>
```

#### Parameters

- `adapter : RuntimeAdapter`: The [RuntimeAdapter](../core/types.md#runtimeadapter) instance used for I/O.
- `options : MultiSelectPromptOptions<T>`: A [MultiSelectPromptOptions](../core/types.md#multiselectpromptoptions) table specifying the choices array, initial selections (`default`), and min/max selection counts (`min`, `max`).

#### Returns

- `PromptResult<{ T }>`: A [PromptResult](../core/types.md#promptresult) containing the array of selected items' `value` fields.

---

### autocomplete

Narrows down options with real-time search filtering and selects a single item. (`Select.searchableSelect` is an alias for this function.)

```luau
Select.autocomplete<T> ( adapter : RuntimeAdapter, options : AutocompletePromptOptions<T> ) : PromptResult<T>
```

#### Parameters

- `adapter : RuntimeAdapter`: The [RuntimeAdapter](../core/types.md#runtimeadapter) instance used for I/O.
- `options : AutocompletePromptOptions<T>`: An [AutocompletePromptOptions](../core/types.md#autocompletepromptoptions) table specifying the choices array, maximum visible items (`pageSize`, default `8`), and custom filter function (`filter`).

#### Returns

- `PromptResult<T>`: A [PromptResult](../core/types.md#promptresult) containing the `value` of the finally selected item from the filtered list.
