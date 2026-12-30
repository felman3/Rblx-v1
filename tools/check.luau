--!nocheck
--[[
	The quality gate. Run it before every commit:

		lune run tools/check [game folder] [--fix]

	Checks formatting, lint, types, tests, build, security patterns, vendored
	files and the feature list. Exit code 0 means every check passed.
	--fix also applies formatting.

	Passing here does not finish a feature: Studio behaviour, multiplayer and
	mobile still need a play test.
]]

local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local task = require("@lune/task")

local Audit = require("./lib/audit")
local Features = require("./lib/features")
local RobloxStd = require("./lib/robloxStd")
local Shell = require("./lib/shell")

-- Roblox API types that match the pinned luau-lsp version.
local TYPES_URL = "https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/1.71.0/scripts/globalTypes.d.luau"
local TYPES_SHA256 = "e722cb7e0c4f50402f29c1d60d45fa9be107a5166627b0d3fa503c307df4069f"

local root, fix = ".", false
for _, argument in process.args do
	if argument == "--fix" then
		fix = true
	else
		root = argument:gsub("[\\/]$", "")
	end
end

if not fs.isFile(`{root}/default.project.json`) then
	print(`{root} is not a game folder: it has no default.project.json`)
	process.exit(1)
end
for _, folder in { ".tools", "build" } do
	if not fs.isDir(`{root}/{folder}`) then
		fs.writeDir(`{root}/{folder}`)
	end
end

local function firstLines(text, count)
	local lines = text:split("\n")
	if #lines <= count then
		return text
	end
	return table.concat(lines, "\n", 1, count) .. `\n... {#lines - count} more lines`
end

local function result(ok, note)
	return { ok = ok, note = note }
end

local function fromProgram(run)
	return result(run.ok, if run.ok then "" else firstLines(run.output, 40))
end

local checks = {}

function checks.format()
	local paths = { "src" }
	if fs.isDir(`{root}/tests`) then
		table.insert(paths, "tests")
	end
	if fix then
		Shell.run("stylua", paths, root)
	end
	return fromProgram(Shell.run("stylua", { "--check", table.unpack(paths) }, root))
end

function checks.lint()
	local run = Shell.run("selene", { "--display-style", "quiet", "src" }, root)
	if run.output:find("Could not collect standard library", 1, true) then
		local problem = RobloxStd.generate(root)
		if problem then
			return result(false, problem)
		end
		run = Shell.run("selene", { "--display-style", "quiet", "src" }, root)
	end
	return fromProgram(run)
end

function checks.types()
	local path = `{root}/.tools/globalTypes.d.luau`
	local function isGood()
		return fs.isFile(path) and serde.hash("sha256", fs.readFile(path)) == TYPES_SHA256
	end
	if not isGood() then
		local download = Shell.download(TYPES_URL, path)
		if not download.ok then
			return result(false, `could not download the Roblox types: {download.output}`)
		elseif not isGood() then
			return result(false, "the downloaded Roblox types do not match the expected checksum")
		end
	end

	local map = Shell.run(
		"rojo",
		{ "sourcemap", "default.project.json", "--output", "sourcemap.json", "--include-non-scripts" },
		root
	)
	if not map.ok then
		return fromProgram(map)
	end
	local run = Shell.run("luau-lsp", {
		"analyze",
		"--platform=roblox",
		"--sourcemap=sourcemap.json",
		"--definitions=@roblox=.tools/globalTypes.d.luau",
		"--ignore=**/Vendor/**",
		"--ignore=**/Packages/**",
		"src",
	}, root)
	-- Keep the findings, drop progress messages.
	local kept = {}
	for _, line in run.output:split("\n") do
		if not line:match("^%[%u+%]") and line:match("%S") then
			table.insert(kept, line)
		end
	end
	return result(run.ok, if run.ok then "" else firstLines(table.concat(kept, "\n"), 40))
end

function checks.tests()
	if not fs.isFile(`{root}/tests/run.luau`) then
		return result(false, "there is no tests/run.luau")
	end
	local run = Shell.run("lune", { "run", "tests/run" }, root)
	if run.ok then
		return result(true, run.output:match("%d+ passed[^\n]*$") or "")
	end
	local failures = {}
	local lines = run.output:split("\n")
	for index, line in lines do
		if line:find("^%s*FAIL") then
			table.insert(failures, line .. "\n" .. (lines[index + 1] or ""))
		end
	end
	return result(false, if #failures > 0 then table.concat(failures, "\n") else firstLines(run.output, 40))
end

function checks.build()
	for _, entry in fs.readDir(root) do
		local name = entry:match("^(.+)%.project%.json$")
		if name then
			local run = Shell.run("rojo", { "build", entry, "--output", `build/{name}.rbxl` }, root)
			if not run.ok or run.output:find("WARN", 1, true) then
				return result(false, `{entry}: {firstLines(run.output, 20)}`)
			end
		end
	end
	return result(true, "")
end

function checks.audit()
	local findings, count = Audit.run(root)
	local lines, errors = {}, 0
	for _, finding in findings do
		table.insert(lines, Audit.describe(finding))
		errors += if finding.level == "error" then 1 else 0
	end
	return result(errors == 0 and count > 0, table.concat(lines, "\n"))
end

checks["vendored files"] = function()
	local readme = `{root}/src/server/Vendor/README.md`
	if not fs.isFile(readme) then
		return result(true, "none")
	end
	local listed = {}
	for file, hash in fs.readFile(readme):gmatch("| `([%w%.]+)` |[^\n]-`(%x+)` |\n") do
		listed[file] = hash
	end
	for _, path in Shell.walk(`{root}/src/server/Vendor`, { ".luau", ".lua" }) do
		local file = path:match("[^/]+$")
		if file ~= ".luaurc" and listed[file] ~= serde.hash("sha256", fs.readFile(path)) then
			return result(false, `{file} differs from the reviewed copy listed in Vendor/README.md`)
		end
	end
	return result(true, "")
end

checks["feature list"] = function()
	local problems, counts = Features.check(`{root}/docs/features.toml`)
	if #problems > 0 then
		return result(false, table.concat(problems, "\n"))
	end
	local parts = {}
	for _, status in Features.STATUSES do
		if counts[status] then
			table.insert(parts, `{counts[status]} {status}`)
		end
	end
	return result(true, table.concat(parts, ", "))
end

local ORDER = { "format", "lint", "types", "tests", "build", "audit", "vendored files", "feature list" }
local results, waiting = {}, #ORDER
local startedAt = os.clock()
for _, name in ORDER do
	task.spawn(function()
		local ran, value = pcall(checks[name])
		results[name] = if ran then value else result(false, `the check itself failed: {value}`)
		waiting -= 1
	end)
end
while waiting > 0 do
	task.wait()
end

local failed = 0
for _, name in ORDER do
	local outcome = results[name]
	failed += if outcome.ok then 0 else 1
	print(
		`{if outcome.ok then "PASS" else "FAIL"}  {name}{if outcome.ok
				and outcome.note ~= ""
				and not outcome.note:find("\n")
			then ` ({outcome.note})`
			else ""}`
	)
	if outcome.note ~= "" and (not outcome.ok or outcome.note:find("\n")) then
		print("      " .. outcome.note:gsub("\n", "\n      "))
	end
end
print(`\n{#ORDER - failed} of {#ORDER} checks passed in {string.format("%.1f", os.clock() - startedAt)}s`)
process.exit(if failed > 0 then 1 else 0)
