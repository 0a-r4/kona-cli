--!strict

local Types = require("./Types")
local Tokenizer = require("./Tokenizer")
local Validator = require("./Validator")

type CommandNode = Types.CommandNode
type EnvSource = Types.EnvSource
type ParseError = Types.ParseError
type ParseResult<TArgs, TOptions> = Types.ParseResult<TArgs, TOptions>
type StoredArgument = Types.StoredArgument
type StoredOption = Types.StoredOption
type Token = Types.Token

local Parser = {}

type OptionLookup = {
	list: { StoredOption },
	byLong: { [string]: StoredOption },
	byShort: { [string]: StoredOption },
}

local function buildOptionLookup(cmd: CommandNode): OptionLookup
	local list: { StoredOption } = {}
	local byLong: { [string]: StoredOption } = {}
	local byShort: { [string]: StoredOption } = {}

	local ancestors: { CommandNode } = {}
	local parent = cmd:getParent()
	while parent ~= nil do
		table.insert(ancestors, 1, parent)
		parent = parent:getParent()
	end

	local function registerOption(opt: StoredOption)
		local existing = byLong[opt.name]
		if existing ~= nil then
			for idx, item in list do
				if item.name == opt.name then
					list[idx] = opt
					break
				end
			end
		else
			table.insert(list, opt)
		end
		byLong[opt.name] = opt
		if opt.short ~= nil then
			byShort[opt.short] = opt
		end
	end

	for _, ancestor in ancestors do
		for _, opt in ancestor:getGlobalOptions() do
			registerOption(opt)
		end
	end

	for _, opt in cmd:getOptions() do
		registerOption(opt)
	end

	return {
		list = list,
		byLong = byLong,
		byShort = byShort,
	}
end

local function findDefaultSubcommand(cmd: CommandNode): CommandNode?
	for _, child in cmd:getChildren() do
		if child:isDefault() then
			return child
		end
	end
	return nil
end

local function findDefaultSubcommandChain(
	startCmd: CommandNode,
	predicate: (lookup: OptionLookup) -> boolean
): ({ CommandNode }?, OptionLookup?)
	local chain: { CommandNode } = {}
	local curr = startCmd
	while true do
		local def = findDefaultSubcommand(curr)
		if def == nil then
			return nil, nil
		end
		table.insert(chain, def)
		local candidateLookup = buildOptionLookup(def)
		if predicate(candidateLookup) then
			return chain, candidateLookup
		end
		curr = def
	end
end

local function makeParseError(
	kind: Types.ErrorKind,
	message: string,
	commandName: string,
	target: string?,
	value: unknown?,
	hint: string?
): ParseError
	return {
		kind = kind,
		message = message,
		command = commandName,
		target = target,
		value = value,
		hint = hint,
	}
end

function Parser.parse(
	root: CommandNode,
	rawArgs: { string },
	env: EnvSource?
): ParseResult<{ [string]: unknown }, { [string]: unknown }>
	local tokens = Tokenizer.tokenize(rawArgs)
	local currentCmd = root
	local matchedPath: { string } = { root:getName() }
	local lookup = buildOptionLookup(currentCmd)

	local rawOptionValues: { [string]: unknown } = {}
	local providedOptions: { [string]: boolean } = {}
	local rawPositionals: { string } = {}
	local passthrough: { string } = {}
	local errors: { ParseError } = {}

	local function recordOptionValue(opt: StoredOption, val: unknown)
		providedOptions[opt.name] = true
		if opt.type == "boolean" then
			if opt.repeatable then
				if type(val) == "boolean" then
					local prev = if type(rawOptionValues[opt.name]) == "number"
						then rawOptionValues[opt.name] :: number
						else 0
					if val then
						rawOptionValues[opt.name] = prev + 1
					else
						rawOptionValues[opt.name] = 0
					end
				else
					rawOptionValues[opt.name] = val
				end
			else
				rawOptionValues[opt.name] = val
			end
		elseif opt.type == "array" or opt.repeatable then
			local existing = rawOptionValues[opt.name]
			if type(existing) ~= "table" then
				local arr: { unknown } = { val }
				rawOptionValues[opt.name] = arr
			else
				table.insert(existing :: { unknown }, val)
			end
		else
			rawOptionValues[opt.name] = val
		end
	end

	local i = 1
	local tokenCount = #tokens
	while i <= tokenCount do
		local token = tokens[i]

		if token.kind == "terminator" then
			for j = i + 1, tokenCount do
				table.insert(passthrough, tokens[j].raw)
			end
			break
		elseif token.kind == "long" then
			local optName = token.name or ""
			local isNegated = token.negated == true
			local opt: StoredOption? = nil
			local treatedAsNegated = false

			if isNegated then
				local literalName = "no-" .. optName
				local literalOpt = lookup.byLong[literalName]
				if literalOpt ~= nil then
					opt = literalOpt
					treatedAsNegated = false
				else
					opt = lookup.byLong[optName]
					treatedAsNegated = true
				end
			else
				opt = lookup.byLong[optName]
			end

			if opt == nil and #rawPositionals == 0 then
				local defChain, defLookup = findDefaultSubcommandChain(currentCmd, function(candLookup: OptionLookup): boolean
					if isNegated then
						return candLookup.byLong["no-" .. optName] ~= nil or candLookup.byLong[optName] ~= nil
					end
					return candLookup.byLong[optName] ~= nil
				end)
				if defChain ~= nil and defLookup ~= nil then
					for _, defNode in defChain do
						currentCmd = defNode
						table.insert(matchedPath, defNode:getName())
					end
					lookup = defLookup
					if isNegated then
						local literalOpt = lookup.byLong["no-" .. optName]
						if literalOpt ~= nil then
							opt = literalOpt
							treatedAsNegated = false
						else
							opt = lookup.byLong[optName]
							treatedAsNegated = true
						end
					else
						opt = lookup.byLong[optName]
					end
				end
			end

			if opt == nil then
				table.insert(
					errors,
					makeParseError(
						"UnknownOption",
						string.format("Unknown option '%s'", token.raw),
						currentCmd:getName(),
						token.raw,
						nil,
						"Run with --help to see available options."
					)
				)
			elseif treatedAsNegated then
				if opt.type ~= "boolean" or not opt.negatable then
					table.insert(
						errors,
						makeParseError(
							"InvalidSyntax",
							string.format("Option '--%s' cannot be negated with '--no-%s'", opt.name, opt.name),
							currentCmd:getName(),
							opt.name,
							token.raw,
							nil
						)
					)
				elseif token.hasInlineValue then
					table.insert(
						errors,
						makeParseError(
							"InvalidSyntax",
							string.format("Negated option '--no-%s' does not take a value", opt.name),
							currentCmd:getName(),
							opt.name,
							token.value,
							nil
						)
					)
				else
					recordOptionValue(opt, false)
				end
			else
				if opt.type == "boolean" then
					if token.hasInlineValue then
						recordOptionValue(opt, token.value :: string)
					else
						recordOptionValue(opt, true)
					end
				else
					if token.hasInlineValue then
						recordOptionValue(opt, token.value :: string)
					else
						local nextTok = tokens[i + 1]
						if nextTok == nil or nextTok.kind == "terminator" then
							table.insert(
								errors,
								makeParseError(
									"InvalidSyntax",
									string.format("Option '--%s' requires a value", opt.name),
									currentCmd:getName(),
									opt.name,
									nil,
									nil
								)
							)
						else
							i += 1
							recordOptionValue(opt, nextTok.raw)
						end
					end
				end
			end
		elseif token.kind == "short" then
			local firstChar = token.name or ""
			if token.hasInlineValue then
				local opt = lookup.byShort[firstChar]
				if opt == nil and #rawPositionals == 0 then
					local defChain, defLookup = findDefaultSubcommandChain(currentCmd, function(candLookup: OptionLookup): boolean
						return candLookup.byShort[firstChar] ~= nil
					end)
					if defChain ~= nil and defLookup ~= nil then
						for _, defNode in defChain do
							currentCmd = defNode
							table.insert(matchedPath, defNode:getName())
						end
						lookup = defLookup
						opt = lookup.byShort[firstChar]
					end
				end
				if opt == nil then
					table.insert(
						errors,
						makeParseError(
							"UnknownOption",
							string.format("Unknown option '-%s'", firstChar),
							currentCmd:getName(),
							"-" .. firstChar,
							nil,
							"Run with --help to see available options."
						)
					)
				else
					recordOptionValue(opt, token.value :: string)
				end
			else
				local chars = firstChar .. (token.rest or "")
				local charLen = #chars
				local pos = 1
				while pos <= charLen do
					local c = string.sub(chars, pos, pos)
					local opt = lookup.byShort[c]
					if opt == nil and #rawPositionals == 0 then
						local defChain, defLookup = findDefaultSubcommandChain(currentCmd, function(candLookup: OptionLookup): boolean
							return candLookup.byShort[c] ~= nil
						end)
						if defChain ~= nil and defLookup ~= nil then
							for _, defNode in defChain do
								currentCmd = defNode
								table.insert(matchedPath, defNode:getName())
							end
							lookup = defLookup
							opt = lookup.byShort[c]
						end
					end
					if opt == nil then
						table.insert(
							errors,
							makeParseError(
								"UnknownOption",
								string.format("Unknown option '-%s'", c),
								currentCmd:getName(),
								"-" .. c,
								nil,
								"Run with --help to see available options."
							)
						)
						pos += 1
					elseif opt.type == "boolean" then
						recordOptionValue(opt, true)
						pos += 1
					else
						if pos < charLen then
							local inlineVal = string.sub(chars, pos + 1)
							recordOptionValue(opt, inlineVal)
							break
						else
							local nextTok = tokens[i + 1]
							if nextTok == nil or nextTok.kind == "terminator" then
								table.insert(
									errors,
									makeParseError(
										"InvalidSyntax",
										string.format("Option '-%s' requires a value", c),
										currentCmd:getName(),
										opt.name,
										nil,
										nil
									)
								)
							else
								i += 1
								recordOptionValue(opt, nextTok.raw)
							end
							break
						end
					end
				end
			end
		elseif token.kind == "positional" then
			local routed = false
			if #rawPositionals == 0 then
				local sub = currentCmd:getSubcommand(token.raw)
				if sub ~= nil then
					currentCmd = sub
					table.insert(matchedPath, sub:getName())
					lookup = buildOptionLookup(currentCmd)
					routed = true
				end
			end
			if not routed then
				table.insert(rawPositionals, token.raw)
			end
		end

		i += 1
	end

	-- Resolve default subcommand(s) if no positional arguments consumed subcommand slot
	while #rawPositionals == 0 do
		local defaultSub = findDefaultSubcommand(currentCmd)
		if defaultSub == nil then
			break
		end
		currentCmd = defaultSub
		table.insert(matchedPath, defaultSub:getName())
		lookup = buildOptionLookup(currentCmd)
	end

	local argDefs = currentCmd:getArguments()
	local children = currentCmd:getChildren()
	local unknownCmdReported = false

	if #rawPositionals > 0 and #children > 0 and #argDefs == 0 and not currentCmd:hasAction() then
		unknownCmdReported = true
		table.insert(
			errors,
			makeParseError(
				"UnknownCommand",
				string.format("Unknown command '%s'", rawPositionals[1]),
				currentCmd:getName(),
				rawPositionals[1],
				rawPositionals[1],
				"Run with --help to see available subcommands."
			)
		)
	end

	-- Map positionals to argument definitions
	local rawArgValues: { [string]: unknown } = {}
	local providedArgs: { [string]: boolean } = {}
	local posIdx = 1

	for _, argDef in argDefs do
		if posIdx > #rawPositionals then
			break
		end
		if argDef.variadic then
			local rest: { string } = {}
			for j = posIdx, #rawPositionals do
				table.insert(rest, rawPositionals[j])
			end
			rawArgValues[argDef.name] = rest
			providedArgs[argDef.name] = true
			posIdx = #rawPositionals + 1
		else
			rawArgValues[argDef.name] = rawPositionals[posIdx]
			providedArgs[argDef.name] = true
			posIdx += 1
		end
	end

	if not unknownCmdReported and posIdx <= #rawPositionals then
		table.insert(
			errors,
			makeParseError(
				"UnexpectedArgument",
				string.format("Unexpected argument '%s'", rawPositionals[posIdx]),
				currentCmd:getName(),
				rawPositionals[posIdx],
				rawPositionals[posIdx],
				nil
			)
		)
	end

	local validationResult = Validator.validate({
		commandName = currentCmd:getName(),
		options = lookup.list,
		arguments = argDefs,
		rawOptionValues = rawOptionValues,
		providedOptions = providedOptions,
		rawArgValues = rawArgValues,
		providedArgs = providedArgs,
		env = env,
	})

	for _, vErr in validationResult.errors do
		table.insert(errors, vErr)
	end

	return {
		ok = #errors == 0,
		command = currentCmd,
		args = validationResult.args,
		options = validationResult.options,
		passthrough = passthrough,
		matchedPath = matchedPath,
		errors = errors,
	}
end

return table.freeze(Parser)
