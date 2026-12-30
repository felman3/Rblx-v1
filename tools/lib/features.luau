--!nocheck
--[[
	Keeps docs/features.toml honest. A feature may only be "verified" when every
	kind of evidence is filled in, so unfinished work cannot be marked done.
]]

local fs = require("@lune/fs")
local serde = require("@lune/serde")

local Features = {}

Features.STATUSES = { "planned", "building", "built", "verified", "dropped" }
Features.EVIDENCE = { "tests", "studio", "multiplayer", "mobile", "regression" }

local EMPTY_WORDS =
	{ ["todo"] = true, ["tbd"] = true, ["yes"] = true, ["ok"] = true, ["done"] = true, ["n/a"] = true }

local function isEvidence(value)
	if type(value) ~= "string" then
		return false
	end
	local text = value:lower():gsub("^%s+", ""):gsub("%s+$", "")
	if #text < 12 or EMPTY_WORDS[text] or text:find("unverified", 1, true) then
		return false
	end
	return true
end

--- Returns a list of problems and a count per status.
function Features.check(path)
	local problems, counts = {}, {}
	if not fs.isFile(path) then
		return { `{path} is missing` }, counts
	end
	local decoded, document = pcall(serde.decode, "toml", fs.readFile(path))
	if not decoded then
		return { `{path} is not valid TOML: {document}` }, counts
	end

	local seen = {}
	for index, feature in document.feature or {} do
		local name = feature.id or `feature number {index}`
		local function problem(text)
			table.insert(problems, `{name}: {text}`)
		end

		if type(feature.id) ~= "string" or type(feature.goal) ~= "string" then
			problem("needs an id and a goal")
		elseif seen[feature.id] then
			problem("this id is used twice")
		end
		seen[name] = true

		if not table.find(Features.STATUSES, feature.status) then
			problem(`status must be one of {table.concat(Features.STATUSES, ", ")}`)
		else
			counts[feature.status] = (counts[feature.status] or 0) + 1
		end

		if feature.status == "verified" then
			for _, kind in Features.EVIDENCE do
				local value = (feature.evidence or {})[kind]
				if not isEvidence(value) then
					problem(
						`is marked verified, but its "{kind}" evidence is missing or empty. `
							.. "Say what was run and what happened, or why it does not apply."
					)
				end
			end
		end
	end
	return problems, counts
end

return Features
