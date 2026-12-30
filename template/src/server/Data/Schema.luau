--!strict
--[[
	The shape of a player's saved data.

	To change it: raise VERSION, add a step to `migrations` for the version you
	are leaving, and add a test with real old data. Never edit a released step.
	Save only numbers, strings, booleans and plain tables.
]]

export type Data = {
	version: number,
	embers: number,
	beaconsLit: number,
	-- Purchase ids already granted, newest last. See Receipts.
	purchases: { string },
}

local Schema = {}

Schema.VERSION = 1

Schema.TEMPLATE = table.freeze({
	version = Schema.VERSION,
	embers = 0,
	beaconsLit = 0,
	purchases = {},
}) :: Data

-- migrations[n] turns version n data into version n + 1 data, in place.
local migrations: { [number]: (data: any) -> () } = {}

--- Brings old data up to date. Errors when the data is from a newer server.
function Schema.migrate(data: any, steps: { [number]: (data: any) -> () }?, target: number?)
	local all = steps or migrations
	local latest = target or Schema.VERSION
	local version = data.version or 1
	if version > latest then
		error(`saved data is version {version}, but this server only knows version {latest}`)
	end
	while version < latest do
		local step = all[version]
		assert(step ~= nil, `no migration from version {version}`)
		step(data)
		version += 1
		data.version = version
	end
end

return table.freeze(Schema)
