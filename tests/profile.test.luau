local T = require("./helpers")
local Profile = require("../src/shared/Logic/Profile")

local cfg = {
	upgrades = { luckyKey = { price = 100, chainChanceBonus = 0.05, maxLevel = 2 } },
}

T.test("new profile is empty", function()
	T.eq(Profile.new(), { coins = 0, upgrades = {}, adventurers = {} })
end)

T.test("addCoins ignores non-positive amounts", function()
	local p = Profile.new()
	Profile.addCoins(p, 30)
	Profile.addCoins(p, -10)
	Profile.addCoins(p, 0 / 0)
	T.eq(p.coins, 30)
end)

T.test("buyUpgrade fails with 'coins' and changes nothing when too poor", function()
	local p = Profile.new()
	p.coins = 99
	local ok, reason = Profile.buyUpgrade(cfg, p, "luckyKey")
	T.eq(ok, false)
	T.eq(reason, "coins")
	T.eq(p.coins, 99)
	T.eq(p.upgrades.luckyKey, nil)
end)

T.test("buyUpgrade succeeds, spends coins, raises level", function()
	local p = Profile.new()
	p.coins = 250
	T.eq((Profile.buyUpgrade(cfg, p, "luckyKey")), true)
	T.eq(p.coins, 150)
	T.eq(p.upgrades.luckyKey, 1)
end)

T.test("buyUpgrade stops at max level and for unknown ids", function()
	local p = Profile.new()
	p.coins = 1000
	Profile.buyUpgrade(cfg, p, "luckyKey")
	Profile.buyUpgrade(cfg, p, "luckyKey")
	local ok, reason = Profile.buyUpgrade(cfg, p, "luckyKey")
	T.eq(ok, false)
	T.eq(reason, "maxLevel")
	T.eq(p.coins, 800)
	local ok2, reason2 = Profile.buyUpgrade(cfg, p, "nope")
	T.eq(ok2, false)
	T.eq(reason2, "unknown")
end)

T.test("applyFine returns what was actually paid and never goes below zero", function()
	local p = Profile.new()
	p.coins = 20
	T.eq(Profile.applyFine(p, 50), 20)
	T.eq(p.coins, 0)
	T.eq(Profile.applyFine(p, 50), 0)
	T.eq(p.coins, 0)
end)

T.test("chainBonus is level times bonus", function()
	local p = Profile.new()
	p.upgrades.luckyKey = 2
	T.near(Profile.chainBonus(cfg, p), 0.1, 1e-9)
	T.eq(Profile.chainBonus(cfg, Profile.new()), 0)
end)

T.test("sanitize repairs corrupted saves", function()
	T.eq(Profile.sanitize({ coins = "abc" }), Profile.new())
	T.eq(Profile.sanitize(nil), Profile.new())
	T.eq(Profile.sanitize(42), Profile.new())
	local ok = Profile.sanitize({
		coins = 12,
		upgrades = { luckyKey = 2, bad = "x" },
		adventurers = { logan = { id = "logan", suspicion = 10, trust = 3, absentUntil = 0 }, junk = 5 },
	})
	T.eq(ok.coins, 12)
	T.eq(ok.upgrades, { luckyKey = 2 })
	T.eq(ok.adventurers, { logan = { id = "logan", suspicion = 10, trust = 3, absentUntil = 0 } })
end)

T.test("sanitize clamps negative or non-finite coins to zero", function()
	T.eq(Profile.sanitize({ coins = -5 }).coins, 0)
	T.eq(Profile.sanitize({ coins = math.huge }).coins, 0)
end)
