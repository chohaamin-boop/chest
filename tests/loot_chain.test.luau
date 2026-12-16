local T = require("./helpers")
local Rng = require("../src/shared/Logic/Rng")
local Loot = require("../src/shared/Logic/Loot")
local Chain = require("../src/shared/Logic/Chain")
local Config = require("../src/shared/Config")

local function cfg(chance: number, maxChests: number)
	return {
		chests = {
			common = {
				chainChance = chance,
				rolls = 2,
				loot = {
					{ name = "a", value = 10, weight = 70 },
					{ name = "b", value = 25, weight = 25 },
					{ name = "c", value = 60, weight = 5 },
				},
			},
		},
		chain = { maxChests = maxChests },
	}
end

T.test("Loot.roll returns `rolls` items using weight boundaries", function()
	local items = Loot.roll(cfg(0, 1), "common", Rng.fromList({ 0.0, 0.95 }))
	T.eq(items, { { name = "a", value = 10 }, { name = "c", value = 60 } })
end)

T.test("Loot.roll picks the next entry exactly at a weight boundary", function()
	local items = Loot.roll(cfg(0, 1), "common", Rng.fromList({ 0.7, 0.949 }))
	T.eq(items[1].name, "b")
	T.eq(items[2].name, "b")
end)

T.test("Loot.expectedValue matches the hand calculation", function()
	-- 2 * (10*0.70 + 25*0.25 + 60*0.05) = 32.5
	T.near(Loot.expectedValue(cfg(0, 1), "common"), 32.5, 1e-9)
end)

T.test("Loot.expectedValue works on the real config", function()
	T.eq(Loot.expectedValue(Config, "rare") > Loot.expectedValue(Config, "common"), true)
end)

T.test("Chain.roll with zero chance returns only the first chest and uses no randomness", function()
	T.eq(Chain.roll(cfg(0, 8), "common", 0, Rng.fromList({})), { "common" })
end)

T.test("Chain.roll stops at maxChests", function()
	local zeros = table.create(30, 0.0)
	local chests = Chain.roll(cfg(0.5, 8), "common", 0, Rng.fromList(zeros))
	T.eq(#chests, 8)
end)

T.test("Chain.roll stops at the first failed roll", function()
	-- chance 0.5: 0.1 passes, 0.2 passes, 0.9 fails -> 3 chests
	T.eq(#Chain.roll(cfg(0.5, 8), "common", 0, Rng.fromList({ 0.1, 0.2, 0.9 })), 3)
end)

T.test("Chain bonus is added to the chance", function()
	-- roll 0.12 fails at chance 0.10, passes once a 0.05 bonus lifts it to 0.15
	T.eq(#Chain.roll(cfg(0.1, 8), "common", 0, Rng.fromList({ 0.12 })), 1)
	T.eq(#Chain.roll(cfg(0.1, 8), "common", 0.05, Rng.fromList({ 0.12, 0.99 })), 2)
end)

T.test("Chained chests keep the first chest's type", function()
	for _, kind in Chain.roll(cfg(0.5, 4), "common", 0, Rng.fromList({ 0.0, 0.0, 0.0 })) do
		T.eq(kind, "common")
	end
end)
