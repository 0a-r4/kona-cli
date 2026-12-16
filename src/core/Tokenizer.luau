--!strict

local Types = require("./Types")

type Token = Types.Token

local Tokenizer = {}

function Tokenizer.tokenize(rawArgs: { string }): { Token }
	local tokens: { Token } = {}
	local terminated = false

	for index, arg in rawArgs do
		if terminated then
			local tok: Token = {
				kind = "positional",
				raw = arg,
				index = index,
			}
			table.insert(tokens, tok)
			continue
		end

		if arg == "--" then
			terminated = true
			local tok: Token = {
				kind = "terminator",
				raw = arg,
				index = index,
			}
			table.insert(tokens, tok)
			continue
		end

		if string.sub(arg, 1, 2) == "--" and #arg > 2 then
			local body = string.sub(arg, 3)
			local eqPos = string.find(body, "=", 1, true)
			local rawName: string
			local inlineValue: string? = nil
			local hasInline = false

			if eqPos ~= nil then
				rawName = string.sub(body, 1, eqPos - 1)
				inlineValue = string.sub(body, eqPos + 1)
				hasInline = true
			else
				rawName = body
			end

			local isNegated = false
			local optName = rawName
			if string.sub(rawName, 1, 3) == "no-" and #rawName > 3 then
				isNegated = true
				optName = string.sub(rawName, 4)
			end

			local tok: Token = {
				kind = "long",
				raw = arg,
				name = optName,
				value = inlineValue,
				hasInlineValue = hasInline,
				negated = isNegated,
				index = index,
			}
			table.insert(tokens, tok)
			continue
		end

		if string.sub(arg, 1, 1) == "-" and #arg >= 2 then
			local firstChar = string.sub(arg, 2, 2)
			local thirdChar = string.sub(arg, 3, 3)

			if thirdChar == "=" then
				local tok: Token = {
					kind = "short",
					raw = arg,
					name = firstChar,
					value = string.sub(arg, 4),
					hasInlineValue = true,
					rest = nil,
					index = index,
				}
				table.insert(tokens, tok)
			else
				local rest: string? = if #arg > 2 then string.sub(arg, 3) else nil
				local tok: Token = {
					kind = "short",
					raw = arg,
					name = firstChar,
					value = nil,
					hasInlineValue = false,
					rest = rest,
					index = index,
				}
				table.insert(tokens, tok)
			end
			continue
		end

		local tok: Token = {
			kind = "positional",
			raw = arg,
			index = index,
		}
		table.insert(tokens, tok)
	end

	return tokens
end

return table.freeze(Tokenizer)
