---
order: 3
---

# Progress

A module providing spinners, progress bars, task status trackers, and multi-step progress indicators for visually displaying async and multi-step work in the terminal.

## Functions

### spinner

Creates a [Spinner](../core/types.md#spinner) instance that renders rotating animation frames and completion symbols (`✔`, `✖`, `⚠`, `ℹ`).

```luau
Progress.spinner ( adapter : RuntimeAdapter, options : SpinnerOptions? ) : Spinner
```

#### Parameters

- `adapter : RuntimeAdapter`: The [RuntimeAdapter](../core/types.md#runtimeadapter) instance used for output and TTY detection.
- `options : SpinnerOptions?`: A [SpinnerOptions](../core/types.md#spinneroptions) table specifying initial text, preset (`"dots" | "line" | "arc"`), custom frames, etc.

#### Returns

- `Spinner`: A [Spinner](../core/types.md#spinner) object providing `start`, `tick`, `setText`, `succeed`, `fail`, `warn`, `info`, `stop`, `isRunning`, and `spinWhile` methods.

#### Note

When `term:supportsAnsi()` is `true`, the cursor is hidden and frames overwrite the current line. In non-TTY environments, `start()` prints `"... <text>"` on a single line, and finishing methods print only the result line. `spinWhile(work, text?)` wraps `work` in `pcall`, calling `succeed()` on success or `fail()` on error before re-throwing the error.

### bar

Creates a [ProgressBar](../core/types.md#progressbar) instance displaying completion percentage, count, and estimated time remaining (ETA).

```luau
Progress.bar ( adapter : RuntimeAdapter, options : ProgressBarOptions ) : ProgressBar
```

#### Parameters

- `adapter : RuntimeAdapter`: The [RuntimeAdapter](../core/types.md#runtimeadapter) instance used for output and TTY detection.
- `options : ProgressBarOptions`: A [ProgressBarOptions](../core/types.md#progressbaroptions) table specifying total units (`total`, minimum `1`), width, title, ETA display, etc.

#### Returns

- `ProgressBar`: A [ProgressBar](../core/types.md#progressbar) object providing `update`, `increment`, `finish`, and `getProgress` methods.

#### Note

In non-TTY environments without ANSI support, logs are only printed at 25% milestones (0%, 25%, 50%, 75%, 100%) instead of on every update.

### taskStatus

Creates a [TaskStatus](../core/types.md#taskstatus) tracker that manages a list of tasks by unique ID and prints status symbols (`○`, `◐`, `✔`, `✖`, `↷`) on state changes.

```luau
Progress.taskStatus ( adapter : RuntimeAdapter, options : TaskStatusOptions? ) : TaskStatus
```

#### Parameters

- `adapter : RuntimeAdapter`: The [RuntimeAdapter](../core/types.md#runtimeadapter) instance used for output.
- `options : TaskStatusOptions?`: A [TaskStatusOptions](../core/types.md#taskstatusoptions) table specifying the output stream, styler, and terminal object.

#### Returns

- `TaskStatus`: A [TaskStatus](../core/types.md#taskstatus) object providing `addTask`, `startTask`, `completeTask`, `failTask`, `skipTask`, `getTasks`, and `render` methods.

#### Note

Calling `startTask`, `completeTask`, `failTask`, or `skipTask` updates the task's state and immediately prints a line to the terminal. `render()` returns a snapshot string of the entire list.

### multiStep

Creates a [MultiStepProgress](../core/types.md#multistepprogress) instance that displays progress across a sequential list of steps (`[1/N]`).

```luau
Progress.multiStep ( adapter : RuntimeAdapter, options : MultiStepOptions ) : MultiStepProgress
```

#### Parameters

- `adapter : RuntimeAdapter`: The [RuntimeAdapter](../core/types.md#runtimeadapter) instance used for output.
- `options : MultiStepOptions`: A [MultiStepOptions](../core/types.md#multistepoptions) table containing the array of step names (`steps`) and output options.

#### Returns

- `MultiStepProgress`: A [MultiStepProgress](../core/types.md#multistepprogress) object providing `start`, `next`, `completeCurrent`, `failCurrent`, `finish`, and `getCurrentStep` methods.

#### Note

`start()` enters step 1, and `completeCurrent()` / `failCurrent()` along with `next()` advance through subsequent steps.
