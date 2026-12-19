--!strict

local RuntimeAdapter = require("../adapters/RuntimeAdapter")
local Prompts = require("./Prompts")
local Style = require("./Style")
local Terminal = require("./Terminal")

export type PromptResult<T> = Prompts.PromptResult<T>

export type SelectOption<T> = {
	label: string,
	value: T,
	description: string?,
	disabled: boolean?,
}

export type SelectPromptOptions<T> = {
	message: string,
	options: { SelectOption<T> },
	default: T?,
	pageSize: number?,
	styler: Style.Styler?,
	terminal: Terminal.Terminal?,
}

export type MultiSelectPromptOptions<T> = {
	message: string,
	options: { SelectOption<T> },
	default: { T }?,
	min: number?,
	max: number?,
	pageSize: number?,
	styler: Style.Styler?,
	terminal: Terminal.Terminal?,
}

export type AutocompletePromptOptions<T> = {
	message: string,
	options: { SelectOption<T> },
	default: T?,
	placeholder: string?,
	pageSize: number?,
	filter: ((query: string, option: SelectOption<T>) -> boolean)?,
	styler: Style.Styler?,
	terminal: Terminal.Terminal?,
}

type KeyEvent =
	| { kind: "up" }
	| { kind: "down" }
	| { kind: "enter" }
	| { kind: "space" }
	| { kind: "backspace" }
	| { kind: "cancel" }
	| { kind: "eof" }
	| { kind: "char", char: string }
	| { kind: "other" }

local function isInteractive(adapter: RuntimeAdapter.RuntimeAdapter): boolean
	return adapter.capabilities.interactiveInput and adapter.isStdoutTTY()
end

local function readKey(adapter: RuntimeAdapter.RuntimeAdapter): KeyEvent
	local b = adapter.readRawByte()
	if b == nil then
		return { kind = "eof" }
	elseif b == 3 then
		return { kind = "cancel" }
	elseif b == 13 or b == 10 then
		return { kind = "enter" }
	elseif b == 32 then
		return { kind = "space" }
	elseif b == 8 or b == 127 then
		return { kind = "backspace" }
	elseif b == 27 then
		local b2 = adapter.readRawByte()
		if b2 == 91 then
			local b3 = adapter.readRawByte()
			if b3 == 65 then
				return { kind = "up" }
			elseif b3 == 66 then
				return { kind = "down" }
			end
		end
		return { kind = "other" }
	elseif b >= 33 and b <= 126 then
		return { kind = "char", char = string.char(b) }
	end
	return { kind = "other" }
end

local function findFirstEnabled<T>(options: { SelectOption<T> }): number?
	for i, opt in options do
		if opt.disabled ~= true then
			return i
		end
	end
	return nil
end

local function moveCursor<T>(options: { SelectOption<T> }, current: number, delta: number): number
	local count = #options
	if count == 0 then
		return 1
	end
	local idx = current
	for _ = 1, count do
		idx = ((idx - 1 + delta) % count) + 1
		if options[idx].disabled ~= true then
			return idx
		end
	end
	return current
end

local function defaultFilter<T>(query: string, option: SelectOption<T>): boolean
	if query == "" then
		return true
	end
	local q = string.lower(query)
	local labelMatch = string.find(string.lower(option.label), q, 1, true) ~= nil
	if labelMatch then
		return true
	end
	if option.description ~= nil then
		return string.find(string.lower(option.description), q, 1, true) ~= nil
	end
	return false
end

local Select = {}

function Select.select<T>(
	adapter: RuntimeAdapter.RuntimeAdapter,
	options: SelectPromptOptions<T>
): PromptResult<T>
	local term = options.terminal or Terminal.new(adapter)
	local styler = options.styler or Style.fromAdapter(adapter)
	local items = options.options

	if #items == 0 then
		return {
			ok = false,
			cancelled = false,
			error = "No options provided for '" .. options.message .. "'",
		}
	end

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

	local cursor = findFirstEnabled(items) or 1
	if options.default ~= nil then
		for i, opt in items do
			if opt.value == options.default and opt.disabled ~= true then
				cursor = i
				break
			end
		end
	end

	local function renderList(): ()
		term:writeLine(styler:role("primary", "? ") .. styler:role("title", options.message))
		for i, opt in items do
			local prefix = if i == cursor then styler:role("primary", "❯ ") else "  "
			local label = if opt.disabled == true
				then styler:role("muted", opt.label .. " (disabled)")
				elseif i == cursor then styler:role("primary", opt.label)
				else opt.label
			local desc = if opt.description ~= nil and opt.description ~= ""
				then " " .. styler:role("muted", "- " .. opt.description)
				else ""
			term:writeLine(prefix .. label .. desc)
		end
	end

	if adapter.capabilities.rawMode and adapter.setRawMode(true) then
		term:hideCursor()
		local lineCount = #items + 1
		renderList()

		local result: PromptResult<T>? = nil
		while result == nil do
			local key = readKey(adapter)
			if key.kind == "cancel" or key.kind == "eof" then
				result = {
					ok = false,
					cancelled = true,
					error = "Prompt cancelled",
				}
			elseif key.kind == "up" then
				cursor = moveCursor(items, cursor, -1)
				term:moveUp(lineCount)
				term:clearToScreenEnd()
				renderList()
			elseif key.kind == "down" then
				cursor = moveCursor(items, cursor, 1)
				term:moveUp(lineCount)
				term:clearToScreenEnd()
				renderList()
			elseif key.kind == "enter" then
				local chosen = items[cursor]
				if chosen ~= nil and chosen.disabled ~= true then
					result = { ok = true, value = chosen.value }
				end
			end
		end

		term:showCursor()
		adapter.setRawMode(false)
		return result :: PromptResult<T>
	end

	-- Line-mode fallback when raw mode is unavailable
	term:writeLine(styler:role("primary", "? ") .. styler:role("title", options.message))
	for i, opt in items do
		local suffix = if opt.disabled == true then " (disabled)" else ""
		term:writeLine(string.format("  %d) %s%s", i, opt.label, suffix))
	end
	term:write("Enter number (default " .. tostring(cursor) .. "): ")
	local raw = adapter.readLine()
	if raw == nil then
		return { ok = false, cancelled = true, error = "Prompt cancelled" }
	end
	if raw == "" then
		local chosen = items[cursor]
		if chosen ~= nil and chosen.disabled ~= true then
			return { ok = true, value = chosen.value }
		end
		return {
			ok = false,
			cancelled = false,
			error = "No selectable option available",
		}
	end
	local num = tonumber(raw)
	if num ~= nil and math.floor(num) == num and num >= 1 and num <= #items and items[num].disabled ~= true then
		return { ok = true, value = items[num].value }
	end
	return {
		ok = false,
		cancelled = false,
		error = "Invalid selection: " .. raw,
	}
end

function Select.multiSelect<T>(
	adapter: RuntimeAdapter.RuntimeAdapter,
	options: MultiSelectPromptOptions<T>
): PromptResult<{ T }>
	local term = options.terminal or Terminal.new(adapter)
	local styler = options.styler or Style.fromAdapter(adapter)
	local items = options.options

	if #items == 0 then
		return {
			ok = false,
			cancelled = false,
			error = "No options provided for '" .. options.message .. "'",
		}
	end

	if not isInteractive(adapter) then
		if options.default ~= nil then
			local copy: { T } = {}
			for i, val in options.default do
				copy[i] = val
			end
			return { ok = true, value = copy }
		end
		return {
			ok = false,
			cancelled = false,
			error = "Non-interactive environment: no default value provided for '" .. options.message .. "'",
		}
	end

	local selected: { [number]: boolean } = {}
	if options.default ~= nil then
		for i, opt in items do
			for _, defVal in options.default do
				if opt.value == defVal and opt.disabled ~= true then
					selected[i] = true
				end
			end
		end
	end

	local function collectSelected(): { T }
		local values: { T } = {}
		for i, opt in items do
			if selected[i] == true then
				table.insert(values, opt.value)
			end
		end
		return values
	end

	local function validateSelection(values: { T }): (boolean, string?)
		if options.min ~= nil and #values < options.min then
			return false, "Select at least " .. tostring(options.min) .. " item(s)"
		end
		if options.max ~= nil and #values > options.max then
			return false, "Select at most " .. tostring(options.max) .. " item(s)"
		end
		return true, nil
	end

	local cursor = findFirstEnabled(items) or 1

	local function renderList(errMessage: string?): number
		local lines = 1 + #items
		term:writeLine(
			styler:role("primary", "? ")
				.. styler:role("title", options.message)
				.. " "
				.. styler:role("muted", "(Space to toggle, Enter to confirm)")
		)
		for i, opt in items do
			local pointer = if i == cursor then styler:role("primary", "❯ ") else "  "
			local box = if selected[i] == true then styler:role("success", "[✓]") else "[ ]"
			local label = if opt.disabled == true
				then styler:role("muted", opt.label .. " (disabled)")
				elseif i == cursor then styler:role("primary", opt.label)
				else opt.label
			term:writeLine(pointer .. box .. " " .. label)
		end
		if errMessage ~= nil and errMessage ~= "" then
			term:writeLine(styler:role("error", "✖ " .. errMessage))
			lines += 1
		end
		return lines
	end

	if adapter.capabilities.rawMode and adapter.setRawMode(true) then
		term:hideCursor()
		local lineCount = renderList(nil)
		local result: PromptResult<{ T }>? = nil

		while result == nil do
			local key = readKey(adapter)
			if key.kind == "cancel" or key.kind == "eof" then
				result = {
					ok = false,
					cancelled = true,
					error = "Prompt cancelled",
				}
			elseif key.kind == "up" then
				cursor = moveCursor(items, cursor, -1)
				term:moveUp(lineCount)
				term:clearToScreenEnd()
				lineCount = renderList(nil)
			elseif key.kind == "down" then
				cursor = moveCursor(items, cursor, 1)
				term:moveUp(lineCount)
				term:clearToScreenEnd()
				lineCount = renderList(nil)
			elseif key.kind == "space" then
				local currentOpt = items[cursor]
				if currentOpt ~= nil and currentOpt.disabled ~= true then
					selected[cursor] = not (selected[cursor] == true)
				end
				term:moveUp(lineCount)
				term:clearToScreenEnd()
				lineCount = renderList(nil)
			elseif key.kind == "enter" then
				local values = collectSelected()
				local valid, errMsg = validateSelection(values)
				if valid then
					result = { ok = true, value = values }
				else
					term:moveUp(lineCount)
					term:clearToScreenEnd()
					lineCount = renderList(errMsg)
				end
			end
		end

		term:showCursor()
		adapter.setRawMode(false)
		return result :: PromptResult<{ T }>
	end

	-- Line-mode fallback
	term:writeLine(styler:role("primary", "? ") .. styler:role("title", options.message))
	for i, opt in items do
		local mark = if selected[i] == true then "*" else " "
		term:writeLine(string.format("  [%s] %d) %s", mark, i, opt.label))
	end
	term:write("Enter comma-separated numbers: ")
	local raw = adapter.readLine()
	if raw == nil then
		return { ok = false, cancelled = true, error = "Prompt cancelled" }
	end
	if raw ~= "" then
		table.clear(selected)
		for part in string.gmatch(raw, "[^,%s]+") do
			local idx = tonumber(part)
			if idx ~= nil and math.floor(idx) == idx and idx >= 1 and idx <= #items and items[idx].disabled ~= true then
				selected[idx] = true
			end
		end
	end
	local values = collectSelected()
	local valid, errMsg = validateSelection(values)
	if not valid then
		return {
			ok = false,
			cancelled = false,
			error = errMsg or "Invalid selection",
		}
	end
	return { ok = true, value = values }
end

function Select.autocomplete<T>(
	adapter: RuntimeAdapter.RuntimeAdapter,
	options: AutocompletePromptOptions<T>
): PromptResult<T>
	local term = options.terminal or Terminal.new(adapter)
	local styler = options.styler or Style.fromAdapter(adapter)
	local items = options.options
	local filterFn = options.filter or defaultFilter

	if #items == 0 then
		return {
			ok = false,
			cancelled = false,
			error = "No options provided for '" .. options.message .. "'",
		}
	end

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

	local query = ""
	local cursor = 1
	local pageSize = math.max(1, options.pageSize or 8)

	local function getFiltered(): { SelectOption<T> }
		local matches: { SelectOption<T> } = {}
		for _, opt in items do
			if filterFn(query, opt) then
				table.insert(matches, opt)
			end
		end
		return matches
	end

	local function renderAutocomplete(filtered: { SelectOption<T> }): number
		local queryDisplay = if query ~= ""
			then query
			else styler:role("muted", options.placeholder or "Type to filter...")
		term:writeLine(
			styler:role("primary", "? ") .. styler:role("title", options.message) .. " " .. queryDisplay
		)
		local lines = 1
		if #filtered == 0 then
			term:writeLine(styler:role("muted", "  (no matches)"))
			return lines + 1
		end
		local startIdx = 1
		if cursor > pageSize then
			startIdx = cursor - pageSize + 1
		end
		local endIdx = math.min(#filtered, startIdx + pageSize - 1)
		for i = startIdx, endIdx do
			local opt = filtered[i]
			local prefix = if i == cursor then styler:role("primary", "❯ ") else "  "
			local label = if opt.disabled == true
				then styler:role("muted", opt.label .. " (disabled)")
				elseif i == cursor then styler:role("primary", opt.label)
				else opt.label
			term:writeLine(prefix .. label)
			lines += 1
		end
		return lines
	end

	if adapter.capabilities.rawMode and adapter.setRawMode(true) then
		term:hideCursor()
		local filtered = getFiltered()
		cursor = findFirstEnabled(filtered) or 1
		local lineCount = renderAutocomplete(filtered)
		local result: PromptResult<T>? = nil

		while result == nil do
			local key = readKey(adapter)
			if key.kind == "cancel" or key.kind == "eof" then
				result = {
					ok = false,
					cancelled = true,
					error = "Prompt cancelled",
				}
			elseif key.kind == "up" then
				if #filtered > 0 then
					cursor = moveCursor(filtered, cursor, -1)
				end
				term:moveUp(lineCount)
				term:clearToScreenEnd()
				lineCount = renderAutocomplete(filtered)
			elseif key.kind == "down" then
				if #filtered > 0 then
					cursor = moveCursor(filtered, cursor, 1)
				end
				term:moveUp(lineCount)
				term:clearToScreenEnd()
				lineCount = renderAutocomplete(filtered)
			elseif key.kind == "backspace" then
				if #query > 0 then
					query = string.sub(query, 1, #query - 1)
					filtered = getFiltered()
					cursor = findFirstEnabled(filtered) or 1
				end
				term:moveUp(lineCount)
				term:clearToScreenEnd()
				lineCount = renderAutocomplete(filtered)
			elseif key.kind == "space" then
				query ..= " "
				filtered = getFiltered()
				cursor = findFirstEnabled(filtered) or 1
				term:moveUp(lineCount)
				term:clearToScreenEnd()
				lineCount = renderAutocomplete(filtered)
			elseif key.kind == "char" then
				query ..= key.char
				filtered = getFiltered()
				cursor = findFirstEnabled(filtered) or 1
				term:moveUp(lineCount)
				term:clearToScreenEnd()
				lineCount = renderAutocomplete(filtered)
			elseif key.kind == "enter" then
				local chosen = filtered[cursor]
				if chosen ~= nil and chosen.disabled ~= true then
					result = { ok = true, value = chosen.value }
				end
			end
		end

		term:showCursor()
		adapter.setRawMode(false)
		return result :: PromptResult<T>
	end

	-- Line-mode fallback: read filter query or exact label, then return first match
	term:write(styler:role("primary", "? ") .. styler:role("title", options.message) .. " (filter): ")
	local raw = adapter.readLine()
	if raw == nil then
		return { ok = false, cancelled = true, error = "Prompt cancelled" }
	end
	query = raw
	local filtered = getFiltered()
	local idx = findFirstEnabled(filtered)
	if idx ~= nil then
		return { ok = true, value = filtered[idx].value }
	end
	return {
		ok = false,
		cancelled = false,
		error = "No matching option for '" .. query .. "'",
	}
end

Select.searchableSelect = Select.autocomplete

return table.freeze(Select)
