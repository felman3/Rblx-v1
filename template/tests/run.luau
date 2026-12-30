--!nocheck
--[[
	Runs every tests/*.spec.luau file in Lune:  lune run tests/run [filter]

	A spec returns a function that receives `test` and `expect`:

		return function(test, expect)
			test("adds numbers", function()
				expect.equal(1 + 1, 2)
			end)
		end
]]

local fs = require("@lune/fs")
local process = require("@lune/process")
local stdio = require("@lune/stdio")
local task = require("@lune/task")

local TIMEOUT_SECONDS = 20

local expect = {}

local function describe(value)
	return if type(value) == "string" then `"{value}"` else stdio.format(value)
end

local function same(a, b)
	if a == b then
		return true
	end
	if type(a) ~= "table" or type(b) ~= "table" then
		return false
	end
	for key, value in a do
		if not same(value, b[key]) then
			return false
		end
	end
	for key in b do
		if a[key] == nil then
			return false
		end
	end
	return true
end

function expect.equal(actual, expected, note)
	if not same(actual, expected) then
		error(`{if note then note .. ": " else ""}expected {describe(expected)}, got {describe(actual)}`, 2)
	end
end

function expect.near(actual, expected, tolerance)
	if type(actual) ~= "number" or math.abs(actual - expected) > (tolerance or 1e-6) then
		error(`expected about {expected}, got {describe(actual)}`, 2)
	end
end

function expect.ok(value, note)
	if not value then
		error(note or `expected a true value, got {describe(value)}`, 2)
	end
end

function expect.fails(callback, fragment)
	local ok, message = pcall(callback)
	if ok then
		error("expected an error, but the call succeeded", 2)
	end
	if fragment and not tostring(message):find(fragment, 1, true) then
		error(`expected an error containing "{fragment}", got: {message}`, 2)
	end
end

--- Waits until `condition` holds. Fails after `seconds` (default 5).
function expect.eventually(condition, note, seconds)
	local deadline = os.clock() + (seconds or 5)
	while not condition() do
		if os.clock() > deadline then
			error(`timed out waiting: {note or "condition"}`, 2)
		end
		task.wait()
	end
end

local filter = process.args[1]
local cases = {}
for _, entry in fs.readDir("tests") do
	if entry:match("%.spec%.luau$") and (filter == nil or entry:lower():find(filter:lower(), 1, true)) then
		local spec = require("./" .. entry:gsub("%.luau$", ""))
		spec(function(name, body)
			table.insert(cases, { file = entry, name = name, body = body })
		end, expect)
	end
end

if #cases == 0 then
	print("No tests found. That counts as a failure.")
	process.exit(1)
end

local startedAt = os.clock()
local waiting = #cases
for _, case in cases do
	-- Tests share nothing, so slow ones overlap instead of adding up.
	local worker = task.spawn(function()
		local ok, message = xpcall(case.body, function(problem)
			return `{problem}`
		end)
		if case.result == nil then
			case.result = if ok then "pass" else "fail"
			case.message = message
			waiting -= 1
		end
	end)
	task.delay(TIMEOUT_SECONDS, function()
		if case.result == nil then
			case.result = "fail"
			case.message = `did not finish within {TIMEOUT_SECONDS} seconds`
			waiting -= 1
			pcall(task.cancel, worker)
		end
	end)
end
while waiting > 0 do
	task.wait()
end

table.sort(cases, function(a, b)
	return a.file < b.file
end)
local failed = 0
local currentFile
for _, case in cases do
	if case.file ~= currentFile then
		currentFile = case.file
		print(`\n{currentFile}`)
	end
	if case.result == "pass" then
		print(`  ok    {case.name}`)
	else
		failed += 1
		print(`  FAIL  {case.name}\n        {case.message}`)
	end
end

print(`\n{#cases - failed} passed, {failed} failed in {string.format("%.1f", os.clock() - startedAt)}s`)
process.exit(if failed > 0 then 1 else 0)
