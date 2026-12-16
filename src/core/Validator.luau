--!strict

local Types = require("./Types")

type EnvSource = Types.EnvSource
type StoredOption = Types.StoredOption
type StoredArgument = Types.StoredArgument
type ValidationError = Types.ValidationError
type ValueType = Types.ValueType

export type ValidatorInput = {
	commandName: string,
	options: { StoredOption },
	arguments: { StoredArgument },
	rawOptionValues: { [string]: unknown },
	providedOptions: { [string]: boolean },
	rawArgValues: { [string]: unknown },
	providedArgs: { [string]: boolean },
	env: EnvSource?,
}

export type ValidatorOutput = {
	ok: boolean,
	args: { [string]: unknown },
	options: { [string]: unknown },
	errors: { ValidationError },
}

local Validator = {}

local function makeEnvGetter(env: EnvSource?): (key: string) -> string?
	if env == nil then
		return function(_key: string): string?
			return nil
		end
	elseif type(env) == "function" then
		return env
	else
		local envTable = env :: { [string]: string }
		return function(key: string): string?
			return envTable[key]
		end
	end
end

local function makeError(
	kind: Types.ErrorKind,
	message: string,
	commandName: string,
	target: string,
	value: unknown?,
	hint: string?
): ValidationError
	return {
		kind = kind,
		message = message,
		command = commandName,
		target = target,
		value = value,
		hint = hint,
	}
end

local function trimString(s: string): string
	local trimmed = string.match(s, "^%s*(.-)%s*$")
	return if trimmed ~= nil then trimmed else s
end

local function splitArrayString(raw: string): { string }
	if raw == "" then
		return {}
	end
	local result: { string } = {}
	local parts = string.split(raw, ",")
	for _, part in parts do
		table.insert(result, trimString(part))
	end
	return result
end

local function coerceScalar(
	valueType: ValueType,
	raw: unknown,
	customParser: ((raw: string) -> (unknown?, string?))?,
	targetName: string,
	commandName: string
): (boolean, unknown?, ValidationError?)
	if type(raw) ~= "string" then
		return true, raw, nil
	end

	local rawStr = raw :: string

	if valueType == "string" then
		return true, rawStr, nil
	elseif valueType == "number" then
		local num = tonumber(rawStr)
		if num == nil then
			return false,
				nil,
				makeError(
					"InvalidType",
					string.format("Invalid number '%s' for '%s'", rawStr, targetName),
					commandName,
					targetName,
					rawStr,
					"Expected a numeric value."
				)
		end
		return true, num, nil
	elseif valueType == "boolean" then
		local lower = string.lower(rawStr)
		if lower == "true" or lower == "1" or lower == "yes" or lower == "on" then
			return true, true, nil
		elseif lower == "false" or lower == "0" or lower == "no" or lower == "off" then
			return true, false, nil
		else
			return false,
				nil,
				makeError(
					"InvalidType",
					string.format("Invalid boolean '%s' for '%s'", rawStr, targetName),
					commandName,
					targetName,
					rawStr,
					"Expected true/false, 1/0, yes/no, or on/off."
				)
		end
	elseif valueType == "array" then
		return true, splitArrayString(rawStr), nil
	elseif valueType == "custom" then
		if customParser ~= nil then
			local parsed, errMsg = customParser(rawStr)
			if parsed == nil then
				local msg = if errMsg ~= nil
					then errMsg
					else string.format("Invalid value '%s' for '%s'", rawStr, targetName)
				return false, nil, makeError("InvalidType", msg, commandName, targetName, rawStr, nil)
			end
			return true, parsed, nil
		end
		return true, rawStr, nil
	end

	return true, rawStr, nil
end


local function isInChoices(val: unknown, choices: { unknown }): boolean
	for _, choice in choices do
		if choice == val then
			return true
		end
	end
	return false
end

local function formatChoices(choices: { unknown }): string
	local parts: { string } = {}
	for _, c in choices do
		table.insert(parts, tostring(c))
	end
	return table.concat(parts, ", ")
end

local function validateConstraints(
	val: unknown,
	valueType: ValueType,
	choices: { unknown }?,
	min: number?,
	max: number?,
	validateFn: ((value: unknown) -> (boolean, string?))?,
	targetName: string,
	commandName: string,
	errors: { ValidationError }
): ()
	if val == nil then
		return
	end

	if choices ~= nil then
		if type(val) == "table" then
			for _, item in val :: { unknown } do
				if not isInChoices(item, choices) then
					table.insert(
						errors,
						makeError(
							"InvalidChoice",
							string.format(
								"Invalid value '%s' for '%s'. Allowed choices: %s",
								tostring(item),
								targetName,
								formatChoices(choices)
							),
							commandName,
							targetName,
							item,
							nil
						)
					)
				end
			end
		elseif not isInChoices(val, choices) then
			table.insert(
				errors,
				makeError(
					"InvalidChoice",
					string.format(
						"Invalid value '%s' for '%s'. Allowed choices: %s",
						tostring(val),
						targetName,
						formatChoices(choices)
					),
					commandName,
					targetName,
					val,
					nil
				)
			)
		end
	end

	if min ~= nil or max ~= nil then
		local metric: number? = nil
		local isLength = false
		if type(val) == "number" and valueType == "number" then
			metric = val :: number
		elseif type(val) == "string" then
			metric = #(val :: string)
			isLength = true
		elseif type(val) == "table" then
			metric = #(val :: { unknown })
			isLength = true
		end

		if metric ~= nil then
			if min ~= nil and metric < min then
				local kindDesc = if isLength then "length" else "value"
				table.insert(
					errors,
					makeError(
						"OutOfRange",
						string.format("'%s' %s (%d) must be at least %d", targetName, kindDesc, metric, min),
						commandName,
						targetName,
						val,
						nil
					)
				)
			end
			if max ~= nil and metric > max then
				local kindDesc = if isLength then "length" else "value"
				table.insert(
					errors,
					makeError(
						"OutOfRange",
						string.format("'%s' %s (%d) must be at most %d", targetName, kindDesc, metric, max),
						commandName,
						targetName,
						val,
						nil
					)
				)
			end
		end
	end

	if validateFn ~= nil then
		local valid, errMsg = validateFn(val)
		if not valid then
			local msg = if errMsg ~= nil
				then errMsg
				else string.format("Validation failed for '%s'", targetName)
			table.insert(errors, makeError("ValidationFailed", msg, commandName, targetName, val, nil))
		end
	end
end


function Validator.validate(input: ValidatorInput): ValidatorOutput
	local errors: { ValidationError } = {}
	local finalOptions: { [string]: unknown } = {}
	local finalArgs: { [string]: unknown } = {}
	local effectiveProvidedOptions: { [string]: boolean } = {}
	local getEnv = makeEnvGetter(input.env)

	-- 1. Resolve, coerce, and validate options
	for _, opt in input.options do
		local rawVal: unknown? = nil
		local isProvided = false

		if input.providedOptions[opt.name] then
			rawVal = input.rawOptionValues[opt.name]
			isProvided = true
		elseif opt.env ~= nil then
			local envVal = getEnv(opt.env)
			if envVal ~= nil and envVal ~= "" then
				rawVal = envVal
				isProvided = true
			end
		end

		if not isProvided and opt.default ~= nil then
			rawVal = opt.default
		end

		if isProvided then
			effectiveProvidedOptions[opt.name] = true
		end

		if rawVal == nil then
			if opt.required then
				table.insert(
					errors,
					makeError(
						"MissingOption",
						string.format("Missing required option '--%s'", opt.name),
						input.commandName,
						opt.name,
						nil,
						"Run with --help to see required options."
					)
				)
			end
			continue
		end

		local coercedVal: unknown? = nil
		local coercionFailed = false

		if opt.type == "array" or (opt.repeatable and opt.type ~= "boolean") then
			if type(rawVal) == "table" then
				local items: { unknown } = {}
				local elemType: ValueType = if opt.type == "array" then "string" else opt.type
				if opt.parse ~= nil then
					elemType = "custom"
				end
				for _, item in rawVal :: { unknown } do
					local ok, coercedItem, err =
						coerceScalar(elemType, item, opt.parse, "--" .. opt.name, input.commandName)
					if not ok and err ~= nil then
						table.insert(errors, err)
						coercionFailed = true
					elseif coercedItem ~= nil then
						table.insert(items, coercedItem)
					end
				end
				coercedVal = items
			else
				local ok, coerced, err =
					coerceScalar(opt.type, rawVal, opt.parse, "--" .. opt.name, input.commandName)
				if not ok and err ~= nil then
					table.insert(errors, err)
					coercionFailed = true
				else
					coercedVal = coerced
				end
			end
		else
			local ok, coerced, err =
				coerceScalar(opt.type, rawVal, opt.parse, "--" .. opt.name, input.commandName)
			if not ok and err ~= nil then
				table.insert(errors, err)
				coercionFailed = true
			else
				coercedVal = coerced
			end
		end

		if not coercionFailed and coercedVal ~= nil then
			finalOptions[opt.name] = coercedVal
			validateConstraints(
				coercedVal,
				opt.type,
				opt.choices,
				opt.min,
				opt.max,
				opt.validate,
				"--" .. opt.name,
				input.commandName,
				errors
			)
		end
	end

	-- 2. Check option dependencies (requires) and mutual exclusions (conflicts)
	local reportedConflicts: { [string]: boolean } = {}
	for _, opt in input.options do
		if not effectiveProvidedOptions[opt.name] then
			continue
		end

		if opt.requires ~= nil then
			for _, reqName in opt.requires do
				if finalOptions[reqName] == nil then
					table.insert(
						errors,
						makeError(
							"OptionRequires",
							string.format("Option '--%s' requires '--%s'", opt.name, reqName),
							input.commandName,
							opt.name,
							nil,
							nil
						)
					)
				end
			end
		end

		if opt.conflicts ~= nil then
			for _, conflictName in opt.conflicts do
				if effectiveProvidedOptions[conflictName] then
					local pairKey = if opt.name < conflictName
						then opt.name .. "\0" .. conflictName
						else conflictName .. "\0" .. opt.name
					if not reportedConflicts[pairKey] then
						reportedConflicts[pairKey] = true
						table.insert(
							errors,
							makeError(
								"OptionConflict",
								string.format(
									"Option '--%s' cannot be used together with '--%s'",
									opt.name,
									conflictName
								),
								input.commandName,
								opt.name,
								conflictName,
								nil
							)
						)
					end
				end
			end
		end
	end

	-- 3. Resolve, coerce, and validate positional arguments
	for _, arg in input.arguments do
		local rawVal: unknown? = nil
		if input.providedArgs[arg.name] then
			rawVal = input.rawArgValues[arg.name]
		elseif arg.default ~= nil then
			rawVal = arg.default
		end

		local isEmptyVariadic = arg.variadic
			and (rawVal == nil or (type(rawVal) == "table" and #(rawVal :: { unknown }) == 0))
		if rawVal == nil or isEmptyVariadic then
			if arg.required then
				table.insert(
					errors,
					makeError(
						"MissingArgument",
						string.format("Missing required argument '<%s>'", arg.name),
						input.commandName,
						arg.name,
						nil,
						"Run with --help to see usage."
					)
				)
			elseif arg.variadic and rawVal == nil then
				finalArgs[arg.name] = {}
			end
			continue
		end

		if arg.variadic then
			local list = if type(rawVal) == "table" then rawVal :: { unknown } else { rawVal }
			local coercedList: { unknown } = {}
			local failed = false
			for _, item in list do
				local ok, coercedItem, err = coerceScalar(arg.type, item, arg.parse, arg.name, input.commandName)
				if not ok and err ~= nil then
					table.insert(errors, err)
					failed = true
				elseif coercedItem ~= nil then
					table.insert(coercedList, coercedItem)
				end
			end
			if not failed then
				finalArgs[arg.name] = coercedList
				validateConstraints(
					coercedList,
					arg.type,
					arg.choices,
					arg.min,
					arg.max,
					arg.validate,
					arg.name,
					input.commandName,
					errors
				)
			end
		else
			local ok, coerced, err = coerceScalar(arg.type, rawVal, arg.parse, arg.name, input.commandName)
			if not ok and err ~= nil then
				table.insert(errors, err)
			elseif coerced ~= nil then
				finalArgs[arg.name] = coerced
				validateConstraints(
					coerced,
					arg.type,
					arg.choices,
					arg.min,
					arg.max,
					arg.validate,
					arg.name,
					input.commandName,
					errors
				)
			end
		end
	end

	return {
		ok = #errors == 0,
		args = finalArgs,
		options = finalOptions,
		errors = errors,
	}
end

return table.freeze(Validator)


