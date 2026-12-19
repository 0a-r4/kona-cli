---
order: 3
---

# Progress

`Module: TUI`

비동기/다단계 작업의 진행 상태를 터미널에 시각적으로 표시하는 스피너, 프로그레스 바, 태스크 상태 추적기, 멀티스텝 진행 표시기 모듈입니다.

---

## Functions

### spinner

`Module: TUI`

회전 애니메이션 프레임과 완료 상태 심볼(`✔`, `✖`, `⚠`, `ℹ`)을 출력하는 [Spinner](../core/types.md#spinner) 인스턴스를 생성합니다.

```luau
Progress.spinner ( adapter : RuntimeAdapter, options : SpinnerOptions? ) : Spinner
```

#### Parameters

> `adapter : RuntimeAdapter`
> 출력과 TTY 감지에 사용할 [RuntimeAdapter](../core/types.md#runtimeadapter) 인스턴스입니다.

> `options : SpinnerOptions?`
> 초기 텍스트, 프리셋(`"dots" | "line" | "arc"`), 커스텀 프레임 등을 지정하는 [SpinnerOptions](../core/types.md#spinneroptions) 테이블입니다.

#### Returns

> `Spinner`
> `start`, `tick`, `setText`, `succeed`, `fail`, `warn`, `info`, `stop`, `isRunning`, `spinWhile` 메서드를 제공하는 [Spinner](../core/types.md#spinner) 객체입니다.

`term:supportsAnsi()`가 `true`이면 커서를 숨기고 현재 줄을 덮어쓰며 프레임을 갱신합니다. 비-TTY 환경에서는 `start()` 시 `"... <text>"`를 한 줄 출력하고, 종료 메서드 호출 시 결과 줄만 출력합니다. `spinWhile(work, text?)`는 `pcall`로 작업을 감싸 성공 시 `succeed()`, 예외 시 `fail()`을 호출하고 에러를 재전파합니다.

---

### bar

`Module: TUI`

진행률 백분율, 카운트, 남은 예상 시간(ETA)을 표시하는 [ProgressBar](../core/types.md#progressbar) 인스턴스를 생성합니다.

```luau
Progress.bar ( adapter : RuntimeAdapter, options : ProgressBarOptions ) : ProgressBar
```

#### Parameters

> `adapter : RuntimeAdapter`
> 출력과 TTY 감지에 사용할 [RuntimeAdapter](../core/types.md#runtimeadapter) 인스턴스입니다.

> `options : ProgressBarOptions`
> 전체 작업량(`total`, 최소 `1`), 너비, 제목, ETA 표시 여부 등을 지정하는 [ProgressBarOptions](../core/types.md#progressbaroptions) 테이블입니다.

#### Returns

> `ProgressBar`
> `update`, `increment`, `finish`, `getProgress` 메서드를 제공하는 [ProgressBar](../core/types.md#progressbar) 객체입니다.

ANSI를 지원하지 않는 비-TTY 환경에서는 매 업데이트마다 줄을 출력하지 않고 25% 단위 마일스톤(0%, 25%, 50%, 75%, 100%)에 도달할 때만 로그를 출력합니다.

---

### taskStatus

`Module: TUI`

고유 ID 기반의 작업 목록을 관리하고 상태 변경 시 심볼(`○`, `◐`, `✔`, `✖`, `↷`)을 출력하는 [TaskStatus](../core/types.md#taskstatus) 추적기를 생성합니다.

```luau
Progress.taskStatus ( adapter : RuntimeAdapter, options : TaskStatusOptions? ) : TaskStatus
```

#### Parameters

> `adapter : RuntimeAdapter`
> 출력에 사용할 [RuntimeAdapter](../core/types.md#runtimeadapter) 인스턴스입니다.

> `options : TaskStatusOptions?`
> 출력 스트림, 스타일러, 터미널 객체를 지정하는 [TaskStatusOptions](../core/types.md#taskstatusoptions) 테이블입니다.

#### Returns

> `TaskStatus`
> `addTask`, `startTask`, `completeTask`, `failTask`, `skipTask`, `getTasks`, `render` 메서드를 제공하는 [TaskStatus](../core/types.md#taskstatus) 객체입니다.

`startTask`, `completeTask`, `failTask`, `skipTask` 호출 시 해당 작업의 상태를 갱신하고 즉시 터미널에 한 줄을 출력하며, `render()`로 전체 목록의 스냅샷 문자열을 얻을 수 있습니다.

---

### multiStep

`Module: TUI`

순차적인 단계 목록(`[1/N]`)을 따라 진행 상태를 출력하는 [MultiStepProgress](../core/types.md#multistepprogress) 인스턴스를 생성합니다.

```luau
Progress.multiStep ( adapter : RuntimeAdapter, options : MultiStepOptions ) : MultiStepProgress
```

#### Parameters

> `adapter : RuntimeAdapter`
> 출력에 사용할 [RuntimeAdapter](../core/types.md#runtimeadapter) 인스턴스입니다.

> `options : MultiStepOptions`
> 단계 이름 배열(`steps`)과 출력 옵션을 담은 [MultiStepOptions](../core/types.md#multistepoptions) 테이블입니다.

#### Returns

> `MultiStepProgress`
> `start`, `next`, `completeCurrent`, `failCurrent`, `finish`, `getCurrentStep` 메서드를 제공하는 [MultiStepProgress](../core/types.md#multistepprogress) 객체입니다.

`start()`는 1단계로 진입하며, 이후 `completeCurrent()` / `failCurrent()` 및 `next()`로 다음 단계로 진행합니다.
