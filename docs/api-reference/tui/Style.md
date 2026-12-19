---
order: 1
---

# Style

`Module: TUI`

ANSI 색상 코드 체이닝, 터미널 색상 지원 수준 감지, 시맨틱 테마 프리셋(`ThemePreset`)을 제공하는 스타일링 모듈입니다.

---

## Functions

### detectColorLevel

`Module: TUI`

어댑터의 환경 변수(`NO_COLOR`, `COLORTERM`, `TERM_PROGRAM`, `TERM`)와 TTY 상태를 검사하여 지원하는 [ColorLevel](../core/types.md#colorlevel)을 반환합니다.

```luau
Style.detectColorLevel ( adapter : RuntimeAdapter ) : ColorLevel
```

#### Parameters

> `adapter : RuntimeAdapter`
> 색상 지원 여부를 판별할 [RuntimeAdapter](../core/types.md#runtimeadapter) 인스턴스입니다.

#### Returns

> `ColorLevel`
> `"none"`, `"16"`, `"256"`, `"truecolor"` 중 하나를 반환합니다.

`RuntimeAdapter.shouldUseColor(adapter)`가 `false`이면 `"none"`을 반환합니다. `COLORTERM=truecolor|24bit` 또는 지원 터미널 프로그램(`vscode`, `wezterm`, `iTerm.app` 등)이면 `"truecolor"`, `TERM`에 `256color`가 포함되면 `"256"`, 그 외에는 `"16"`을 반환합니다.

---

### createTheme

`Module: TUI`

기본 테마(`Style.DEFAULT_THEME`)에 사용자 정의 역할을 병합하여 완전한 [ThemePreset](../core/types.md#themepreset)을 생성합니다.

```luau
Style.createTheme ( overrides : PartialThemePreset? ) : ThemePreset
```

#### Parameters

> `overrides : PartialThemePreset?`
> 재정의할 테마 역할별 [StyleName](../core/types.md#stylename) 배열을 담은 테이블입니다.

#### Returns

> `ThemePreset`
> 모든 10개 시맨틱 역할(`primary`, `secondary`, `success`, `warning`, `error`, `info`, `muted`, `border`, `highlight`, `title`)이 채워진 테마 객체입니다.

`overrides`에서 생략된 역할은 `Style.DEFAULT_THEME`의 기본 스타일 목록으로 채워집니다.

---

### new

`Module: TUI`

지정된 옵션을 기반으로 독립적인 [Styler](../core/types.md#styler) 인스턴스를 생성합니다.

```luau
Style.new ( options : StylerOptions? ) : Styler
```

#### Parameters

> `options : StylerOptions?`
> 활성화 여부(`enabled`), 색상 수준(`colorLevel`), 테마(`theme`)를 지정하는 [StylerOptions](../core/types.md#styleroptions) 테이블입니다.

#### Returns

> `Styler`
> 체이닝, 테마 역할 적용, 단축 색상 메서드를 제공하는 [Styler](../core/types.md#styler) 객체입니다.

`enabled = false`이거나 `colorLevel = "none"`인 경우 모든 스타일 메서드는 ANSI 이스케이프 시퀀스를 삽입하지 않고 원본 문자열을 그대로 반환합니다.

---

### fromAdapter

`Module: TUI`

어댑터의 색상 지원 수준을 자동 감지하여 초기화된 [Styler](../core/types.md#styler) 인스턴스를 생성합니다.

```luau
Style.fromAdapter ( adapter : RuntimeAdapter, theme : ThemeInput? ) : Styler
```

#### Parameters

> `adapter : RuntimeAdapter`
> 색상 레벨 감지에 사용할 [RuntimeAdapter](../core/types.md#runtimeadapter) 인스턴스입니다.

> `theme : ThemeInput?`
> 적용할 [ThemePreset](../core/types.md#themepreset) 또는 [PartialThemePreset](../core/types.md#partialthemepreset)입니다.

#### Returns

> `Styler`
> 환경에 맞게 `enabled`와 `colorLevel`이 자동 설정된 [Styler](../core/types.md#styler) 객체입니다.

내부적으로 `Style.detectColorLevel(adapter)`를 호출하여 `level ~= "none"`일 때만 ANSI 출력을 활성화합니다.

---

### stripAnsi

`Module: TUI`

문자열에서 모든 ANSI CSI 이스케이프 시퀀스를 제거한 순수 텍스트를 반환합니다.

```luau
Style.stripAnsi ( text : string ) : string
```

#### Parameters

> `text : string`
> ANSI 코드가 포함된 원본 문자열입니다.

#### Returns

> `string`
> 제어 시퀀스가 제거된 평문 문자열입니다.

테이블 너비 계산이나 비-ANSI 로그 저장 시 문자열을 정규화할 때 사용합니다.

---

### visibleLength

`Module: TUI`

ANSI 이스케이프 코드를 제외한 실제 화면상 표시 문자 길이(UTF-8 기준)를 반환합니다.

```luau
Style.visibleLength ( text : string ) : number
```

#### Parameters

> `text : string`
> 길이를 측정할 문자열입니다.

#### Returns

> `number`
> ANSI 코드를 제거한 뒤 `utf8.len`으로 계산한 문자 수입니다. 유효하지 않은 UTF-8 바이트가 포함된 경우 바이트 길이(`#plain`)로 폴백합니다.

---

## Styler & StyleChain Methods

### Styler:chain / Styler:style / Styler:role

`Module: TUI`

불변 스타일 체인([StyleChain](./Types.md#stylechain))을 시작하거나 테마 역할 스타일을 즉시 적용합니다.

```luau
Styler:chain ( ) : StyleChain
Styler:style ( ... : StyleName ) : StyleChain
Styler:role ( role : ThemeRole, text : string ) : string
```

`Styler`는 또한 `bold`, `dim`, `italic`, `underline`, `inverse`, `strikethrough`, `red`, `green`, `yellow`, `blue`, `magenta`, `cyan`, `white`, `gray`, `fg256`, `bg256`, `rgb`, `bgRgb`, `hex`, `bgHex` 단축 메서드를 직접 제공합니다.

### StyleChain:apply / StyleChain:paint

`Module: TUI`

누적된 스타일 코드를 문자열 앞뒤에 감싸 최종 렌더링된 문자열을 반환합니다.

```luau
StyleChain:apply ( text : string ) : string
StyleChain:paint ( text : string ) : string
```

`StyleChain`의 모든 스타일 메서드는 기존 체인을 변형하지 않고 새 체인을 반환합니다. `rgb`/`bgRgb`/`hex`/`bgHex`는 현재 `colorLevel`에 맞춰 Truecolor(24-bit), 256색, 16색으로 자동 다운샘플링됩니다.
