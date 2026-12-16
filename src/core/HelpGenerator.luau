--!strict

local Types = require("./Types")

type CommandExample = Types.CommandExample
type CommandNode = Types.CommandNode
type StoredArgument = Types.StoredArgument
type StoredOption = Types.StoredOption

local HelpGenerator = {}

local function getRootCommand(cmd: CommandNode): CommandNode
	local curr = cmd
	local parent = curr:getParent()
	while parent ~= nil do
		curr = parent
		parent = curr:getParent()
	end
	return curr
end

local function findEffectiveVersion(cmd: CommandNode, root: CommandNode?): string?
	local ver = cmd:getVersion()
	if ver ~= nil then
		return ver
	end
	local r = root or getRootCommand(cmd)
	return r:getVersion()
end

function HelpGenerator.collectVisibleOptions(cmd: CommandNode): { StoredOption }
	local list: { StoredOption } = {}
	local byName: { [string]: number } = {}

	local ancestors: { CommandNode } = {}
	local parent = cmd:getParent()
	while parent ~= nil do
		table.insert(ancestors, 1, parent)
		parent = parent:getParent()
	end

	local function addOption(opt: StoredOption)
		if opt.hidden then
			return
		end
		local existingIdx = byName[opt.name]
		if existingIdx ~= nil then
			list[existingIdx] = opt
		else
			table.insert(list, opt)
			byName[opt.name] = #list
		end
	end

	for _, ancestor in ancestors do
		for _, opt in ancestor:getGlobalOptions() do
			addOption(opt)
		end
	end

	for _, opt in cmd:getOptions() do
		addOption(opt)
	end

	table.sort(list, function(a: StoredOption, b: StoredOption): boolean
		return a.name < b.name
	end)

	return list
end

function HelpGenerator.collectVisibleChildren(cmd: CommandNode): { CommandNode }
	local list: { CommandNode } = {}
	for _, child in cmd:getChildren() do
		if not child:isHidden() then
			table.insert(list, child)
		end
	end
	table.sort(list, function(a: CommandNode, b: CommandNode): boolean
		return a:getName() < b:getName()
	end)
	return list
end

local function formatArgumentSyntax(arg: StoredArgument): string
	local suffix = if arg.variadic then "..." else ""
	if arg.required then
		return "<" .. arg.name .. suffix .. ">"
	else
		return "[" .. arg.name .. suffix .. "]"
	end
end

function HelpGenerator.generateUsage(cmd: CommandNode): string
	local pathStr = table.concat(cmd:getPath(), " ")
	local parts: { string } = { pathStr }

	local visibleChildren = HelpGenerator.collectVisibleChildren(cmd)
	if #visibleChildren > 0 then
		table.insert(parts, "[COMMAND]")
	end

	table.insert(parts, "[OPTIONS]")

	for _, arg in cmd:getArguments() do
		table.insert(parts, formatArgumentSyntax(arg))
	end

	return table.concat(parts, " ")
end

local function padRight(text: string, width: number): string
	if #text >= width then
		return text
	end
	return text .. string.rep(" ", width - #text)
end

local function formatOptionFlag(opt: StoredOption): string
	local flag = ""
	if opt.short ~= nil then
		flag = "-" .. opt.short .. ", --" .. opt.name
	else
		flag = "    --" .. opt.name
	end
	if opt.type ~= "boolean" then
		flag = flag .. " <" .. opt.type .. ">"
	elseif opt.negatable then
		flag = flag .. " / --no-" .. opt.name
	end
	return flag
end

local function formatChoices(choices: { unknown }): string
	local strs: { string } = {}
	for _, c in choices do
		table.insert(strs, tostring(c))
	end
	return table.concat(strs, ", ")
end

local function buildOptionMetaSuffix(opt: StoredOption): string
	local meta: { string } = {}
	if opt.required then
		table.insert(meta, "required")
	end
	if opt.default ~= nil then
		table.insert(meta, "default: " .. tostring(opt.default))
	end
	if opt.env ~= nil then
		table.insert(meta, "env: " .. opt.env)
	end
	if opt.choices ~= nil and #opt.choices > 0 then
		table.insert(meta, "choices: " .. formatChoices(opt.choices))
	end
	if opt.min ~= nil or opt.max ~= nil then
		local rangeStr = (if opt.min ~= nil then tostring(opt.min) else "")
			.. ".."
			.. (if opt.max ~= nil then tostring(opt.max) else "")
		table.insert(meta, "range: " .. rangeStr)
	end
	if #meta == 0 then
		return ""
	end
	return " (" .. table.concat(meta, ", ") .. ")"
end

local function buildArgumentMetaSuffix(arg: StoredArgument): string
	local meta: { string } = {}
	if arg.required then
		table.insert(meta, "required")
	else
		table.insert(meta, "optional")
	end
	if arg.default ~= nil then
		table.insert(meta, "default: " .. tostring(arg.default))
	end
	if arg.choices ~= nil and #arg.choices > 0 then
		table.insert(meta, "choices: " .. formatChoices(arg.choices))
	end
	return " (" .. table.concat(meta, ", ") .. ")"
end

local function formatCommandLabel(cmd: CommandNode): string
	local label = cmd:getName()
	local aliases = cmd:getAliases()
	if #aliases > 0 then
		label = label .. ", " .. table.concat(aliases, ", ")
	end
	if cmd:isDefault() then
		label = label .. " [default]"
	end
	return label
end

function HelpGenerator.generateHelp(cmd: CommandNode, root: CommandNode?): string
	local custom = cmd:getCustomHelp()
	if custom ~= nil then
		return custom
	end

	local lines: { string } = {}
	local ver = findEffectiveVersion(cmd, root)
	local header = table.concat(cmd:getPath(), " ")
	if ver ~= nil and cmd:getParent() == nil then
		header = header .. " v" .. ver
	end
	table.insert(lines, header)

	local desc = cmd:getDescription()
	if desc ~= nil and desc ~= "" then
		table.insert(lines, desc)
	end

	table.insert(lines, "")
	table.insert(lines, "Usage:")
	table.insert(lines, "  " .. HelpGenerator.generateUsage(cmd))

	-- Commands
	local visibleChildren = HelpGenerator.collectVisibleChildren(cmd)
	if #visibleChildren > 0 then
		local ungrouped: { CommandNode } = {}
		local groupOrder: { string } = {}
		local grouped: { [string]: { CommandNode } } = {}

		local maxCmdWidth = 0
		for _, child in visibleChildren do
			local label = formatCommandLabel(child)
			if #label > maxCmdWidth then
				maxCmdWidth = #label
			end
			local grp = child:getGroup()
			if grp ~= nil and grp ~= "" then
				if grouped[grp] == nil then
					grouped[grp] = {}
					table.insert(groupOrder, grp)
				end
				table.insert(grouped[grp], child)
			else
				table.insert(ungrouped, child)
			end
		end
		table.sort(groupOrder)

		local colWidth = math.max(maxCmdWidth + 2, 16)

		if #ungrouped > 0 then
			table.insert(lines, "")
			table.insert(lines, "Commands:")
			for _, child in ungrouped do
				local label = formatCommandLabel(child)
				local childDesc = child:getDescription() or ""
				table.insert(lines, "  " .. padRight(label, colWidth) .. childDesc)
			end
		end

		for _, grp in groupOrder do
			table.insert(lines, "")
			table.insert(lines, grp .. ":")
			for _, child in grouped[grp] do
				local label = formatCommandLabel(child)
				local childDesc = child:getDescription() or ""
				table.insert(lines, "  " .. padRight(label, colWidth) .. childDesc)
			end
		end
	end

	-- Arguments
	local args = cmd:getArguments()
	if #args > 0 then
		table.insert(lines, "")
		table.insert(lines, "Arguments:")
		local maxArgWidth = 0
		for _, arg in args do
			local syn = formatArgumentSyntax(arg)
			if #syn > maxArgWidth then
				maxArgWidth = #syn
			end
		end
		local colWidth = math.max(maxArgWidth + 2, 16)
		for _, arg in args do
			local syn = formatArgumentSyntax(arg)
			local argDesc = (arg.description or "") .. buildArgumentMetaSuffix(arg)
			table.insert(lines, "  " .. padRight(syn, colWidth) .. argDesc)
		end
	end

	-- Options
	local visibleOptions = HelpGenerator.collectVisibleOptions(cmd)
	local optionRows: { { flag: string, desc: string } } = {}
	local hasHelpOpt = false
	local hasVersionOpt = false

	for _, opt in visibleOptions do
		if opt.name == "help" then
			hasHelpOpt = true
		elseif opt.name == "version" then
			hasVersionOpt = true
		end
		table.insert(optionRows, {
			flag = formatOptionFlag(opt),
			desc = (opt.description or "") .. buildOptionMetaSuffix(opt),
		})
	end

	if not hasHelpOpt then
		table.insert(optionRows, {
			flag = "-h, --help",
			desc = "Show help information",
		})
	end
	if ver ~= nil and not hasVersionOpt then
		table.insert(optionRows, {
			flag = "-V, --version",
			desc = "Show version information",
		})
	end

	if #optionRows > 0 then
		table.insert(lines, "")
		table.insert(lines, "Options:")
		local maxOptWidth = 0
		for _, row in optionRows do
			if #row.flag > maxOptWidth then
				maxOptWidth = #row.flag
			end
		end
		local colWidth = math.max(maxOptWidth + 2, 20)
		for _, row in optionRows do
			table.insert(lines, "  " .. padRight(row.flag, colWidth) .. row.desc)
		end
	end

	-- Examples
	local examples = cmd:getExamples()
	if #examples > 0 then
		table.insert(lines, "")
		table.insert(lines, "Examples:")
		for _, ex: CommandExample in examples do
			if ex.description ~= nil and ex.description ~= "" then
				table.insert(lines, "  $ " .. ex.command .. "  # " .. ex.description)
			else
				table.insert(lines, "  $ " .. ex.command)
			end
		end
	end

	-- Notes
	local notes = cmd:getNotes()
	if #notes > 0 then
		table.insert(lines, "")
		table.insert(lines, "Notes:")
		for _, n in notes do
			table.insert(lines, "  " .. n)
		end
	end

	return table.concat(lines, "\n") .. "\n"
end

local function appendMarkdownCommand(lines: { string }, cmd: CommandNode, headingLevel: number, root: CommandNode)
	local hashes = string.rep("#", headingLevel)
	local pathStr = table.concat(cmd:getPath(), " ")
	local ver = if cmd == root then findEffectiveVersion(cmd, root) else cmd:getVersion()
	if ver ~= nil then
		table.insert(lines, hashes .. " " .. pathStr .. " (v" .. ver .. ")")
	else
		table.insert(lines, hashes .. " " .. pathStr)
	end
	table.insert(lines, "")

	local desc = cmd:getDescription()
	if desc ~= nil and desc ~= "" then
		table.insert(lines, desc)
		table.insert(lines, "")
	end

	table.insert(lines, "**Usage:** `" .. HelpGenerator.generateUsage(cmd) .. "`")
	table.insert(lines, "")

	local args = cmd:getArguments()
	if #args > 0 then
		table.insert(lines, "**Arguments:**")
		table.insert(lines, "")
		for _, arg in args do
			local syn = formatArgumentSyntax(arg)
			local argDesc = (arg.description or "") .. buildArgumentMetaSuffix(arg)
			table.insert(lines, "- `" .. syn .. "`: " .. argDesc)
		end
		table.insert(lines, "")
	end

	local visibleOptions = HelpGenerator.collectVisibleOptions(cmd)
	if #visibleOptions > 0 or cmd == root then
		table.insert(lines, "**Options:**")
		table.insert(lines, "")
		for _, opt in visibleOptions do
			local flag = formatOptionFlag(opt)
			local optDesc = (opt.description or "") .. buildOptionMetaSuffix(opt)
			table.insert(lines, "- `" .. flag .. "`: " .. optDesc)
		end
		table.insert(lines, "- `-h, --help`: Show help information")
		if ver ~= nil then
			table.insert(lines, "- `-V, --version`: Show version information")
		end
		table.insert(lines, "")
	end

	local examples = cmd:getExamples()
	if #examples > 0 then
		table.insert(lines, "**Examples:**")
		table.insert(lines, "")
		table.insert(lines, "```sh")
		for _, ex in examples do
			if ex.description ~= nil and ex.description ~= "" then
				table.insert(lines, "# " .. ex.description)
			end
			table.insert(lines, ex.command)
		end
		table.insert(lines, "```")
		table.insert(lines, "")
	end

	local notes = cmd:getNotes()
	if #notes > 0 then
		table.insert(lines, "**Notes:**")
		table.insert(lines, "")
		for _, n in notes do
			table.insert(lines, "- " .. n)
		end
		table.insert(lines, "")
	end

	local children = HelpGenerator.collectVisibleChildren(cmd)
	for _, child in children do
		appendMarkdownCommand(lines, child, math.min(headingLevel + 1, 6), root)
	end
end

function HelpGenerator.toMarkdown(root: CommandNode): string
	local lines: { string } = {}
	appendMarkdownCommand(lines, root, 1, root)
	return table.concat(lines, "\n")
end

local function escapeRoff(text: string): string
	return (string.gsub(text, "-", "\\-"))
end

local function collectAllVisibleCommands(cmd: CommandNode, out: { CommandNode })
	for _, child in HelpGenerator.collectVisibleChildren(cmd) do
		table.insert(out, child)
		collectAllVisibleCommands(child, out)
	end
end

function HelpGenerator.toManPage(root: CommandNode): string
	local name = root:getName()
	local ver = root:getVersion() or "1.0.0"
	local desc = root:getDescription() or (name .. " CLI")
	local lines: { string } = {}

	table.insert(
		lines,
		string.format('.TH "%s" "1" "" "%s" "%s Manual"', string.upper(name), escapeRoff(ver), escapeRoff(name))
	)
	table.insert(lines, ".SH NAME")
	table.insert(lines, escapeRoff(name) .. " \\- " .. escapeRoff(desc))

	table.insert(lines, ".SH SYNOPSIS")
	table.insert(lines, ".B " .. escapeRoff(HelpGenerator.generateUsage(root)))

	table.insert(lines, ".SH DESCRIPTION")
	table.insert(lines, escapeRoff(desc))

	local args = root:getArguments()
	if #args > 0 then
		table.insert(lines, ".SH ARGUMENTS")
		for _, arg in args do
			table.insert(lines, ".TP")
			table.insert(lines, ".B " .. escapeRoff(formatArgumentSyntax(arg)))
			table.insert(lines, escapeRoff((arg.description or "") .. buildArgumentMetaSuffix(arg)))
		end
	end

	local opts = HelpGenerator.collectVisibleOptions(root)
	table.insert(lines, ".SH OPTIONS")
	for _, opt in opts do
		table.insert(lines, ".TP")
		table.insert(lines, ".B " .. escapeRoff(formatOptionFlag(opt)))
		table.insert(lines, escapeRoff((opt.description or "") .. buildOptionMetaSuffix(opt)))
	end
	table.insert(lines, ".TP")
	table.insert(lines, ".B \\-h, \\-\\-help")
	table.insert(lines, "Show help information")
	if root:getVersion() ~= nil then
		table.insert(lines, ".TP")
		table.insert(lines, ".B \\-V, \\-\\-version")
		table.insert(lines, "Show version information")
	end

	local allSubs: { CommandNode } = {}
	collectAllVisibleCommands(root, allSubs)
	if #allSubs > 0 then
		table.insert(lines, ".SH COMMANDS")
		for _, sub in allSubs do
			table.insert(lines, ".TP")
			table.insert(lines, ".B " .. escapeRoff(table.concat(sub:getPath(), " ")))
			table.insert(lines, escapeRoff(sub:getDescription() or ""))
		end
	end

	local examples = root:getExamples()
	if #examples > 0 then
		table.insert(lines, ".SH EXAMPLES")
		for _, ex in examples do
			table.insert(lines, ".TP")
			table.insert(lines, ".B " .. escapeRoff(ex.command))
			if ex.description ~= nil and ex.description ~= "" then
				table.insert(lines, escapeRoff(ex.description))
			end
		end
	end

	local notes = root:getNotes()
	if #notes > 0 then
		table.insert(lines, ".SH NOTES")
		for _, n in notes do
			table.insert(lines, escapeRoff(n))
			table.insert(lines, ".PP")
		end
	end

	return table.concat(lines, "\n") .. "\n"
end

return table.freeze(HelpGenerator)
