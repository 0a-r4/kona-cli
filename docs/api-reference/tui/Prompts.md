---
order: 5
---

# Prompts & Select

`Module: TUI` `Requires: TTY (Interactive Input)`

사용자로부터 텍스트, 비밀번호, 확인(y/N), 숫자 및 단일/다중/검색 선택을 입력받는 대화형 프롬프트 모듈입니다.  
모든 함수는 [PromptResult](../core/types.md#promptresult)를 반환합니다.

---

## Non-TTY & Raw Mode Fallback

- **비-대화형 환경 (`not adapter.capabilities.interactiveInput or not adapter.isStdoutTTY()`)**: `options.default`가 지정되어 있으면(또는 `Prompts.confirm`의 기본값 `false`) 즉시 `{ ok = true, value = default }`를 반환합니다. `default`가 없으면 `{ ok = false, cancelled = false, error = "Non-interactive environment: ..." }`를 반환합니다. (`Select` 계열 함수는 비-대화형 폴백 전에 `options.options`가 비어 있는지 먼저 검사하므로 빈 배열 전달 시 `default`가 있어도 실패를 반환합니다.)
- **Raw Mode 미지원 환경 (`not adapter.capabilities.rawMode or not adapter.setRawMode(true)`)**: `Select` 계열 함수는 방향키 인터페이스 대신 `adapter.readLine()` 기반의 번호/필터 입력(Line-Mode)으로 자동 폴백합니다.

---

## Prompts Functions

### text

`Module: TUI` `Requires: TTY`

한 줄 텍스트 입력을 받고 필수 여부 및 커스텀 검증을 수행합니다.

```luau
Prompts.text ( adapter : RuntimeAdapter, options : TextPromptOptions ) : PromptResult<string>
```

#### Parameters

> `adapter : RuntimeAdapter`
> 입출력에 사용할 [RuntimeAdapter](../core/types.md#runtimeadapter) 인스턴스입니다.

> `options : TextPromptOptions`
> 질문 메시지, 기본값, 플레이스홀더, 검증 함수를 지정하는 [TextPromptOptions](../core/types.md#textpromptoptions) 테이블입니다.

#### Returns

> `PromptResult<string>`
> 성공 시 `{ ok = true, value = string }`, 취소(Ctrl+C/EOF) 또는 최대 시도 초과 시 `{ ok = false, ... }`를 반환합니다.

---

### password

`Module: TUI` `Requires: TTY`

입력 문자를 마스킹 문자(기본 `"*"`)로 가려 비밀번호를 입력받습니다.

```luau
Prompts.password ( adapter : RuntimeAdapter, options : PasswordPromptOptions ) : PromptResult<string>
```

#### Parameters

> `adapter : RuntimeAdapter`
> 입출력에 사용할 [RuntimeAdapter](../core/types.md#runtimeadapter) 인스턴스입니다.

> `options : PasswordPromptOptions`
> 질문 메시지, 마스크 문자(`mask`), 기본값, 검증 함수를 지정하는 [PasswordPromptOptions](../core/types.md#passwordpromptoptions) 테이블입니다.

#### Returns

> `PromptResult<string>`
> 입력된 비밀번호 문자열을 담은 [PromptResult](../core/types.md#promptresult)입니다.

Raw Mode가 활성화된 경우 `mask` 문자로 화면 에코를 대체합니다(`mask = ""`이면 아무 문자도 표시하지 않음).

---

### confirm

`Module: TUI` `Requires: TTY`

예/아니오(`y`/`n`) 불리언 확인 입력을 받습니다.

```luau
Prompts.confirm ( adapter : RuntimeAdapter, options : ConfirmPromptOptions ) : PromptResult<boolean>
```

#### Parameters

> `adapter : RuntimeAdapter`
> 입출력에 사용할 [RuntimeAdapter](../core/types.md#runtimeadapter) 인스턴스입니다.

> `options : ConfirmPromptOptions`
> 질문 메시지와 기본 불리언 값(`default`, 기본 `false`)을 지정하는 [ConfirmPromptOptions](../core/types.md#confirmpromptoptions) 테이블입니다.

#### Returns

> `PromptResult<boolean>`
> 사용자가 `y`/`yes`/`true`/`1`을 입력하면 `true`, `n`/`no`/`false`/`0`을 입력하면 `false`, 빈 입력 시 `default` 값을 반환합니다.

---

### number

`Module: TUI` `Requires: TTY`

숫자 입력을 받고 정수 여부 및 최솟값/최댓값 범위를 검증합니다.

```luau
Prompts.number ( adapter : RuntimeAdapter, options : NumberPromptOptions ) : PromptResult<number>
```

#### Parameters

> `adapter : RuntimeAdapter`
> 입출력에 사용할 [RuntimeAdapter](../core/types.md#runtimeadapter) 인스턴스입니다.

> `options : NumberPromptOptions`
> `min`, `max`, `integer`, `validate` 등을 지정하는 [NumberPromptOptions](../core/types.md#numberpromptoptions) 테이블입니다.

#### Returns

> `PromptResult<number>`
> 변환 및 검증을 통과한 숫자를 담은 [PromptResult](../core/types.md#promptresult)입니다.

`NaN`이나 `inf` 입력은 거부되며, `integer = true`일 때 소수가 입력되면 재입력을 요청합니다.

---

## Select Functions

### select

`Module: TUI` `Requires: TTY`

선택지 목록 중 하나의 항목을 선택합니다.

```luau
Select.select<T> ( adapter : RuntimeAdapter, options : SelectPromptOptions<T> ) : PromptResult<T>
```

#### Parameters

> `adapter : RuntimeAdapter`
> 입출력에 사용할 [RuntimeAdapter](../core/types.md#runtimeadapter) 인스턴스입니다.

> `options : SelectPromptOptions<T>`
> 선택지 배열([SelectOption](../core/types.md#selectoption))과 기본값을 지정하는 [SelectPromptOptions](../core/types.md#selectpromptoptions) 테이블입니다.

#### Returns

> `PromptResult<T>`
> 선택된 항목의 `value` 필드를 담은 [PromptResult](../core/types.md#promptresult)입니다.

`disabled = true`인 항목은 방향키 이동 시 자동으로 건너뛰며, `options.options`가 비어 있으면 실패 결과를 반환합니다.

---

### multiSelect

`Module: TUI` `Requires: TTY`

선택지 목록에서 여러 항목을 체크(Space)하여 배열로 반환합니다.

```luau
Select.multiSelect<T> ( adapter : RuntimeAdapter, options : MultiSelectPromptOptions<T> ) : PromptResult<{ T }>
```

#### Parameters

> `adapter : RuntimeAdapter`
> 입출력에 사용할 [RuntimeAdapter](../core/types.md#runtimeadapter) 인스턴스입니다.

> `options : MultiSelectPromptOptions<T>`
> 선택지 배열, 초기 선택값(`default`), 최소/최대 선택 개수(`min`, `max`)를 지정하는 [MultiSelectPromptOptions](../core/types.md#multiselectpromptoptions) 테이블입니다.

#### Returns

> `PromptResult<{ T }>`
> 선택된 항목들의 `value` 배열을 담은 [PromptResult](../core/types.md#promptresult)입니다.

---

### autocomplete

`Module: TUI` `Requires: TTY`

실시간 검색 필터링으로 선택지를 좁혀 하나의 항목을 선택합니다. (`Select.searchableSelect`는 이 함수의 별칭입니다.)

```luau
Select.autocomplete<T> ( adapter : RuntimeAdapter, options : AutocompletePromptOptions<T> ) : PromptResult<T>
```

#### Parameters

> `adapter : RuntimeAdapter`
> 입출력에 사용할 [RuntimeAdapter](../core/types.md#runtimeadapter) 인스턴스입니다.

> `options : AutocompletePromptOptions<T>`
> 선택지 배열, 최대 표시 개수(`pageSize`, 기본 `8`), 커스텀 필터 함수(`filter`)를 지정하는 [AutocompletePromptOptions](../core/types.md#autocompletepromptoptions) 테이블입니다.

#### Returns

> `PromptResult<T>`
> 필터링된 목록에서 최종 선택된 항목의 `value`를 담은 [PromptResult](../core/types.md#promptresult)입니다.
