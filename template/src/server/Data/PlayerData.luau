--!strict
--[[
	Loads, holds and saves each player's data on top of ProfileStore, which
	provides session locking (one server owns a player's data at a time),
	autosave and saving on shutdown.

	Rules:
	* A player whose data cannot load is removed with an explanation. They never
	  play on blank data that could overwrite their real save.
	* All changes go through `transact`, which applies fully or not at all.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local ProfileStore = require("../Vendor/ProfileStore")
local Schema = require("./Schema")

export type Data = Schema.Data

export type PlayerData = {
	load: (self: PlayerData, player: Player) -> boolean,
	-- A read-only view. Change data with `transact`.
	read: (self: PlayerData, player: Player) -> Data?,
	-- Waits for loading to finish. Returns nil if the player leaves first.
	waitFor: (self: PlayerData, player: Player) -> Data?,
	-- Runs `change` on a copy, then swaps the copy in. `change` must not yield.
	transact: (self: PlayerData, player: Player, change: (data: Data) -> ()) -> (boolean, string?),
	-- Saves now and waits until `isSaved` holds for what the data store has.
	saveUntil: (self: PlayerData, player: Player, isSaved: (saved: Data) -> boolean) -> boolean,
	release: (self: PlayerData, player: Player) -> (),
	onChanged: (self: PlayerData, listener: (player: Player, data: Data) -> ()) -> (),
}

export type Options = {
	storeName: string?,
	-- How long a player may wait for their save during an outage.
	loadSeconds: number?,
	-- How long to wait for one confirmed save before asking for another.
	retrySeconds: number?,
}

local PlayerData = {}

local LOAD_FAILED = "Your save could not be loaded, so we stopped before anything was lost. Please rejoin."
local MOVED_SERVER = "Your save was opened on another server. Please rejoin."

local function deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, item in value do
		copy[key] = deepCopy(item)
	end
	return copy
end

--- Studio play tests share the live game's data stores, so Studio uses the
--- in-memory store unless ServerStorage has the attribute UseLiveData = true.
local function shouldUseMemoryStore(): boolean
	return RunService:IsStudio() and ServerStorage:GetAttribute("UseLiveData") ~= true
end

function PlayerData.new(options: Options?): PlayerData
	local storeName = if options and options.storeName then options.storeName else "PlayerData"
	local loadSeconds = if options and options.loadSeconds then options.loadSeconds else 60
	local retrySeconds = if options and options.retrySeconds then options.retrySeconds else 10

	local store: any = ProfileStore.New(storeName, Schema.TEMPLATE :: any)
	if shouldUseMemoryStore() then
		store = store.Mock
	end

	local profiles: { [Player]: any } = {}
	local listeners: { (player: Player, data: Data) -> () } = {}

	local function isHere(player: Player): boolean
		return player.Parent == Players
	end

	local function announce(player: Player, data: Data)
		for _, listener in listeners do
			local ok, message = pcall(listener, player, data)
			if not ok then
				warn(`[PlayerData] A change listener failed: {message}`)
			end
		end
	end

	local self = {}

	function self:load(player: Player): boolean
		-- ProfileStore drops its own time limit once Cancel is given, so an
		-- outage would leave the player waiting forever without this deadline.
		local deadline = os.clock() + loadSeconds
		local profile = store:StartSessionAsync(`User_{player.UserId}`, {
			Cancel = function()
				return not isHere(player) or os.clock() > deadline
			end,
		})

		if profile == nil then
			if isHere(player) then
				player:Kick(LOAD_FAILED)
			end
			return false
		end

		local migrated, message = pcall(Schema.migrate, profile.Data)
		if not migrated then
			warn(`[PlayerData] Migration failed for {player.UserId}: {message}`)
			profile:EndSession()
			player:Kick(LOAD_FAILED)
			return false
		end

		profile:AddUserId(player.UserId) -- Needed to honour data removal requests.
		profile:Reconcile()

		profile.OnSessionEnd:Connect(function()
			profiles[player] = nil
			if isHere(player) then
				player:Kick(MOVED_SERVER)
			end
		end)

		if not isHere(player) then
			profile:EndSession()
			return false
		end

		profiles[player] = profile
		announce(player, profile.Data)
		return true
	end

	function self:read(player: Player): Data?
		local profile = profiles[player]
		return if profile ~= nil and profile:IsActive() then profile.Data else nil
	end

	function self:waitFor(player: Player): Data?
		while isHere(player) do
			local data = self:read(player)
			if data ~= nil then
				return data
			end
			task.wait()
		end
		return nil
	end

	function self:transact(player: Player, change: (data: Data) -> ()): (boolean, string?)
		local profile = profiles[player]
		if profile == nil or not profile:IsActive() then
			return false, "data is not loaded"
		end

		local draft = deepCopy(profile.Data)
		local thread = coroutine.create(change)
		local ok, message = coroutine.resume(thread, draft)
		if not ok then
			return false, tostring(message)
		end
		if coroutine.status(thread) ~= "dead" then
			-- Another change could slip in while this one waits, then be lost.
			coroutine.close(thread)
			return false, "a data change must not yield"
		end

		profile.Data = draft
		announce(player, draft)
		return true, nil
	end

	function self:saveUntil(player: Player, isSaved: (saved: Data) -> boolean): boolean
		local profile = profiles[player]
		while profile ~= nil and profile:IsActive() do
			if isSaved(profile.LastSavedData) then
				return true
			end
			local before = profile.LastSavedData
			profile:Save()
			if profile.LastSavedData == before then
				-- Save runs in the background. A failed save never fires
				-- OnAfterSave, so stop waiting after a while and try again.
				local deadline = os.clock() + retrySeconds
				while profile.LastSavedData == before and profile:IsActive() and os.clock() < deadline do
					task.wait()
				end
			end
		end
		return profile ~= nil and isSaved(profile.LastSavedData)
	end

	function self:release(player: Player)
		local profile = profiles[player]
		if profile ~= nil then
			profile:EndSession()
		end
	end

	function self:onChanged(listener: (player: Player, data: Data) -> ())
		table.insert(listeners, listener)
	end

	return self :: any
end

return table.freeze(PlayerData)
