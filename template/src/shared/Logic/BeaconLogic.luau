--!strict
--[[
	Rules of the beacon, with no Roblox API in sight, so they can be tested
	in milliseconds outside Studio. The service feeds it time and player ids.

	The decision it creates: feeding alone is steady but wasteful, because energy
	drains. Players who time their sparks together get a growing chorus bonus.
]]

export type Rules = {
	read baseGoal: number,
	read goalGrowth: number,
	read maxGoal: number,
	read sparkEnergy: number,
	read sparkCooldown: number,
	read chorusWindow: number,
	read chorusBonusPerPlayer: number,
	read chorusMaxBonus: number,
	read decayPerSecond: number,
	read emberPool: number,
	read minimumReward: number,
}

export type State = {
	level: number,
	energy: number,
	goal: number,
	-- Energy each player added toward the current level.
	contributed: { [number]: number },
	-- When each player last fed the beacon.
	lastSparkAt: { [number]: number },
}

export type FeedResult = {
	accepted: boolean,
	-- Seconds until this player may feed again. Zero when accepted.
	waitFor: number,
	gained: number,
	-- How many different players fed inside the chorus window, this one included.
	chorus: number,
	-- Set when this spark lit the beacon: embers owed to each contributor.
	rewards: { [number]: number }?,
}

local BeaconLogic = {}

function BeaconLogic.goalFor(rules: Rules, level: number): number
	return math.min(rules.maxGoal, math.floor(rules.baseGoal * rules.goalGrowth ^ (level - 1)))
end

function BeaconLogic.create(rules: Rules): State
	return {
		level = 1,
		energy = 0,
		goal = BeaconLogic.goalFor(rules, 1),
		contributed = {},
		lastSparkAt = {},
	}
end

function BeaconLogic.decay(state: State, rules: Rules, seconds: number)
	state.energy = math.max(0, state.energy - rules.decayPerSecond * math.max(0, seconds))
end

function BeaconLogic.chorusSize(state: State, rules: Rules, now: number): number
	local count = 0
	for _, sparkedAt in state.lastSparkAt do
		if now - sparkedAt <= rules.chorusWindow then
			count += 1
		end
	end
	return count
end

--- Splits the ember pool by share of energy, with a floor so helping is never worthless.
function BeaconLogic.splitRewards(state: State, rules: Rules): { [number]: number }
	local total = 0
	for _, amount in state.contributed do
		total += amount
	end

	local rewards = {}
	for userId, amount in state.contributed do
		local share = if total > 0 then amount / total else 0
		rewards[userId] = math.max(rules.minimumReward, math.floor(rules.emberPool * share))
	end
	return rewards
end

function BeaconLogic.feed(state: State, rules: Rules, userId: number, now: number): FeedResult
	local last = state.lastSparkAt[userId]
	if last ~= nil and now - last < rules.sparkCooldown then
		return {
			accepted = false,
			waitFor = rules.sparkCooldown - (now - last),
			gained = 0,
			chorus = 0,
		}
	end

	state.lastSparkAt[userId] = now
	local chorus = BeaconLogic.chorusSize(state, rules, now)
	local bonus = math.min(rules.chorusMaxBonus, rules.chorusBonusPerPlayer * (chorus - 1))
	local gained = rules.sparkEnergy * (1 + bonus)

	state.energy += gained
	state.contributed[userId] = (state.contributed[userId] or 0) + gained

	local rewards = nil
	if state.energy >= state.goal then
		rewards = BeaconLogic.splitRewards(state, rules)
		state.level += 1
		state.energy = 0
		state.goal = BeaconLogic.goalFor(rules, state.level)
		state.contributed = {}
	end

	return { accepted = true, waitFor = 0, gained = gained, chorus = chorus, rewards = rewards }
end

--- Drops a departed player's cooldown. Their contribution stays until the level ends.
function BeaconLogic.forget(state: State, userId: number)
	state.lastSparkAt[userId] = nil
end

return table.freeze(BeaconLogic)
