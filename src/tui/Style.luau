--!strict

local RuntimeAdapter = require("../adapters/RuntimeAdapter")

export type ColorLevel = "none" | "16" | "256" | "truecolor"

export type StyleName =
	| "reset"
	| "bold"
	| "dim"
	| "italic"
	| "underline"
	| "inverse"
	| "strikethrough"
	| "black"
	| "red"
	| "green"
	| "yellow"
	| "blue"
	| "magenta"
	| "cyan"
	| "white"
	| "gray"
	| "brightBlack"
	| "brightRed"
	| "brightGreen"
	| "brightYellow"
	| "brightBlue"
	| "brightMagenta"
	| "brightCyan"
	| "brightWhite"
	| "bgBlack"
	| "bgRed"
	| "bgGreen"
	| "bgYellow"
	| "bgBlue"
	| "bgMagenta"
	| "bgCyan"
	| "bgWhite"
	| "bgBrightBlack"
	| "bgBrightRed"
	| "bgBrightGreen"
	| "bgBrightYellow"
	| "bgBrightBlue"
	| "bgBrightMagenta"
	| "bgBrightCyan"
	| "bgBrightWhite"

export type StyleChain = {
	apply: (self: StyleChain, text: string) -> string,
	paint: (self: StyleChain, text: string) -> string,
	bold: (self: StyleChain) -> StyleChain,
	dim: (self: StyleChain) -> StyleChain,
	italic: (self: StyleChain) -> StyleChain,
	underline: (self: StyleChain) -> StyleChain,
	inverse: (self: StyleChain) -> StyleChain,
	strikethrough: (self: StyleChain) -> StyleChain,
	black: (self: StyleChain) -> StyleChain,
	red: (self: StyleChain) -> StyleChain,
	green: (self: StyleChain) -> StyleChain,
	yellow: (self: StyleChain) -> StyleChain,
	blue: (self: StyleChain) -> StyleChain,
	magenta: (self: StyleChain) -> StyleChain,
	cyan: (self: StyleChain) -> StyleChain,
	white: (self: StyleChain) -> StyleChain,
	gray: (self: StyleChain) -> StyleChain,
	brightBlack: (self: StyleChain) -> StyleChain,
	brightRed: (self: StyleChain) -> StyleChain,
	brightGreen: (self: StyleChain) -> StyleChain,
	brightYellow: (self: StyleChain) -> StyleChain,
	brightBlue: (self: StyleChain) -> StyleChain,
	brightMagenta: (self: StyleChain) -> StyleChain,
	brightCyan: (self: StyleChain) -> StyleChain,
	brightWhite: (self: StyleChain) -> StyleChain,
	bgBlack: (self: StyleChain) -> StyleChain,
	bgRed: (self: StyleChain) -> StyleChain,
	bgGreen: (self: StyleChain) -> StyleChain,
	bgYellow: (self: StyleChain) -> StyleChain,
	bgBlue: (self: StyleChain) -> StyleChain,
	bgMagenta: (self: StyleChain) -> StyleChain,
	bgCyan: (self: StyleChain) -> StyleChain,
	bgWhite: (self: StyleChain) -> StyleChain,
	bgBrightBlack: (self: StyleChain) -> StyleChain,
	bgBrightRed: (self: StyleChain) -> StyleChain,
	bgBrightGreen: (self: StyleChain) -> StyleChain,
	bgBrightYellow: (self: StyleChain) -> StyleChain,
	bgBrightBlue: (self: StyleChain) -> StyleChain,
	bgBrightMagenta: (self: StyleChain) -> StyleChain,
	bgBrightCyan: (self: StyleChain) -> StyleChain,
	bgBrightWhite: (self: StyleChain) -> StyleChain,
	fg256: (self: StyleChain, code: number) -> StyleChain,
	bg256: (self: StyleChain, code: number) -> StyleChain,
	rgb: (self: StyleChain, r: number, g: number, b: number) -> StyleChain,
	bgRgb: (self: StyleChain, r: number, g: number, b: number) -> StyleChain,
	hex: (self: StyleChain, hexColor: string) -> StyleChain,
	bgHex: (self: StyleChain, hexColor: string) -> StyleChain,
}

export type ThemeRole =
	| "primary"
	| "secondary"
	| "success"
	| "warning"
	| "error"
	| "info"
	| "muted"
	| "border"
	| "highlight"
	| "title"

export type ThemePreset = {
	primary: { StyleName },
	secondary: { StyleName },
	success: { StyleName },
	warning: { StyleName },
	error: { StyleName },
	info: { StyleName },
	muted: { StyleName },
	border: { StyleName },
	highlight: { StyleName },
	title: { StyleName },
}

export type PartialThemePreset = {
	primary: { StyleName }?,
	secondary: { StyleName }?,
	success: { StyleName }?,
	warning: { StyleName }?,
	error: { StyleName }?,
	info: { StyleName }?,
	muted: { StyleName }?,
	border: { StyleName }?,
	highlight: { StyleName }?,
	title: { StyleName }?,
}

export type Styler = {
	enabled: boolean,
	colorLevel: ColorLevel,
	theme: ThemePreset,
	chain: (self: Styler) -> StyleChain,
	style: (self: Styler, ...StyleName) -> StyleChain,
	role: (self: Styler, role: ThemeRole, text: string) -> string,
	bold: (self: Styler, text: string) -> string,
	dim: (self: Styler, text: string) -> string,
	italic: (self: Styler, text: string) -> string,
	underline: (self: Styler, text: string) -> string,
	inverse: (self: Styler, text: string) -> string,
	strikethrough: (self: Styler, text: string) -> string,
	red: (self: Styler, text: string) -> string,
	green: (self: Styler, text: string) -> string,
	yellow: (self: Styler, text: string) -> string,
	blue: (self: Styler, text: string) -> string,
	magenta: (self: Styler, text: string) -> string,
	cyan: (self: Styler, text: string) -> string,
	white: (self: Styler, text: string) -> string,
	gray: (self: Styler, text: string) -> string,
	fg256: (self: Styler, code: number, text: string) -> string,
	bg256: (self: Styler, code: number, text: string) -> string,
	rgb: (self: Styler, r: number, g: number, b: number, text: string) -> string,
	bgRgb: (self: Styler, r: number, g: number, b: number, text: string) -> string,
	hex: (self: Styler, hexColor: string, text: string) -> string,
	bgHex: (self: Styler, hexColor: string, text: string) -> string,
}

export type ThemeInput = ThemePreset | PartialThemePreset

export type StylerOptions = {
	enabled: boolean?,
	colorLevel: ColorLevel?,
	theme: ThemeInput?,
}


local ESC = string.char(27)
local RESET_ALL = ESC .. "[0m"

type CodePair = {
	open: string,
	close: string,
}

local STYLE_CODES: { [StyleName]: CodePair } = {
	reset = { open = "0", close = "0" },
	bold = { open = "1", close = "22" },
	dim = { open = "2", close = "22" },
	italic = { open = "3", close = "23" },
	underline = { open = "4", close = "24" },
	inverse = { open = "7", close = "27" },
	strikethrough = { open = "9", close = "29" },

	black = { open = "30", close = "39" },
	red = { open = "31", close = "39" },
	green = { open = "32", close = "39" },
	yellow = { open = "33", close = "39" },
	blue = { open = "34", close = "39" },
	magenta = { open = "35", close = "39" },
	cyan = { open = "36", close = "39" },
	white = { open = "37", close = "39" },
	gray = { open = "90", close = "39" },

	brightBlack = { open = "90", close = "39" },
	brightRed = { open = "91", close = "39" },
	brightGreen = { open = "92", close = "39" },
	brightYellow = { open = "93", close = "39" },
	brightBlue = { open = "94", close = "39" },
	brightMagenta = { open = "95", close = "39" },
	brightCyan = { open = "96", close = "39" },
	brightWhite = { open = "97", close = "39" },

	bgBlack = { open = "40", close = "49" },
	bgRed = { open = "41", close = "49" },
	bgGreen = { open = "42", close = "49" },
	bgYellow = { open = "43", close = "49" },
	bgBlue = { open = "44", close = "49" },
	bgMagenta = { open = "45", close = "49" },
	bgCyan = { open = "46", close = "49" },
	bgWhite = { open = "47", close = "49" },

	bgBrightBlack = { open = "100", close = "49" },
	bgBrightRed = { open = "101", close = "49" },
	bgBrightGreen = { open = "102", close = "49" },
	bgBrightYellow = { open = "103", close = "49" },
	bgBrightBlue = { open = "104", close = "49" },
	bgBrightMagenta = { open = "105", close = "49" },
	bgBrightCyan = { open = "106", close = "49" },
	bgBrightWhite = { open = "107", close = "49" },
}

local DEFAULT_THEME: ThemePreset = {
	primary = { "cyan", "bold" },
	secondary = { "blue" },
	success = { "green", "bold" },
	warning = { "yellow", "bold" },
	error = { "red", "bold" },
	info = { "blue", "bold" },
	muted = { "dim" },
	border = { "gray" },
	highlight = { "inverse" },
	title = { "white", "bold" },
}

local function clampByte(value: number): number
	local rounded = math.floor(value + 0.5)
	if rounded < 0 then
		return 0
	elseif rounded > 255 then
		return 255
	end
	return rounded
end

local function parseHexColor(hexColor: string): (number?, number?, number?)
	local clean = if string.sub(hexColor, 1, 1) == "#" then string.sub(hexColor, 2) else hexColor
	if #clean == 3 then
		local rHex = string.sub(clean, 1, 1)
		local gHex = string.sub(clean, 2, 2)
		local bHex = string.sub(clean, 3, 3)
		clean = rHex .. rHex .. gHex .. gHex .. bHex .. bHex
	end
	if #clean ~= 6 then
		return nil, nil, nil
	end
	local r = tonumber(string.sub(clean, 1, 2), 16)
	local g = tonumber(string.sub(clean, 3, 4), 16)
	local b = tonumber(string.sub(clean, 5, 6), 16)
	if r == nil or g == nil or b == nil then
		return nil, nil, nil
	end
	return r, g, b
end

local function rgbTo256(r: number, g: number, b: number): number
	if r == g and g == b then
		if r < 8 then
			return 16
		elseif r > 248 then
			return 231
		end
		return math.floor(((r - 8) / 247) * 24) + 232
	end
	local ri = math.floor((r / 255) * 5 + 0.5)
	local gi = math.floor((g / 255) * 5 + 0.5)
	local bi = math.floor((b / 255) * 5 + 0.5)
	return 16 + 36 * ri + 6 * gi + bi
end

local function rgbTo16Code(r: number, g: number, b: number, isBg: boolean): string
	local bright = (r + g + b) / 3 >= 128
	local bitR = if r >= 128 then 1 else 0
	local bitG = if g >= 128 then 2 else 0
	local bitB = if b >= 128 then 4 else 0
	local index = bitR + bitG + bitB
	local base = if isBg then (if bright then 100 else 40) else (if bright then 90 else 30)
	return tostring(base + index)
end

local function cloneStyleList(list: { StyleName }): { StyleName }
	local copy: { StyleName } = {}
	for i, item in list do
		copy[i] = item
	end
	return copy
end

local function mergeTheme(overrides: ThemeInput?): ThemePreset
	if overrides == nil then
		return {
			primary = cloneStyleList(DEFAULT_THEME.primary),
			secondary = cloneStyleList(DEFAULT_THEME.secondary),
			success = cloneStyleList(DEFAULT_THEME.success),
			warning = cloneStyleList(DEFAULT_THEME.warning),
			error = cloneStyleList(DEFAULT_THEME.error),
			info = cloneStyleList(DEFAULT_THEME.info),
			muted = cloneStyleList(DEFAULT_THEME.muted),
			border = cloneStyleList(DEFAULT_THEME.border),
			highlight = cloneStyleList(DEFAULT_THEME.highlight),
			title = cloneStyleList(DEFAULT_THEME.title),
		}
	end

	return {
		primary = cloneStyleList(overrides.primary or DEFAULT_THEME.primary),
		secondary = cloneStyleList(overrides.secondary or DEFAULT_THEME.secondary),
		success = cloneStyleList(overrides.success or DEFAULT_THEME.success),
		warning = cloneStyleList(overrides.warning or DEFAULT_THEME.warning),
		error = cloneStyleList(overrides.error or DEFAULT_THEME.error),
		info = cloneStyleList(overrides.info or DEFAULT_THEME.info),
		muted = cloneStyleList(overrides.muted or DEFAULT_THEME.muted),
		border = cloneStyleList(overrides.border or DEFAULT_THEME.border),
		highlight = cloneStyleList(overrides.highlight or DEFAULT_THEME.highlight),
		title = cloneStyleList(overrides.title or DEFAULT_THEME.title),
	}
end


local function makeChain(enabled: boolean, colorLevel: ColorLevel, openCodes: { string }, closeCodes: { string }): StyleChain
	local function appendCode(openCode: string, closeCode: string): StyleChain
		local nextOpen = table.clone(openCodes)
		table.insert(nextOpen, openCode)
		local nextClose = table.clone(closeCodes)
		table.insert(nextClose, 1, closeCode)
		return makeChain(enabled, colorLevel, nextOpen, nextClose)
	end

	local function appendNamed(name: StyleName): StyleChain
		local pair = STYLE_CODES[name]
		return appendCode(pair.open, pair.close)
	end

	local chain: StyleChain = {
		apply = function(_self: StyleChain, text: string): string
			if not enabled or colorLevel == "none" or #openCodes == 0 or text == "" then
				return text
			end
			local openSeq = ESC .. "[" .. table.concat(openCodes, ";") .. "m"
			local closeSeq = ESC .. "[" .. table.concat(closeCodes, ";") .. "m"
			return openSeq .. text .. closeSeq
		end,

		paint = function(self: StyleChain, text: string): string
			return self:apply(text)
		end,

		bold = function(_self: StyleChain): StyleChain
			return appendNamed("bold")
		end,
		dim = function(_self: StyleChain): StyleChain
			return appendNamed("dim")
		end,
		italic = function(_self: StyleChain): StyleChain
			return appendNamed("italic")
		end,
		underline = function(_self: StyleChain): StyleChain
			return appendNamed("underline")
		end,
		inverse = function(_self: StyleChain): StyleChain
			return appendNamed("inverse")
		end,
		strikethrough = function(_self: StyleChain): StyleChain
			return appendNamed("strikethrough")
		end,

		black = function(_self: StyleChain): StyleChain
			return appendNamed("black")
		end,
		red = function(_self: StyleChain): StyleChain
			return appendNamed("red")
		end,
		green = function(_self: StyleChain): StyleChain
			return appendNamed("green")
		end,
		yellow = function(_self: StyleChain): StyleChain
			return appendNamed("yellow")
		end,
		blue = function(_self: StyleChain): StyleChain
			return appendNamed("blue")
		end,
		magenta = function(_self: StyleChain): StyleChain
			return appendNamed("magenta")
		end,
		cyan = function(_self: StyleChain): StyleChain
			return appendNamed("cyan")
		end,
		white = function(_self: StyleChain): StyleChain
			return appendNamed("white")
		end,
		gray = function(_self: StyleChain): StyleChain
			return appendNamed("gray")
		end,

		brightBlack = function(_self: StyleChain): StyleChain
			return appendNamed("brightBlack")
		end,
		brightRed = function(_self: StyleChain): StyleChain
			return appendNamed("brightRed")
		end,
		brightGreen = function(_self: StyleChain): StyleChain
			return appendNamed("brightGreen")
		end,
		brightYellow = function(_self: StyleChain): StyleChain
			return appendNamed("brightYellow")
		end,
		brightBlue = function(_self: StyleChain): StyleChain
			return appendNamed("brightBlue")
		end,
		brightMagenta = function(_self: StyleChain): StyleChain
			return appendNamed("brightMagenta")
		end,
		brightCyan = function(_self: StyleChain): StyleChain
			return appendNamed("brightCyan")
		end,
		brightWhite = function(_self: StyleChain): StyleChain
			return appendNamed("brightWhite")
		end,

		bgBlack = function(_self: StyleChain): StyleChain
			return appendNamed("bgBlack")
		end,
		bgRed = function(_self: StyleChain): StyleChain
			return appendNamed("bgRed")
		end,
		bgGreen = function(_self: StyleChain): StyleChain
			return appendNamed("bgGreen")
		end,
		bgYellow = function(_self: StyleChain): StyleChain
			return appendNamed("bgYellow")
		end,
		bgBlue = function(_self: StyleChain): StyleChain
			return appendNamed("bgBlue")
		end,
		bgMagenta = function(_self: StyleChain): StyleChain
			return appendNamed("bgMagenta")
		end,
		bgCyan = function(_self: StyleChain): StyleChain
			return appendNamed("bgCyan")
		end,
		bgWhite = function(_self: StyleChain): StyleChain
			return appendNamed("bgWhite")
		end,

		bgBrightBlack = function(_self: StyleChain): StyleChain
			return appendNamed("bgBrightBlack")
		end,
		bgBrightRed = function(_self: StyleChain): StyleChain
			return appendNamed("bgBrightRed")
		end,
		bgBrightGreen = function(_self: StyleChain): StyleChain
			return appendNamed("bgBrightGreen")
		end,
		bgBrightYellow = function(_self: StyleChain): StyleChain
			return appendNamed("bgBrightYellow")
		end,
		bgBrightBlue = function(_self: StyleChain): StyleChain
			return appendNamed("bgBrightBlue")
		end,
		bgBrightMagenta = function(_self: StyleChain): StyleChain
			return appendNamed("bgBrightMagenta")
		end,
		bgBrightCyan = function(_self: StyleChain): StyleChain
			return appendNamed("bgBrightCyan")
		end,
		bgBrightWhite = function(_self: StyleChain): StyleChain
			return appendNamed("bgBrightWhite")
		end,

		fg256 = function(_self: StyleChain, code: number): StyleChain
			local n = clampByte(code)
			return appendCode("38;5;" .. tostring(n), "39")
		end,

		bg256 = function(_self: StyleChain, code: number): StyleChain
			local n = clampByte(code)
			return appendCode("48;5;" .. tostring(n), "49")
		end,

		rgb = function(_self: StyleChain, r: number, g: number, b: number): StyleChain
			local cr = clampByte(r)
			local cg = clampByte(g)
			local cb = clampByte(b)
			if colorLevel == "truecolor" then
				return appendCode(string.format("38;2;%d;%d;%d", cr, cg, cb), "39")
			elseif colorLevel == "256" then
				return appendCode("38;5;" .. tostring(rgbTo256(cr, cg, cb)), "39")
			elseif colorLevel == "16" then
				return appendCode(rgbTo16Code(cr, cg, cb, false), "39")
			end
			return makeChain(enabled, colorLevel, openCodes, closeCodes)
		end,

		bgRgb = function(_self: StyleChain, r: number, g: number, b: number): StyleChain
			local cr = clampByte(r)
			local cg = clampByte(g)
			local cb = clampByte(b)
			if colorLevel == "truecolor" then
				return appendCode(string.format("48;2;%d;%d;%d", cr, cg, cb), "49")
			elseif colorLevel == "256" then
				return appendCode("48;5;" .. tostring(rgbTo256(cr, cg, cb)), "49")
			elseif colorLevel == "16" then
				return appendCode(rgbTo16Code(cr, cg, cb, true), "49")
			end
			return makeChain(enabled, colorLevel, openCodes, closeCodes)
		end,

		hex = function(self: StyleChain, hexColor: string): StyleChain
			local r, g, b = parseHexColor(hexColor)
			if r == nil or g == nil or b == nil then
				return self
			end
			return self:rgb(r, g, b)
		end,

		bgHex = function(self: StyleChain, hexColor: string): StyleChain
			local r, g, b = parseHexColor(hexColor)
			if r == nil or g == nil or b == nil then
				return self
			end
			return self:bgRgb(r, g, b)
		end,
	}

	return chain
end

local Style = {}

Style.RESET = RESET_ALL
Style.DEFAULT_THEME = DEFAULT_THEME

function Style.detectColorLevel(adapter: RuntimeAdapter.RuntimeAdapter): ColorLevel
	if not RuntimeAdapter.shouldUseColor(adapter) then
		return "none"
	end

	local colorTerm = adapter.getEnv("COLORTERM")
	if colorTerm ~= nil then
		local lowerColorTerm = string.lower(colorTerm)
		if lowerColorTerm == "truecolor" or lowerColorTerm == "24bit" then
			return "truecolor"
		end
	end

	local termProgram = adapter.getEnv("TERM_PROGRAM")
	if termProgram ~= nil then
		local lowerProg = string.lower(termProgram)
		if lowerProg == "iterm.app" or lowerProg == "vscode" or lowerProg == "wezterm" or lowerProg == "hyper" then
			return "truecolor"
		end
	end

	local term = adapter.getEnv("TERM")
	if term ~= nil then
		local lowerTerm = string.lower(term)
		if string.find(lowerTerm, "truecolor", 1, true) ~= nil or string.find(lowerTerm, "24bit", 1, true) ~= nil then
			return "truecolor"
		end
		if string.find(lowerTerm, "256color", 1, true) ~= nil then
			return "256"
		end
	end

	return "16"
end

function Style.createTheme(overrides: PartialThemePreset?): ThemePreset
	return mergeTheme(overrides)
end

local function getThemeRoleStyles(theme: ThemePreset, roleName: ThemeRole): { StyleName }
	if roleName == "primary" then
		return theme.primary
	elseif roleName == "secondary" then
		return theme.secondary
	elseif roleName == "success" then
		return theme.success
	elseif roleName == "warning" then
		return theme.warning
	elseif roleName == "error" then
		return theme.error
	elseif roleName == "info" then
		return theme.info
	elseif roleName == "muted" then
		return theme.muted
	elseif roleName == "border" then
		return theme.border
	elseif roleName == "highlight" then
		return theme.highlight
	end
	return theme.title
end

function Style.new(options: StylerOptions?): Styler
	local opts: StylerOptions = options or {}
	local enabled = if opts.enabled ~= nil then opts.enabled else true
	local colorLevel: ColorLevel = if opts.colorLevel ~= nil
		then opts.colorLevel
		else (if enabled then "truecolor" else "none")
	if not enabled then
		colorLevel = "none"
	elseif colorLevel == "none" then
		enabled = false
	end

	local theme = mergeTheme(opts.theme)

	local styler: Styler = {
		enabled = enabled,
		colorLevel = colorLevel,
		theme = theme,

		chain = function(_self: Styler): StyleChain
			return makeChain(enabled, colorLevel, {}, {})
		end,

		style = function(_self: Styler, ...: StyleName): StyleChain
			local openCodes: { string } = {}
			local closeCodes: { string } = {}
			local count = select("#", ...)
			for i = 1, count do
				local name = select(i, ...)
				local pair = STYLE_CODES[name]
				if pair ~= nil then
					table.insert(openCodes, pair.open)
					table.insert(closeCodes, 1, pair.close)
				end
			end
			return makeChain(enabled, colorLevel, openCodes, closeCodes)
		end,

		role = function(self: Styler, roleName: ThemeRole, text: string): string
			local styleNames = getThemeRoleStyles(theme, roleName)
			if #styleNames == 0 then
				return text
			end
			return self:style(table.unpack(styleNames)):apply(text)
		end,

		bold = function(self: Styler, text: string): string
			return self:chain():bold():apply(text)
		end,
		dim = function(self: Styler, text: string): string
			return self:chain():dim():apply(text)
		end,
		italic = function(self: Styler, text: string): string
			return self:chain():italic():apply(text)
		end,
		underline = function(self: Styler, text: string): string
			return self:chain():underline():apply(text)
		end,
		inverse = function(self: Styler, text: string): string
			return self:chain():inverse():apply(text)
		end,
		strikethrough = function(self: Styler, text: string): string
			return self:chain():strikethrough():apply(text)
		end,

		red = function(self: Styler, text: string): string
			return self:chain():red():apply(text)
		end,
		green = function(self: Styler, text: string): string
			return self:chain():green():apply(text)
		end,
		yellow = function(self: Styler, text: string): string
			return self:chain():yellow():apply(text)
		end,
		blue = function(self: Styler, text: string): string
			return self:chain():blue():apply(text)
		end,
		magenta = function(self: Styler, text: string): string
			return self:chain():magenta():apply(text)
		end,
		cyan = function(self: Styler, text: string): string
			return self:chain():cyan():apply(text)
		end,
		white = function(self: Styler, text: string): string
			return self:chain():white():apply(text)
		end,
		gray = function(self: Styler, text: string): string
			return self:chain():gray():apply(text)
		end,

		fg256 = function(self: Styler, code: number, text: string): string
			return self:chain():fg256(code):apply(text)
		end,
		bg256 = function(self: Styler, code: number, text: string): string
			return self:chain():bg256(code):apply(text)
		end,
		rgb = function(self: Styler, r: number, g: number, b: number, text: string): string
			return self:chain():rgb(r, g, b):apply(text)
		end,
		bgRgb = function(self: Styler, r: number, g: number, b: number, text: string): string
			return self:chain():bgRgb(r, g, b):apply(text)
		end,
		hex = function(self: Styler, hexColor: string, text: string): string
			return self:chain():hex(hexColor):apply(text)
		end,
		bgHex = function(self: Styler, hexColor: string, text: string): string
			return self:chain():bgHex(hexColor):apply(text)
		end,
	}

	return styler
end

function Style.fromAdapter(adapter: RuntimeAdapter.RuntimeAdapter, theme: ThemeInput?): Styler
	local level = Style.detectColorLevel(adapter)
	return Style.new({
		enabled = level ~= "none",
		colorLevel = level,
		theme = theme,
	})
end

function Style.stripAnsi(text: string): string
	local stripped = string.gsub(text, ESC .. "%[[0-9;?]*[A-Za-z]", "")
	return stripped
end

function Style.visibleLength(text: string): number
	local plain = Style.stripAnsi(text)
	local len = utf8.len(plain)
	if len ~= nil then
		return len
	end
	return #plain
end

return table.freeze(Style)