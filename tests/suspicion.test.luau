local T = require("./helpers")
local Suspicion = require("../src/shared/Logic/Suspicion")

local cfg = {
	suspicion = {
		max = 100,
		gainScale = 60,
		trustMax = 10,
		trustGain = 1,
		trustMaxReduction = 0.6,
		decayPerSecond = 0.05,
		leaveSeconds = 300,
		fine = 50,
	},
}

local function state(s: number, t: number)
	return { id = "a", suspicion = s, trust = t, absentUntil = 0 }
end

T.test("newState starts clean and present", function()
	T.eq(Suspicion.newState("x"), { id = "x", suspicion = 0, trust = 0, absentUntil = 0 })
	T.eq(Suspicion.isAway(Suspicion.newState("x"), 100), false)
end)

T.test("no suspicion when the adventurer gets what they expected", function()
	local s = Suspicion.settle(cfg, state(10, 0), 100, 100, 0, 0)
	T.eq(s.suspicion, 10)
	local s2 = Suspicion.settle(cfg, state(10, 0), 100, 150, 20, 0)
	T.eq(s2.suspicion, 10)
end)

T.test("a shortfall raises suspicion by shortfall * gainScale", function()
	local s = Suspicion.settle(cfg, state(0, 0), 100, 50, 50, 0)
	T.near(s.suspicion, 30, 1e-9)
end)

T.test("an honest but unlucky settlement still raises suspicion, same as a skim of equal shortfall", function()
	local honest = Suspicion.settle(cfg, state(0, 0), 100, 50, 0, 0)
	local skim = Suspicion.settle(cfg, state(0, 0), 100, 50, 30, 0)
	T.near(honest.suspicion, 30, 1e-9)
	T.near(honest.suspicion, skim.suspicion, 1e-9)
end)

T.test("full trust cuts the gain by trustMaxReduction", function()
	local s = Suspicion.settle(cfg, state(0, 10), 100, 50, 50, 0)
	T.near(s.suspicion, 30 * 0.4, 1e-9)
end)

T.test("honest settlement adds trust up to the cap; skimming does not", function()
	T.eq(Suspicion.settle(cfg, state(0, 3), 100, 100, 0, 0).trust, 4)
	T.eq(Suspicion.settle(cfg, state(0, 10), 100, 100, 0, 0).trust, 10)
	T.eq(Suspicion.settle(cfg, state(0, 3), 100, 100, 5, 0).trust, 3)
end)

T.test("reaching max suspicion catches: adventurer leaves, suspicion and trust reset", function()
	local s, caught = Suspicion.settle(cfg, state(80, 5), 100, 0, 100, 1000)
	T.eq(caught, true)
	T.eq(s.absentUntil, 1300)
	T.eq(s.suspicion, 0)
	T.eq(s.trust, 0)
	T.eq(Suspicion.isAway(s, 1299), true)
	T.eq(Suspicion.isAway(s, 1300), false)
end)

T.test("not caught below max", function()
	local _, caught = Suspicion.settle(cfg, state(0, 0), 100, 0, 100, 0)
	T.eq(caught, false)
end)

T.test("decay lowers suspicion and never goes below zero", function()
	T.near(Suspicion.decay(cfg, state(10, 0), 100).suspicion, 5, 1e-9)
	T.eq(Suspicion.decay(cfg, state(1, 0), 1000).suspicion, 0)
end)

T.test("zero expected value does not divide by zero", function()
	local s = Suspicion.settle(cfg, state(5, 0), 0, 0, 0, 0)
	T.eq(s.suspicion, 5)
end)

T.test("settle and decay do not mutate their input", function()
	local before = state(10, 2)
	Suspicion.settle(cfg, before, 100, 0, 100, 0)
	Suspicion.decay(cfg, before, 50)
	T.eq(before, state(10, 2))
end)
