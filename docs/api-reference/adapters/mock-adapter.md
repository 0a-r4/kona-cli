---
order: 3
---

# MockAdapter

`Module: Adapters`

자식 프로세스를 생성하지 않고 `stdout`/`stderr` 버퍼, `exitCode`, 가상 `stdin` 입력을 메모리에서 제어할 수 있는 테스트 전용 어댑터입니다.

---

## Functions

### new

`Module: Adapters`

테스트용 [MockAdapter](../core/types.md#mockadapter) 인스턴스를 생성합니다.

```luau
MockAdapter.new ( options : MockAdapterOptions? ) : MockAdapter
```

#### Parameters

> `options : MockAdapterOptions?`
> 초기 CLI 인자, 환경 변수, TTY 상태, 가상 입력 큐 등을 지정하는 [MockAdapterOptions](../core/types.md#mockadapteroptions) 테이블입니다.

#### Returns

> `MockAdapter`
> [RuntimeAdapter](../core/types.md#runtimeadapter) 인터페이스와 테스트 검증용 헬퍼 메서드를 모두 포함한 인스턴스입니다.

기본적으로 `isTTY`는 `false`, `cwd`는 `"/"`, `terminalSize`는 `80x24`로 초기화됩니다. `capabilities` 중 `rawMode`, `terminalResize`, `ttyDetection`, `interactiveInput`은 기본 `true`이며 `ansi`는 `stdoutTTY` 값을 따릅니다.

---

## Inspection & Control Methods

`MockAdapter` 인스턴스는 [RuntimeAdapter](../core/types.md#runtimeadapter)의 모든 메서드 외에 아래 테스트 전용 메서드를 제공합니다.

### getStdout

`Module: Adapters`

누적된 표준 출력(`stdout`) 전체 문자열을 반환합니다.

```luau
MockAdapter.getStdout ( ) : string
```

#### Returns

> `string`
> `writeStdout`으로 기록된 모든 문자열을 연결한 결과입니다.

---

### getStderr

`Module: Adapters`

누적된 표준 에러(`stderr`) 전체 문자열을 반환합니다.

```luau
MockAdapter.getStderr ( ) : string
```

#### Returns

> `string`
> `writeStderr`로 기록된 모든 문자열을 연결한 결과입니다.

---

### getStdoutLines

`Module: Adapters`

누적된 표준 출력(`stdout`)을 줄바꿈 기준으로 분리한 문자열 배열을 반환합니다.

```luau
MockAdapter.getStdoutLines ( ) : { string }
```

#### Returns

> `{ string }`
> 빈 출력일 경우 빈 배열 `{}`을 반환하며, 마지막 후행 빈 줄은 제거됩니다.

---

### getStderrLines

`Module: Adapters`

누적된 표준 에러(`stderr`)를 줄바꿈 기준으로 분리한 문자열 배열을 반환합니다.

```luau
MockAdapter.getStderrLines ( ) : { string }
```

#### Returns

> `{ string }`
> 빈 출력일 경우 빈 배열 `{}`을 반환하며, 마지막 후행 빈 줄은 제거됩니다.

---

### getExitCode

`Module: Adapters`

`exit(code)`가 호출되었을 때 기록된 종료 코드를 반환합니다.

```luau
MockAdapter.getExitCode ( ) : number?
```

#### Returns

> `number?`
> `exit`가 호출된 적이 없으면 `nil`을 반환합니다.

---

### hasExited

`Module: Adapters`

`exit` 메서드가 한 번 이상 호출되었는지 여부를 반환합니다.

```luau
MockAdapter.hasExited ( ) : boolean
```

#### Returns

> `boolean`
> 종료 코드가 기록되어 있으면 `true`를 반환합니다.

---

### isRawMode

`Module: Adapters`

현재 가상 Raw Mode 활성화 상태를 반환합니다.

```luau
MockAdapter.isRawMode ( ) : boolean
```

#### Returns

> `boolean`
> `setRawMode(true)`로 활성화된 상태면 `true`를 반환합니다.

---

### pushStdinLine

`Module: Adapters`

`readLine()` 호출 시 순서대로 소비될 가상 입력 줄을 큐에 추가합니다.

```luau
MockAdapter.pushStdinLine ( line : string ) : ()
```

#### Parameters

> `line : string`
> 가상 `stdin` 큐의 끝에 추가할 한 줄 문자열입니다.

#### Returns

> `()`
> 반환값이 없습니다.

---

### pushRawByte

`Module: Adapters`

`readRawByte()` 호출 시 순서대로 소비될 바이트 값을 큐에 추가합니다.

```luau
MockAdapter.pushRawByte ( byte : number ) : ()
```

#### Parameters

> `byte : number`
> 가상 Raw 바이트 큐의 끝에 추가할 ASCII/바이트 정수입니다.

#### Returns

> `()`
> 반환값이 없습니다.

---

### setEnv

`Module: Adapters`

테스트 중 특정 환경 변수의 값을 설정하거나 제거합니다.

```luau
MockAdapter.setEnv ( key : string, value : string? ) : ()
```

#### Parameters

> `key : string`
> 설정할 환경 변수 키입니다.

> `value : string?`
> 설정할 값입니다. `nil`을 전달하면 해당 환경 변수를 삭제합니다.

#### Returns

> `()`
> 반환값이 없습니다.

---

### setTerminalSize

`Module: Adapters`

가상 터미널의 가로·세로 크기를 변경합니다.

```luau
MockAdapter.setTerminalSize ( size : TerminalSize ) : ()
```

#### Parameters

> `size : TerminalSize`
> 변경할 [TerminalSize](../core/types.md#terminalsize) 테이블입니다.

#### Returns

> `()`
> 반환값이 없습니다.

`Terminal:checkResize()` 및 `Terminal:onResize()` 테스트 시 리사이즈 이벤트를 시뮬레이션하는 데 사용합니다.

---

### reset

`Module: Adapters`

출력 버퍼, 종료 코드, Raw Mode 상태 및 터미널 크기를 초기 생성 상태로 되돌립니다.

```luau
MockAdapter.reset ( ) : ()
```

#### Returns

> `()`
> 반환값이 없습니다.

`stdoutBuffer`, `stderrBuffer`, `exitCode`, `rawModeEnabled`를 초기화하고 터미널 크기를 생성 시점의 `initialSize`로 복구합니다.
