-- An example design for tools/simulate-economy. Copy it and put in your numbers.
-- `income` is currency per minute of play, given what the player owns.
-- `skill` stands for how well someone plays, from 0 to 1.

return {
	dailyBonus = 50,

	income = function(owned, player)
		local base = 20 * (0.5 + player.skill)
		local lens = 1 + 0.35 * (owned.lens or 0)
		local boat = if (owned.boat or 0) > 0 then 1.5 else 1
		return base * lens * boat
	end,

	purchases = {
		{
			id = "lens",
			maxLevel = 12,
			cost = function(level)
				return math.floor(60 * 1.55 ^ level)
			end,
		},
		{ id = "boat", cost = 2500 },
		{ id = "red sail", cost = 1200 }, -- looks only
	},

	players = {
		{ name = "Newcomer", minutesPerDay = 15, skill = 0.2 },
		{ name = "Regular", minutesPerDay = 40, skill = 0.6 },
		{ name = "Devoted", minutesPerDay = 120, skill = 0.9 },
	},
}
