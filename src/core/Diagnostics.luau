--!strict

local Types = require("./Types")
local HelpGenerator = require("./HelpGenerator")

type CommandNode = Types.CommandNode
type StructuredError = Types.StructuredError

local Diagnostics = {}

function Diagnostics.levenshtein(a: string, b: string): number
	local la = #a
	local lb = #b
	if la == 0 then
		return lb
	end
	if lb == 0 then
		return la
	end

	local sa = string.lower(a)
	local sb = string.lower(b)

	local prev: { number } = {}
	local curr: { number } = {}
	for j = 0, lb do
		prev[j] = j
	end

	for i = 1, la do
		curr[0] = i
		local ca = string.sub(sa, i, i)
		for j = 1, lb do
			local cb = string.sub(sb, j, j)
			local cost = if ca == cb then 0 else 1
			local del = prev[j] + 1
			local ins = curr[j - 1] + 1
			local sub = prev[j - 1] + cost
			local m = del
			if ins < m then
				m = ins
			end
			if sub < m then
				m = sub
			end
			curr[j] = m
		end
		for j = 0, lb do
			prev[j] = curr[j]
		end
	end

	return prev[lb]
end

function Diagnostics.suggest(input: string, candidates: { string }, maxDistance: number?): string?
	if #candidates == 0 then
		return nil
	end

	local threshold = if maxDistance ~= nil then maxDistance else math.max(2, math.floor(#input / 2))
	local bestCandidate: string? = nil
	local bestDist = threshold + 1

	for _, candidate in candidates do
		local dist = Diagnostics.levenshtein(input, candidate)
		if dist < bestDist then
			bestDist = dist
			bestCandidate = candidate
		end
	end

	if bestDist <= threshold then
		return bestCandidate
	end
	return nil
end

local function collectCommandCandidates(cmd: CommandNode): { string }
	local candidates: { string } = {}
	for _, child in HelpGenerator.collectVisibleChildren(cmd) do
		table.insert(candidates, child:getName())
		for _, aliasName in child:getAliases() do
			table.insert(candidates, aliasName)
		end
	end
	return candidates
end

local function collectOptionCandidates(cmd: CommandNode, root: CommandNode?): { string }
	local candidates: { string } = { "--help" }
	local hasVersion = cmd:getVersion() ~= nil or (root ~= nil and root:getVersion() ~= nil)
	if hasVersion then
		table.insert(candidates, "--version")
	end

	for _, opt in HelpGenerator.collectVisibleOptions(cmd) do
		table.insert(candidates, "--" .. opt.name)
		if opt.negatable and opt.type == "boolean" then
			table.insert(candidates, "--no-" .. opt.name)
		end
	end
	return candidates
end

local function stripOptionValue(rawOpt: string): string
	local eqPos = string.find(rawOpt, "=", 1, true)
	if eqPos ~= nil then
		return string.sub(rawOpt, 1, eqPos - 1)
	end
	return rawOpt
end

function Diagnostics.formatError(err: StructuredError, cmd: CommandNode, root: CommandNode?): string
	local lines: { string } = {}
	table.insert(lines, "Error: " .. err.message)

	if err.kind == "UnknownCommand" and err.target ~= nil then
		local candidates = collectCommandCandidates(cmd)
		local suggestion = Diagnostics.suggest(err.target, candidates)
		if suggestion ~= nil then
			table.insert(lines, "")
			table.insert(lines, string.format("  Did you mean '%s'?", suggestion))
		end
	elseif err.kind == "UnknownOption" and err.target ~= nil then
		local rawTarget = stripOptionValue(err.target)
		if string.sub(rawTarget, 1, 2) == "--" then
			local candidates = collectOptionCandidates(cmd, root)
			local suggestion = Diagnostics.suggest(rawTarget, candidates)
			if suggestion ~= nil then
				table.insert(lines, "")
				table.insert(lines, string.format("  Did you mean '%s'?", suggestion))
			end
		end
	elseif err.hint ~= nil and err.hint ~= "" then
		table.insert(lines, "  Hint: " .. err.hint)
	end

	table.insert(lines, "")
	table.insert(lines, "Usage:")
	table.insert(lines, "  " .. HelpGenerator.generateUsage(cmd))
	table.insert(lines, "")
	table.insert(lines, string.format("Run '%s --help' for more information.", table.concat(cmd:getPath(), " ")))

	return table.concat(lines, "\n") .. "\n"
end

function Diagnostics.formatErrors(errors: { StructuredError }, cmd: CommandNode, root: CommandNode?): string
	if #errors == 0 then
		return ""
	end
	if #errors == 1 then
		return Diagnostics.formatError(errors[1], cmd, root)
	end

	local lines: { string } = {}
	for idx, err in errors do
		table.insert(lines, string.format("Error %d: %s", idx, err.message))
		if err.kind == "UnknownCommand" and err.target ~= nil then
			local suggestion = Diagnostics.suggest(err.target, collectCommandCandidates(cmd))
			if suggestion ~= nil then
				table.insert(lines, string.format("  Did you mean '%s'?", suggestion))
			end
		elseif err.kind == "UnknownOption" and err.target ~= nil then
			local rawTarget = stripOptionValue(err.target)
			if string.sub(rawTarget, 1, 2) == "--" then
				local suggestion = Diagnostics.suggest(rawTarget, collectOptionCandidates(cmd, root))
				if suggestion ~= nil then
					table.insert(lines, string.format("  Did you mean '%s'?", suggestion))
				end
			end
		end
	end

	table.insert(lines, "")
	table.insert(lines, "Usage:")
	table.insert(lines, "  " .. HelpGenerator.generateUsage(cmd))
	table.insert(lines, "")
	table.insert(lines, string.format("Run '%s --help' for more information.", table.concat(cmd:getPath(), " ")))

	return table.concat(lines, "\n") .. "\n"
end

return table.freeze(Diagnostics)
