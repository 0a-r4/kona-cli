---
order: 1
---

# RuntimeAdapter

`Module: Adapters`

모든 코어 및 TUI 모듈이 시스템 자원(명령줄 인자, 환경 변수, 표준 입출력, TTY 상태, 스케줄링)에 접근할 때 사용하는 런타임 추상화 인터페이스입니다.

---

## Functions

### createCapabilities

`Module: Adapters`

부분 능력 설정 테이블을 받아 누락된 필드를 `false`로 채운 [RuntimeCapabilities](../core/types.md#runtimecapabilities) 객체를 반환합니다.

```luau
RuntimeAdapter.createCapabilities ( overrides : PartialCapabilities? ) : RuntimeCapabilities
```

#### Parameters

> `overrides : PartialCapabilities?`
> 재정의할 능력 필드(`ansi`, `rawMode`, `terminalResize`, `ttyDetection`, `interactiveInput`)를 담은 선택적 테이블입니다.

#### Returns

> `RuntimeCapabilities`
> 모든 불리언 필드가 채워진 능력 설정 테이블입니다.

`overrides`가 `nil`이거나 특정 필드가 생략된 경우 `RuntimeAdapter.DEFAULT_CAPABILITIES`의 기본값(`false`)이 적용됩니다.

---

### hasCapability

`Module: Adapters`

어댑터가 특정 런타임 기능을 지원하는지 확인합니다.

```luau
RuntimeAdapter.hasCapability ( adapter : RuntimeAdapter, capability : CapabilityName ) : boolean
```

#### Parameters

> `adapter : RuntimeAdapter`
> 검사할 대상 [RuntimeAdapter](../core/types.md#runtimeadapter) 인스턴스입니다.

> `capability : CapabilityName`
> 확인할 [CapabilityName](../core/types.md#capabilityname) 문자열입니다.

#### Returns

> `boolean`
> 해당 기능을 지원하면 `true`, 그렇지 않으면 `false`를 반환합니다.

`adapter.capabilities` 테이블의 대응 필드를 조회하며, 알 수 없는 기능 이름이 전달되면 `false`를 반환합니다.

---

### shouldUseColor

`Module: Adapters`

현재 어댑터 환경에서 ANSI 컬러 출력을 활성화해야 하는지 판별합니다.

```luau
RuntimeAdapter.shouldUseColor ( adapter : RuntimeAdapter ) : boolean
```

#### Parameters

> `adapter : RuntimeAdapter`
> 검사할 대상 [RuntimeAdapter](../core/types.md#runtimeadapter) 인스턴스입니다.

#### Returns

> `boolean`
> 컬러 출력을 사용해야 하면 `true`, 비활성화해야 하면 `false`를 반환합니다.

`adapter.getEnv("NO_COLOR")`가 비어 있지 않은 문자열이거나 `adapter.capabilities.ansi`가 `false`이면 즉시 `false`를 반환하며, 그 외에는 `adapter.isStdoutTTY()` 결과를 반환합니다.

---

### writeLine

`Module: Adapters`

표준 출력(`stdout`)에 텍스트와 개행 문자(`\n`)를 함께 기록합니다.

```luau
RuntimeAdapter.writeLine ( adapter : RuntimeAdapter, text : string? ) : ()
```

#### Parameters

> `adapter : RuntimeAdapter`
> 출력에 사용할 [RuntimeAdapter](../core/types.md#runtimeadapter) 인스턴스입니다.

> `text : string?`
> 출력할 문자열입니다. 생략하거나 빈 문자열이면 개행 문자만 출력합니다.

#### Returns

> `()`
> 반환값이 없습니다.

내부적으로 `adapter.writeStdout`을 호출하여 줄바꿈이 포함된 문자열을 전송합니다.

---

### writeErrorLine

`Module: Adapters`

표준 에러(`stderr`)에 텍스트와 개행 문자(`\n`)를 함께 기록합니다.

```luau
RuntimeAdapter.writeErrorLine ( adapter : RuntimeAdapter, text : string? ) : ()
```

#### Parameters

> `adapter : RuntimeAdapter`
> 출력에 사용할 [RuntimeAdapter](../core/types.md#runtimeadapter) 인스턴스입니다.

> `text : string?`
> 에러 스트림에 출력할 문자열입니다. 생략하거나 빈 문자열이면 개행 문자만 출력합니다.

#### Returns

> `()`
> 반환값이 없습니다.

내부적으로 `adapter.writeStderr`를 호출하여 줄바꿈이 포함된 문자열을 전송합니다.

---

## Constants

- `RuntimeAdapter.DEFAULT_TERMINAL_SIZE : TerminalSize` — `{ columns = 80, rows = 24 }`
- `RuntimeAdapter.DEFAULT_CAPABILITIES : RuntimeCapabilities` — 모든 능력 필드가 `false`인 기본 테이블
