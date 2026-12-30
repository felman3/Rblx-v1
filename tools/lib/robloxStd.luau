--!nocheck
--[[
	Fetches the published Roblox API into a folder's `.tools`, for the checks:

	  types     type definitions for luau-lsp
	  apiDump   every class, member and enum
	  generate  selene's `roblox.yml`, for when selene cannot download it itself.
	            Selene ignores proxy settings, so on locked-down networks (such as
	            Claude's cloud sessions) its own download fails. Not needed on a PC.

	Each returns nil, or why it failed.
]]

local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Shell = require("./shell")

local API_DUMP = "https://raw.githubusercontent.com/MaximumADHD/Roblox-Client-Tracker/roblox/API-Dump.json"
local BASE =
	"https://raw.githubusercontent.com/Kampfkarren/selene/0.33.0/selene-lib/default_std/roblox_base.yml"

-- Types that match the pinned luau-lsp version.
local TYPES_URL = "https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/1.71.0/scripts/globalTypes.d.luau"
local TYPES_SHA256 = "e722cb7e0c4f50402f29c1d60d45fa9be107a5166627b0d3fa503c307df4069f"

local RobloxStd = {}

function RobloxStd.types(folder)
	local path = `{folder}/.tools/globalTypes.d.luau`
	local function isGood()
		return fs.isFile(path) and serde.hash("sha256", fs.readFile(path)) == TYPES_SHA256
	end
	if isGood() then
		return nil
	end
	fs.writeDir(`{folder}/.tools`)
	local download = Shell.download(TYPES_URL, path)
	if not download.ok then
		return `could not download the Roblox types: {download.output}`
	elseif not isGood() then
		return "the downloaded Roblox types do not match the expected checksum"
	end
	return nil
end

function RobloxStd.apiDump(folder)
	local path = `{folder}/.tools/API-Dump.json`
	if fs.isFile(path) then
		return nil
	end
	fs.writeDir(`{folder}/.tools`)
	local download = Shell.download(API_DUMP, path)
	return if download.ok then nil else `could not download the Roblox API: {download.output}`
end

local function has(tags, wanted)
	return tags ~= nil and table.find(tags, wanted) ~= nil
end

local function fieldFor(member)
	local field
	if member.MemberType == "Function" then
		local arguments = {}
		for _ in member.Parameters do
			table.insert(arguments, { required = false, type = "any" })
		end
		field = { method = true, args = arguments }
	elseif member.MemberType == "Event" then
		field = { struct = "Event" }
	elseif member.MemberType == "Callback" then
		field = { property = "override-fields" }
	elseif member.MemberType == "Property" then
		if member.Security.Read ~= "None" or member.Security.Write ~= "None" then
			return nil
		elseif member.ValueType.Category == "Class" then
			field = { struct = "Instance" }
		elseif member.ValueType.Category == "DataType" then
			field = { any = true }
		else
			field = { property = if has(member.Tags, "ReadOnly") then "read-only" else "override-fields" }
		end
	end
	if field and has(member.Tags, "Deprecated") then
		field.deprecated = { message = "this property is deprecated." }
	end
	return field
end

function RobloxStd.generate(folder)
	fs.writeDir(`{folder}/.tools`)
	local dumpPath, basePath = `{folder}/.tools/API-Dump.json`, `{folder}/.tools/roblox_base.yml`
	for url, path in { [API_DUMP] = dumpPath, [BASE] = basePath } do
		local result = Shell.download(url, path)
		if not result.ok then
			return `could not download {url}: {result.output}`
		end
	end

	local dump = serde.decode("json", fs.readFile(dumpPath))
	local std = serde.decode("yaml", fs.readFile(basePath))
	std.structs = std.structs or {}
	std.roblox_classes = {}

	local classes = {}
	for _, class in dump.Classes do
		classes[class.Name] = class
	end

	for name, className in
		{ game = "DataModel", plugin = "Plugin", script = "Script", workspace = "Workspace" }
	do
		std.globals[name] = { struct = className }
		local struct = { ["*"] = { struct = "Instance" } }
		local class = classes[className]
		while class do
			for _, member in class.Members do
				if struct[member.Name] == nil then
					struct[member.Name] = fieldFor(member)
				end
			end
			class = classes[class.Superclass]
		end
		std.structs[className] = struct
	end

	local creatable, services = {}, {}
	for _, class in dump.Classes do
		if not has(class.Tags, "NotCreatable") then
			table.insert(creatable, class.Name)
		end
		if has(class.Tags, "Service") then
			table.insert(services, class.Name)
		end
		local events, properties = {}, {}
		for _, member in class.Members do
			if member.MemberType == "Event" then
				table.insert(events, member.Name)
			elseif member.MemberType == "Property" then
				table.insert(properties, member.Name)
			end
		end
		std.roblox_classes[class.Name] = {
			superclass = class.Superclass,
			events = events,
			properties = properties,
		}
	end
	std.globals["Instance.new"] = {
		must_use = true,
		args = {
			{ type = creatable },
			{
				required = false,
				type = { display = "Instance" },
				deprecated = { message = "set the instance's parent separately" },
			},
		},
	}
	std.structs.DataModel.GetService = { method = true, must_use = true, args = { { type = services } } }

	for _, enum in dump.Enums do
		std.globals[`Enum.{enum.Name}.GetEnumItems`] = { method = true, must_use = true, args = {} }
		for method, kind in { FromName = "string", FromValue = "number" } do
			std.globals[`Enum.{enum.Name}.{method}`] =
				{ method = true, must_use = true, args = { { required = false, type = kind } } }
		end
		for _, item in enum.Items do
			std.globals[`Enum.{enum.Name}.{item.Name}`] = { struct = "EnumItem" }
		end
	end

	-- JSON is valid YAML. An empty Luau table is ambiguous, but these are lists.
	local text = serde.encode("json", std)
	for _, key in { "args", "events", "properties" } do
		text = text:gsub('"' .. key .. '":%b{}', function(found)
			return if found:sub(-2) == "{}" then `"{key}":[]` else found
		end)
	end
	fs.writeFile(`{folder}/roblox.yml`, text)
	return nil
end

return RobloxStd
