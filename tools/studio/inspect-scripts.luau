--[[
	Reads every script under ROOT and flags the signs of a backdoor. Use it on
	anything from the Creator Store BEFORE it leaves quarantine:

	1. Insert the asset into ServerStorage.Quarantine (scripts do not run there).
	2. Set ROOT below and run this with execute_luau, datamodel_type "Edit".
	3. Read every flagged script yourself. Prefer deleting all scripts from
	   decorative models: scenery does not need code.

	File: lune run tools/inspect-place path/to/model.rbxm

	Returns JSON. No findings means no known signs, not proof that it is safe.
]]

local ROOT = game -- for example game.ServerStorage.Quarantine

local SIGNS = {
	{ "remote-code", "require%s*%(%s*%d+", "loads code by asset id" },
	{ "remote-code", "require%s*%(%s*tonumber", "loads code by a hidden id" },
	{ "loadstring", "loadstring%s*%(", "runs text as code" },
	{ "environment", "[gs]etfenv", "reads or replaces a script's environment" },
	{ "insert-asset", "InsertService", "inserts other assets while the game runs" },
	{ "web-request", "Async%s*%(%s*[\"'`]https?:", "contacts a website" },
	{ "webhook", "webhook", "mentions a webhook" },
	{ "teleport", "TeleportService", "can send players to another game" },
	{ "purchase-prompt", "MarketplaceService", "can prompt purchases" },
	{ "hidden-text", "\\%d%d%d?\\%d%d%d?\\%d%d%d?\\%d%d%d?", "spells out text as character codes" },
	{ "hidden-text", "string%.reverse", "reverses text, often to hide a word" },
	{ "hidden-text", "string%.char%s*%(%s*%d+%s*,%s*%d+%s*,%s*%d+", "builds text from character codes" },
	{ "runs-hidden", "setparent%s*%(%s*nil", "hides itself" },
}
local SUSPICIOUS_NAMES = {
	"vaccine",
	"antilag",
	"anti lag",
	"fixlag",
	"virus",
	"infect",
	"spread",
	"4d being",
	"propergrammerneeded",
}
local LONG_LINE = 1000

local scripts, findings = 0, {}

local function flag(instance, id, why, line)
	table.insert(findings, { script = instance:GetFullName(), sign = id, why = why, line = line })
end

for _, instance in ROOT:GetDescendants() do
	if instance:IsA("LuaSourceContainer") then
		scripts += 1
		local source = instance.Source
		for _, sign in SIGNS do
			local position = source:find(sign[2])
			if position then
				local _, line = source:sub(1, position):gsub("\n", "")
				flag(instance, sign[1], sign[3], line + 1)
			end
		end
		local number = 0
		for text in (source .. "\n"):gmatch("([^\n]*)\n") do
			number += 1
			if #text > LONG_LINE then
				flag(instance, "long-line", `a line of {#text} characters may hide code off screen`, number)
				break
			end
		end
		local lowerName = instance.Name:lower()
		for _, name in SUSPICIOUS_NAMES do
			if lowerName:find(name, 1, true) then
				flag(instance, "name", "has a name common among infected models")
			end
		end
	end
end

return game:GetService("HttpService"):JSONEncode({ scripts = scripts, findings = findings })
