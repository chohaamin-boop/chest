local T = require("./helpers")
local Rng = require("../src/shared/Logic/Rng")
local Config = require("../src/shared/Config")

T.test("fromList int maps float to range", function()
	T.eq(Rng.fromList({ 0.5 }).int(1, 4), 3)
end)

T.test("fromList errors when exhausted", function()
	local r = Rng.fromList({ 0.1 })
	r.float()
	T.throws(function()
		r.float()
	end)
end)

T.test("fromSeed is deterministic and in [0,1)", function()
	local a, b = Rng.fromSeed(42), Rng.fromSeed(42)
	for _ = 1, 100 do
		local x = a.float()
		T.eq(x, b.float())
		T.eq(x >= 0 and x < 1, true)
	end
end)

T.test("fromSeed int stays inside bounds", function()
	local r = Rng.fromSeed(7)
	for _ = 1, 500 do
		local n = r.int(3, 6)
		T.eq(n >= 3 and n <= 6, true)
	end
end)

T.test("chain chances are valid, rare beats common", function()
	for _, chest in Config.chests do
		T.eq(chest.chainChance >= 0 and chest.chainChance < 1, true)
	end
	T.eq(Config.chests.rare.chainChance > Config.chests.common.chainChance, true)
end)

T.test("chain chance plus max upgrade stays below 0.9", function()
	local maxBonus = 0
	for _, up in Config.upgrades do
		maxBonus += up.chainChanceBonus * up.maxLevel
	end
	for name, chest in Config.chests do
		T.eq(chest.chainChance + maxBonus < 0.9, true, name)
	end
end)

T.test("puzzle settings have room for decoys", function()
	for name, p in Config.puzzle do
		T.eq(p.candidates >= p.mirrorDecoys + 2, true, name)
	end
end)

T.test("only glowing chests use shadow mode", function()
	for name, p in Config.puzzle do
		T.eq(p.mode == "shadow", Config.chests[name].glow, name)
	end
end)

T.test("presentation has a colour for every chest type and sane timings", function()
	for name in Config.chests do
		local c = Config.presentation.colors[name]
		T.eq(type(c) == "table" and c.r ~= nil and c.g ~= nil and c.b ~= nil, true, name)
	end
	local p = Config.presentation
	T.eq(p.stepFloor > 0 and p.stepFloor <= p.stepSeconds, true)
	T.eq(p.stepDecay > 0 and p.stepDecay < 1, true)
	T.eq(p.particlesMax >= p.particlesBase and p.shakeMax >= p.shakeBase and p.pitchMax >= p.pitchBase, true)
end)

T.test("every loot kind has a display entry (label, emoji, icon slot)", function()
	for chestName, chest in Config.chests do
		for _, entry in chest.loot do
			local item = Config.items[entry.name]
			T.eq(item ~= nil and type(item.label) == "string" and type(item.emoji) == "string" and type(item.icon) == "string", true, chestName .. "/" .. entry.name)
		end
	end
end)
