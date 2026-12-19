---
order: 4
---

# Terminal

`Module: TUI` `Requires: TTY (ANSI Control)`

커서 이동, 커서 표시/숨김, 줄·화면 지우기, 터미널 크기 조회 및 리사이즈 감지를 제공하는 저수준 터미널 제어 래퍼입니다.

---

## Functions

### new

`Module: TUI`

어댑터와 출력 스트림을 바인딩한 [Terminal](../core/types.md#terminal) 인스턴스를 생성합니다.

```luau
Terminal.new ( adapter : RuntimeAdapter, options : TerminalOptions? ) : Terminal
```

#### Parameters

> `adapter : RuntimeAdapter`
> 입출력과 TTY 상태 조회를 위임할 [RuntimeAdapter](../core/types.md#runtimeadapter) 인스턴스입니다.

> `options : TerminalOptions?`
> 대상 스트림(`"stdout"` 또는 `"stderr"`)을 지정하는 [TerminalOptions](../core/types.md#terminaloptions) 테이블입니다. 기본 스트림은 `"stdout"`입니다.

#### Returns

> `Terminal`
> 스트림 출력, 커서 제어, 리사이즈 리스너를 제공하는 [Terminal](../core/types.md#terminal) 객체입니다.

---

## Terminal Methods

### isTTY / supportsAnsi

`Module: TUI`

대상 스트림의 TTY 여부 및 ANSI 제어 시퀀스 출력 가능 여부를 반환합니다.

```luau
Terminal:isTTY ( ) : boolean
Terminal:supportsAnsi ( ) : boolean
```

#### Returns

> `boolean`
> `supportsAnsi()`는 `adapter.capabilities.ansi`와 대상 스트림의 `isTTY()`가 모두 `true`일 때만 `true`를 반환합니다.

`supportsAnsi()`가 `false`이면 아래 모든 커서·화면 제어 메서드는 아무 이스케이프 코드도 출력하지 않는 No-op으로 동작합니다.

---

### write / writeLine / writeStdout / writeStderr / writeErrorLine

`Module: TUI`

지정된 스트림 또는 명시적 표준 출력/에러 스트림에 텍스트를 기록합니다.

```luau
Terminal:write ( text : string ) : ()
Terminal:writeLine ( text : string? ) : ()
Terminal:writeStdout ( text : string ) : ()
Terminal:writeStderr ( text : string ) : ()
Terminal:writeErrorLine ( text : string? ) : ()
```

---

### Cursor Movement & Visibility

`Module: TUI` `Requires: TTY`

커서 위치를 상대/절대 좌표로 이동하거나 커서 가시성을 제어합니다.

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

이동 카운트(`lines`, `cols`) 생략 시 `1`이 사용되며, `1` 미만의 값은 `1`로 보정됩니다.

---

### Line & Screen Clearing

`Module: TUI` `Requires: TTY`

현재 줄 또는 화면 전체/일부를 지웁니다.

```luau
Terminal:clearLine ( ) : ()
Terminal:clearToLineEnd ( ) : ()
Terminal:clearToLineStart ( ) : ()
Terminal:clearScreen ( ) : ()
Terminal:clearToScreenEnd ( ) : ()
Terminal:clearToScreenStart ( ) : ()
```

`clearLine()`은 현재 줄 전체를 지우고 캐리지 리턴(`\r`)을 출력하며, `clearScreen()`은 화면을 지운 뒤 커서를 좌상단(`1, 1`)으로 이동합니다.

---

### getSize / checkResize / onResize

`Module: TUI`

현재 터미널 크기를 조회하거나 크기 변경 이벤트를 감지·구독합니다.

```luau
Terminal:getSize ( ) : TerminalSize
Terminal:checkResize ( ) : ( boolean, TerminalSize )
Terminal:onResize ( listener : ResizeListener ) : () -> ()
```

#### Returns

> `TerminalSize` / `( boolean, TerminalSize )` / `() -> ()`
> `checkResize()`는 직전 확인 시점과 크기가 달라졌으면 `(true, newSize)`를 반환하고 등록된 모든 리스너를 호출합니다. `onResize()`는 해당 리스너를 해제하는 클로저 함수를 반환합니다.
