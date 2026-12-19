---
order: 2
---

# Components

`Module: TUI`

테이블, 패널, 구분선, 목록, 트리, 배지 등 구조화된 터미널 UI 문자열을 생성하는 컴포넌트 모듈입니다.

---

## Functions

### table

`Module: TUI`

열 정렬과 테두리 스타일이 적용된 ASCII/유니코드 테이블 문자열을 생성합니다.

```luau
Components.table ( options : TableOptions ) : string
```

#### Parameters

> `options : TableOptions`
> 헤더, 행 데이터, 정렬, 테두리 스타일을 지정하는 [TableOptions](../core/types.md#tableoptions) 테이블입니다.

#### Returns

> `string`
> 줄바꿈으로 연결된 테이블 문자열입니다. 열 수가 0이면 빈 문자열 `""`을 반환합니다.

`Style.visibleLength`를 사용해 ANSI 색상 코드가 포함된 셀의 너비도 정확히 계산합니다. `border = "none"`을 지정하면 외곽선 없이 공백과 대시(`-`) 구분선만 출력합니다.

---

### panel

`Module: TUI`

제목과 테두리가 있는 박스 패널 문자열을 생성합니다. (`Components.box`는 이 함수의 별칭입니다.)

```luau
Components.panel ( options : PanelOptions ) : string
```

#### Parameters

> `options : PanelOptions`
> 본문 내용, 제목, 테두리, 패딩, 너비, 정렬을 지정하는 [PanelOptions](../core/types.md#paneloptions) 테이블입니다.

#### Returns

> `string`
> 렌더링된 패널 문자열입니다.

기본 테두리 스타일은 `"rounded"`이며, `"none"`이 전달되면 내부적으로 `"single"`로 대체됩니다. `content`에는 단일 문자열(개행 포함 가능) 또는 문자열 배열을 모두 전달할 수 있습니다.

---

### divider

`Module: TUI`

수평 구분선(선택적 라벨 포함) 문자열을 생성합니다.

```luau
Components.divider ( options : DividerOptions? ) : string
```

#### Parameters

> `options : DividerOptions?`
> 라벨, 전체 너비, 채움 문자, 라벨 정렬을 지정하는 [DividerOptions](../core/types.md#divideroptions) 테이블입니다.

#### Returns

> `string`
> 렌더링된 한 줄 구분선 문자열입니다.

`width`를 생략하고 `adapter`를 전달하면 `adapter.getTerminalSize().columns`를 사용하며, 둘 다 없으면 기본 너비 `40`을 사용합니다.

---

### list

`Module: TUI`

순서 있는 목록(`1.`, `2.`) 또는 글머리 기호(`•`) 목록 문자열을 생성합니다.

```luau
Components.list ( options : ListOptions ) : string
```

#### Parameters

> `options : ListOptions`
> 항목 배열, 순서 여부, 기호, 들여쓰기를 지정하는 [ListOptions](../core/types.md#listoptions) 테이블입니다.

#### Returns

> `string`
> 각 항목이 줄바꿈으로 연결된 목록 문자열입니다.

`ordered = true`이면 `1.`, `2.` 번호가 부여되고, 기본값(`false`)에서는 `bullet`(기본 `"•"`)이 사용됩니다.

---

### tree

`Module: TUI`

계층 구조([TreeNode](../core/types.md#treenode))를 유니코드 또는 ASCII 트리 다이어그램 문자열로 생성합니다.

```luau
Components.tree ( options : TreeOptions ) : string
```

#### Parameters

> `options : TreeOptions`
> 루트 노드와 ASCII 모드 여부를 지정하는 [TreeOptions](../core/types.md#treeoptions) 테이블입니다.

#### Returns

> `string`
> 계층 분기선이 포함된 트리 문자열입니다.

기본값(`ascii = false`)은 `├─`, `└─`, `│`를 사용하고, `ascii = true`이면 `|--`, `` `-- ``, `|`를 사용합니다.

---

### badge

`Module: TUI`

상태를 강조하는 인라인 배지 문자열을 생성합니다.

```luau
Components.badge ( options : BadgeOptions ) : string
```

#### Parameters

> `options : BadgeOptions`
> 배지 텍스트와 색상 변형(`variant`)을 지정하는 [BadgeOptions](../core/types.md#badgeoptions) 테이블입니다.

#### Returns

> `string`
> 스타일이 적용된 배지 문자열입니다.

ANSI 색상이 비활성화된 환경(`not styler.enabled`)에서는 자동으로 `"[LABEL]"` 형태의 대문자 대괄호 텍스트로 폴백합니다.
