--[[
	What is in this place, and what is likely to cost performance?

	Studio: run with execute_luau, datamodel_type "Edit". Read-only.
	File:   lune run tools/inspect-place path/to/place.rbxl

	Returns JSON. A warning is a place to look, not proof of a problem: measure
	with performance-snapshot.luau before changing anything.
]]

local EXAMPLES = 5
local SMALL_PART = 2 -- studs; shadows of anything smaller are hard to see
local AREAS = {
	"Workspace",
	"Lighting",
	"ReplicatedFirst",
	"ReplicatedStorage",
	"ServerScriptService",
	"ServerStorage",
	"SoundService",
	"StarterGui",
	"StarterPack",
	"StarterPlayer",
}

local counts, byArea, meshes = {}, {}, {}
local warnings = {}

local function count(name, amount)
	counts[name] = (counts[name] or 0) + (amount or 1)
end

local function warnAbout(id, why, instance)
	local entry = warnings[id]
	if entry == nil then
		entry = { why = why, count = 0, examples = {} }
		warnings[id] = entry
	end
	entry.count += 1
	if #entry.examples < EXAMPLES then
		table.insert(entry.examples, instance:GetFullName())
	end
end

-- Some properties are missing from older files or hidden from this context.
local function read(instance, property)
	local ok, value = pcall(function()
		return instance[property]
	end)
	return if ok then value else nil
end

local function enumName(value)
	return if value ~= nil then tostring(value):match("[^%.]+$"):gsub("[^%w]", "") else nil
end

local function inspectPart(part)
	count("parts")
	local size = part.Size
	local largest = math.max(size.X, size.Y, size.Z)
	if read(part, "Anchored") == false then
		count("unanchoredParts")
	end
	if part:IsA("MeshPart") then
		count("meshParts")
		local id = tostring(read(part, "MeshId") or "")
		meshes[id] = (meshes[id] or 0) + 1
		if enumName(read(part, "CollisionFidelity")) == "PreciseConvexDecomposition" then
			warnAbout("precise-collision", "Precise collision is the slowest kind. Use Box or Hull.", part)
		end
	elseif part:IsA("UnionOperation") then
		count("unions")
	end
	if read(part, "CastShadow") == true and largest < SMALL_PART then
		warnAbout("tiny-shadows", "Small parts cast shadows nobody can see. Turn CastShadow off.", part)
	end
	local transparency = read(part, "Transparency") or 0
	if transparency > 0 and transparency < 1 then
		count("seeThroughParts")
	end
end

local function inspect(instance)
	if instance:IsA("BasePart") then
		inspectPart(instance)
	elseif instance:IsA("Light") then
		count("lights")
		if read(instance, "Shadows") == true then
			count("shadowLights")
		end
	elseif instance:IsA("ParticleEmitter") then
		count("particleEmitters")
		if (read(instance, "Rate") or 0) > 200 then
			warnAbout("heavy-particles", "Over 200 particles a second is slow on phones.", instance)
		end
	elseif instance:IsA("Decal") or instance:IsA("Texture") then
		count("decals")
	elseif instance:IsA("SurfaceAppearance") then
		count("surfaceAppearances")
	elseif instance:IsA("Sound") then
		count("legacySounds")
	elseif instance:IsA("AudioPlayer") then
		count("audioPlayers")
	elseif instance:IsA("Humanoid") then
		count("humanoids")
	elseif instance:IsA("LocalScript") then
		count("localScripts")
	elseif instance:IsA("ModuleScript") then
		count("moduleScripts")
	elseif instance:IsA("Script") then
		count("serverScripts")
		if instance:IsDescendantOf(game:GetService("Workspace")) then
			warnAbout(
				"scripts-in-world",
				"Scripts inside the map are easy to miss. Keep code with the code.",
				instance
			)
		end
	elseif
		instance:IsA("RemoteEvent")
		or instance:IsA("RemoteFunction")
		or instance:IsA("UnreliableRemoteEvent")
	then
		count("remotes")
	end
end

local total = 0
for _, areaName in AREAS do
	local found, area = pcall(game.GetService, game, areaName)
	if found and area then
		local descendants = area:GetDescendants()
		byArea[areaName] = #descendants
		total += #descendants
		for _, instance in descendants do
			inspect(instance)
		end
	end
end

local distinctMeshes = 0
for _ in meshes do
	distinctMeshes += 1
end
counts.distinctMeshes = distinctMeshes

local workspaceService = game:GetService("Workspace")
local lighting = game:GetService("Lighting")
local settings = {
	streamingEnabled = read(workspaceService, "StreamingEnabled"),
	signalBehavior = enumName(read(workspaceService, "SignalBehavior")),
	authorityMode = enumName(read(workspaceService, "AuthorityMode")),
	lightingStyle = enumName(read(lighting, "LightingStyle")),
	globalShadows = read(lighting, "GlobalShadows"),
}
if settings.streamingEnabled == false and (counts.parts or 0) > 5000 then
	warnAbout(
		"no-streaming",
		"A large map with streaming off loads everything on every phone.",
		workspaceService
	)
end

local report = {
	instances = total,
	byArea = byArea,
	counts = counts,
	settings = settings,
	warnings = warnings,
}
return game:GetService("HttpService"):JSONEncode(report)
