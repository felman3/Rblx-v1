--!nocheck
--[[
	A small stand-in for the Roblox server, enough to run the real server code
	from src/ in Lune: instances, attributes, remotes, players, data stores.

	It proves logic and wiring. It does NOT prove physics, replication, input,
	rendering or real data stores; those need a Studio play test.
]]

local datetime = require("@lune/datetime")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local task = require("@lune/task")

local SRC = process.cwd:gsub("[\\/]$", "") .. "/src"

local FakeRoblox = {}

-- Signals -------------------------------------------------------------------

local function newSignal()
	local listeners = {}
	local signal = {}
	function signal:Connect(listener)
		local connection = { Connected = true, __type = "RBXScriptConnection" }
		listeners[connection] = listener
		function connection:Disconnect()
			connection.Connected = false
			listeners[connection] = nil
		end
		return connection
	end
	function signal:Fire(...)
		for _, listener in table.clone(listeners) do
			task.spawn(listener, ...)
		end
	end
	return signal
end

-- Instances -----------------------------------------------------------------

local Instance = {}
local BASE_CLASSES = { Part = "BasePart", MeshPart = "BasePart" }

local function newInstance(className, properties)
	local children, attributes, attributeSignals = {}, {}, {}
	local data = { ClassName = className, Name = className, AttributeChanged = newSignal() }
	local object = { __type = "Instance" }

	local methods = {}
	function methods:GetChildren()
		return table.clone(children)
	end
	function methods:GetDescendants()
		local all = {}
		for _, child in children do
			table.insert(all, child)
			for _, deeper in child:GetDescendants() do
				table.insert(all, deeper)
			end
		end
		return all
	end
	function methods:FindFirstChild(name)
		for _, child in children do
			if child.Name == name then
				return child
			end
		end
		return nil
	end
	function methods:WaitForChild(name)
		while methods.FindFirstChild(object, name) == nil do
			task.wait()
		end
		return methods.FindFirstChild(object, name)
	end
	function methods:IsA(name)
		return name == className or name == "Instance" or BASE_CLASSES[className] == name
	end
	function methods:IsDescendantOf(ancestor)
		local current = data.Parent
		while current ~= nil do
			if current == ancestor then
				return true
			end
			current = current.Parent
		end
		return false
	end
	function methods:SetAttribute(name, value)
		if attributes[name] ~= value then
			attributes[name] = value
			data.AttributeChanged:Fire(name)
			if attributeSignals[name] then
				attributeSignals[name]:Fire()
			end
		end
	end
	function methods:GetAttribute(name)
		return attributes[name]
	end
	function methods:GetAttributeChangedSignal(name)
		attributeSignals[name] = attributeSignals[name] or newSignal()
		return attributeSignals[name]
	end
	function methods:GetPivot()
		return data.CFrame or roblox.CFrame.new()
	end
	function methods:Destroy()
		object.Parent = nil
	end
	function methods:_remove(child)
		local index = table.find(children, child)
		if index then
			table.remove(children, index)
		end
	end
	function methods:_add(child)
		table.insert(children, child)
	end

	setmetatable(object, {
		__index = function(_, key)
			if methods[key] ~= nil then
				return methods[key]
			end
			if data[key] ~= nil then
				return data[key]
			end
			if key == "Parent" then
				return nil
			end
			local child = methods.FindFirstChild(object, key)
			if child == nil then
				error(`{key} is not a valid member of {className} "{data.Name}"`, 2)
			end
			return child
		end,
		__newindex = function(_, key, value)
			if key == "Parent" then
				if data.Parent then
					data.Parent:_remove(object)
				end
				if value then
					value:_add(object)
				end
			end
			data[key] = value
		end,
		__tostring = function()
			return data.Name
		end,
	})

	for key, value in properties or {} do
		object[key] = value
	end
	return object
end

local function newRemote(className)
	local remote = newInstance(className)
	remote.OnServerEvent = newSignal()
	remote.Sent = {}
	function remote.FireClient(self, player, ...)
		table.insert(self.Sent, { player = player, args = table.pack(...) })
	end
	function remote.FireAllClients(self, ...)
		table.insert(self.Sent, { player = "all", args = table.pack(...) })
	end
	return remote
end

function Instance.new(className)
	if className == "DataStoreOptions" then
		return { SetExperimentalFeatures = function() end }
	end
	if className == "RemoteEvent" or className == "UnreliableRemoteEvent" then
		return newRemote(className)
	end
	return newInstance(className)
end

-- Data stores ---------------------------------------------------------------

local function newDataStoreService(cloud)
	local service = {}

	local function clone(value)
		-- A round trip through JSON, as the real service does. It also fails on
		-- values that cannot be saved.
		return if value == nil then nil else serde.decode("json", serde.encode("json", value))
	end

	function service:GetDataStore(name)
		cloud.stores[name] = cloud.stores[name] or {}
		local keys = cloud.stores[name]
		local store = {}

		local function guard()
			cloud.calls += 1
			task.wait(cloud.latency)
			while cloud.held do
				task.wait()
			end
			if cloud.failing then
				error("502: API Services rejected request with error. HTTP 500", 0)
			end
		end

		function store:SetAsync(key, value)
			guard()
			keys[key] = { data = clone(value), userIds = {}, version = 1 }
		end
		function store:GetAsync(key)
			guard()
			local entry = keys[key]
			return if entry then clone(entry.data) else nil
		end
		function store:UpdateAsync(key, transform)
			guard()
			local entry = keys[key]
			local function info(from)
				return {
					Version = tostring(from.version),
					CreatedTime = 0,
					UpdatedTime = 0,
					GetUserIds = function()
						return from.userIds
					end,
					GetMetadata = function()
						return from.metadata or {}
					end,
				}
			end
			local value, userIds, metadata =
				transform(if entry then clone(entry.data) else nil, entry and info(entry))
			if value == nil then
				return nil
			end
			local version = if entry then entry.version + 1 else 1
			keys[key] =
				{ data = clone(value), userIds = userIds or {}, metadata = metadata, version = version }
			return clone(value), info(keys[key])
		end
		return store
	end
	return service
end

--[[
	Data that outlives one server, so tests can restart or run two servers.
	Set `failing` for an outage, `latency` for slow calls, and `held` to keep
	calls waiting until the test lets them finish.
]]
function FakeRoblox.newCloud()
	return { stores = {}, latency = 0, held = false, failing = false, calls = 0, topics = {} }
end

-- Server --------------------------------------------------------------------

local function read(path)
	return fs.readFile(path)
end

local function resolveFile(path)
	for _, candidate in { path .. ".luau", path .. ".server.luau", path .. ".client.luau", path .. ".lua" } do
		if fs.isFile(candidate) then
			return candidate
		end
	end
	error(`no module at {path}`)
end

--- Joins "a/b/c" with "./x" or "../x", as Roblox does for string requires.
local function joinPath(fromFile, target)
	local parts = fromFile:split("/")
	table.remove(parts)
	for _, piece in target:split("/") do
		if piece == ".." then
			table.remove(parts)
		elseif piece ~= "." then
			table.insert(parts, piece)
		end
	end
	return table.concat(parts, "/")
end

--[[
	options:
		cloud      shared data from newCloud()
		studio     true to pretend to be a Studio play test
		overrides  { ["shared/Config"] = value } replaces a module's result
]]
function FakeRoblox.newServer(options)
	options = options or {}
	local cloud = options.cloud or FakeRoblox.newCloud()
	local server = { cloud = cloud, warnings = {}, closing = {} }
	local loaded = {}
	local running = true

	local services = {}
	local game = newInstance("DataModel")
	game.PlaceId = 1
	game.GameId = 1
	game.JobId = `job-{math.random(1, 2 ^ 30)}`

	for _, name in { "ReplicatedStorage", "ServerStorage", "ServerScriptService", "Workspace", "Players" } do
		services[name] = newInstance(name)
		services[name].Parent = game
	end

	services.RunService = {
		Heartbeat = newSignal(),
		IsStudio = function()
			return options.studio == true
		end,
	}
	services.HttpService = {
		GenerateGUID = function()
			local id = {}
			for _ = 1, 32 do
				table.insert(id, string.format("%x", math.random(0, 15)))
			end
			return table.concat(id)
		end,
		JSONEncode = function(_, value)
			return serde.encode("json", value)
		end,
	}
	services.MessagingService = {
		SubscribeAsync = function(_, topic, listener)
			cloud.topics[topic] = cloud.topics[topic] or newSignal()
			return cloud.topics[topic]:Connect(listener)
		end,
		PublishAsync = function(_, topic, data)
			if cloud.topics[topic] then
				cloud.topics[topic]:Fire({ Data = data, Sent = os.time() })
			end
		end,
	}
	services.DataStoreService = newDataStoreService(cloud)
	services.MarketplaceService = {}

	local players = services.Players
	players.PlayerAdded = newSignal()
	players.PlayerRemoving = newSignal()
	players.GetPlayers = nil
	local present = {}
	local playersMethods = {
		GetPlayers = function()
			return table.clone(present)
		end,
		GetPlayerByUserId = function(_, userId)
			for _, player in present do
				if player.UserId == userId then
					return player
				end
			end
			return nil
		end,
	}
	for name, method in playersMethods do
		players[name] = method
	end

	game.GetService = function(_, name)
		return services[name] or error(`the fake server has no {name}`)
	end
	game.BindToClose = function(_, callback)
		table.insert(server.closing, callback)
	end

	-- src/shared is reached through instances, so mirror it as a tree.
	local function mirror(directory, parent, prefix)
		for _, entry in fs.readDir(directory) do
			local path = `{directory}/{entry}`
			if fs.isDir(path) then
				local folder = newInstance("Folder", { Name = entry, Parent = parent })
				mirror(path, folder, `{prefix}{entry}/`)
			elseif entry:match("%.luau$") then
				local name = entry:gsub("%.luau$", "")
				newInstance("ModuleScript", { Name = name, Parent = parent, File = `{SRC}/{prefix}{name}` })
			end
		end
	end
	mirror(
		`{SRC}/shared`,
		newInstance("Folder", { Name = "Shared", Parent = services.ReplicatedStorage }),
		"shared/"
	)

	local function warnInto(...)
		local parts = {}
		for _, value in { ... } do
			table.insert(parts, tostring(value))
		end
		table.insert(server.warnings, table.concat(parts, " "))
	end

	local function loadFile(path)
		local key = path:sub(#SRC + 2)
		if options.overrides and options.overrides[key] ~= nil then
			return options.overrides[key]
		end
		if loaded[path] == nil then
			local file = resolveFile(path)
			local environment = {
				game = game,
				workspace = services.Workspace,
				script = { Name = path:match("[^/]+$") },
				Instance = Instance,
				Enum = roblox.Enum,
				Vector3 = roblox.Vector3,
				CFrame = roblox.CFrame,
				Color3 = roblox.Color3,
				DateTime = datetime,
				task = task,
				warn = warnInto,
				print = function() end,
				typeof = function(value)
					if type(value) == "table" and rawget(value, "__type") then
						return rawget(value, "__type")
					end
					return typeof(value)
				end,
				require = function(target)
					if type(target) == "string" then
						return loadFile(joinPath(path, target))
					end
					return loadFile(target.File)
				end,
			}
			local chunk = luau.load(read(file), { debugName = key, environment = environment })
			loaded[path] = { value = chunk() }
		end
		return loaded[path].value
	end

	--- Loads a module by its path under src/, for example "server/Net/ServerNet".
	function server.require(path)
		return loadFile(`{SRC}/{path}`)
	end

	function server.service(name)
		return services[name]
	end

	function server.instance(className, properties)
		local object = Instance.new(className)
		for key, value in properties or {} do
			object[key] = value
		end
		return object
	end

	function server.addPlayer(userId, position)
		local player = newInstance("Player", { Name = `Player{userId}`, UserId = userId })
		player.Kick = function(_, message)
			player.Kicked = message
			server.removePlayer(player)
		end
		player.Kicked = false
		local character = newInstance("Model", { Name = player.Name })
		local place = position or roblox.Vector3.new(0, 3, 0)
		newInstance("Part", { Name = "HumanoidRootPart", Position = place, Parent = character })
		player.Character = character
		player.Parent = players
		table.insert(present, player)
		players.PlayerAdded:Fire(player)
		return player
	end

	function server.removePlayer(player)
		local index = table.find(present, player)
		if index then
			table.remove(present, index)
			players.PlayerRemoving:Fire(player)
			player.Parent = nil
		end
	end

	--- What a client would do: fire a remote with any arguments at all.
	function server.fire(player, remoteName, ...)
		services.ReplicatedStorage.Remotes[remoteName].OnServerEvent:Fire(player, ...)
	end

	--- Messages sent to `player` on a remote, oldest first.
	function server.received(player, remoteName)
		local messages = {}
		for _, entry in services.ReplicatedStorage.Remotes[remoteName].Sent do
			if entry.player == player or entry.player == "all" then
				table.insert(messages, entry.args)
			end
		end
		return messages
	end

	--- Runs the BindToClose callbacks, as Roblox does when a server stops.
	function server.shutDown()
		for _, callback in server.closing do
			callback()
		end
		running = false
	end

	--- Stops without saving, as when a server crashes.
	function server.crash()
		running = false
	end

	task.spawn(function()
		while running do
			services.RunService.Heartbeat:Fire(task.wait(1 / 60))
		end
	end)

	return server
end

return FakeRoblox
