--!strict

local Types = require("./Types")
local Tokenizer = require("./Tokenizer")

type CommandNode = Types.CommandNode
type CompletionCallback = Types.CompletionCallback
type CompletionContext = Types.CompletionContext
type CompletionHint = Types.CompletionHint
type CompletionItem = Types.CompletionItem
type CompletionKind = Types.CompletionKind
type CompletionOptions = Types.CompletionOptions
type CompletionProvider = Types.CompletionProvider
type CompletionResult = Types.CompletionResult
type CompletionSuggestion = Types.CompletionSuggestion
type HasAsNode = Types.HasAsNode
type StoredArgument = Types.StoredArgument
type StoredOption = Types.StoredOption

local Completion = {}

local function resolveNode(target: CommandNode | HasAsNode): CommandNode
	local maybeWrapper = target :: HasAsNode
	if type(maybeWrapper.asNode) == "function" then
		return maybeWrapper.asNode()
	end
	return target :: CommandNode
end

local function startsWith(text: string, prefix: string): boolean
	if prefix == "" then
		return true
	end
	return string.sub(text, 1, #prefix) == prefix
end

local function copyStringArray(arr: { string }): { string }
	local out: { string } = {}
	for _, v in arr do
		table.insert(out, v)
	end
	return out
end

local function collectAvailableOptions(cmd: CommandNode, includeHidden: boolean): { StoredOption }
	local list: { StoredOption } = {}
	local byName: { [string]: number } = {}

	local ancestors: { CommandNode } = {}
	local parent = cmd:getParent()
	while parent ~= nil do
		table.insert(ancestors, 1, parent)
		parent = parent:getParent()
	end

	local function addOption(opt: StoredOption)
		if opt.hidden and not includeHidden then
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

local function buildOptionMaps(options: { StoredOption }): ({ [string]: StoredOption }, { [string]: StoredOption })
	local byLong: { [string]: StoredOption } = {}
	local byShort: { [string]: StoredOption } = {}
	for _, opt in options do
		byLong[opt.name] = opt
		if opt.short ~= nil then
			byShort[opt.short] = opt
		end
	end
	return byLong, byShort
end

local function findEffectiveVersion(cmd: CommandNode, root: CommandNode): string?
	local curr: CommandNode? = cmd
	while curr ~= nil do
		local ver = curr:getVersion()
		if ver ~= nil then
			return ver
		end
		curr = curr:getParent()
	end
	return root:getVersion()
end

local function addHint(hints: { CompletionHint }, hint: CompletionHint)
	for _, existing in hints do
		if existing == hint then
			return
		end
	end
	table.insert(hints, hint)
end

local function normalizeEntries(entries: { unknown }, defaultKind: CompletionKind): { CompletionItem }
	local items: { CompletionItem } = {}
	for _, entry in entries do
		if type(entry) == "string" then
			table.insert(items, {
				value = entry,
				description = nil,
				kind = defaultKind,
				group = nil,
			})
		elseif type(entry) == "table" then
			local rawItem = entry :: { value: unknown, description: unknown, kind: unknown, group: unknown }
			if type(rawItem.value) == "string" then
				local itemKind: CompletionKind = if type(rawItem.kind) == "string"
					then rawItem.kind :: CompletionKind
					else defaultKind
				local itemDesc: string? = if type(rawItem.description) == "string"
					then rawItem.description :: string
					else nil
				local itemGroup: string? = if type(rawItem.group) == "string"
					then rawItem.group :: string
					else nil
				table.insert(items, {
					value = rawItem.value,
					description = itemDesc,
					kind = itemKind,
					group = itemGroup,
				})
			end
		end
	end
	return items
end

local function resolveProvider(
	provider: CompletionProvider,
	ctx: CompletionContext,
	defaultKind: CompletionKind,
	hints: { CompletionHint }
): { CompletionItem }
	if type(provider) == "string" then
		if provider == "file" then
			addHint(hints, "file")
		elseif provider == "directory" then
			addHint(hints, "directory")
		end
		return {}
	elseif type(provider) == "function" then
		local cb = provider :: CompletionCallback
		local raw = cb(ctx)
		return normalizeEntries(raw :: { unknown }, defaultKind)
	elseif type(provider) == "table" then
		local tbl = provider :: { [unknown]: unknown }
		local kindVal = tbl["kind"]
		if kindVal == "static" then
			local values = tbl["values"]
			if type(values) == "table" then
				return normalizeEntries(values :: { unknown }, defaultKind)
			end
			return {}
		elseif kindVal == "dynamic" then
			local resolveFn = tbl["resolve"]
			if type(resolveFn) == "function" then
				local raw = (resolveFn :: CompletionCallback)(ctx)
				return normalizeEntries(raw :: { unknown }, defaultKind)
			end
			return {}
		elseif kindVal == "file" then
			addHint(hints, "file")
			return {}
		elseif kindVal == "directory" then
			addHint(hints, "directory")
			return {}
		else
			return normalizeEntries(tbl :: { unknown }, defaultKind)
		end
	end
	return {}
end

local function collectChoices(choices: { unknown }?, defaultKind: CompletionKind): { CompletionItem }
	local items: { CompletionItem } = {}
	if choices == nil then
		return items
	end
	for _, choice in choices do
		table.insert(items, {
			value = tostring(choice),
			description = nil,
			kind = defaultKind,
			group = nil,
		})
	end
	return items
end

function Completion.static(values: { CompletionSuggestion }): CompletionProvider
	return {
		kind = "static",
		values = values,
	}
end

function Completion.dynamic(resolve: CompletionCallback): CompletionProvider
	return {
		kind = "dynamic",
		resolve = resolve,
	}
end

function Completion.file(extensions: { string }?): CompletionProvider
	return {
		kind = "file",
		extensions = extensions,
	}
end

function Completion.directory(): CompletionProvider
	return {
		kind = "directory",
	}
end

function Completion.analyze(
	target: CommandNode | HasAsNode,
	inputTokens: { string },
	cursorIndex: number?,
	includeHidden: boolean?
): CompletionContext
	local root = resolveNode(target)
	local showHidden = if includeHidden ~= nil then includeHidden else false
	local totalTokens = #inputTokens
	local effectiveCursor = if cursorIndex ~= nil then cursorIndex else totalTokens
	if effectiveCursor < 0 then
		effectiveCursor = 0
	elseif effectiveCursor > totalTokens then
		effectiveCursor = totalTokens
	end

	local slicedTokens: { string } = {}
	for idx = 1, effectiveCursor do
		table.insert(slicedTokens, inputTokens[idx])
	end

	local currentInput = if effectiveCursor >= 1 then slicedTokens[effectiveCursor] else ""
	local previousArgument: string? = if effectiveCursor >= 2 then slicedTokens[effectiveCursor - 1] else nil

	local prefixTokens: { string } = {}
	for idx = 1, effectiveCursor - 1 do
		table.insert(prefixTokens, slicedTokens[idx])
	end

	local tokenized = Tokenizer.tokenize(prefixTokens)
	local currentCmd = root
	local availableOptions = collectAvailableOptions(currentCmd, showHidden)
	local byLong, byShort = buildOptionMaps(availableOptions)

	local pendingOption: StoredOption? = nil
	local positionalCount = 0
	local passthrough = false

	for _, tok in tokenized do
		if tok.kind == "terminator" then
			passthrough = true
			pendingOption = nil
			break
		end

		if pendingOption ~= nil then
			pendingOption = nil
			continue
		end

		if tok.kind == "long" then
			local optName = tok.name or ""
			local opt: StoredOption? = nil
			if tok.negated then
				opt = byLong["no-" .. optName] or byLong[optName]
			else
				opt = byLong[optName]
			end
			if opt ~= nil and not tok.hasInlineValue and opt.type ~= "boolean" then
				pendingOption = opt
			end
		elseif tok.kind == "short" then
			if not tok.hasInlineValue then
				local chars = (tok.name or "") .. (tok.rest or "")
				local charLen = #chars
				for pos = 1, charLen do
					local c = string.sub(chars, pos, pos)
					local opt = byShort[c]
					if opt ~= nil and opt.type ~= "boolean" then
						if pos == charLen then
							pendingOption = opt
						end
						break
					end
				end
			end
		elseif tok.kind == "positional" then
			local routed = false
			if positionalCount == 0 then
				local sub = currentCmd:getSubcommand(tok.raw)
				if sub ~= nil then
					currentCmd = sub
					availableOptions = collectAvailableOptions(currentCmd, showHidden)
					byLong, byShort = buildOptionMaps(availableOptions)
					routed = true
				end
			end
			if not routed then
				positionalCount += 1
			end
		end
	end

	local currentArgument: StoredArgument? = nil
	if not passthrough and pendingOption == nil and not startsWith(currentInput, "-") then
		local argDefs = currentCmd:getArguments()
		local slot = positionalCount + 1
		if slot <= #argDefs then
			currentArgument = argDefs[slot]
		elseif #argDefs > 0 and argDefs[#argDefs].variadic then
			currentArgument = argDefs[#argDefs]
		end
	end

	return {
		currentInput = currentInput,
		previousArgument = previousArgument,
		tokens = copyStringArray(slicedTokens),
		cursorIndex = effectiveCursor,
		currentCommand = currentCmd,
		commandPath = currentCmd:getPath(),
		availableOptions = availableOptions,
		pendingOption = pendingOption,
		positionalIndex = positionalCount + 1,
		currentArgument = currentArgument,
		passthrough = passthrough,
	}
end

function Completion.complete(
	target: CommandNode | HasAsNode,
	inputTokens: { string },
	options: CompletionOptions?
): CompletionResult
	local root = resolveNode(target)
	local opts: CompletionOptions = options or {}
	local includeHidden = if opts.includeHidden ~= nil then opts.includeHidden else false
	local includeAliases = if opts.includeAliases ~= nil then opts.includeAliases else false
	local customProviders = opts.customProviders

	local ctx = Completion.analyze(root, inputTokens, opts.cursorIndex, includeHidden)
	local candidates: { CompletionItem } = {}
	local hints: { CompletionHint } = {}
	local filterPrefix = ctx.currentInput

	local function addOptionItem(value: string, description: string?)
		local item: CompletionItem = {
			value = value,
			description = description,
			kind = "option",
			group = nil,
		}
		table.insert(candidates, item)
	end

	local function resolveOptionValueItems(opt: StoredOption, valPrefix: string, itemPrefix: string)
		local rawItems: { CompletionItem } = {}
		local provider: CompletionProvider? = nil
		if customProviders ~= nil then
			provider = customProviders["option:" .. opt.name] or customProviders[opt.name]
		end
		if provider == nil then
			provider = opt.complete
		end

		if provider ~= nil then
			rawItems = resolveProvider(provider, ctx, "value", hints)
		elseif opt.choices ~= nil then
			rawItems = collectChoices(opt.choices, "value")
		elseif opt.type == "boolean" then
			rawItems = normalizeEntries({ "true", "false" }, "value")
		end

		for _, item in rawItems do
			if startsWith(item.value, valPrefix) then
				table.insert(candidates, {
					value = itemPrefix .. item.value,
					description = item.description,
					kind = item.kind,
					group = item.group,
				})
			end
		end
	end

	if ctx.passthrough then
		if ctx.currentArgument ~= nil then
			local arg = ctx.currentArgument
			local provider: CompletionProvider? = nil
			if customProviders ~= nil then
				provider = customProviders["arg:" .. arg.name] or customProviders[arg.name]
			end
			if provider == nil then
				provider = arg.complete
			end
			if provider ~= nil then
				for _, item in resolveProvider(provider, ctx, "argument", hints) do
					if startsWith(item.value, filterPrefix) then
						table.insert(candidates, item)
					end
				end
			elseif arg.choices ~= nil then
				for _, item in collectChoices(arg.choices, "argument") do
					if startsWith(item.value, filterPrefix) then
						table.insert(candidates, item)
					end
				end
			end
		end
	elseif ctx.pendingOption ~= nil then
		resolveOptionValueItems(ctx.pendingOption, filterPrefix, "")
	elseif startsWith(ctx.currentInput, "--") then
		local eqPos = string.find(ctx.currentInput, "=", 1, true)
		if eqPos ~= nil then
			local optName = string.sub(ctx.currentInput, 3, eqPos - 1)
			local valPrefix = string.sub(ctx.currentInput, eqPos + 1)
			local byLong = buildOptionMaps(ctx.availableOptions)
			local opt = byLong[optName]
			if opt ~= nil then
				resolveOptionValueItems(opt, valPrefix, "--" .. optName .. "=")
			end
		else
			local hasHelp = false
			local hasVersion = false
			for _, opt in ctx.availableOptions do
				if opt.name == "help" then
					hasHelp = true
				elseif opt.name == "version" then
					hasVersion = true
				end
				local longFlag = "--" .. opt.name
				if startsWith(longFlag, filterPrefix) then
					addOptionItem(longFlag, opt.description)
				end
				if opt.type == "boolean" and opt.negatable then
					local negatedFlag = "--no-" .. opt.name
					if startsWith(negatedFlag, filterPrefix) then
						addOptionItem(
							negatedFlag,
							if opt.description ~= nil then "Disable " .. opt.description else nil
						)
					end
				end
			end
			if not hasHelp and startsWith("--help", filterPrefix) then
				addOptionItem("--help", "Show help information")
			end
			if not hasVersion and findEffectiveVersion(ctx.currentCommand, root) ~= nil and startsWith("--version", filterPrefix) then
				addOptionItem("--version", "Show version information")
			end
		end
	elseif startsWith(ctx.currentInput, "-") then
		local hasHelpShort = false
		local hasVersionShort = false
		local hasHelpLong = false
		local hasVersionLong = false
		for _, opt in ctx.availableOptions do
			if opt.name == "help" or opt.short == "h" then
				hasHelpShort = true
			end
			if opt.name == "version" or opt.short == "V" then
				hasVersionShort = true
			end
			if opt.name == "help" then
				hasHelpLong = true
			end
			if opt.name == "version" then
				hasVersionLong = true
			end
			if opt.short ~= nil then
				local shortFlag = "-" .. opt.short
				if startsWith(shortFlag, filterPrefix) then
					addOptionItem(shortFlag, opt.description)
				end
			end
			if ctx.currentInput == "-" then
				addOptionItem("--" .. opt.name, opt.description)
			end
		end
		if not hasHelpShort and startsWith("-h", filterPrefix) then
			addOptionItem("-h", "Show help information")
		end
		if not hasHelpLong and ctx.currentInput == "-" then
			addOptionItem("--help", "Show help information")
		end
		local ver = findEffectiveVersion(ctx.currentCommand, root)
		if ver ~= nil then
			if not hasVersionShort and startsWith("-V", filterPrefix) then
				addOptionItem("-V", "Show version information")
			end
			if not hasVersionLong and ctx.currentInput == "-" then
				addOptionItem("--version", "Show version information")
			end
		end
	else
		if ctx.positionalIndex == 1 then
			for _, child in ctx.currentCommand:getChildren() do
				if child:isHidden() and not includeHidden then
					continue
				end
				local childName = child:getName()
				local cmdKind: CompletionKind = if ctx.currentCommand == root then "command" else "subcommand"
				if startsWith(childName, filterPrefix) then
					table.insert(candidates, {
						value = childName,
						description = child:getDescription(),
						kind = cmdKind,
						group = child:getGroup(),
					})
				end
				if includeAliases then
					for _, aliasName in child:getAliases() do
						if startsWith(aliasName, filterPrefix) then
							table.insert(candidates, {
								value = aliasName,
								description = child:getDescription(),
								kind = cmdKind,
								group = child:getGroup(),
							})
						end
					end
				end
			end
		end

		if ctx.currentArgument ~= nil then
			local arg = ctx.currentArgument
			local provider: CompletionProvider? = nil
			if customProviders ~= nil then
				provider = customProviders["arg:" .. arg.name] or customProviders[arg.name]
			end
			if provider == nil then
				provider = arg.complete
			end

			if provider ~= nil then
				for _, item in resolveProvider(provider, ctx, "argument", hints) do
					if startsWith(item.value, filterPrefix) then
						table.insert(candidates, item)
					end
				end
			elseif arg.choices ~= nil then
				for _, item in collectChoices(arg.choices, "argument") do
					if startsWith(item.value, filterPrefix) then
						table.insert(candidates, item)
					end
				end
			end
		end

		if customProviders ~= nil then
			local cmdKey = "command:" .. table.concat(ctx.commandPath, ".")
			local cmdProvider = customProviders[cmdKey]
			if cmdProvider ~= nil then
				for _, item in resolveProvider(cmdProvider, ctx, "value", hints) do
					if startsWith(item.value, filterPrefix) then
						table.insert(candidates, item)
					end
				end
			end
		end
	end

	local seen: { [string]: boolean } = {}
	local deduped: { CompletionItem } = {}
	for _, item in candidates do
		if not seen[item.value] then
			seen[item.value] = true
			table.insert(deduped, item)
		end
	end

	table.sort(deduped, function(a: CompletionItem, b: CompletionItem): boolean
		return a.value < b.value
	end)

	local values: { string } = {}
	for _, item in deduped do
		table.insert(values, item.value)
	end

	return {
		context = ctx,
		items = deduped,
		hints = hints,
		values = values,
	}
end

return table.freeze(Completion)

