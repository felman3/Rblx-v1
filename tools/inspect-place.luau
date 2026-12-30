--!nocheck
--[[
	Looks inside a place or model file without opening Studio. Read-only.

		lune run tools/inspect-place path/to/file.rbxl [--json]

	Accepts .rbxl, .rbxlx, .rbxm and .rbxmx. Runs the same scripts Claude runs in
	Studio: tools/studio/census.luau and tools/studio/inspect-scripts.luau.
]]

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local path = process.args[1]
local asJson = process.args[2] == "--json"
if path == nil or not fs.isFile(path) then
	print("Usage: lune run tools/inspect-place path/to/file.rbxl [--json]")
	process.exit(1)
end

local game
if path:match("%.rbxlx?$") then
	game = roblox.deserializePlace(fs.readFile(path))
elseif path:match("%.rbxmx?$") then
	game = roblox.Instance.new("DataModel")
	for _, instance in roblox.deserializeModel(fs.readFile(path)) do
		instance.Parent = game:GetService("ServerStorage")
	end
else
	print("Only .rbxl, .rbxlx, .rbxm and .rbxmx files can be read.")
	process.exit(1)
end

roblox.implementMethod("HttpService", "JSONEncode", function(_, value)
	return serde.encode("json", value)
end)

local function run(script)
	local chunk = luau.load(fs.readFile(script), {
		debugName = script,
		environment = { game = game },
	})
	return serde.decode("json", chunk())
end

local census = run("tools/studio/census.luau")
local scan = run("tools/studio/inspect-scripts.luau")

if asJson then
	print(serde.encode("json", { census = census, scripts = scan }, true))
	process.exit(if #scan.findings > 0 then 2 else 0)
end

local function printSorted(title, values)
	local names = {}
	for name in values do
		table.insert(names, name)
	end
	table.sort(names)
	print(`\n{title}`)
	for _, name in names do
		print(`  {name}: {values[name]}`)
	end
end

print(`{path}: {census.instances} instances`)
printSorted("Where", census.byArea)
printSorted("What", census.counts)
printSorted("Settings", census.settings)

print("\nWorth a look")
local any = false
for id, warning in census.warnings do
	any = true
	print(`  {id} ({warning.count}): {warning.why}`)
	print(`    {table.concat(warning.examples, "\n    ")}`)
end
if not any then
	print("  nothing")
end

print(`\nScripts: {scan.scripts} read, {#scan.findings} signs to review`)
for _, finding in scan.findings do
	print(`  {finding.sign}: {finding.script}{if finding.line then `:{finding.line}` else ""} {finding.why}`)
end
-- 2 means "read it, and something needs a human look".
process.exit(if #scan.findings > 0 then 2 else 0)
