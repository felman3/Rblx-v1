--!strict
--[[
	The complete list of messages that cross the network.

	Adding a remote means adding an entry here. The server refuses arguments
	that do not pass `args` and calls that exceed `limit`, so a handler only
	ever sees well-formed input. It must still check the game rules itself:
	ownership, distance, cooldown and price.
]]

local RateLimiter = require("../Lib/RateLimiter")
local Validate = require("../Lib/Validate")

export type ToServer = {
	direction: "toServer",
	args: { Validate.Check },
	limit: RateLimiter.Limit,
}

export type ToClient = {
	direction: "toClient",
	-- Unreliable messages may be dropped or reordered. Use them only for
	-- effects that are fine to miss, and keep each under 1,000 bytes.
	unreliable: boolean?,
}

export type Contract = { [string]: ToServer | ToClient }

local Contract: Contract = {
	-- A player offers a spark to the beacon. No arguments: the server knows who
	-- asked, where their character is and when they last did it.
	FeedBeacon = {
		direction = "toServer",
		args = {},
		limit = { capacity = 5, refillPerSecond = 2 },
	},

	-- (code: string, details: { [string]: number }?) Feedback for one player.
	Notice = { direction = "toClient" },
}

return table.freeze(Contract)
