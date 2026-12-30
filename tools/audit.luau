--!nocheck
--[[
	Security and correctness scan of a game's source:

		lune run tools/audit [game folder]

	The rules and the reason for each are in tools/lib/audit.luau.
]]

local process = require("@lune/process")
local Audit = require("./lib/audit")

local root = (process.args[1] or "."):gsub("[\\/]$", "")
local findings, count = Audit.run(root)
local errors = 0
for _, finding in findings do
	print(Audit.describe(finding))
	errors += if finding.level == "error" then 1 else 0
end

print(`{count} files scanned: {errors} errors, {#findings - errors} warnings`)
if count == 0 then
	print("No Luau files found, so nothing was checked.")
end
process.exit(if errors > 0 or count == 0 then 1 else 0)
