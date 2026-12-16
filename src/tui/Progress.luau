--!strict

local RuntimeAdapter = require("../adapters/RuntimeAdapter")
local Style = require("./Style")
local Terminal = require("./Terminal")

export type SpinnerPreset = "dots" | "line" | "arc"

export type SpinnerOptions = {
	text: string?,
	preset: SpinnerPreset?,
	frames: { string }?,
	interval: number?,
	stream: Terminal.OutputStream?,
	styler: Style.Styler?,
	terminal: Terminal.Terminal?,
}

export type Spinner = {
	start: (self: Spinner, text: string?) -> (),
	tick: (self: Spinner) -> (),
	setText: (self: Spinner, text: string) -> (),
	succeed: (self: Spinner, text: string?) -> (),
	fail: (self: Spinner, text: string?) -> (),
	warn: (self: Spinner, text: string?) -> (),
	info: (self: Spinner, text: string?) -> (),
	stop: (self: Spinner) -> (),
	isRunning: (self: Spinner) -> boolean,
	spinWhile: <T>(self: Spinner, work: () -> T, text: string?) -> T,
}

export type ProgressBarOptions = {
	total: number,
	width: number?,
	title: string?,
	showPercent: boolean?,
	showEta: boolean?,
	showCount: boolean?,
	completeChar: string?,
	incompleteChar: string?,
	stream: Terminal.OutputStream?,
	styler: Style.Styler?,
	terminal: Terminal.Terminal?,
	clock: (() -> number)?,
}

export type ProgressBar = {
	update: (self: ProgressBar, current: number, message: string?) -> (),
	increment: (self: ProgressBar, delta: number?, message: string?) -> (),
	finish: (self: ProgressBar, message: string?) -> (),
	getProgress: (self: ProgressBar) -> (number, number),
}

export type TaskState = "pending" | "running" | "success" | "failed" | "skipped"

export type TaskEntry = {
	id: string,
	title: string,
	status: TaskState,
	detail: string?,
}

export type TaskStatusOptions = {
	stream: Terminal.OutputStream?,
	styler: Style.Styler?,
	terminal: Terminal.Terminal?,
}

export type TaskStatus = {
	addTask: (self: TaskStatus, id: string, title: string) -> (),
	startTask: (self: TaskStatus, id: string, detail: string?) -> (),
	completeTask: (self: TaskStatus, id: string, detail: string?) -> (),
	failTask: (self: TaskStatus, id: string, detail: string?) -> (),
	skipTask: (self: TaskStatus, id: string, detail: string?) -> (),
	getTasks: (self: TaskStatus) -> { TaskEntry },
	render: (self: TaskStatus) -> string,
}

export type MultiStepOptions = {
	steps: { string },
	stream: Terminal.OutputStream?,
	styler: Style.Styler?,
	terminal: Terminal.Terminal?,
}

export type MultiStepProgress = {
	start: (self: MultiStepProgress) -> (),
	next: (self: MultiStepProgress, detail: string?) -> (),
	completeCurrent: (self: MultiStepProgress, detail: string?) -> (),
	failCurrent: (self: MultiStepProgress, detail: string?) -> (),
	finish: (self: MultiStepProgress, message: string?) -> (),
	getCurrentStep: (self: MultiStepProgress) -> number,
}


local SPINNER_FRAMES: { [SpinnerPreset]: { string } } = {
	dots = { "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" },
	line = { "-", "\\", "|", "/" },
	arc = { "◜", "◠", "◝", "◞", "◡", "◟" },
}

local function formatDuration(seconds: number): string
	if seconds < 0 or seconds ~= seconds or seconds == math.huge then
		return "--:--"
	end
	local totalSec = math.floor(seconds + 0.5)
	local mins = math.floor(totalSec / 60)
	local secs = totalSec % 60
	if mins >= 60 then
		local hours = math.floor(mins / 60)
		local remMins = mins % 60
		return string.format("%dh %02dm", hours, remMins)
	end
	return string.format("%02d:%02d", mins, secs)
end

local function resolveTerminalAndStyler(
	adapter: RuntimeAdapter.RuntimeAdapter,
	terminalOpt: Terminal.Terminal?,
	stylerOpt: Style.Styler?,
	streamOpt: Terminal.OutputStream?
): (Terminal.Terminal, Style.Styler)
	local term = terminalOpt or Terminal.new(adapter, { stream = streamOpt or "stdout" })
	local styler = stylerOpt or Style.fromAdapter(adapter)
	return term, styler
end

local Progress = {}

function Progress.spinner(adapter: RuntimeAdapter.RuntimeAdapter, options: SpinnerOptions?): Spinner
	local opts: SpinnerOptions = options or {}
	local term, styler = resolveTerminalAndStyler(adapter, opts.terminal, opts.styler, opts.stream)
	local preset: SpinnerPreset = opts.preset or "dots"
	local frames = opts.frames or SPINNER_FRAMES[preset]
	if #frames == 0 then
		frames = SPINNER_FRAMES.line
	end

	local currentText = opts.text or ""
	local frameIndex = 1
	local running = false

	local function renderFrame(): ()
		local frame = frames[frameIndex]
		if term:supportsAnsi() then
			term:clearLine()
			term:write(styler:role("primary", frame) .. (if currentText ~= "" then " " .. currentText else ""))
		end
	end

	local function finishWith(symbol: string, role: Style.ThemeRole, text: string?): ()
		if text ~= nil then
			currentText = text
		end
		running = false
		if term:supportsAnsi() then
			term:clearLine()
			term:showCursor()
		end
		local prefix = styler:role(role, symbol)
		if currentText ~= "" then
			term:writeLine(prefix .. " " .. currentText)
		else
			term:writeLine(prefix)
		end
	end

	local spinner: Spinner = {
		start = function(_self: Spinner, text: string?): ()
			if text ~= nil then
				currentText = text
			end
			running = true
			frameIndex = 1
			if term:supportsAnsi() then
				term:hideCursor()
				renderFrame()
			else
				if currentText ~= "" then
					term:writeLine("... " .. currentText)
				end
			end
		end,

		tick = function(_self: Spinner): ()
			if not running then
				return
			end
			frameIndex = (frameIndex % #frames) + 1
			renderFrame()
		end,

		setText = function(_self: Spinner, text: string): ()
			currentText = text
			if running and term:supportsAnsi() then
				renderFrame()
			end
		end,

		succeed = function(_self: Spinner, text: string?): ()
			finishWith("✔", "success", text)
		end,

		fail = function(_self: Spinner, text: string?): ()
			finishWith("✖", "error", text)
		end,

		warn = function(_self: Spinner, text: string?): ()
			finishWith("⚠", "warning", text)
		end,

		info = function(_self: Spinner, text: string?): ()
			finishWith("ℹ", "info", text)
		end,

		stop = function(_self: Spinner): ()
			if not running then
				return
			end
			running = false
			if term:supportsAnsi() then
				term:clearLine()
				term:showCursor()
			end
		end,

		isRunning = function(_self: Spinner): boolean
			return running
		end,

		spinWhile = function<T>(self: Spinner, work: () -> T, text: string?): T
			self:start(text)
			local ok, result = pcall(work)
			if ok then
				self:succeed()
				return result
			end
			self:fail()
			error(result)
		end,
	}

	return spinner
end

function Progress.bar(adapter: RuntimeAdapter.RuntimeAdapter, options: ProgressBarOptions): ProgressBar
	local term, styler = resolveTerminalAndStyler(adapter, options.terminal, options.styler, options.stream)
	local total = math.max(1, options.total)
	local barWidth = math.max(5, options.width or 24)
	local title = options.title or ""
	local showPercent = if options.showPercent ~= nil then options.showPercent else true
	local showEta = if options.showEta ~= nil then options.showEta else true
	local showCount = if options.showCount ~= nil then options.showCount else true
	local completeChar = options.completeChar or "█"
	local incompleteChar = options.incompleteChar or "░"
	local clockFn = options.clock or os.clock

	local current = 0
	local startTime = clockFn()
	local lastLoggedMilestone = -1

	local function buildLine(message: string?): string
		local ratio = math.clamp(current / total, 0, 1)
		local filled = math.floor(ratio * barWidth + 0.5)
		local empty = barWidth - filled
		local bar = "["
			.. styler:role("primary", string.rep(completeChar, filled))
			.. styler:role("muted", string.rep(incompleteChar, empty))
			.. "]"

		local parts: { string } = {}
		if title ~= "" then
			table.insert(parts, styler:role("title", title))
		end
		table.insert(parts, bar)
		if showPercent then
			table.insert(parts, string.format("%3d%%", math.floor(ratio * 100 + 0.5)))
		end
		if showCount then
			table.insert(parts, string.format("%d/%d", current, total))
		end
		if showEta and current > 0 and current < total then
			local elapsed = math.max(0, clockFn() - startTime)
			local rate = current / math.max(elapsed, 0.0001)
			local eta = (total - current) / rate
			table.insert(parts, styler:role("muted", "ETA " .. formatDuration(eta)))
		end
		if message ~= nil and message ~= "" then
			table.insert(parts, message)
		end
		return table.concat(parts, " ")
	end

	local barObj: ProgressBar = {
		update = function(_self: ProgressBar, nextCurrent: number, message: string?): ()
			current = math.clamp(nextCurrent, 0, total)
			local line = buildLine(message)
			if term:supportsAnsi() then
				term:clearLine()
				term:write(line)
			else
				local percent = math.floor((current / total) * 100 + 0.5)
				local milestone = math.floor(percent / 25) * 25
				if milestone > lastLoggedMilestone or current == total then
					lastLoggedMilestone = milestone
					term:writeLine(line)
				end
			end
		end,

		increment = function(self: ProgressBar, delta: number?, message: string?): ()
			self:update(current + (delta or 1), message)
		end,

		finish = function(_self: ProgressBar, message: string?): ()
			current = total
			local line = buildLine(message)
			if term:supportsAnsi() then
				term:clearLine()
				term:writeLine(line)
			elseif lastLoggedMilestone < 100 then
				lastLoggedMilestone = 100
				term:writeLine(line)
			end
		end,

		getProgress = function(_self: ProgressBar): (number, number)
			return current, total
		end,
	}

	return barObj
end

function Progress.taskStatus(adapter: RuntimeAdapter.RuntimeAdapter, options: TaskStatusOptions?): TaskStatus
	local opts: TaskStatusOptions = options or {}
	local term, styler = resolveTerminalAndStyler(adapter, opts.terminal, opts.styler, opts.stream)
	local tasks: { TaskEntry } = {}
	local indexById: { [string]: number } = {}

	local function getSymbol(state: TaskState): string
		if state == "pending" then
			return styler:role("muted", "○")
		elseif state == "running" then
			return styler:role("primary", "◐")
		elseif state == "success" then
			return styler:role("success", "✔")
		elseif state == "failed" then
			return styler:role("error", "✖")
		end
		return styler:role("warning", "↷")
	end

	local function renderText(): string
		local lines: { string } = {}
		for _, entry in tasks do
			local line = getSymbol(entry.status) .. " " .. entry.title
			if entry.detail ~= nil and entry.detail ~= "" then
				line ..= " " .. styler:role("muted", "(" .. entry.detail .. ")")
			end
			table.insert(lines, line)
		end
		return table.concat(lines, "\n")
	end

	local function updateTask(id: string, status: TaskState, detail: string?): ()
		local idx = indexById[id]
		if idx == nil then
			return
		end
		local entry = tasks[idx]
		entry.status = status
		entry.detail = detail
		local line = getSymbol(status) .. " " .. entry.title
		if detail ~= nil and detail ~= "" then
			line ..= " " .. styler:role("muted", "(" .. detail .. ")")
		end
		term:writeLine(line)
	end

	local tracker: TaskStatus = {
		addTask = function(_self: TaskStatus, id: string, title: string): ()
			if indexById[id] ~= nil then
				return
			end
			local entry: TaskEntry = {
				id = id,
				title = title,
				status = "pending",
				detail = nil,
			}
			table.insert(tasks, entry)
			indexById[id] = #tasks
		end,

		startTask = function(_self: TaskStatus, id: string, detail: string?): ()
			updateTask(id, "running", detail)
		end,

		completeTask = function(_self: TaskStatus, id: string, detail: string?): ()
			updateTask(id, "success", detail)
		end,

		failTask = function(_self: TaskStatus, id: string, detail: string?): ()
			updateTask(id, "failed", detail)
		end,

		skipTask = function(_self: TaskStatus, id: string, detail: string?): ()
			updateTask(id, "skipped", detail)
		end,

		getTasks = function(_self: TaskStatus): { TaskEntry }
			local copy: { TaskEntry } = {}
			for i, item in tasks do
				copy[i] = {
					id = item.id,
					title = item.title,
					status = item.status,
					detail = item.detail,
				}
			end
			return copy
		end,

		render = function(_self: TaskStatus): string
			return renderText()
		end,
	}

	return tracker
end

function Progress.multiStep(adapter: RuntimeAdapter.RuntimeAdapter, options: MultiStepOptions): MultiStepProgress
	local term, styler = resolveTerminalAndStyler(adapter, options.terminal, options.styler, options.stream)
	local steps = options.steps
	local total = #steps
	local currentStep = 0

	local function printStep(index: number, symbol: string, role: Style.ThemeRole, detail: string?): ()
		if index < 1 or index > total then
			return
		end
		local label = styler:role("muted", string.format("[%d/%d]", index, total))
		local statusIcon = styler:role(role, symbol)
		local line = string.format("%s %s %s", label, statusIcon, steps[index])
		if detail ~= nil and detail ~= "" then
			line ..= " " .. styler:role("muted", "- " .. detail)
		end
		term:writeLine(line)
	end

	local multi: MultiStepProgress = {
		start = function(self: MultiStepProgress): ()
			if total == 0 then
				return
			end
			if currentStep == 0 then
				self:next()
			end
		end,

		next = function(_self: MultiStepProgress, detail: string?): ()
			if currentStep < total then
				currentStep += 1
				printStep(currentStep, "▶", "primary", detail)
			end
		end,

		completeCurrent = function(_self: MultiStepProgress, detail: string?): ()
			if currentStep >= 1 and currentStep <= total then
				printStep(currentStep, "✔", "success", detail)
			end
		end,

		failCurrent = function(_self: MultiStepProgress, detail: string?): ()
			if currentStep >= 1 and currentStep <= total then
				printStep(currentStep, "✖", "error", detail)
			end
		end,

		finish = function(_self: MultiStepProgress, message: string?): ()
			local msg = message or "All steps completed"
			term:writeLine(styler:role("success", "✔") .. " " .. msg)
		end,

		getCurrentStep = function(_self: MultiStepProgress): number
			return currentStep
		end,
	}

	return multi
end

return table.freeze(Progress)
