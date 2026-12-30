--!nocheck
--[[
	Tests for the tools themselves:  lune run tools/selftest

	Each rule is tried against code it must catch and code it must leave alone.
]]

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local Audit = require("./lib/audit")
local Features = require("./lib/features")
local Shell = require("./lib/shell")
local Simulation = require("./simulate-economy")
local Source = require("./lib/source")

local passed, failed = 0, 0
local function check(name, condition)
	if condition then
		passed += 1
	else
		failed += 1
		print(`FAIL  {name}`)
	end
end

local WORK = "tools/.selftest"
if fs.isDir(WORK) then
	fs.removeDir(WORK)
end
fs.writeDir(WORK)

-- Source.strip ----------------------------------------------------------------

local text, code = Source.strip('a() -- b()\nlocal s = "c()" --[[ d()\n e() ]] f() [=[ g() ]=] `h {i()}`')
check("comments are blanked", not text:find("b()", 1, true) and not text:find("e()", 1, true))
check("strings are kept in the text version", text:find("c()", 1, true) ~= nil)
check(
	"strings are blanked in the code version",
	not code:find("c()", 1, true) and not code:find("g()", 1, true)
)
check("code after a block comment survives", code:find("f()", 1, true) ~= nil)
check("code inside interpolated strings survives", code:find("i()", 1, true) ~= nil)
check("line count is unchanged", #code:split("\n") == 3)

-- Audit rules -----------------------------------------------------------------

local CASES = {
	{ "remote-code", "src/server/A.luau", "local x = require(123456)" },
	{ "loadstring", "src/server/A.luau", "loadstring(text)()" },
	{ "environment", "src/shared/A.luau", "local e = getfenv()" },
	{ "invoke-client", "src/server/A.luau", "remote:InvokeClient(player)" },
	{ "raw-remote", "src/server/A.luau", "remote.OnServerEvent:Connect(f)" },
	{ "raw-remote", "src/server/A.luau", "remote.OnServerInvoke = f" },
	{ "purchase-signal", "src/server/A.luau", "Market.PromptProductPurchaseFinished:Connect(f)" },
	{ "blind-save", "src/server/A.luau", "store:SetAsync(key, value)" },
	{ "legacy-scheduler", "src/server/A.luau", "wait(1)" },
	{ "legacy-scheduler", "src/server/A.luau", "spawn(f)" },
	{ "server-tween", "src/server/A.luau", "TweenService:Create(part, info, goal)" },
	{ "server-only", "src/client/A.luau", 'game:GetService("ServerStorage")' },
	{ "lighting-technology", "src/client/A.luau", "Lighting.Technology = x" },
	{ "secret", "src/server/A.luau", 'local c = "_|WARNING:-DO-NOT-SHARE-THIS"' },
	{ "secret", "src/server/A.luau", 'local u = "https://discord.com/api/webhooks/123/abc"' },
	{ "secret", "src/server/A.luau", '["x-api-key"] = "abcdefghijklmnopqrstuvwxyz123456"' },
}
for _, case in CASES do
	local findings = Audit.scan(case[2], case[3])
	check(`{case[1]} is caught in: {case[3]}`, #findings == 1 and findings[1].id == case[1])
	check(`{case[1]} is ignored in a comment`, #Audit.scan(case[2], "-- " .. case[3]) == 0)
end

local INNOCENT = {
	{ "src/server/A.luau", 'local x = require("./Config")' },
	{ "src/server/A.luau", "local x = require(script.Parent.Config)" },
	{ "src/server/A.luau", "task.wait(1) task.spawn(f) task.delay(1, f) signal:Wait()" },
	{ "src/server/Net/ServerNet.luau", "remote.OnServerEvent:Connect(f)" },
	{ "src/client/A.luau", "TweenService:Create(part, info, goal)" },
	{ "src/client/A.luau", "remote.OnClientEvent:Connect(f)" },
	{ "src/server/A.luau", 'headers["x-api-key"] = HttpService:GetSecret("k")' },
	{ "src/server/A.luau", 'print("wait(1) loadstring(x)")' },
}
for _, case in INNOCENT do
	local findings = Audit.scan(case[1], case[2])
	check(`left alone: {case[2]}`, #findings == 0)
end

check(
	"audit-allow with a reason is respected",
	#Audit.scan(
			"src/server/A.luau",
			"-- audit-allow blind-save: counter reset, reviewed\nstore:SetAsync(k, 0)"
		) == 0
)
check(
	"audit-allow without a reason is not",
	#Audit.scan("src/server/A.luau", "-- audit-allow blind-save:\nstore:SetAsync(k, 0)") == 1
)
check(
	"audit-allow for another rule is not",
	#Audit.scan("src/server/A.luau", "-- audit-allow loadstring: no\nstore:SetAsync(k, 0)") == 1
)

fs.writeDir(`{WORK}/game/src/server`)
fs.writeFile(`{WORK}/game/src/server/A.luau`, "Market.ProcessReceipt = a")
fs.writeFile(`{WORK}/game/src/server/B.luau`, "Market.ProcessReceipt = b")
check("two receipt handlers are caught", #Audit.run(`{WORK}/game`) == 2)

fs.writeDir(`{WORK}/other/src/server`)
fs.writeFile(
	`{WORK}/other/src/server/A.luau`,
	"remote.OnServerEvent:Connect(f)\nMarket.PromptGamePassPurchaseFinished:Connect(g)"
)
local other = Audit.run(`{WORK}/other`)
check(
	"a game with its own networking gets advice, not an error",
	other[1].id == "raw-remote" and other[1].level == "warn"
)
check("granting passes without an ownership check is noticed", #other == 2 and other[2].id == "pass-trial")
fs.writeFile(`{WORK}/other/src/server/B.luau`, "local owned = Market:GetPassOwnershipAsync(player, id)")
check("an ownership check settles it", #Audit.run(`{WORK}/other`) == 1)
fs.writeDir(`{WORK}/other/src/server/Net`)
fs.writeFile(`{WORK}/other/src/server/Net/ServerNet.luau`, "")
check("a game with ServerNet still gets an error", Audit.run(`{WORK}/other`)[1].level == "error")

-- Feature list ----------------------------------------------------------------

local function features(status, evidence)
	local lines = { "[[feature]]", 'id = "x"', 'goal = "y"', `status = "{status}"`, "[feature.evidence]" }
	for _, kind in Features.EVIDENCE do
		table.insert(lines, `{kind} = "{evidence}"`)
	end
	fs.writeFile(`{WORK}/features.toml`, table.concat(lines, "\n"))
	return #Features.check(`{WORK}/features.toml`)
end
check("built without evidence is fine", features("built", "") == 0)
check("verified without evidence is refused", features("verified", "") == #Features.EVIDENCE)
check("verified with a vague answer is refused", features("verified", "done") == #Features.EVIDENCE)
check("verified but labelled UNVERIFIED is refused", features("verified", "UNVERIFIED: no Studio") > 0)
check("verified with evidence is accepted", features("verified", "2-player test on 3 Jan: both paid") == 0)
check("unknown statuses are refused", features("finished", "") == 1)

-- Economy ---------------------------------------------------------------------

local function near(a, b)
	return math.abs(a - b) < 1e-3
end
local plain = Simulation.odds(0.01)
check("a 1% drop takes 100 tries on average", near(plain.average, 100))
check("half have a 1% drop by try 69", plain.median == 69)
check("1 in 100 still lack it after 458 tries", plain.veryUnlucky == 459)
local pity = Simulation.odds(0.01, 90)
check("a guarantee caps the wait", pity.veryUnlucky == 90)
check("and raises the true rate", near(pity.average, (1 - 0.99 ^ 90) / 0.01))
check("a certain drop takes one try", Simulation.odds(1).average == 1)

local flat = {
	income = function(owned)
		return if owned.pump then 20 else 10
	end,
	purchases = { { id = "pump", cost = 100 }, { id = "hat", cost = 400 } },
}
local run = Simulation.play(flat, { minutesPerDay = 60, skill = 1 }, 1)
check(
	"income upgrades are bought first, when affordable",
	run.log[1].id == "pump" and run.log[1].minute == 10
)
check("later income includes the upgrade", run.log[2].minute == 30)
check("the longest wait is found", run.longestGap == 20 and run.longestGapFrom == 10)
check("running out of goals is noticed", run.finishedAt == 30)
check("nothing is lost: earned = spent + held", run.earned == 100 + 400 + run.balance)

-- Place inspection ------------------------------------------------------------

local function modelWith(name, source)
	local model = roblox.Instance.new("Model")
	local part = roblox.Instance.new("Part")
	part.Size = roblox.Vector3.new(1, 1, 1)
	part.CastShadow = true
	part.Parent = model
	local script = roblox.Instance.new("Script")
	script.Name = name
	script.Source = source
	script.Parent = model
	local path = `{WORK}/model.rbxm`
	fs.writeFile(path, roblox.serializeModel({ model }))
	local run = Shell.run("lune", { "run", "tools/inspect-place", path, "--json" })
	return serde.decode("json", run.output)
end

local backdoor = modelWith("Fix", 'local a = 1\nrequire(987654321).go()\nlocal s = "\\104\\116\\116\\112"')
check("a backdoor is flagged", #backdoor.scripts.findings == 2)
check("with its line number", backdoor.scripts.findings[1].line == 2)
local clean =
	modelWith("Spin", "while true do script.Parent.CFrame *= CFrame.Angles(0, 0.1, 0) task.wait() end")
check("a harmless script is not flagged", #clean.scripts.findings == 0)
check("tiny shadows are noticed", clean.census.warnings["tiny-shadows"].count == 1)

-- Interface audit, on an invented 800 by 600 screen with a 58 pixel top bar ----

local function auditScreen(elements)
	local playerGui = {}
	local vector = roblox.Vector2.new
	local list = {}
	for _, element in elements do
		table.insert(list, {
			Parent = playerGui,
			Visible = true,
			AbsolutePosition = vector(element.x, element.y),
			AbsoluteSize = vector(element.width, element.height),
			Text = element.text or "",
			TextSize = element.textSize or 18,
			TextFits = element.fits ~= false,
			TextScaled = false,
			TextBounds = vector(10, 10),
			GetFullName = function()
				return element.name
			end,
			FindFirstAncestorWhichIsA = function() end,
			IsDescendantOf = function()
				return false
			end,
			IsA = function(_, class)
				return class == "GuiObject"
					or class == element.class
					or (class == "GuiButton" and element.class == "TextButton")
			end,
		})
	end
	function playerGui:GetDescendants()
		return list
	end
	local services = {
		UserInputService = { PreferredInput = { Name = "Touch" } },
		Workspace = { CurrentCamera = { ViewportSize = vector(800, 600) } },
		Players = {
			LocalPlayer = {
				WaitForChild = function()
					return playerGui
				end,
			},
		},
		GuiService = {
			GetGuiInset = function()
				return vector(0, 58), vector(0, 0)
			end,
		},
		HttpService = {
			JSONEncode = function(_, value)
				return value
			end,
		},
	}
	local chunk = luau.load(fs.readFile("tools/studio/ui-audit.luau"), {
		debugName = "ui-audit",
		environment = {
			game = {
				GetService = function(_, name)
					return services[name]
				end,
			},
		},
	})
	local ids = {}
	for _, problem in chunk().problems do
		table.insert(ids, `{problem.element} {problem.id}`)
	end
	table.sort(ids)
	return table.concat(ids, ", ")
end

local function button(name, x, y, width, height)
	return { class = "TextButton", name = name, x = x, y = y, width = width, height = height }
end
check("a good button passes, up to the last pixel", auditScreen({ button("A", 0, 486, 200, 56) }) == "")
check("the top bar's height is allowed for", auditScreen({ button("A", 0, -58, 200, 56) }) == "")
check(
	"a button cut off at the bottom is found",
	auditScreen({ button("A", 0, 500, 200, 56) }) == "A off-screen"
)
check("a button that is too small is found", auditScreen({ button("A", 0, 0, 200, 30) }) == "A small-target")
check(
	"overlapping buttons are found",
	auditScreen({ button("A", 0, 0, 100, 50), button("B", 50, 0, 100, 50) }) == "A overlap"
)
check("small and cut-off text is found", auditScreen({
	{ class = "TextLabel", name = "A", x = 0, y = 0, width = 90, height = 20, text = "a", textSize = 13 },
	{ class = "TextLabel", name = "B", x = 0, y = 0, width = 90, height = 20, text = "b", fits = false },
}) == "A small-text, B text-cut-off")

fs.removeDir(WORK)
print(`{passed} passed, {failed} failed`)
process.exit(if failed > 0 then 1 else 0)
