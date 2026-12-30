--!strict
--[[
	Every number a designer might want to tune, in one place.

	This module replicates to clients. Never put secrets, drop-table seeds or
	anti-cheat thresholds here: assume players can read all of it.
]]

local Config = {
	Beacon = {
		-- Energy needed to light the beacon at level 1, and growth per level.
		baseGoal = 100,
		goalGrowth = 1.35,
		maxGoal = 5000,

		-- One spark adds this much energy before the chorus bonus.
		sparkEnergy = 10,
		-- Seconds a player waits between sparks.
		sparkCooldown = 2,
		-- How close the character must be to feed the beacon, in studs.
		reach = 18,

		-- Sparks from different players inside this window form a chorus.
		chorusWindow = 3,
		chorusBonusPerPlayer = 0.5,
		chorusMaxBonus = 2,

		-- Energy lost per second. The beacon never falls below zero.
		decayPerSecond = 1.5,

		-- Embers shared out when the beacon lights.
		emberPool = 60,
		-- Everyone who helped gets at least this much.
		minimumReward = 5,
	},
}

return table.freeze({
	Beacon = table.freeze(Config.Beacon),
})
