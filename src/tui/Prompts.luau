--!strict

local RuntimeAdapter = require("../adapters/RuntimeAdapter")
local Style = require("./Style")
local Terminal = require("./Terminal")

export type PromptResult<T> = {
	ok: true,
	value: T,
} | {
	ok: false,
	cancelled: boolean,
	error: string,
}

export type Validator<T> = (value: T) -> (boolean, string?)

export type BasePromptOptions = {
	message: string,
	required: boolean?,
	styler: Style.Styler?,
	terminal: Terminal.Terminal?,
	maxAttempts: number?,
}

export type TextPromptOptions = BasePromptOptions & {
	default: string?,
	placeholder: string?,
	validate: Validator<string>?,
}

export type PasswordPromptOptions = BasePromptOptions & {
	mask: string?,
	default: string?,
	validate: Validator<string>?,
}

export type ConfirmPromptOptions = {
	message: string,
	default: boolean?,
	styler: Style.Styler?,
	terminal: Terminal.Terminal?,
	maxAttempts: number?,
}

export type NumberPromptOptions = BasePromptOptions & {
	default: number?,
	min: number?,
	max: number?,
	integer: boolean?,
	validate: Validator<number>?,
}

local function isInteractive(adapter: RuntimeAdapter.RuntimeAdapter): boolean
	return adapter.capabilities.interactiveInput and adapter.isStdoutTTY()
end

local function readLineInput(
	adapter: RuntimeAdapter.RuntimeAdapter,
	term: Terminal.Terminal,
	maskChar: string?
): (boolean, string?, boolean)
	-- Returns: (ok, line, cancelled)
	if adapter.capabilities.rawMode and adapter.setRawMode(true) then
		local chars: { string } = {}
		local cancelled = false
		local eof = false

		while true do
			local byte = adapter.readRawByte()
			if byte == nil then
				eof = true
				break
			elseif byte == 3 then
				-- Ctrl+C
				cancelled = true
				break
			elseif byte == 13 or byte == 10 then
				-- Enter
				term:write("\n")
				break
			elseif byte == 8 or byte == 127 then
				-- Backspace / DEL
				if #chars > 0 then
					table.remove(chars)
					if maskChar == nil or maskChar ~= "" then
						term:write("\b \b")
					end
				end
			elseif byte >= 32 and byte <= 126 then
				local ch = string.char(byte)
				table.insert(chars, ch)
				if maskChar ~= nil then
					if maskChar ~= "" then
						term:write(maskChar)
					end
				else
					term:write(ch)
				end
			end
		end

		adapter.setRawMode(false)

		if cancelled then
			term:write("\n")
			return false, nil, true
		end
		if eof and #chars == 0 then
			return false, nil, true
		end
		return true, table.concat(chars), false
	end

	local line = adapter.readLine()
	if line == nil then
		return false, nil, true
	end
	return true, line, false
end

local function trim(s: string): string
	local trimmed = string.gsub(s, "^%s*(.-)%s*$", "%1")
	return trimmed
end

local Prompts = {}

function Prompts.text(adapter: RuntimeAdapter.RuntimeAdapter, options: TextPromptOptions): PromptResult<string>
	local term = options.terminal or Terminal.new(adapter)
	local styler = options.styler or Style.fromAdapter(adapter)

	if not isInteractive(adapter) then
		if options.default ~= nil then
			return { ok = true, value = options.default }
		end
		return {
			ok = false,
			cancelled = false,
			error = "Non-interactive environment: no default value provided for '" .. options.message .. "'",
		}
	end

	local maxAttempts = options.maxAttempts or 50
	for _ = 1, maxAttempts do
		local hint = ""
		if options.default ~= nil and options.default ~= "" then
			hint = " " .. styler:role("muted", "(" .. options.default .. ")")
		elseif options.placeholder ~= nil and options.placeholder ~= "" then
			hint = " " .. styler:role("muted", "[" .. options.placeholder .. "]")
		end
		term:write(styler:role("primary", "? ") .. styler:role("title", options.message) .. hint .. ": ")

		local ok, raw, cancelled = readLineInput(adapter, term, nil)
		if not ok or raw == nil then
			return {
				ok = false,
				cancelled = cancelled,
				error = "Prompt cancelled",
			}
		end

		local value = raw
		if value == "" and options.default ~= nil then
			value = options.default
		end

		if options.required == true and trim(value) == "" then
			term:writeLine(styler:role("error", "✖ Value is required"))
		elseif options.validate ~= nil then
			local valid, errMsg = options.validate(value)
			if valid then
				return { ok = true, value = value }
			end
			term:writeLine(styler:role("error", "✖ " .. (errMsg or "Invalid input")))
		else
			return { ok = true, value = value }
		end
	end

	return {
		ok = false,
		cancelled = false,
		error = "Maximum prompt attempts exceeded",
	}
end

function Prompts.password(adapter: RuntimeAdapter.RuntimeAdapter, options: PasswordPromptOptions): PromptResult<string>
	local term = options.terminal or Terminal.new(adapter)
	local styler = options.styler or Style.fromAdapter(adapter)
	local mask = if options.mask ~= nil then options.mask else "*"

	if not isInteractive(adapter) then
		if options.default ~= nil then
			return { ok = true, value = options.default }
		end
		return {
			ok = false,
			cancelled = false,
			error = "Non-interactive environment: no default value provided for '" .. options.message .. "'",
		}
	end

	local maxAttempts = options.maxAttempts or 50
	for _ = 1, maxAttempts do
		term:write(styler:role("primary", "? ") .. styler:role("title", options.message) .. ": ")

		local ok, raw, cancelled = readLineInput(adapter, term, mask)
		if not ok or raw == nil then
			return {
				ok = false,
				cancelled = cancelled,
				error = "Prompt cancelled",
			}
		end

		local value = raw
		if value == "" and options.default ~= nil then
			value = options.default
		end

		if options.required == true and value == "" then
			term:writeLine(styler:role("error", "✖ Password is required"))
		elseif options.validate ~= nil then
			local valid, errMsg = options.validate(value)
			if valid then
				return { ok = true, value = value }
			end
			term:writeLine(styler:role("error", "✖ " .. (errMsg or "Invalid password")))
		else
			return { ok = true, value = value }
		end
	end

	return {
		ok = false,
		cancelled = false,
		error = "Maximum prompt attempts exceeded",
	}
end


function Prompts.confirm(adapter: RuntimeAdapter.RuntimeAdapter, options: ConfirmPromptOptions): PromptResult<boolean>
	local term = options.terminal or Terminal.new(adapter)
	local styler = options.styler or Style.fromAdapter(adapter)
	local defaultVal = if options.default ~= nil then options.default else false

	if not isInteractive(adapter) then
		return { ok = true, value = defaultVal }
	end

	local hint = if defaultVal then "(Y/n)" else "(y/N)"
	local maxAttempts = options.maxAttempts or 50
	for _ = 1, maxAttempts do
		term:write(
			styler:role("primary", "? ") .. styler:role("title", options.message) .. " " .. styler:role("muted", hint) .. ": "
		)

		local ok, raw, cancelled = readLineInput(adapter, term, nil)
		if not ok or raw == nil then
			return {
				ok = false,
				cancelled = cancelled,
				error = "Prompt cancelled",
			}
		end

		local cleaned = string.lower(trim(raw))
		if cleaned == "" then
			return { ok = true, value = defaultVal }
		elseif cleaned == "y" or cleaned == "yes" or cleaned == "true" or cleaned == "1" then
			return { ok = true, value = true }
		elseif cleaned == "n" or cleaned == "no" or cleaned == "false" or cleaned == "0" then
			return { ok = true, value = false }
		else
			term:writeLine(styler:role("error", "✖ Please enter y (yes) or n (no)"))
		end
	end

	return {
		ok = false,
		cancelled = false,
		error = "Maximum prompt attempts exceeded",
	}
end

function Prompts.number(adapter: RuntimeAdapter.RuntimeAdapter, options: NumberPromptOptions): PromptResult<number>
	local term = options.terminal or Terminal.new(adapter)
	local styler = options.styler or Style.fromAdapter(adapter)

	if not isInteractive(adapter) then
		if options.default ~= nil then
			return { ok = true, value = options.default }
		end
		return {
			ok = false,
			cancelled = false,
			error = "Non-interactive environment: no default value provided for '" .. options.message .. "'",
		}
	end

	local maxAttempts = options.maxAttempts or 50
	for _ = 1, maxAttempts do
		local hint = if options.default ~= nil
			then " " .. styler:role("muted", "(" .. tostring(options.default) .. ")")
			else ""
		term:write(styler:role("primary", "? ") .. styler:role("title", options.message) .. hint .. ": ")

		local ok, raw, cancelled = readLineInput(adapter, term, nil)
		if not ok or raw == nil then
			return {
				ok = false,
				cancelled = cancelled,
				error = "Prompt cancelled",
			}
		end

		local cleaned = trim(raw)
		if cleaned == "" then
			if options.default ~= nil then
				return { ok = true, value = options.default }
			end
			if options.required == true then
				term:writeLine(styler:role("error", "✖ Number is required"))
				continue
			end
		end

		local parsed = tonumber(cleaned)
		if parsed == nil or parsed ~= parsed or parsed == math.huge or parsed == -math.huge then
			term:writeLine(styler:role("error", "✖ Please enter a valid number"))
			continue
		end

		if options.integer == true and math.floor(parsed) ~= parsed then
			term:writeLine(styler:role("error", "✖ Value must be an integer"))
			continue
		end

		if options.min ~= nil and parsed < options.min then
			term:writeLine(styler:role("error", "✖ Value must be >= " .. tostring(options.min)))
			continue
		end

		if options.max ~= nil and parsed > options.max then
			term:writeLine(styler:role("error", "✖ Value must be <= " .. tostring(options.max)))
			continue
		end

		if options.validate ~= nil then
			local valid, errMsg = options.validate(parsed)
			if not valid then
				term:writeLine(styler:role("error", "✖ " .. (errMsg or "Invalid number")))
				continue
			end
		end

		return { ok = true, value = parsed }
	end

	return {
		ok = false,
		cancelled = false,
		error = "Maximum prompt attempts exceeded",
	}
end

return table.freeze(Prompts)
