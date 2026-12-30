--!nocheck
--[[
	Checks that the skills can be trusted:

		lune run tools/check-skills

	  - the header is valid, so that Claude can find the skill
	  - every file, tool and skill it mentions exists
	  - Luau examples pass strict type checking against the Roblox API
	  - engine members written as `Class.Member` exist and are not deprecated

	Run it after editing a skill, and after a Studio update.
]]

local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Shell = require("./lib/shell")

local SKILLS = ".claude/skills"
local WORK = "build/skill-examples"
local TYPES = "template/.tools/globalTypes.d.luau"
local API = "template/.tools/API-Dump.json"

-- Skills that may exist in the user's account but not here.
local ELSEWHERE = {
	["roblox-game-engineer"] = true,
	["roblox-studio-builder"] = true,
	["roblox-qa-engineer"] = true,
	["autonomous-game-developer"] = true,
}
-- Named on purpose, to say that they should not be used.
local MENTIONED_AS_BAD = { InvokeClient = true, KeyframeReached = true }

local problems, checked = {}, { skills = 0, links = 0, examples = 0, members = 0 }
local function problem(where, text)
	table.insert(problems, `{where}: {text}`)
end

if not (fs.isFile(TYPES) and fs.isFile(API)) then
	print(
		"The Roblox type definitions are missing. Run `lune run tools/check template` once, then try again."
	)
	process.exit(1)
end

-- Engine members, with inherited ones resolved.
local classes, everyMember, enums = {}, {}, {}
do
	local dump = serde.decode("json", fs.readFile(API))
	for _, class in dump.Classes do
		local members = {}
		for _, member in class.Members do
			local deprecated = table.find(member.Tags or {}, "Deprecated") ~= nil
			members[member.Name] = { deprecated = deprecated }
			if not deprecated then
				everyMember[member.Name] = true
			end
		end
		classes[class.Name] = { members = members, parent = class.Superclass }
	end
	for _, enum in dump.Enums do
		enums[enum.Name] = true
	end
end

local function findMember(className, name)
	while classes[className] do
		local member = classes[className].members[name]
		if member then
			return member
		end
		className = classes[className].parent
	end
	return nil
end

local function exists(path)
	return fs.isFile(path) or fs.isDir(path)
end

local examples = {}

local function checkText(path, text, folder)
	-- Code first, then prose with the code removed.
	local prose = text:gsub("```(%w*)\n(.-)\n```", function(language, code)
		if language == "luau" then
			table.insert(examples, { where = path, code = code })
		end
		return if language == "bash" then code else ""
	end)

	for target in prose:gmatch("%]%(([^)]+)%)") do
		if not target:match("^https?:") then
			checked.links += 1
			if not exists(`{folder}/{target}`) then
				problem(path, `links to {target}, which does not exist`)
			end
		end
	end

	-- Tools and project files.
	for file in prose:gmatch("tools/[%w%-_/]+%.?%w*") do
		checked.links += 1
		file = file:gsub("[%./]+$", "")
		if file ~= "tools/build" and not (exists(file) or exists(`{file}.luau`)) then
			problem(path, `mentions {file}, which does not exist`)
		end
	end
	for file in prose:gmatch("docs/[%w%-_]+%.%w+") do
		checked.links += 1
		if not exists(`template/{file}`) then
			problem(path, `mentions {file}, which the template does not have`)
		end
	end

	for code in prose:gmatch("`([^`\n]+)`") do
		if code:match("^roblox%-[%w%-]+$") and not ELSEWHERE[code] and not fs.isDir(`{SKILLS}/{code}`) then
			problem(path, `mentions the skill {code}, which does not exist`)
		end

		local class, member = code:match("^(%u%w+)[%.:](%u%w+)")
		if class and classes[class] then
			checked.members += 1
			local found = findMember(class, member)
			if not found then
				problem(path, `{class} has no member called {member}`)
			elseif found.deprecated then
				problem(path, `{class}.{member} is deprecated`)
			end
		elseif class and enums[class] == nil and code:match("^%u%w+Service[%.:]") then
			problem(path, `there is no service called {class}`)
		end

		local bare = code:match("^(%u%w+Async)$") or code:match("^(Log%u%w+Event)$")
		if bare then
			checked.members += 1
			if not everyMember[bare] and not MENTIONED_AS_BAD[bare] then
				problem(path, `no engine class has a member called {bare}`)
			end
		end
	end
end

local names = fs.readDir(SKILLS)
table.sort(names)
for _, name in names do
	local folder = `{SKILLS}/{name}`
	local path = `{folder}/SKILL.md`
	if not fs.isFile(path) then
		problem(folder, "has no SKILL.md")
		continue
	end
	checked.skills += 1
	local text = fs.readFile(path):gsub("\r\n", "\n")
	local header, body = text:match("^%-%-%-\n(.-)\n%-%-%-\n(.*)$")
	if not header then
		problem(path, "does not begin with a header between --- lines")
		continue
	end
	local ok, fields = pcall(serde.decode, "yaml", header)
	if not ok or type(fields) ~= "table" then
		problem(path, `the header is not valid YAML: {fields}`)
	else
		if fields.name ~= name or not name:match("^[a-z0-9%-]+$") or #name > 64 then
			problem(path, `the name must be "{name}", in lower case with hyphens`)
		end
		if
			type(fields.description) ~= "string"
			or #fields.description < 100
			or #fields.description > 1024
		then
			problem(path, "the description must have between 100 and 1,024 characters")
		elseif not fields.description:find("Use ", 1, true) then
			problem(path, "the description must say when to use the skill")
		end
	end
	local _, lines = body:gsub("\n", "")
	if lines > 500 then
		problem(path, `is {lines} lines long; move detail into references/`)
	end
	checkText(path, body, folder)
	for _, reference in Shell.walk(`{folder}/references`, { ".md" }) do
		checkText(reference, fs.readFile(reference):gsub("\r\n", "\n"), `{folder}/references`)
		if not body:find(`references/{reference:match("[^/]+$")}`, 1, true) then
			problem(path, `never points to {reference:match("references/.+$")}, so it would not be read`)
		end
	end
end

-- Examples: each becomes a file, and all are checked together.
if #examples > 0 then
	if fs.isDir(WORK) then
		fs.removeDir(WORK)
	end
	fs.writeDir(WORK)
	fs.writeFile(`{WORK}/.luaurc`, '{ "languageMode": "strict" }')
	for index, example in examples do
		checked.examples += 1
		fs.writeFile(`{WORK}/example{index}.luau`, example.code .. "\n")
	end
	local run = Shell.run("luau-lsp", {
		"analyze",
		`--definitions=@roblox={TYPES}`,
		"--platform=roblox",
		`--base-luaurc={WORK}/.luaurc`,
		WORK,
	})
	if run.missing then
		problem("examples", run.output)
	elseif not run.ok then
		for line in run.output:gmatch("[^\n]+") do
			local index, rest = line:match("example(%d+)%.luau(.*)$")
			if index then
				problem(examples[tonumber(index)].where, `example {index}{rest}`)
			end
		end
		if #problems == 0 then
			problem("examples", run.output)
		end
	end
end

for _, text in problems do
	print(`  {text}`)
end
print(
	`{checked.skills} skills, {checked.links} file references, {checked.members} engine members, {checked.examples} code examples: `
		.. if #problems == 0 then "all good" else `{#problems} problems`
)
process.exit(if #problems == 0 then 0 else 1)
