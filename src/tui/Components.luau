--!strict

local RuntimeAdapter = require("../adapters/RuntimeAdapter")
local Style = require("./Style")

export type Alignment = "left" | "center" | "right"
export type BorderStyle = "single" | "double" | "rounded" | "ascii" | "none"
export type BadgeVariant = "default" | "info" | "success" | "warning" | "error"

export type TableOptions = {
	headers: { string }?,
	rows: { { string } },
	alignments: { Alignment }?,
	border: BorderStyle?,
	padding: number?,
	styler: Style.Styler?,
	adapter: RuntimeAdapter.RuntimeAdapter?,
}

export type PanelOptions = {
	content: string | { string },
	title: string?,
	border: BorderStyle?,
	padding: number?,
	width: number?,
	align: Alignment?,
	styler: Style.Styler?,
	adapter: RuntimeAdapter.RuntimeAdapter?,
}

export type DividerOptions = {
	label: string?,
	width: number?,
	char: string?,
	align: Alignment?,
	styler: Style.Styler?,
	adapter: RuntimeAdapter.RuntimeAdapter?,
}

export type ListOptions = {
	items: { string },
	ordered: boolean?,
	bullet: string?,
	indent: number?,
	styler: Style.Styler?,
	adapter: RuntimeAdapter.RuntimeAdapter?,
}

export type TreeNode = {
	label: string,
	children: { TreeNode }?,
}

export type TreeOptions = {
	root: TreeNode,
	ascii: boolean?,
	styler: Style.Styler?,
	adapter: RuntimeAdapter.RuntimeAdapter?,
}

export type BadgeOptions = {
	label: string,
	variant: BadgeVariant?,
	styler: Style.Styler?,
	adapter: RuntimeAdapter.RuntimeAdapter?,
}

type BorderChars = {
	topLeft: string,
	topRight: string,
	bottomLeft: string,
	bottomRight: string,
	horizontal: string,
	vertical: string,
	teeDown: string,
	teeUp: string,
	teeRight: string,
	teeLeft: string,
	cross: string,
}

local BORDERS: { [BorderStyle]: BorderChars } = {
	single = {
		topLeft = "┌",
		topRight = "┐",
		bottomLeft = "└",
		bottomRight = "┘",
		horizontal = "─",
		vertical = "│",
		teeDown = "┬",
		teeUp = "┴",
		teeRight = "├",
		teeLeft = "┤",
		cross = "┼",
	},
	double = {
		topLeft = "╔",
		topRight = "╗",
		bottomLeft = "╚",
		bottomRight = "╝",
		horizontal = "═",
		vertical = "║",
		teeDown = "╦",
		teeUp = "╩",
		teeRight = "╠",
		teeLeft = "╣",
		cross = "╬",
	},
	rounded = {
		topLeft = "╭",
		topRight = "╮",
		bottomLeft = "╰",
		bottomRight = "╯",
		horizontal = "─",
		vertical = "│",
		teeDown = "┬",
		teeUp = "┴",
		teeRight = "├",
		teeLeft = "┤",
		cross = "┼",
	},
	ascii = {
		topLeft = "+",
		topRight = "+",
		bottomLeft = "+",
		bottomRight = "+",
		horizontal = "-",
		vertical = "|",
		teeDown = "+",
		teeUp = "+",
		teeRight = "+",
		teeLeft = "+",
		cross = "+",
	},
	none = {
		topLeft = "",
		topRight = "",
		bottomLeft = "",
		bottomRight = "",
		horizontal = "",
		vertical = "",
		teeDown = "",
		teeUp = "",
		teeRight = "",
		teeLeft = "",
		cross = "",
	},
}

local function resolveStyler(styler: Style.Styler?, adapter: RuntimeAdapter.RuntimeAdapter?): Style.Styler
	if styler ~= nil then
		return styler
	end
	if adapter ~= nil then
		return Style.fromAdapter(adapter)
	end
	return Style.new({ enabled = false })
end

local function padText(text: string, width: number, align: Alignment): string
	local len = Style.visibleLength(text)
	if len >= width then
		return text
	end
	local diff = width - len
	if align == "right" then
		return string.rep(" ", diff) .. text
	elseif align == "center" then
		local left = math.floor(diff / 2)
		local right = diff - left
		return string.rep(" ", left) .. text .. string.rep(" ", right)
	end
	return text .. string.rep(" ", diff)
end

local function splitLines(content: string | { string }): { string }
	if type(content) == "string" then
		if content == "" then
			return { "" }
		end
		return string.split(content, "\n")
	end
	local lines: { string } = {}
	for i, line in content do
		lines[i] = line
	end
	if #lines == 0 then
		return { "" }
	end
	return lines
end

local Components = {}

function Components.table(options: TableOptions): string
	local styler = resolveStyler(options.styler, options.adapter)
	local borderStyle: BorderStyle = options.border or "single"
	local border = BORDERS[borderStyle]
	local padding = math.max(0, options.padding or 1)
	local padStr = string.rep(" ", padding)

	local colCount = 0
	if options.headers ~= nil then
		colCount = math.max(colCount, #options.headers)
	end
	for _, row in options.rows do
		colCount = math.max(colCount, #row)
	end
	if colCount == 0 then
		return ""
	end

	local colWidths: { number } = table.create(colCount, 0)
	if options.headers ~= nil then
		for i = 1, colCount do
			local cell = options.headers[i] or ""
			colWidths[i] = math.max(colWidths[i], Style.visibleLength(cell))
		end
	end
	for _, row in options.rows do
		for i = 1, colCount do
			local cell = row[i] or ""
			colWidths[i] = math.max(colWidths[i], Style.visibleLength(cell))
		end
	end

	local alignments: { Alignment } = {}
	for i = 1, colCount do
		alignments[i] = if options.alignments ~= nil and options.alignments[i] ~= nil then options.alignments[i] else "left"
	end

	local function buildHorizontal(left: string, mid: string, right: string): string
		local parts: { string } = {}
		for i = 1, colCount do
			table.insert(parts, string.rep(border.horizontal, colWidths[i] + padding * 2))
		end
		return styler:role("border", left .. table.concat(parts, mid) .. right)
	end

	local function buildRow(cells: { string }, isHeader: boolean): string
		local renderedCells: { string } = {}
		for i = 1, colCount do
			local raw = cells[i] or ""
			local padded = padText(raw, colWidths[i], alignments[i])
			local content = padStr .. padded .. padStr
			if isHeader then
				content = styler:role("title", content)
			end
			table.insert(renderedCells, content)
		end
		if borderStyle == "none" then
			return table.concat(renderedCells, "  ")
		end
		local sep = styler:role("border", border.vertical)
		return sep .. table.concat(renderedCells, sep) .. sep
	end

	local outputLines: { string } = {}
	if borderStyle ~= "none" then
		table.insert(outputLines, buildHorizontal(border.topLeft, border.teeDown, border.topRight))
	end

	if options.headers ~= nil then
		table.insert(outputLines, buildRow(options.headers, true))
		if borderStyle ~= "none" then
			table.insert(outputLines, buildHorizontal(border.teeRight, border.cross, border.teeLeft))
		else
			local sepParts: { string } = {}
			for i = 1, colCount do
				table.insert(sepParts, string.rep("-", colWidths[i] + padding * 2))
			end
			table.insert(outputLines, styler:role("border", table.concat(sepParts, "  ")))
		end
	end

	for _, row in options.rows do
		table.insert(outputLines, buildRow(row, false))
	end

	if borderStyle ~= "none" then
		table.insert(outputLines, buildHorizontal(border.bottomLeft, border.teeUp, border.bottomRight))
	end

	return table.concat(outputLines, "\n")
end

function Components.panel(options: PanelOptions): string
	local styler = resolveStyler(options.styler, options.adapter)
	local borderStyle: BorderStyle = options.border or "rounded"
	if borderStyle == "none" then
		borderStyle = "single"
	end
	local border = BORDERS[borderStyle]
	local padding = math.max(0, options.padding or 1)
	local align: Alignment = options.align or "left"
	local lines = splitLines(options.content)

	local maxLineWidth = 0
	for _, line in lines do
		maxLineWidth = math.max(maxLineWidth, Style.visibleLength(line))
	end

	local titleLen = if options.title ~= nil and options.title ~= "" then Style.visibleLength(options.title) + 2 else 0
	local innerWidth = math.max(maxLineWidth + padding * 2, titleLen + 2)
	if options.width ~= nil then
		innerWidth = math.max(innerWidth, options.width - 2)
	end

	local topBorder: string
	if options.title ~= nil and options.title ~= "" then
		local titleText = " " .. options.title .. " "
		local rem = math.max(0, innerWidth - Style.visibleLength(titleText) - 1)
		topBorder = styler:role("border", border.topLeft .. border.horizontal)
			.. styler:role("title", titleText)
			.. styler:role("border", string.rep(border.horizontal, rem) .. border.topRight)
	else
		topBorder = styler:role("border", border.topLeft .. string.rep(border.horizontal, innerWidth) .. border.topRight)
	end

	local bottomBorder =
		styler:role("border", border.bottomLeft .. string.rep(border.horizontal, innerWidth) .. border.bottomRight)
	local vBar = styler:role("border", border.vertical)
	local contentAreaWidth = math.max(0, innerWidth - padding * 2)
	local padStr = string.rep(" ", padding)

	local out: { string } = { topBorder }
	for _, line in lines do
		local padded = padText(line, contentAreaWidth, align)
		table.insert(out, vBar .. padStr .. padded .. padStr .. vBar)
	end
	table.insert(out, bottomBorder)

	return table.concat(out, "\n")
end

Components.box = Components.panel

function Components.divider(options: DividerOptions?): string
	local opts: DividerOptions = options or {}
	local styler = resolveStyler(opts.styler, opts.adapter)
	local defaultWidth = if opts.adapter ~= nil then opts.adapter.getTerminalSize().columns else 40
	local width = math.max(1, opts.width or defaultWidth)
	local char = if opts.char ~= nil and opts.char ~= "" then opts.char else "─"
	local align: Alignment = opts.align or "center"

	if opts.label == nil or opts.label == "" then
		return styler:role("border", string.rep(char, width))
	end

	local labelText = " " .. opts.label .. " "
	local labelLen = Style.visibleLength(labelText)
	if labelLen >= width then
		return styler:role("title", opts.label)
	end

	local remaining = width - labelLen
	if align == "left" then
		local rightCount = math.max(0, remaining - 2)
		local leftCount = math.min(2, remaining)
		return styler:role("border", string.rep(char, leftCount))
			.. styler:role("title", labelText)
			.. styler:role("border", string.rep(char, rightCount))
	elseif align == "right" then
		local rightCount = math.min(2, remaining)
		local leftCount = math.max(0, remaining - rightCount)
		return styler:role("border", string.rep(char, leftCount))
			.. styler:role("title", labelText)
			.. styler:role("border", string.rep(char, rightCount))
	end

	local leftCount = math.floor(remaining / 2)
	local rightCount = remaining - leftCount
	return styler:role("border", string.rep(char, leftCount))
		.. styler:role("title", labelText)
		.. styler:role("border", string.rep(char, rightCount))
end

function Components.list(options: ListOptions): string
	local styler = resolveStyler(options.styler, options.adapter)
	local ordered = options.ordered == true
	local bullet = options.bullet or "•"
	local indent = string.rep(" ", math.max(0, options.indent or 0))
	local lines: { string } = {}

	for i, item in options.items do
		local marker = if ordered then string.format("%d.", i) else bullet
		table.insert(lines, indent .. styler:role("primary", marker) .. " " .. item)
	end

	return table.concat(lines, "\n")
end

function Components.tree(options: TreeOptions): string
	local styler = resolveStyler(options.styler, options.adapter)
	local useAscii = options.ascii == true
	local branchMid = if useAscii then "|-- " else "├─ "
	local branchEnd = if useAscii then "`-- " else "└─ "
	local pipePrefix = if useAscii then "|   " else "│  "
	local spacePrefix = "   "

	local lines: { string } = { styler:role("title", options.root.label) }

	local function walk(children: { TreeNode }?, prefix: string): ()
		if children == nil then
			return
		end
		local count = #children
		for i, child in children do
			local isLast = i == count
			local connector = if isLast then branchEnd else branchMid
			table.insert(lines, styler:role("border", prefix .. connector) .. child.label)
			if child.children ~= nil and #child.children > 0 then
				local nextPrefix = prefix .. (if isLast then spacePrefix else pipePrefix)
				walk(child.children, nextPrefix)
			end
		end
	end

	walk(options.root.children, "")
	return table.concat(lines, "\n")
end

function Components.badge(options: BadgeOptions): string
	local styler = resolveStyler(options.styler, options.adapter)
	local variant: BadgeVariant = options.variant or "default"
	local text = " " .. options.label .. " "

	if not styler.enabled then
		return "[" .. string.upper(options.label) .. "]"
	end

	if variant == "success" then
		return styler:chain():bgGreen():black():bold():apply(text)
	elseif variant == "warning" then
		return styler:chain():bgYellow():black():bold():apply(text)
	elseif variant == "error" then
		return styler:chain():bgRed():white():bold():apply(text)
	elseif variant == "info" then
		return styler:chain():bgBlue():white():bold():apply(text)
	end
	return styler:chain():inverse():bold():apply(text)
end

return table.freeze(Components)
