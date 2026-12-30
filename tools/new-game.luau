--!nocheck
--[[
	Starts a new game from template/:

		lune run tools/new-game "Lantern Tide" ../lantern-tide

	Copies the template and the tools the game needs, names the project, and
	runs the quality gate. It refuses to write into a folder that has files.
]]

local fs = require("@lune/fs")
local process = require("@lune/process")
local Shell = require("./lib/shell")

local name, destination = process.args[1], process.args[2]
if name == nil or destination == nil then
	print('Usage: lune run tools/new-game "Game Name" path/to/folder')
	process.exit(1)
end
destination = destination:gsub("[\\/]$", "")

if not name:match("^[%w][%w %-_']*$") then
	print("Use letters, digits, spaces, hyphens, underscores and apostrophes in the name.")
	process.exit(1)
end
if fs.isFile(destination) or (fs.isDir(destination) and #fs.readDir(destination) > 0) then
	print(`{destination} already has files. Choose an empty or new folder.`)
	process.exit(1)
end
if not fs.isDir("template") then
	print("Run this from the root of the environment repository.")
	process.exit(1)
end

local SKIP = {
	build = true,
	[".tools"] = true,
	["sourcemap.json"] = true,
	["roblox.yml"] = true,
	["__pycache__"] = true,
}

local function copy(from, to)
	fs.writeDir(to)
	for _, entry in fs.readDir(from) do
		if not SKIP[entry] then
			local source, target = `{from}/{entry}`, `{to}/{entry}`
			if fs.isDir(source) then
				copy(source, target)
			else
				fs.writeFile(target, fs.readFile(source))
			end
		end
	end
end

copy("template", destination)
copy("tools", `{destination}/tools`)
-- These two only make sense in the environment repository.
-- These serve the environment, not a game. A packaged copy may lack some of them.
for _, name in { "new-game.luau", "setup-cloud.sh", "check-skills.luau", "selftest.luau" } do
	local path = `{destination}/tools/{name}`
	if fs.isFile(path) then
		fs.removeFile(path)
	end
end

local function replaceIn(path, from, to)
	local file = `{destination}/{path}`
	local text = fs.readFile(file)
	local first, last = text:find(from, 1, true)
	assert(first, `{path} no longer contains "{from}"`)
	while first do
		text = text:sub(1, first - 1) .. to .. text:sub(last + 1)
		first, last = text:find(from, first + #to, true)
	end
	fs.writeFile(file, text)
end

replaceIn("default.project.json", '"name": "StarterGame"', `"name": "{name}"`)
replaceIn("starter-place.project.json", '"name": "StarterGame"', `"name": "{name}"`)
for _, file in { "CLAUDE.md", "README.md", "docs/PROJECT_STATUS.md" } do
	replaceIn(file, "GAME_NAME", name)
end

print(`Created {destination}. Checking it...\n`)
local check = Shell.run("lune", { "run", "tools/check" }, destination)
print(check.output)
if not check.ok then
	process.exit(1)
end

print(`\nNext:`)
print(`  1. cd {destination}`)
print(`  2. git init, then commit`)
print(`  3. open build/starter-place.rbxl in Studio and save it as your place`)
print(`  4. write the concept in docs/GAME_DESIGN.md before any feature`)
