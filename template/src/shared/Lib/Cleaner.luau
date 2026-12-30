--!strict
--[[
	Collects connections, instances, threads and functions so they can be
	released together. Anything a system creates for a player, a round or a
	screen goes into one of these.
]]

export type Cleanable = RBXScriptConnection | Instance | thread | (() -> ())

export type Cleaner = {
	add: <T>(self: Cleaner, item: T & Cleanable) -> T,
	clean: (self: Cleaner) -> (),
}

local Cleaner = {}

local function release(item: any)
	local kind = typeof(item)
	if kind == "function" then
		item()
	elseif kind == "thread" then
		-- A thread cannot cancel itself, and finished threads need no work.
		if item ~= coroutine.running() and coroutine.status(item) ~= "dead" then
			task.cancel(item)
		end
	elseif kind == "RBXScriptConnection" then
		item:Disconnect()
	elseif kind == "Instance" then
		item:Destroy()
	else
		error(`Cleaner cannot release a {kind}`)
	end
end

function Cleaner.new(): Cleaner
	local items: { any } = {}
	local self = {}

	function self:add(item: any): any
		table.insert(items, item)
		return item
	end

	--- Releases everything, newest first. Safe to call more than once.
	function self:clean()
		local pending = items
		items = {}
		for index = #pending, 1, -1 do
			local ok, message = pcall(release, pending[index])
			if not ok then
				warn(`[Cleaner] {message}`)
			end
		end
	end

	return self :: any
end

return table.freeze(Cleaner)
