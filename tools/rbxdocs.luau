--!nocheck
--[[
	Searches Roblox's official documentation offline, straight from the source
	of create.roblox.com/docs (github.com/Roblox/creator-docs):

		lune run tools/rbxdocs sync                 download or update (about 30 MB)
		lune run tools/rbxdocs search "words"       find pages, best first
		lune run tools/rbxdocs class DataStore      show an engine class or enum
		lune run tools/rbxdocs class Players PlayerAdded   show one member
		lune run tools/rbxdocs page studio/mcp      print a guide

	Use it before relying on memory: the engine changes every week.
]]

local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Shell = require("./lib/shell")

local HOME = (process.env.RBXDOCS_HOME or `{process.env.HOME or process.env.USERPROFILE or "."}/.rbxdocs`):gsub(
	"\\",
	"/"
)
local PAGES = "content/en-us"
local KINDS = { "classes", "datatypes", "enums", "globals", "libraries" }

local command = process.args[1]

local function fail(message)
	print(message)
	process.exit(1)
end

local function git(arguments, cwd)
	local run = Shell.run("git", arguments, cwd)
	if not run.ok then
		fail(`git {arguments[1]} failed: {run.output}`)
	end
	return run.output
end

local function needDocs()
	if not fs.isDir(`{HOME}/{PAGES}`) then
		fail("The documentation is not downloaded yet. Run: lune run tools/rbxdocs sync")
	end
end

local commands = {}

function commands.sync()
	if fs.isDir(`{HOME}/.git`) then
		git({ "pull", "--ff-only", "--depth", "1" }, HOME)
	else
		git({
			"clone",
			"--depth",
			"1",
			"--filter=blob:none",
			"--no-checkout",
			"https://github.com/Roblox/creator-docs.git",
			HOME,
		})
		-- Text only: the images are over a gigabyte.
		git({ "sparse-checkout", "set", "--no-cone", `/{PAGES}/**/*.md`, `/{PAGES}/**/*.yaml` }, HOME)
		git({ "checkout" }, HOME)
	end
	print(`Documentation from {git({ "log", "-1", "--format=%cs (%h)" }, HOME)} is in {HOME}`)
end

function commands.search()
	needDocs()
	local words = {}
	for index = 2, #process.args do
		for word in process.args[index]:lower():gmatch("%S+") do
			table.insert(words, word)
		end
	end
	if #words == 0 then
		fail('Say what to look for, for example: search "session locking"')
	end

	local results = {}
	for _, path in Shell.walk(`{HOME}/{PAGES}`, { ".md", ".yaml" }) do
		local text = fs.readFile(path):lower()
		local score, matched = 0, 0
		local short = path:sub(#HOME + #PAGES + 3):lower()
		for _, word in words do
			local count, from = 0, 1
			while count < 20 do
				local _, last = text:find(word, from, true)
				if not last then
					break
				end
				count += 1
				from = last + 1
			end
			if count > 0 then
				matched += 1
				score += count + (if short:find(word, 1, true) then 25 else 0)
			end
		end
		if matched == #words then
			table.insert(results, { path = path, short = path:sub(#HOME + #PAGES + 3), score = score })
		end
	end
	table.sort(results, function(a, b)
		return if a.score ~= b.score then a.score > b.score else a.short < b.short
	end)

	for index = 1, math.min(12, #results) do
		print(results[index].short)
		local shown = 0
		for number, line in fs.readFile(results[index].path):split("\n") do
			if shown < 2 and line:lower():find(words[1], 1, true) then
				shown += 1
				print(`   {number}: {line:gsub("^%s+", ""):sub(1, 150)}`)
			end
		end
	end
	print(`\n{#results} pages match. Read one with: lune run tools/rbxdocs page <path>`)
	process.exit(if #results > 0 then 0 else 1)
end

local function printMember(member)
	local parameters = {}
	for _, parameter in member.parameters or {} do
		table.insert(parameters, `{parameter.name}: {parameter.type}`)
	end
	local returns = {}
	for _, value in member.returns or {} do
		table.insert(returns, value.type)
	end
	local signature = member.name
	if member.parameters then
		signature ..= `({table.concat(parameters, ", ")})`
	end
	if member.type then
		signature ..= `: {member.type}`
	elseif #returns > 0 then
		signature ..= `: {table.concat(returns, ", ")}`
	end
	local tags = if member.tags and #member.tags > 0 then ` [{table.concat(member.tags, ", ")}]` else ""
	print(signature .. tags)
	if type(member.deprecation_message) == "string" and member.deprecation_message ~= "" then
		print(`   DEPRECATED: {member.deprecation_message:gsub("%s+", " ")}`)
	end
end

commands.class = function()
	needDocs()
	local name, wanted = process.args[2], process.args[3]
	if not name then
		fail("Name a class, datatype or enum, for example: class ProximityPrompt")
	end
	for _, kind in KINDS do
		local path = `{HOME}/{PAGES}/reference/engine/{kind}/{name}.yaml`
		if fs.isFile(path) then
			local document = serde.decode("yaml", fs.readFile(path))
			print(`{document.name} ({kind})`)
			if type(document.deprecation_message) == "string" and document.deprecation_message ~= "" then
				print(`DEPRECATED: {document.deprecation_message}`)
			end
			print((document.summary or ""):gsub("%s+$", "") .. "\n")
			local shown = 0
			for _, section in
				{ "constructors", "properties", "methods", "events", "callbacks", "functions", "items" }
			do
				local members = document[section]
				if type(members) == "table" and #members > 0 then
					if not wanted then
						print(`-- {section}`)
					end
					for _, member in members do
						if not wanted or member.name:lower():find(wanted:lower(), 1, true) then
							shown += 1
							printMember(member)
							if wanted and type(member.description) == "string" then
								print(`\n{member.description}`)
							end
						end
					end
				end
			end
			process.exit(if shown > 0 then 0 else 1)
		end
	end
	fail(`There is no engine page called {name}. Names are case-sensitive.`)
end

function commands.page()
	needDocs()
	local short = (process.args[2] or ""):gsub("%.md$", "")
	for _, candidate in { `{short}.md`, `{short}/index.md`, short } do
		local path = `{HOME}/{PAGES}/{candidate}`
		if short ~= "" and not short:find("..", 1, true) and fs.isFile(path) then
			print(fs.readFile(path))
			return
		end
	end
	fail(`There is no page called "{short}". Find one with: lune run tools/rbxdocs search "words"`)
end

if commands[command] == nil then
	fail("Use one of: sync, search, class, page. See the top of tools/rbxdocs.luau.")
end
commands[command]()
