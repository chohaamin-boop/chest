local T = require("./helpers")
local Rng = require("../src/shared/Logic/Rng")
local Puzzle = require("../src/shared/Logic/Puzzle")
local Config = require("../src/shared/Config")

local function key(shape): string
	local parts = {}
	for _, c in shape do
		table.insert(parts, `{c.x},{c.y}`)
	end
	return table.concat(parts, ";")
end

local function connected(shape): boolean
	local set = {}
	for _, c in shape do
		set[`{c.x},{c.y}`] = true
	end
	local seen, stack, count = {}, { shape[1] }, 0
	while #stack > 0 do
		local c = table.remove(stack) :: any
		local k = `{c.x},{c.y}`
		if not seen[k] then
			seen[k] = true
			count += 1
			for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
				local nk = `{c.x + d[1]},{c.y + d[2]}`
				if set[nk] and not seen[nk] then
					table.insert(stack, { x = c.x + d[1], y = c.y + d[2] })
				end
			end
		end
	end
	return count == #shape
end

local L = { { x = 0, y = 0 }, { x = 0, y = 1 }, { x = 0, y = 2 }, { x = 1, y = 2 } }

T.test("rotate by four quarter turns is the identity", function()
	T.eq(Puzzle.rotate(L, 4), Puzzle.rotate(L, 0))
	T.eq(Puzzle.rotate(Puzzle.rotate(L, 1), 3), Puzzle.rotate(L, 0))
end)

T.test("rotate does not change the input", function()
	local before = key(L)
	Puzzle.rotate(L, 1)
	T.eq(key(L), before)
end)

T.test("an L is rotation-equal to itself but not to its mirror", function()
	T.eq(Puzzle.sameUnderRotation(L, Puzzle.rotate(L, 1)), true)
	T.eq(Puzzle.sameUnderRotation(L, Puzzle.mirror(L)), false)
end)

T.test("a straight bar is mirror-symmetric", function()
	local bar = { { x = 0, y = 0 }, { x = 0, y = 1 }, { x = 0, y = 2 } }
	T.eq(Puzzle.sameUnderRotation(bar, Puzzle.mirror(bar)), true)
end)

T.test("generated puzzles satisfy every rule for every chest type", function()
	local rng = Rng.fromSeed(12345)
	for chestType, settings in Config.puzzle do
		for _ = 1, 200 do
			local p = Puzzle.generate(Config, chestType, rng)
			T.eq(p.mode, settings.mode)
			T.eq(#p.target, settings.cells)
			T.eq(connected(p.target), true, "target connected")
			T.eq(Puzzle.sameUnderRotation(p.target, Puzzle.mirror(p.target)), false, "target is chiral")
			T.eq(#p.candidates, settings.candidates)

			local matches, mirrors, seen = 0, 0, {}
			for i, c in p.candidates do
				T.eq(#c.shape, settings.cells)
				T.eq(connected(c.shape), true, "candidate connected")
				T.eq(seen[key(c.shape)], nil, "candidates are visually distinct")
				seen[key(c.shape)] = true
				if Puzzle.sameUnderRotation(c.shape, p.target) then
					matches += 1
					T.eq(i, p.answer, "the matching candidate is the answer")
					T.eq(key(c.shape) ~= key(p.target), true, "answer is shown rotated")
				elseif Puzzle.sameUnderRotation(c.shape, Puzzle.mirror(p.target)) then
					mirrors += 1
				end
			end
			T.eq(matches, 1, "exactly one correct candidate")
			T.eq(mirrors, settings.mirrorDecoys, "mirror decoy count")
		end
	end
end)

T.test("client view hides the answer", function()
	local p = Puzzle.generate(Config, "common", Rng.fromSeed(1))
	local view = Puzzle.toClientView(p)
	T.eq(view.answer, nil)
	T.eq(#view.candidates, #p.candidates)
	for _, c in view.candidates do
		T.eq(c.correct, nil)
	end
end)

T.test("check accepts only the answer index", function()
	local p = Puzzle.generate(Config, "common", Rng.fromSeed(2))
	T.eq(Puzzle.check(p, p.answer), true)
	for _, bad in { 0, -1, 99, 1.5, "1", false, true, 0 / 0, math.huge } do
		T.eq(Puzzle.check(p, bad), false, tostring(bad))
	end
	T.eq(Puzzle.check(p, nil), false)
	local wrong = p.answer % #p.candidates + 1
	T.eq(Puzzle.check(p, wrong), false)
end)
