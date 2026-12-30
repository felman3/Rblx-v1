--[[
	Proves that Claude can really work in this Studio: creates, changes, reads
	and removes a temporary part and script, and leaves nothing behind.

	Run with execute_luau, datamodel_type "Edit". It only touches its own folder,
	ServerStorage.__EnvironmentCheck. Returns JSON; every value should be true.
]]

local NAME = "__EnvironmentCheck"
local storage = game:GetService("ServerStorage")
local results = {}

local function try(name, action)
	local ok, value = pcall(action)
	results[name] = if ok then value == true else `error: {value}`
end

local leftover = storage:FindFirstChild(NAME)
if leftover then
	leftover:Destroy()
end

local folder = Instance.new("Folder")
folder.Name = NAME
folder.Parent = storage

local part, testScript
try("createInstance", function()
	part = Instance.new("Part")
	part.Name = "Probe"
	part.Anchored = true
	part.Parent = folder
	return folder:FindFirstChild("Probe") == part
end)
try("modifyInstance", function()
	part.Size = Vector3.new(3, 5, 7)
	part:SetAttribute("Checked", true)
	return part.Size == Vector3.new(3, 5, 7) and part:GetAttribute("Checked") == true
end)
try("createScript", function()
	testScript = Instance.new("ModuleScript")
	testScript.Name = "ProbeModule"
	testScript.Source = "return { answer = 41 }"
	testScript.Parent = folder
	return testScript.Source:find("41", 1, true) ~= nil
end)
try("editScript", function()
	testScript.Source = testScript.Source:gsub("41", "42")
	return testScript.Source:find("42", 1, true) ~= nil
end)
try("runScript", function()
	return require(testScript).answer == 42
end)

folder:Destroy()
results.cleanedUp = storage:FindFirstChild(NAME) == nil

return game:GetService("HttpService"):JSONEncode(results)
