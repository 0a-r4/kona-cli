---
order: 2
---

# LuteAdapter

`Module: Adapters`

Lute 공식 표준 라이브러리(`@std/io`, `@std/process`, `@std/task`)를 사용하여 [RuntimeAdapter](../core/types.md#runtimeadapter) 계약을 구현하는 기본 어댑터입니다.

---

## Functions

### new

`Module: Adapters`

Lute 런타임 환경에서 동작하는 [RuntimeAdapter](../core/types.md#runtimeadapter) 인스턴스를 생성합니다.

```luau
LuteAdapter.new ( options : LuteAdapterOptions? ) : RuntimeAdapter
```

#### Parameters

> `options : LuteAdapterOptions?`
> TTY 강제 지정, 능력 재정의, 스크립트 경로 포함 여부를 설정하는 [LuteAdapterOptions](../core/types.md#luteadapteroptions) 테이블입니다.

#### Returns

> `RuntimeAdapter`
> `runtimeName`이 `"lute"`로 설정된 [RuntimeAdapter](../core/types.md#runtimeadapter) 인스턴스입니다.

`NO_COLOR` 환경 변수가 설정되어 있거나 `TERM=dumb`인 경우 기본적으로 `capabilities.ansi`를 `false`로 초기화합니다. Lute stdlib에서 네이티브 Raw Mode를 제공하지 않으므로 `setRawMode`는 `false`, `readRawByte`는 `nil`을 반환하며 `Select` 프롬프트는 자동으로 Line-Mode로 폴백합니다. `getTerminalSize`는 `COLUMNS` 및 `LINES` 환경 변수를 참조하고 미설정 시 `80x24` 기본값을 반환합니다.

---

### normalizeArgs

`Module: Adapters`

원시 프로세스 인자 배열에서 Lute 실행 바이너리 경로와 첫 번째 스크립트 경로를 제거하여 순수 CLI 인자만 추출합니다.

```luau
LuteAdapter.normalizeArgs ( rawArgs : { string }, execPath : string?, stripFirstScript : boolean? ) : { string }
```

#### Parameters

> `rawArgs : { string }`
> 런타임으로부터 전달받은 원시 `process.args` 배열입니다.

> `execPath : string?`
> 현재 실행 중인 Lute 바이너리의 경로입니다.

> `stripFirstScript : boolean?`
> 첫 번째 `.luau` 또는 `.lua` 인자를 제거할지 여부입니다. 기본값은 `true`입니다.

#### Returns

> `{ string }`
> 실행 파일 및 진입점 스크립트 경로가 제거된 순수 사용자 CLI 인자 배열입니다.

`lute run script.luau ...` 실행 방식과 `lute compile` 단일 바이너리 실행 방식 모두에서 일관된 인자 배열을 반환하도록 설계되었습니다.
