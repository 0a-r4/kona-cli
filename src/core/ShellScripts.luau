--!strict

local Types = require("./Types")
local Completion = require("./Completion")

type Command<TArgs, TOptions> = Types.Command<TArgs, TOptions>
type CommandNode = Types.CommandNode
type CompletionResult = Types.CompletionResult
type DefaultArgs = Types.DefaultArgs
type DefaultOptions = Types.DefaultOptions
type ExecutionContext = Types.ExecutionContext
type HasAsNode = Types.HasAsNode
type ShellScriptOptions = Types.ShellScriptOptions
type ShellType = Types.ShellType
type Subcommand = Types.Subcommand

export type AttachCompletionOptions = {
	completionCommand: string?,
	scriptCommand: string?,
	includeDescriptions: boolean?,
	hideScriptCommand: boolean?,
}

local ShellScripts = {}

local function resolveNode(target: CommandNode | HasAsNode): CommandNode
	local maybeWrapper = target :: HasAsNode
	if type(maybeWrapper.asNode) == "function" then
		return maybeWrapper.asNode()
	end
	return target :: CommandNode
end

local function sanitizeIdentifier(name: string): string
	local sanitized = string.gsub(name, "[^%w_]", "_")
	if sanitized == "" then
		return "cli"
	end
	return sanitized
end

local function resolveCommandName(target: CommandNode | HasAsNode, options: ShellScriptOptions?): string
	if options ~= nil and options.commandName ~= nil and options.commandName ~= "" then
		return options.commandName
	end
	return resolveNode(target):getName()
end

local function resolveCompletionCommand(options: ShellScriptOptions?): string
	if options ~= nil and options.completionCommand ~= nil and options.completionCommand ~= "" then
		return options.completionCommand
	end
	return "__complete"
end

function ShellScripts.formatOutput(result: CompletionResult, includeDescriptions: boolean?): string
	local lines: { string } = {}
	local withDesc = if includeDescriptions ~= nil then includeDescriptions else false

	for _, item in result.items do
		if withDesc and item.description ~= nil and item.description ~= "" then
			table.insert(lines, item.value .. "\t" .. item.description)
		else
			table.insert(lines, item.value)
		end
	end

	for _, hint in result.hints do
		table.insert(lines, "__hint:" .. hint)
	end

	if #lines == 0 then
		return ""
	end
	return table.concat(lines, "\n") .. "\n"
end

local function generateBash(cmdName: string, compCmd: string): string
	local fnName = "_" .. sanitizeIdentifier(cmdName) .. "_completions"
	local lines = {
		string.format("# bash completion for %s", cmdName),
		string.format("%s() {", fnName),
		"  local cur words",
		"  cur=\"${COMP_WORDS[COMP_CWORD]}\"",
		"  words=(\"${COMP_WORDS[@]:1:COMP_CWORD}\")",
		"  local output",
		string.format("  output=$(%s %s -- \"${words[@]}\" 2>/dev/null)", cmdName, compCmd),
		"  local candidates=()",
		"  local hint=\"\"",
		"  while IFS= read -r line; do",
		"    [ -z \"$line\" ] && continue",
		"    if [ \"$line\" = \"__hint:file\" ]; then",
		"      hint=\"file\"",
		"    elif [ \"$line\" = \"__hint:directory\" ]; then",
		"      hint=\"directory\"",
		"    else",
		"      candidates+=(\"${line%%$'\\t'*}\")",
		"    fi",
		"  done <<< \"$output\"",
		"  if [ ${#candidates[@]} -gt 0 ]; then",
		"    COMPREPLY=($(compgen -W \"${candidates[*]}\" -- \"$cur\"))",
		"  elif [ \"$hint\" = \"directory\" ]; then",
		"    COMPREPLY=($(compgen -d -- \"$cur\"))",
		"  elif [ \"$hint\" = \"file\" ]; then",
		"    COMPREPLY=($(compgen -f -- \"$cur\"))",
		"  fi",
		"}",
		string.format("complete -F %s %s", fnName, cmdName),
	}
	return table.concat(lines, "\n") .. "\n"
end

local function generateZsh(cmdName: string, compCmd: string): string
	local fnName = "_" .. sanitizeIdentifier(cmdName)
	local lines = {
		string.format("#compdef %s", cmdName),
		"",
		string.format("%s() {", fnName),
		"  local -a args completions",
		"  local line hint",
		"  args=(\"${words[@]:1:$((CURRENT - 1))}\")",
		"  while IFS= read -r line; do",
		"    [ -z \"$line\" ] && continue",
		"    if [[ \"$line\" == \"__hint:file\" ]]; then",
		"      hint=\"file\"",
		"    elif [[ \"$line\" == \"__hint:directory\" ]]; then",
		"      hint=\"directory\"",
		"    else",
		"      completions+=(\"${line%%$'\\t'*}\")",
		"    fi",
		string.format("  done < <(%s %s -- \"${args[@]}\" 2>/dev/null)", cmdName, compCmd),
		"  if (( ${#completions[@]} > 0 )); then",
		"    compadd -a completions",
		"  elif [[ \"$hint\" == \"directory\" ]]; then",
		"    _files -/",
		"  elif [[ \"$hint\" == \"file\" ]]; then",
		"    _files",
		"  fi",
		"}",
		"",
		string.format("compdef %s %s", fnName, cmdName),
	}
	return table.concat(lines, "\n") .. "\n"
end

local function generateFish(cmdName: string, compCmd: string): string
	local fnName = "__fish_" .. sanitizeIdentifier(cmdName) .. "_complete"
	local lines = {
		string.format("# fish completion for %s", cmdName),
		string.format("function %s", fnName),
		"  set -l tokens (commandline -opc)",
		"  set -l cur (commandline -ct)",
		"  set -l args $tokens[2..-1] $cur",
		string.format("  set -l lines (%s %s -- $args 2>/dev/null)", cmdName, compCmd),
		"  for line in $lines",
		"    if test \"$line\" = \"__hint:file\"",
		"      __fish_complete_path $cur",
		"    else if test \"$line\" = \"__hint:directory\"",
		"      __fish_complete_directories $cur",
		"    else",
		"      echo $line",
		"    end",
		"  end",
		"end",
		string.format("complete -c %s -f -a \"(%s)\"", cmdName, fnName),
	}
	return table.concat(lines, "\n") .. "\n"
end

local function generatePowerShell(cmdName: string, compCmd: string): string
	local lines = {
		string.format("# PowerShell completion for %s", cmdName),
		string.format("Register-ArgumentCompleter -Native -CommandName '%s' -ScriptBlock {", cmdName),
		"  param($wordToComplete, $commandAst, $cursorPosition)",
		"  $elements = $commandAst.CommandElements",
		"  $argsList = @()",
		"  for ($i = 1; $i -lt $elements.Count; $i++) {",
		"    $argsList += $elements[$i].Extent.Text",
		"  }",
		"  if ([string]::IsNullOrEmpty($wordToComplete)) {",
		"    $argsList += ''",
		"  }",
		string.format("  $output = & '%s' '%s' -- @argsList 2>$null", cmdName, compCmd),
		"  foreach ($line in $output) {",
		"    if ([string]::IsNullOrWhiteSpace($line)) { continue }",
		"    if ($line -eq '__hint:file' -or $line -eq '__hint:directory') { continue }",
		"    $parts = $line -split \"`t\", 2",
		"    $val = $parts[0]",
		"    $desc = if ($parts.Count -gt 1 -and -not [string]::IsNullOrWhiteSpace($parts[1])) { $parts[1] } else { $val }",
		"    [System.Management.Automation.CompletionResult]::new($val, $val, 'ParameterValue', $desc)",
		"  }",
		"}",
	}
	return table.concat(lines, "\n") .. "\n"
end

function ShellScripts.generate(
	target: CommandNode | HasAsNode,
	shell: ShellType,
	options: ShellScriptOptions?
): string
	local cmdName = resolveCommandName(target, options)
	local compCmd = resolveCompletionCommand(options)

	if shell == "bash" then
		return generateBash(cmdName, compCmd)
	elseif shell == "zsh" then
		return generateZsh(cmdName, compCmd)
	elseif shell == "fish" then
		return generateFish(cmdName, compCmd)
	elseif shell == "powershell" then
		return generatePowerShell(cmdName, compCmd)
	else
		error(string.format("Unsupported shell '%s'. Expected bash, zsh, fish, or powershell.", tostring(shell)))
	end
end

function ShellScripts.getInstructions(
	target: CommandNode | HasAsNode,
	shell: ShellType,
	options: ShellScriptOptions?
): string
	local cmdName = resolveCommandName(target, options)
	if shell == "bash" then
		return table.concat({
			"# Add to ~/.bashrc (or ~/.bash_profile):",
			string.format("source <(%s completion bash)", cmdName),
		}, "\n") .. "\n"
	elseif shell == "zsh" then
		return table.concat({
			"# Add to ~/.zshrc (after compinit):",
			string.format("source <(%s completion zsh)", cmdName),
			"# Or write to a directory in $fpath:",
			string.format("%s completion zsh > \"${fpath[1]}/_%s\"", cmdName, cmdName),
		}, "\n") .. "\n"
	elseif shell == "fish" then
		return table.concat({
			"# Save to Fish completions directory:",
			string.format("%s completion fish > ~/.config/fish/completions/%s.fish", cmdName, cmdName),
		}, "\n") .. "\n"
	elseif shell == "powershell" then
		return table.concat({
			"# Add to your PowerShell $PROFILE:",
			string.format("%s completion powershell | Out-String | Invoke-Expression", cmdName),
		}, "\n") .. "\n"
	else
		error(string.format("Unsupported shell '%s'. Expected bash, zsh, fish, or powershell.", tostring(shell)))
	end
end

function ShellScripts.attach<TArgs, TOptions>(
	root: Command<TArgs, TOptions> | Subcommand,
	options: AttachCompletionOptions?
): Command<TArgs, TOptions> | Subcommand
	local opts: AttachCompletionOptions = options or {}
	local compCmdName = if opts.completionCommand ~= nil and opts.completionCommand ~= ""
		then opts.completionCommand
		else "__complete"
	local scriptCmdName = if opts.scriptCommand ~= nil and opts.scriptCommand ~= ""
		then opts.scriptCommand
		else "completion"
	local withDesc = if opts.includeDescriptions ~= nil then opts.includeDescriptions else false
	local hideScriptCmd = if opts.hideScriptCommand ~= nil then opts.hideScriptCommand else false

	local rootAny = root :: Subcommand
	local rootNode = rootAny.asNode()

	rootAny:addCommand(compCmdName, function(sub: Subcommand)
		sub
			:hidden(true)
			:description("Internal dynamic shell completion endpoint")
			:argument("words", {
				type = "string",
				required = false,
				variadic = true,
				description = "Words on the command line up to cursor",
			})
			:action(function(args: DefaultArgs, _opts: DefaultOptions, ctx: ExecutionContext)
				local tokens: { string } = {}
				local argWords = args["words"]
				if type(argWords) == "table" then
					for _, w in argWords :: { unknown } do
						table.insert(tokens, tostring(w))
					end
				end
				for _, p in ctx.passthrough do
					table.insert(tokens, p)
				end
				local result = Completion.complete(rootNode, tokens)
				ctx.adapter.writeStdout(ShellScripts.formatOutput(result, withDesc))
			end)
	end)

	rootAny:addCommand(scriptCmdName, function(sub: Subcommand)
		sub
			:hidden(hideScriptCmd)
			:description("Generate shell completion script")
			:argument("shell", {
				type = "string",
				required = true,
				choices = { "bash", "zsh", "fish", "powershell" },
				description = "Target shell (bash, zsh, fish, powershell)",
			})
			:option("instructions", {
				type = "boolean",
				short = "i",
				default = false,
				description = "Print shell registration instructions instead of the script",
			})
			:action(function(args: DefaultArgs, cmdOpts: DefaultOptions, ctx: ExecutionContext)
				local shell = tostring(args["shell"]) :: ShellType
				local scriptOpts: ShellScriptOptions = {
					commandName = rootNode:getName(),
					completionCommand = compCmdName,
					includeDescriptions = withDesc,
				}
				if cmdOpts["instructions"] == true then
					ctx.adapter.writeStdout(ShellScripts.getInstructions(rootNode, shell, scriptOpts))
				else
					ctx.adapter.writeStdout(ShellScripts.generate(rootNode, shell, scriptOpts))
				end
			end)
	end)

	return root
end

return table.freeze(ShellScripts)
