--!strict
--[[
	Turns a notice code from the server into words. The server sends codes, not
	sentences, so text can be reworded or translated without a server change.
]]

export type Details = { [string]: number }?

local function read(details: Details, key: string): number
	return if details ~= nil and type(details[key]) == "number" then details[key] else 0
end

local messages: { [string]: (details: Details) -> string? } = {
	TooFar = function()
		return "Move closer to the beacon"
	end,
	Sparked = function(details)
		local chorus = read(details, "chorus")
		-- A plain spark already shows on the bar; only a chorus is news.
		return if chorus > 1 then `Chorus of {chorus}! +{math.floor(read(details, "gained"))} energy` else nil
	end,
	BeaconLit = function(details)
		return `The beacon is lit! +{read(details, "embers")} embers`
	end,
}

local Notices = {}

--- The text for a notice, or nil when there is nothing to show.
function Notices.describe(code: string, details: Details): string?
	local message = messages[code]
	return if message ~= nil then message(details) else nil
end

return table.freeze(Notices)
