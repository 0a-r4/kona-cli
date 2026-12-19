---
order: 2
---

# ExecutionContext & Lifecycle

`Module: Core`

명령어 실행 시 전달되는 [ExecutionContext](./types.md#executioncontext), 취소 토큰([CancellationToken](./types.md#cancellationtoken)), 실행 엔진(`Executor`), 도움말(`HelpGenerator`), 진단(`Diagnostics`), 자동완성(`Completion`, `ShellScripts`) API 레퍼런스입니다.

---

## Context Functions

### createCancellationToken

`Module: Core`

비동기 작업 및 생명주기 훅에서 실행 취소를 전파하기 위한 [CancellationToken](./types.md#cancellationtoken)을 생성합니다.

```luau
Context.createCancellationToken ( ) : CancellationToken
```

#### Returns

> `CancellationToken`
> `isCancelled()`, `cancel(reason?)`, `getReason()`, `onCancel(callback)` 메서드를 제공하는 취소 토큰입니다.

이미 취소된 토큰에 `onCancel(callback)`을 등록하면 즉시 `callback(reason)`이 호출됩니다.

---

### buildCommandChain

`Module: Core`

대상 커맨드 노드까지의 루트-대상 경로([CommandNode](./types.md#commandnode) 배열)를 생성합니다.

```luau
Context.buildCommandChain ( target : CommandNode ) : { CommandNode }
```

#### Parameters

> `target : CommandNode`
> 경로를 계산할 대상 [CommandNode](./types.md#commandnode)입니다.

#### Returns

> `{ CommandNode }`
> 루트 커맨드가 첫 번째 원소, `target`이 마지막 원소인 배열입니다.

---

### new

`Module: Core`

주어진 초기화 옵션으로 [ExecutionContext](./types.md#executioncontext) 인스턴스를 생성합니다.

```luau
Context.new ( init : ContextInit ) : ExecutionContext
```

#### Parameters

> `init : ContextInit`
> 대상 커맨드, 파싱된 `args`/`options`, `adapter`, `cancellation` 등을 포함한 초기화 테이블입니다.

#### Returns

> `ExecutionContext`
> 핸들러 및 훅에서 사용하는 실행 컨텍스트 객체입니다.

---

## Executor Functions

### execute

`Module: Core`

루트 커맨드와 어댑터를 받아 내장 플래그 처리, 파싱·검증, 훅 실행, 에러 처리, 종료 코드 결정까지 전체 CLI 생명주기를 실행합니다.

```luau
Executor.execute ( root : CommandNode, adapter : RuntimeAdapter, options : ExecuteOptions? ) : ExecutionResult<{ [string]: unknown }, { [string]: unknown }>
```

#### Parameters

> `root : CommandNode`
> 실행할 루트 커맨드 노드입니다.

> `adapter : RuntimeAdapter`
> 인자 조회, 표준 입출력, 종료에 사용할 [RuntimeAdapter](./types.md#runtimeadapter) 인스턴스입니다.

> `options : ExecuteOptions?`
> `cancellation` 토큰 및 `autoExit`(기본값 `true`) 여부를 지정하는 [ExecuteOptions](./types.md#executeoptions) 테이블입니다.

#### Returns

> `ExecutionResult<{ [string]: unknown }, { [string]: unknown }>`
> 실행 성공 여부, 종료 코드, 파싱 결과, 에러 목록, 취소/조기종료/도움말/버전 표시 플래그를 담은 [ExecutionResult](./types.md#executionresult) 객체입니다.

`before` → `action` → `after` 순서로 실행되며, `before` 훅이 `false`를 반환하거나 `ctx.exit(code)`가 호출되면 조기 종료됩니다. 핸들러가 `{ await: (self) -> unknown }` 형태를 반환하면 자동으로 `:await()`를 호출해 완료를 대기합니다. 예외 발생 시 `target`에서 `root` 역순으로 `onError` 훅을 탐색합니다.

---

## HelpGenerator & Diagnostics Functions

### generateUsage / generateHelp / toMarkdown / toManPage / collectVisibleOptions / collectVisibleChildren

`Module: Core`

커맨드 노드의 사용법 문자열, 터미널 도움말, Markdown 문서, Unix Man Page 생성 및 표시 가능한 옵션/서브커맨드 수집을 수행합니다.

```luau
HelpGenerator.generateUsage ( cmd : CommandNode ) : string
HelpGenerator.generateHelp ( cmd : CommandNode, root : CommandNode? ) : string
HelpGenerator.toMarkdown ( root : CommandNode ) : string
HelpGenerator.toManPage ( root : CommandNode ) : string
HelpGenerator.collectVisibleOptions ( cmd : CommandNode ) : { StoredOption }
HelpGenerator.collectVisibleChildren ( cmd : CommandNode ) : { CommandNode }
```

`generateHelp`는 `customHelp`가 설정되어 있으면 해당 문자열을 반환하고, 아니면 헤더(루트 커맨드인 경우 버전 포함)·설명·Usage·그룹별 서브커맨드·인자·옵션(상속된 전역 옵션 및 `-h`/`-V` 포함)·예제·노트를 조합해 반환합니다.

---

### levenshtein / suggest / formatError / formatErrors

`Module: Core`

오타 유사도 계산 및 구조화된 에러([StructuredError](./types.md#structurederror)) 포맷팅을 수행합니다.

```luau
Diagnostics.levenshtein ( a : string, b : string ) : number
Diagnostics.suggest ( input : string, candidates : { string }, maxDistance : number? ) : string?
Diagnostics.formatError ( err : StructuredError, cmd : CommandNode, root : CommandNode? ) : string
Diagnostics.formatErrors ( errors : { StructuredError }, cmd : CommandNode, root : CommandNode? ) : string
```

`UnknownCommand` 및 `UnknownOption` 발생 시 `suggest`를 사용해 `"Did you mean '...'?"` 힌트와 Usage 안내를 출력합니다.

---

## Completion & ShellScripts Functions

### static / dynamic / file / directory

`Module: Core`

옵션이나 인자의 `complete` 필드에 전달할 [CompletionProvider](./types.md#completionprovider) 객체를 생성하는 헬퍼 함수입니다.

```luau
Completion.static ( values : { CompletionSuggestion } ) : CompletionProvider
Completion.dynamic ( resolve : CompletionCallback ) : CompletionProvider
Completion.file ( extensions : { string }? ) : CompletionProvider
Completion.directory ( ) : CompletionProvider
```

---

### analyze / complete

`Module: Core`

현재 입력 토큰과 커서 위치를 분석하여 [CompletionContext](./types.md#completioncontext) 또는 후보 목록([CompletionResult](./types.md#completionresult))을 반환합니다.

```luau
Completion.analyze ( target : CommandNode | HasAsNode, inputTokens : { string }, cursorIndex : number?, includeHidden : boolean? ) : CompletionContext
Completion.complete ( target : CommandNode | HasAsNode, inputTokens : { string }, options : CompletionOptions? ) : CompletionResult
```

---

### attach / generate / getInstructions / formatOutput

`Module: Core`

루트 커맨드에 자동완성 엔드포인트(`__complete`)와 셸 스크립트 생성 커맨드(`completion`)를 부착하거나, 셸별 완성 스크립트를 생성합니다.

```luau
ShellScripts.attach<TArgs, TOptions> ( root : Command<TArgs, TOptions> | Subcommand, options : AttachCompletionOptions? ) : Command<TArgs, TOptions> | Subcommand
ShellScripts.generate ( target : CommandNode | HasAsNode, shell : ShellType, options : ShellScriptOptions? ) : string
ShellScripts.getInstructions ( target : CommandNode | HasAsNode, shell : ShellType, options : ShellScriptOptions? ) : string
ShellScripts.formatOutput ( result : CompletionResult, includeDescriptions : boolean? ) : string
```

`ShellScripts.generate`는 `"bash"`, `"zsh"`, `"fish"`, `"powershell"`을 지원하며, 지원하지 않는 셸 이름이 전달되면 `error()`를 발생시킵니다.

