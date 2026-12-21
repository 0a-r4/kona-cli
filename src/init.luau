--!strict

local RuntimeAdapter = require("@self/adapters/RuntimeAdapter")
local MockAdapter = require("@self/adapters/MockAdapter")
local LuteAdapter = require("@self/adapters/LuteAdapter")

local Types = require("@self/core/Types")
local Schema = require("@self/core/Schema")
local Command = require("@self/core/Command")
local Tokenizer = require("@self/core/Tokenizer")
local Parser = require("@self/core/Parser")
local Validator = require("@self/core/Validator")
local Context = require("@self/core/Context")
local Executor = require("@self/core/Executor")
local HelpGenerator = require("@self/core/HelpGenerator")
local Diagnostics = require("@self/core/Diagnostics")
local Completion = require("@self/core/Completion")
local ShellScripts = require("@self/core/ShellScripts")

local Style = require("@self/tui/Style")
local Components = require("@self/tui/Components")
local Terminal = require("@self/tui/Terminal")
local Progress = require("@self/tui/Progress")
local Prompts = require("@self/tui/Prompts")
local Select = require("@self/tui/Select")

Command.setDefaultAdapterFactory(function(): RuntimeAdapter.RuntimeAdapter
	return LuteAdapter.new()
end)

export type RuntimeName = RuntimeAdapter.RuntimeName
export type CapabilityName = RuntimeAdapter.CapabilityName
export type RuntimeCapabilities = RuntimeAdapter.RuntimeCapabilities
export type PartialCapabilities = RuntimeAdapter.PartialCapabilities
export type TerminalSize = RuntimeAdapter.TerminalSize
export type RuntimeAdapter = RuntimeAdapter.RuntimeAdapter

export type MockAdapterOptions = MockAdapter.MockAdapterOptions
export type MockAdapter = MockAdapter.MockAdapter

export type LuteAdapterOptions = LuteAdapter.LuteAdapterOptions

export type ValueType = Types.ValueType
export type CustomParser<T> = Types.CustomParser<T>
export type ValidatorFn<T> = Types.ValidatorFn<T>
export type EnvSource = Types.EnvSource
export type OptionConfig<T> = Types.OptionConfig<T>
export type ArgumentConfig<T> = Types.ArgumentConfig<T>
export type StoredOption = Types.StoredOption
export type StoredArgument = Types.StoredArgument
export type ErrorKind = Types.ErrorKind
export type StructuredError = Types.StructuredError
export type ParseError = Types.ParseError
export type ValidationError = Types.ValidationError
export type TokenKind = Types.TokenKind
export type Token = Types.Token
export type CommandExample = Types.CommandExample
export type CommandMetadata = Types.CommandMetadata
export type CancellationToken = Types.CancellationToken
export type ActionContext = Types.ActionContext
export type ExecutionContext = Types.ExecutionContext
export type BeforeHook = Types.BeforeHook
export type AfterHook = Types.AfterHook
export type ErrorHook = Types.ErrorHook
export type ExecuteOptions = Types.ExecuteOptions
export type ExecutionResult<TArgs, TOptions> = Types.ExecutionResult<TArgs, TOptions>
export type CommandNode = Types.CommandNode
export type ParseResult<TArgs, TOptions> = Types.ParseResult<TArgs, TOptions>
export type DefaultArgs = Types.DefaultArgs
export type DefaultOptions = Types.DefaultOptions
export type HasAsNode = Types.HasAsNode
export type SchemaField<T> = Types.SchemaField<T>
export type CommandConfig<TArgs, TOpts> = Types.CommandConfig<TArgs, TOpts>
export type Subcommand = Types.Subcommand
export type Command<TArgs, TOptions> = Types.Command<TArgs, TOptions>
export type CompletionKind = Types.CompletionKind
export type CompletionHint = Types.CompletionHint
export type CompletionItem = Types.CompletionItem
export type CompletionSuggestion = Types.CompletionSuggestion
export type CompletionContext = Types.CompletionContext
export type CompletionCallback = Types.CompletionCallback
export type CompletionProvider = Types.CompletionProvider
export type CompletionOptions = Types.CompletionOptions
export type CompletionResult = Types.CompletionResult
export type ShellType = Types.ShellType
export type ShellScriptOptions = Types.ShellScriptOptions
export type AttachCompletionOptions = ShellScripts.AttachCompletionOptions

export type ColorLevel = Style.ColorLevel
export type StyleName = Style.StyleName
export type StyleChain = Style.StyleChain
export type ThemeRole = Style.ThemeRole
export type ThemePreset = Style.ThemePreset
export type PartialThemePreset = Style.PartialThemePreset
export type Styler = Style.Styler
export type StylerOptions = Style.StylerOptions

export type Alignment = Components.Alignment
export type BorderStyle = Components.BorderStyle
export type BadgeVariant = Components.BadgeVariant
export type TableOptions = Components.TableOptions
export type PanelOptions = Components.PanelOptions
export type DividerOptions = Components.DividerOptions
export type ListOptions = Components.ListOptions
export type TreeNode = Components.TreeNode
export type TreeOptions = Components.TreeOptions
export type BadgeOptions = Components.BadgeOptions

export type OutputStream = Terminal.OutputStream
export type ResizeListener = Terminal.ResizeListener
export type TerminalOptions = Terminal.TerminalOptions
export type Terminal = Terminal.Terminal

export type SpinnerPreset = Progress.SpinnerPreset
export type SpinnerOptions = Progress.SpinnerOptions
export type Spinner = Progress.Spinner
export type ProgressBarOptions = Progress.ProgressBarOptions
export type ProgressBar = Progress.ProgressBar
export type TaskState = Progress.TaskState
export type TaskEntry = Progress.TaskEntry
export type TaskStatusOptions = Progress.TaskStatusOptions
export type TaskStatus = Progress.TaskStatus
export type MultiStepOptions = Progress.MultiStepOptions
export type MultiStepProgress = Progress.MultiStepProgress

export type PromptResult<T> = Prompts.PromptResult<T>
export type TextPromptOptions = Prompts.TextPromptOptions
export type PasswordPromptOptions = Prompts.PasswordPromptOptions
export type ConfirmPromptOptions = Prompts.ConfirmPromptOptions
export type NumberPromptOptions = Prompts.NumberPromptOptions

export type SelectOption<T> = Select.SelectOption<T>
export type SelectPromptOptions<T> = Select.SelectPromptOptions<T>
export type MultiSelectPromptOptions<T> = Select.MultiSelectPromptOptions<T>
export type AutocompletePromptOptions<T> = Select.AutocompletePromptOptions<T>

local Kona = {}

Kona.RuntimeAdapter = RuntimeAdapter
Kona.MockAdapter = MockAdapter
Kona.LuteAdapter = LuteAdapter

Kona.Types = Types
Kona.Schema = Schema
Kona.Command = Command
Kona.string = Schema.string
Kona.number = Schema.number
Kona.boolean = Schema.boolean
Kona.array = Schema.array
Kona.custom = Schema.custom
Kona.Tokenizer = Tokenizer
Kona.Parser = Parser
Kona.Validator = Validator
Kona.Context = Context
Kona.Executor = Executor
Kona.HelpGenerator = HelpGenerator
Kona.Diagnostics = Diagnostics
Kona.Completion = Completion
Kona.ShellScripts = ShellScripts

Kona.Style = Style
Kona.Components = Components
Kona.Terminal = Terminal
Kona.Progress = Progress
Kona.Prompts = Prompts
Kona.Select = Select

return table.freeze(Kona)
