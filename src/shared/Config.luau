--!strict
-- Every tunable number lives here. Edit values, not code, to rebalance.

local Config = {
	chests = {
		common = {
			glow = false,
			chainChance = 0.05, -- early game: almost always a single chest
			rolls = 2,
			loot = {
				{ name = "copper", value = 10, weight = 70 },
				{ name = "silver", value = 25, weight = 25 },
				{ name = "gem", value = 60, weight = 5 },
			},
		},
		rare = {
			glow = true,
			chainChance = 0.15,
			rolls = 3,
			loot = {
				{ name = "silver", value = 25, weight = 50 },
				{ name = "gem", value = 60, weight = 35 },
				{ name = "relic", value = 150, weight = 15 },
			},
		},
	},

	chain = { maxChests = 8 },

	puzzle = {
		common = { mode = "rotate", cells = 5, candidates = 3, mirrorDecoys = 1 },
		rare = { mode = "shadow", cells = 6, candidates = 4, mirrorDecoys = 2 },
	},

	suspicion = {
		max = 100,
		gainScale = 30, -- suspicion added when the adventurer receives nothing of what they expected (60 felt too harsh: playtest showed half-skimming gave 41)
		trustMax = 10,
		trustGain = 1, -- per fully honest settlement
		trustMaxReduction = 0.6, -- at max trust, suspicion gain is cut by 60%
		decayPerSecond = 0.05,
		leaveSeconds = 300,
		fine = 50,
	},

	upgrades = {
		luckyKey = { price = 100, chainChanceBonus = 0.05, maxLevel = 5 },
	},

	adventurers = {
		{ id = "logan", name = "로건" },
		{ id = "mira", name = "미라" },
	},
	arrivalSeconds = 20,
	rareChestChance = 0.2, -- share of arriving chests that are rare (glowing)
}

return Config
