--!nocheck
--[[
	The rules behind tools/audit. They find known-dangerous patterns. They cannot
	prove that server rules are right: read every remote handler yourself too.

	To accept a finding, explain why on the same line or the line above:
		-- audit-allow raw-remote: third-party module, reviewed on 2026-01-05
]]

local fs = require("@lune/fs")
local Shell = require("./shell")
local Source = require("./source")

local Audit = {}

-- where: "server", "client", or nil for anywhere. text: also look inside strings.
-- minLength: ignore the match unless its capture is at least this long.
Audit.RULES = {
	{
		id = "remote-code",
		level = "error",
		pattern = "require%s*%(%s*%d+%s*%)",
		why = "loads code by asset id; its owner can change it at any time. Vendor a reviewed copy instead.",
	},
	{
		id = "loadstring",
		level = "error",
		pattern = "%f[%w_]loadstring%s*%(",
		why = "runs text as code. If a client can influence the text, they own the server.",
	},
	{
		id = "environment",
		level = "error",
		pattern = "%f[%w_][gs]etfenv%s*%(",
		why = "often hides a backdoor, and turns off Luau's optimisations.",
	},
	{
		id = "invoke-client",
		level = "error",
		pattern = ":InvokeClient%s*%(",
		why = "a client that never answers holds the server thread forever. Send an event instead.",
	},
	{
		id = "raw-remote",
		level = "error",
		pattern = "%.OnServerEvent%f[%W]",
		skip = "ServerNet",
		why = "bypasses the validation and rate limits in ServerNet.",
	},
	{
		id = "raw-remote",
		level = "error",
		pattern = "%.OnServerInvoke%f[%W]",
		skip = "ServerNet",
		why = "bypasses the validation and rate limits in ServerNet.",
	},
	{
		id = "purchase-signal",
		level = "error",
		pattern = "PromptProductPurchaseFinished",
		where = "server",
		why = "does not prove a purchase happened. Grant products in ProcessReceipt only.",
	},
	{
		id = "blind-save",
		level = "warn",
		pattern = ":SetAsync%s*%(",
		why = "overwrites whatever another server saved. Use PlayerData, or UpdateAsync.",
	},
	{
		id = "legacy-scheduler",
		level = "warn",
		pattern = "[^%w_%.:](wait%s*%()",
		why = "is throttled and imprecise. Use task.wait.",
	},
	{
		id = "legacy-scheduler",
		level = "warn",
		pattern = "[^%w_%.:](spawn%s*%()",
		why = "is throttled and imprecise. Use task.spawn or task.defer.",
	},
	{
		id = "legacy-scheduler",
		level = "warn",
		pattern = "[^%w_%.:](delay%s*%()",
		why = "is throttled and imprecise. Use task.delay.",
	},
	{
		id = "server-tween",
		level = "warn",
		pattern = "TweenService%s*:%s*Create",
		where = "server",
		why = "replicates every step to every player. Tween on the client.",
	},
	{
		id = "server-only",
		level = "error",
		pattern = "ServerScriptService",
		where = "client",
		text = true,
		why = "is empty on clients.",
	},
	{
		id = "server-only",
		level = "error",
		pattern = "ServerStorage",
		where = "client",
		text = true,
		why = "is empty on clients.",
	},
	{
		id = "lighting-technology",
		level = "warn",
		pattern = "Lighting%.Technology",
		why = "is deprecated and cannot be set by scripts. Use Lighting.LightingStyle in Studio.",
	},
	{
		id = "secret",
		level = "error",
		pattern = "_|WARNING:%-DO%-NOT%-SHARE",
		text = true,
		why = "is a Roblox login cookie. Remove it and sign out of all sessions now.",
	},
	{
		id = "secret",
		level = "error",
		pattern = "discord%w*%.com/api/webhooks/%d+/",
		text = true,
		why = "is a webhook address anyone can post to. Use HttpService:GetSecret.",
	},
	{
		id = "secret",
		level = "error",
		pattern = "[xX]%-[aA][pP][iI]%-[kK][eE][yY][\"'%]%s=:,]+([%w+/=_%-]+)",
		minLength = 20,
		text = true,
		why = "looks like an API key. Use HttpService:GetSecret.",
	},
}

--- "server", "client" or "shared", judged from the path as Rojo projects lay it out.
function Audit.sideOf(path)
	local lower = "/" .. path:lower():gsub("\\", "/")
	if lower:find("/server", 1, true) or lower:find("%.server%.luau?$") then
		return "server"
	elseif
		lower:find("/client", 1, true)
		or lower:find("/starter", 1, true)
		or lower:find("%.client%.luau?$")
	then
		return "client"
	end
	return "shared"
end

--- Findings for one file: { { id, level, path, line, why } }
function Audit.scan(path, source)
	local findings = {}
	local side = Audit.sideOf(path)
	local original = source:split("\n")
	local withoutComments, codeOnly = Source.strip(source)
	local textLines, codeLines = withoutComments:split("\n"), codeOnly:split("\n")

	for _, rule in Audit.RULES do
		local applies = (rule.where == nil or rule.where == side)
			and not (rule.skip and path:find(rule.skip, 1, true))
		if applies then
			for number, line in if rule.text then textLines else codeLines do
				local match = (" " .. line):match(rule.pattern)
				if match and #match >= (rule.minLength or 0) then
					local marker = `audit-allow {rule.id}:%s*%S`
					marker = marker:gsub("%-", "%%-")
					local accepted = (original[number] or ""):find(marker)
						or (original[number - 1] or ""):find(marker)
					if not accepted then
						table.insert(findings, {
							id = rule.id,
							level = rule.level,
							path = path,
							line = number,
							why = rule.why,
						})
					end
				end
			end
		end
	end
	return findings
end

--- Scans a game folder. Returns findings and how many files were read.
function Audit.run(root)
	local source = if fs.isDir(`{root}/src`) then `{root}/src` else root
	local findings, receiptHandlers, count = {}, {}, 0
	local passSignal, checksOwnership, hasServerNet = nil, false, false

	for _, path in Shell.walk(source, { ".luau", ".lua" }) do
		hasServerNet = hasServerNet or path:find("/ServerNet.luau", 1, true) ~= nil
		if not path:find("/Vendor/", 1, true) then
			count += 1
			local text = fs.readFile(path)
			for _, finding in Audit.scan(path, text) do
				table.insert(findings, finding)
			end
			local _, code = Source.strip(text)
			for number, line in code:split("\n") do
				if line:find("%.ProcessReceipt%s*=[^=]") then
					table.insert(receiptHandlers, { path = path, line = number })
				end
				if
					line:find("PromptGamePassPurchaseFinished", 1, true)
					and Audit.sideOf(path) == "server"
				then
					passSignal = passSignal or { path = path, line = number }
				end
				checksOwnership = checksOwnership or line:find("GetPassOwnershipAsync", 1, true) ~= nil
			end
		end
	end

	-- Games with their own networking have nothing to bypass, but someone should still look.
	if not hasServerNet then
		for _, finding in findings do
			if finding.id == "raw-remote" then
				finding.level = "warn"
				finding.why =
					"check by hand that this handler validates types, ownership, distance, cost and how often it is called."
			end
		end
	end

	if passSignal and not checksOwnership then
		table.insert(findings, {
			id = "pass-trial",
			level = "warn",
			path = passSignal.path,
			line = passSignal.line,
			why = "also fires for free trials. Before saving anything permanent, confirm with GetPassOwnershipAsync.",
		})
	end

	if #receiptHandlers > 1 then
		for _, handler in receiptHandlers do
			table.insert(findings, {
				id = "receipt-handlers",
				level = "error",
				path = handler.path,
				line = handler.line,
				why = "ProcessReceipt is set in more than one place; only the last one counts.",
			})
		end
	end

	-- "Unified" is what Studio itself saves now. Without it, Studio converts the lighting when it opens the file.
	for _, path in Shell.walk(root, { ".project.json" }) do
		for value in fs.readFile(path):gmatch('"Technology"%s*:%s*([^,}%s]+)') do
			if value ~= '"Unified"' then
				table.insert(findings, {
					id = "lighting-technology",
					level = "warn",
					path = path,
					line = 1,
					why = 'Lighting.Technology is deprecated. Use "Unified", and choose the look with LightingStyle.',
				})
			end
		end
	end

	table.sort(findings, function(a, b)
		if a.level ~= b.level then
			return a.level == "error"
		end
		if a.path ~= b.path then
			return a.path < b.path
		end
		return a.line < b.line
	end)
	return findings, count
end

function Audit.describe(finding)
	return `{finding.level:upper()} {finding.path}:{finding.line} [{finding.id}] {finding.why}`
end

return Audit
