local T = require("./helpers")
local Suspicion = require("../src/shared/Logic/Suspicion")
local Round = require("../src/shared/Logic/Round")

local config = {
	chests = { common = { glow = true } },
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

-- Stubs make each outcome fixed; the real Suspicion is used on purpose.
local function makeDeps(chestCount: number)
	local expectedAskedFor: { string } = {}
	local deps = {
		config = config,
		rng = {},
		Suspicion = Suspicion,
		Puzzle = {
			generate = function()
				return { mode = "rotate", target = {}, candidates = { { shape = {} }, { shape = {} } }, answer = 2 }
			end,
			toClientView = function(p)
				return { mode = p.mode, target = p.target, candidates = p.candidates }
			end,
			check = function(p, choice)
				return choice == p.answer
			end,
		},
		Chain = {
			roll = function(_, first)
				local chests = {}
				for i = 1, chestCount do
					chests[i] = first
				end
				return chests
			end,
		},
		Loot = {
			roll = function()
				return { { name = "a", value = 10 }, { name = "b", value = 20 } }
			end,
			expectedValue = function(_, chestType)
				table.insert(expectedAskedFor, chestType)
				return 50
			end,
		},
	}
	return deps, expectedAskedFor
end

local function newRound(chestCount: number?, suspicion: number?)
	local deps, asked = makeDeps(chestCount or 2)
	local adv = { id = "a", suspicion = suspicion or 0, trust = 0, absentUntil = 0 }
	return Round.start(deps, adv, "common", 0), asked
end

T.test("view shows glow and a puzzle without the answer", function()
	local view = Round.view((newRound()))
	T.eq(view.chestType, "common")
	T.eq(view.glow, true)
	T.eq(view.puzzle.answer, nil)
	T.eq(#view.puzzle.candidates, 2)
end)

T.test("correct key opens the chain and collects the pool", function()
	local round = newRound(3)
	local r = Round.submit(round, 2)
	T.eq(r.ok, true)
	T.eq(r.solved, true)
	T.eq(r.chests, { "common", "common", "common" })
	T.eq(#r.pool, 6) -- 3 chests * 2 items
end)

T.test("wrong key gives no loot and ends the round", function()
	local round = newRound()
	local r = Round.submit(round, 1)
	T.eq(r.ok, true)
	T.eq(r.solved, false)
	T.eq(r.pool, nil)
	T.eq(Round.settle(round, {}, 0).reason, "state")
end)

T.test("a round cannot be solved twice or settled early", function()
	local round = newRound()
	T.eq(Round.settle(round, {}, 0).reason, "state")
	Round.submit(round, 2)
	T.eq(Round.submit(round, 2).reason, "state")
	local failed = newRound()
	Round.submit(failed, 1)
	T.eq(Round.submit(failed, 2).reason, "state")
end)

T.test("invalid keep lists are rejected and leave the round usable", function()
	local round = newRound() -- pool of 4 items
	Round.submit(round, 2)
	for _, bad in { { 1, 1 }, { 0 }, { 5 }, { "a" }, { 1.5 }, "x", 7, { [3] = 1 } } do
		local r = Round.settle(round, bad :: any, 0)
		T.eq(r.ok, false)
		T.eq(r.reason, "keep")
	end
	T.eq(Round.settle(round, {}, 0).ok, true)
end)

T.test("keeping nothing earns nothing and builds trust", function()
	local round = newRound() -- pool value 60, expected 50
	Round.submit(round, 2)
	local r = Round.settle(round, {}, 0)
	T.eq(r.keptValue, 0)
	T.eq(r.givenValue, 60)
	T.eq(r.coinsGained, 0)
	T.eq(r.adventurer.trust, 1)
	T.eq(r.adventurer.suspicion, 0)
	T.eq(r.caught, false)
	T.eq(r.fine, 0)
end)

T.test("keeping everything pays out but costs suspicion", function()
	local round = newRound()
	Round.submit(round, 2)
	local r = Round.settle(round, { 1, 2, 3, 4 }, 0)
	T.eq(r.keptValue, 60)
	T.eq(r.givenValue, 0)
	T.eq(r.coinsGained, 60)
	T.near(r.adventurer.suspicion, 60, 1e-9)
	T.eq(r.caught, false)
end)

T.test("getting caught sets the fine and sends the adventurer away", function()
	local round = newRound(2, 50)
	Round.submit(round, 2)
	local r = Round.settle(round, { 1, 2, 3, 4 }, 1000)
	T.eq(r.caught, true)
	T.eq(r.fine, 50)
	T.eq(r.adventurer.absentUntil, 1300)
end)

T.test("adventurer expectation uses the first chest only, so chain bonus is safe to keep", function()
	local round, asked = newRound(4) -- pool value 120, expected still 50
	Round.submit(round, 2)
	-- items alternate 10,20; keeping #1,#2,#4,#6 = 10+20+20+20 = 70, giving 50 >= expected 50
	local r = Round.settle(round, { 1, 2, 4, 6 }, 0)
	T.eq(r.keptValue, 70)
	T.eq(r.givenValue, 50)
	T.eq(r.adventurer.suspicion, 0)
	T.eq(r.caught, false)
	T.eq(asked, { "common" })
end)

T.test("a settled round cannot be settled again", function()
	local round = newRound()
	Round.submit(round, 2)
	Round.settle(round, {}, 0)
	T.eq(Round.settle(round, {}, 0).reason, "state")
end)
