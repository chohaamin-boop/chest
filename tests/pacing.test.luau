local T = require("./helpers")
local Pacing = require("../src/shared/Logic/Pacing")

local cfg = {
	chests = { common = { glow = false }, rare = { glow = true } },
	presentation = {
		stepSeconds = 1.2,
		stepDecay = 0.8,
		stepFloor = 0.3,
		shakeBase = 0.2,
		shakeGrow = 0.1,
		shakeMax = 0.5,
		particlesBase = 20,
		particlesGrow = 10,
		particlesMax = 60,
		pitchBase = 1.0,
		pitchStep = 0.1,
		pitchMax = 1.3,
		glowBoost = 2,
		itemSeconds = 0.3,
		itemTotalMax = 2.4,
		itemGap = 3,
		itemRowWidth = 12,
		colors = { common = { r = 200, g = 210, b = 230 }, rare = { r = 255, g = 200, b = 70 } },
	},
}

T.test("first step uses the base values", function()
	local s = Pacing.step(cfg, "common", 1)
	T.near(s.seconds, 1.2, 1e-9)
	T.near(s.shake, 0.2, 1e-9)
	T.eq(s.particles, 20)
	T.near(s.pitch, 1.0, 1e-9)
	T.eq(s.color, { r = 200, g = 210, b = 230 })
end)

T.test("later steps are faster, stronger and higher pitched", function()
	local a, b = Pacing.step(cfg, "common", 1), Pacing.step(cfg, "common", 3)
	T.eq(b.seconds < a.seconds, true)
	T.eq(b.shake > a.shake, true)
	T.eq(b.particles > a.particles, true)
	T.eq(b.pitch > a.pitch, true)
end)

T.test("step 2 follows the decay and growth formulas", function()
	local s = Pacing.step(cfg, "common", 2)
	T.near(s.seconds, 1.2 * 0.8, 1e-9)
	T.near(s.shake, 0.3, 1e-9)
	T.eq(s.particles, 30)
	T.near(s.pitch, 1.1, 1e-9)
end)

T.test("values never leave their floor and caps, even for very long chains", function()
	local s = Pacing.step(cfg, "common", 500)
	T.near(s.seconds, 0.3, 1e-9)
	T.near(s.shake, 0.5, 1e-9)
	T.eq(s.particles, 60)
	T.near(s.pitch, 1.3, 1e-9)
end)

T.test("glowing chests hit harder but stay under the same caps", function()
	local plain, glow = Pacing.step(cfg, "common", 1), Pacing.step(cfg, "rare", 1)
	T.eq(glow.particles > plain.particles, true)
	T.eq(glow.shake > plain.shake, true)
	T.eq(glow.color, { r = 255, g = 200, b = 70 })
	local late = Pacing.step(cfg, "rare", 500)
	T.eq(late.particles <= 60 * 2, true)
	T.eq(late.shake <= 0.5 * 2, true)
end)

T.test("an index below 1 is treated as the first step", function()
	T.eq(Pacing.step(cfg, "common", 0), Pacing.step(cfg, "common", 1))
end)

T.test("total chain time adds every step", function()
	local t = Pacing.totalSeconds(cfg, { "common", "common" })
	T.near(t, 1.2 + 1.2 * 0.8, 1e-9)
	T.eq(Pacing.totalSeconds(cfg, {}), 0)
end)

T.test("items reveal at the base interval when the pool is small", function()
	T.near(Pacing.itemInterval(cfg, 3), 0.3, 1e-9)
end)

T.test("a big pool is sped up so the whole reveal stays within the cap", function()
	local n = 20
	T.near(Pacing.itemInterval(cfg, n) * n, 2.4, 1e-9)
end)

T.test("an empty pool does not divide by zero", function()
	T.eq(Pacing.itemInterval(cfg, 0), 0.3)
end)

T.test("item slots are centred and evenly spaced", function()
	T.near(Pacing.itemSlotX(cfg, 1, 3), -3, 1e-9)
	T.near(Pacing.itemSlotX(cfg, 2, 3), 0, 1e-9)
	T.near(Pacing.itemSlotX(cfg, 3, 3), 3, 1e-9)
end)

T.test("a single item sits in the middle", function()
	T.near(Pacing.itemSlotX(cfg, 1, 1), 0, 1e-9)
end)

T.test("many items squeeze together to stay inside the row width", function()
	local first, last = Pacing.itemSlotX(cfg, 1, 10), Pacing.itemSlotX(cfg, 10, 10)
	T.eq(last - first <= cfg.presentation.itemRowWidth, true)
end)
