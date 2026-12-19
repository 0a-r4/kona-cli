---
order: 1
---

# Command

CLI 명령어 트리를 정의하고 인자, 옵션, 서브커맨드, 실행 핸들러 및 생명주기 훅을 등록하는 빌더 클래스입니다.  
저수준 파싱/검증 모듈인 `Tokenizer`, `Parser`, `Validator` 명세도 함께 포함합니다.

## Constructors & Static Functions

### new

기본 딕셔너리 타입([DefaultArgs](./types.md#defaultargs), [DefaultOptions](./types.md#defaultoptions))을 사용하는 새 [Command](./command.md) 인스턴스를 생성합니다.

```luau
Command.new ( name : string ) : Command<DefaultArgs, DefaultOptions>
```

#### Parameters

> `name : string`
> 커맨드 이름입니다. 빈 문자열이거나 문자열이 아니면 `error()`를 발생시킵니다.

#### Returns

> `Command<DefaultArgs, DefaultOptions>`
> 체이닝 메서드를 제공하는 새 커맨드 빌더 인스턴스입니다.

---

### typed

`Module: Core`

제네릭 타입 위트니스를 통해 `TArgs`와 `TOptions`를 정적으로 바인딩한 [Command](./command.md) 인스턴스를 생성합니다.

```luau
Command.typed<TArgs, TOptions> ( name : string, _typeWitness : ((args: TArgs, options: TOptions) -> ())? ) : Command<TArgs, TOptions>
```

#### Parameters

> `name : string`
> 커맨드 이름입니다.

> `_typeWitness : ((args: TArgs, options: TOptions) -> ())?`
> Luau 타입 추론기가 `TArgs` 및 `TOptions`를 추론할 수 있도록 전달하는 선택적 더미 콜백입니다. 런타임에는 호출되지 않습니다.

#### Returns

> `Command<TArgs, TOptions>`
> `:action()`, `:parse()`, `:run()`에서 `TArgs`와 `TOptions`가 자동 추론되는 커맨드 인스턴스입니다.

---

### setDefaultAdapterFactory

`Module: Core`

`Command:run()` 호출 시 어댑터 인자를 생략했을 때 사용할 기본 [RuntimeAdapter](./types.md#runtimeadapter) 생성 함수를 등록합니다.

```luau
Command.setDefaultAdapterFactory ( factory : () -> RuntimeAdapter ) : ()
```

#### Parameters

> `factory : () -> RuntimeAdapter`
> 기본 어댑터 인스턴스를 반환하는 팩토리 함수입니다.

#### Returns

> `()`
> 반환값이 없습니다.

`require("@kona")` 진입점 로드 시 `LuteAdapter.new`가 기본값으로 등록됩니다.

---

## Metadata & Documentation Methods

### name / description / alias / default / hidden / group / version / example / note / customHelp

`Module: Core`

커맨드의 메타데이터와 도움말 문서를 설정하고 자기 자신(`self`)을 반환합니다.

```luau
Command:name ( name : string ) : Command<TArgs, TOptions>
Command:description ( desc : string ) : Command<TArgs, TOptions>
Command:alias ( ... : string ) : Command<TArgs, TOptions>
Command:default ( isDefault : boolean? ) : Command<TArgs, TOptions>
Command:hidden ( isHidden : boolean? ) : Command<TArgs, TOptions>
Command:group ( groupName : string ) : Command<TArgs, TOptions>
Command:version ( ver : string ) : Command<TArgs, TOptions>
Command:example ( commandText : string, description : string? ) : Command<TArgs, TOptions>
Command:note ( noteText : string ) : Command<TArgs, TOptions>
Command:customHelp ( helpText : string ) : Command<TArgs, TOptions>
```

`name()`에 빈 문자열이나 문자열이 아닌 값을 전달하면 `error()`를 발생시킵니다. `alias()`에 빈 문자열이나 부모 커맨드에 이미 존재하는 별칭을 전달하면 `error()`를 발생시킵니다. `default(true)`는 동일 부모 아래 하나의 서브커맨드에만 설정할 수 있으며 중복 시 `error()`가 발생합니다. `default()` 및 `hidden()`의 인자를 생략하면 `true`로 간주됩니다.

---

## Hierarchy Methods

### subcommand

`Module: Core`

이미 생성된 [CommandNode](./types.md#commandnode) 또는 [HasAsNode](./types.md#hasasnode) 객체를 현재 커맨드의 하위 커맨드로 부착합니다.

```luau
Command:subcommand ( child : CommandNode | HasAsNode ) : Command<TArgs, TOptions>
```

#### Parameters

> `child : CommandNode | HasAsNode`
> 부착할 자식 커맨드 또는 `Command` 인스턴스입니다.

#### Returns

> `Command<TArgs, TOptions>`
> 체이닝을 위해 부모 `self`를 반환합니다.

이름이나 별칭이 부모의 기존 서브커맨드와 충돌하거나, 이미 `default` 서브커맨드가 있는데 또 `default` 자식을 추가하면 `error()`가 발생합니다.

---

### command

`Module: Core`

새 서브커맨드를 생성하여 현재 커맨드에 부착하고, 생성된 [Subcommand](./command.md) 빌더를 반환합니다.

```luau
Command:command ( name : string ) : Subcommand
```

#### Parameters

> `name : string`
> 생성할 서브커맨드 이름입니다.

#### Returns

> `Subcommand`
> 새로 생성된 자식 커맨드 빌더입니다.

---

### addCommand

`Module: Core`

콜백 함수 내에서 서브커맨드를 구성해 부착하고 부모 커맨드(`self`)를 그대로 반환합니다.

```luau
Command:addCommand ( name : string, configure : (sub: Subcommand) -> () ) : Command<TArgs, TOptions>
```

#### Parameters

> `name : string`
> 생성할 서브커맨드 이름입니다.

> `configure : (sub: Subcommand) -> ()`
> 생성된 서브커맨드를 구성할 콜백 함수입니다.

#### Returns

> `Command<TArgs, TOptions>`
> 체이닝을 위해 부모 `self`를 반환합니다.

---

## Argument & Option Methods

### argument

`Module: Core`

커맨드에 위치 인자(Positional Argument)를 등록하고 [Command](./command.md) 인스턴스를 반환합니다.

```luau
Command:argument ( name : string, config : AnyArgumentConfig ) : Command<TArgs, TOptions>
```

#### Parameters

> `name : string`
> 인자 이름입니다. 빈 문자열이거나 이미 등록된 인자 이름이면 `error()`를 발생시킵니다.

> `config : AnyArgumentConfig`
> 타입, 필수 여부, 가변 여부, 기본값, 검증 규칙을 지정하는 [ArgumentConfig](./types.md#argumentconfig) 테이블입니다.

#### Returns

> `Command<TArgs, TOptions>`
> 체이닝을 위해 `self`를 반환합니다.

가변 인자(`variadic = true`) 뒤에 다른 인자를 등록하거나, 선택 인자(`required = false`) 뒤에 필수 인자(`required = true`)를 등록하면 `error()`를 발생시킵니다.

---

### option

`Module: Core`

커맨드에 이름 기반 옵션(플래그 및 값 옵션)을 등록하고 [Command](./command.md) 인스턴스를 반환합니다.

```luau
Command:option ( name : string, config : AnyOptionConfig ) : Command<TArgs, TOptions>
```

#### Parameters

> `name : string`
> 옵션의 긴 이름(`--<name>`)입니다. 중복 등록 시 `error()`를 발생시킵니다.

> `config : AnyOptionConfig`
> 타입, 단축 이름, 환경 변수 폴백, 제약 조건(`requires`, `conflicts`) 등을 지정하는 [OptionConfig](./types.md#optionconfig) 테이블입니다.

#### Returns

> `Command<TArgs, TOptions>`
> 체이닝을 위해 `self`를 반환합니다.

`short`는 정확히 1글자여야 하며 중복 시 `error()`가 발생합니다. `negatable`은 `type == "boolean"`일 때 기본 `true`, 그 외에는 `false`입니다.

---

## Handler, Lifecycle & Execution Methods

### action / before / after / onError

`Module: Core`

실행 핸들러와 생명주기 훅을 등록하고 `self`를 반환합니다.

```luau
Command:action ( handler : (args: TArgs, options: TOptions, ctx: ExecutionContext) -> () ) : Command<TArgs, TOptions>
Command:before ( hook : BeforeHook ) : Command<TArgs, TOptions>
Command:after ( hook : AfterHook ) : Command<TArgs, TOptions>
Command:onError ( hook : ErrorHook ) : Command<TArgs, TOptions>
```

---

### parse

`Module: Core`

실행 핸들러를 호출하지 않고 원시 인자 배열을 토크나이징, 파싱 및 검증하여 [ParseResult](./types.md#parseresult)를 반환합니다.

```luau
Command:parse ( rawArgs : { string }, env : EnvSource? ) : ParseResult<TArgs, TOptions>
```

#### Parameters

> `rawArgs : { string }`
> 파싱할 CLI 인자 문자열 배열입니다.

> `env : EnvSource?`
> `env` 폴백 옵션 조회에 사용할 환경 변수 테이블 또는 조회 함수입니다.

#### Returns

> `ParseResult<TArgs, TOptions>`
> 매칭된 커맨드, 변환된 `args`/`options`, `passthrough`, 에러 목록을 포함한 [ParseResult](./types.md#parseresult)입니다.

---

### run

`Module: Core`

어댑터 또는 원시 인자 배열을 받아 CLI를 실행하고 [ExecutionResult](./types.md#executionresult)를 반환합니다.

```luau
Command:run ( adapterOrArgs : (RuntimeAdapter | { string })?, envOrOptions : (EnvSource | ExecuteOptions)? ) : ExecutionResult<TArgs, TOptions>
```

#### Parameters

> `adapterOrArgs : (RuntimeAdapter | { string })?`
> [RuntimeAdapter](./types.md#runtimeadapter) 인스턴스 또는 원시 인자 배열입니다. 생략 시 기본 어댑터 팩토리를 사용합니다.

> `envOrOptions : (EnvSource | ExecuteOptions)?`
> 어댑터 모드에서는 [ExecuteOptions](./types.md#executeoptions)를, 인자 배열 모드에서는 [EnvSource](./types.md#envsource)를 전달합니다.

#### Returns

> `ExecutionResult<TArgs, TOptions>`
> 실행 결과 및 종료 코드를 담은 [ExecutionResult](./types.md#executionresult)입니다.

어댑터가 전달되거나 생략되어 기본 어댑터 팩토리가 사용되면 `Executor.execute`를 통해 전체 생명주기(내장 `--help`/`--version`, 훅, 에러 파이프라인)를 실행합니다.

---

## Introspection Methods

`Command` 및 `Subcommand` 인스턴스는 [CommandNode](./types.md#commandnode)와 호환되는 조회 메서드(`getName`, `getDescription`, `getAliases`, `isDefault`, `isHidden`, `getGroup`, `getVersion`, `getExamples`, `getNotes`, `getCustomHelp`, `getMetadata`, `getParent`, `getChildren`, `getSubcommand`, `getOptions`, `getGlobalOptions`, `getArguments`, `getPath`, `hasAction`, `invokeAction`, `getBeforeHooks`, `getAfterHooks`, `getErrorHooks`)와 내부 `CommandNode`를 반환하는 `asNode()`를 제공합니다.

---

## Low-Level Parsing Modules

### Tokenizer.tokenize / Parser.parse / Validator.validate

`Module: Core`

저수준 토크나이징, 파싱, 유효성 검증 함수입니다.

```luau
Tokenizer.tokenize ( rawArgs : { string } ) : { Token }
Parser.parse ( root : CommandNode, rawArgs : { string }, env : EnvSource? ) : ParseResult<{ [string]: unknown }, { [string]: unknown }>
Validator.validate ( input : ValidatorInput ) : ValidatorOutput
```

