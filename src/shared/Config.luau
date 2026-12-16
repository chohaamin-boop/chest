--!strict
-- Every tunable number lives here. Edit values, not code, to rebalance.

local Config = {
	chests = {
		common = {
			glow = false,
			chainChance = 0.05, -- early game: almost always a single chest
			rolls = 2,
			loot = {
				{ name = "coin", value = 10, weight = 70 },
				{ name = "gem", value = 25, weight = 25 },
				{ name = "emerald", value = 60, weight = 5 },
			},
		},
		rare = {
			glow = true,
			chainChance = 0.15,
			rolls = 3,
			loot = {
				{ name = "gem", value = 25, weight = 50 },
				{ name = "emerald", value = 60, weight = 35 },
				{ name = "diamond", value = 150, weight = 15 },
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
	-- How each loot kind looks. Fill `icon` with "rbxassetid://<image id>" to use a
	-- picture; while it is empty the emoji is shown instead.
	items = {
		coin = { label = "코인", emoji = "🪙", icon = "" }, -- decal id 14861633855: needs the image id,
		gem = { label = "보석", emoji = "🔷", icon = "" }, -- decal id 1012085564,
		emerald = { label = "에메랄드", emoji = "🟢", icon = "" }, -- decal id 4496463386,
		diamond = { label = "다이아", emoji = "💎", icon = "" }, -- decal id 8071465796,
	},

	presentation = {
		stepSeconds = 1.4, -- seconds the first chest takes to open
		stepDecay = 0.75, -- each later chest opens this much faster
		stepFloor = 0.35,
		shakeBase = 0.15,
		shakeGrow = 0.06,
		shakeMax = 0.5,
		particlesBase = 20,
		particlesGrow = 12,
		particlesMax = 90,
		pitchBase = 1.0,
		pitchStep = 0.07,
		pitchMax = 1.6,
		glowBoost = 1.8, -- glowing (rare) chests hit this much harder
		itemSeconds = 0.45, -- gap between loot items popping out
		itemTotalMax = 2.4, -- whole loot reveal never takes longer than this
		itemGap = 3, -- studs between loot labels above the chest
		itemRowWidth = 12, -- the row never gets wider than this
		colors = {
			common = { r = 200, g = 210, b = 230 },
			rare = { r = 255, g = 196, b = 64 },
		},
		-- Fill with asset ids ("rbxassetid://123") to enable sound; empty = silent.
		sounds = { open = "", burst = "rbxassetid://9015096840", chain = "rbxassetid://9015096840", item = "rbxassetid://116841971399984" },
	},
	arrivalSeconds = 20,
	rareChestChance = 0.2, -- share of arriving chests that are rare (glowing)
}

return Config
