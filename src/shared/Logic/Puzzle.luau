--!strict
-- Key puzzle: pick the candidate that is the target shape turned (never
-- flipped). Mirror images are the traps. Shapes are polyominoes stored as
-- normalized, sorted cell lists so equality is a cheap string compare.

export type Cell = { x: number, y: number }
export type Shape = { Cell }
export type Puzzle = {
	mode: string,
	target: Shape,
	candidates: { { shape: Shape } },
	answer: number,
}

local Puzzle = {}

local MAX_ATTEMPTS = 200
local NEIGHBORS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }

local function normalize(cells: { Cell }): Shape
	local minX, minY = math.huge, math.huge
	for _, c in cells do
		minX = math.min(minX, c.x)
		minY = math.min(minY, c.y)
	end
	local out = table.create(#cells)
	for i, c in cells do
		out[i] = { x = c.x - minX, y = c.y - minY }
	end
	table.sort(out, function(a, b)
		if a.x ~= b.x then
			return a.x < b.x
		end
		return a.y < b.y
	end)
	return out
end

local function key(shape: Shape): string
	local parts = table.create(#shape)
	for i, c in shape do
		parts[i] = `{c.x},{c.y}`
	end
	return table.concat(parts, ";")
end

function Puzzle.rotate(shape: Shape, quarterTurns: number): Shape
	local turns = quarterTurns % 4
	local out = table.create(#shape)
	for i, c in shape do
		local x, y = c.x, c.y
		if turns == 1 then
			x, y = -c.y, c.x
		elseif turns == 2 then
			x, y = -c.x, -c.y
		elseif turns == 3 then
			x, y = c.y, -c.x
		end
		out[i] = { x = x, y = y }
	end
	return normalize(out)
end

function Puzzle.mirror(shape: Shape): Shape
	local out = table.create(#shape)
	for i, c in shape do
		out[i] = { x = -c.x, y = c.y }
	end
	return normalize(out)
end

function Puzzle.sameUnderRotation(a: Shape, b: Shape): boolean
	if #a ~= #b then
		return false
	end
	local target = key(b)
	for turns = 0, 3 do
		if key(Puzzle.rotate(a, turns)) == target then
			return true
		end
	end
	return false
end

-- Random connected polyomino grown one neighbouring cell at a time.
local function randomShape(cells: number, rng: any): Shape
	local list: { Cell } = { { x = 0, y = 0 } }
	local taken: { [string]: boolean } = { ["0,0"] = true }
	while #list < cells do
		local from = list[rng.int(1, #list)]
		local d = NEIGHBORS[rng.int(1, 4)]
		local x, y = from.x + d[1], from.y + d[2]
		local k = `{x},{y}`
		if not taken[k] then
			taken[k] = true
			table.insert(list, { x = x, y = y })
		end
	end
	return normalize(list)
end

local function isChiral(shape: Shape): boolean
	return not Puzzle.sameUnderRotation(shape, Puzzle.mirror(shape))
end

local function shuffle(list: { any }, rng: any)
	for i = #list, 2, -1 do
		local j = rng.int(1, i)
		list[i], list[j] = list[j], list[i]
	end
end

local function build(settings: any, rng: any): Puzzle?
	local target = randomShape(settings.cells, rng)
	if not isChiral(target) then
		return nil
	end
	local mirrored = Puzzle.mirror(target)
	local targetKey = key(target)
	local used: { [string]: boolean } = { [targetKey] = true }
	local candidates: { { shape: Shape } } = {}

	-- Correct key: the target turned to a different-looking orientation.
	local answerShape: Shape? = nil
	for _, turns in { rng.int(1, 3), 1, 2, 3 } do
		local turned = Puzzle.rotate(target, turns)
		if key(turned) ~= targetKey then
			answerShape = turned
			break
		end
	end
	if not answerShape then
		return nil
	end
	used[key(answerShape)] = true
	candidates[1] = { shape = answerShape }

	local function add(shape: Shape): boolean
		local k = key(shape)
		if used[k] then
			return false
		end
		used[k] = true
		table.insert(candidates, { shape = shape })
		return true
	end

	-- Traps: the mirror image (turned), which no rotation can match.
	local mirrorsLeft = settings.mirrorDecoys
	for _ = 1, MAX_ATTEMPTS do
		if mirrorsLeft == 0 then
			break
		end
		if add(Puzzle.rotate(mirrored, rng.int(0, 3))) then
			mirrorsLeft -= 1
		end
	end
	if mirrorsLeft > 0 then
		return nil
	end

	-- Filler: unrelated shapes with the same cell count.
	for _ = 1, MAX_ATTEMPTS do
		if #candidates >= settings.candidates then
			break
		end
		local other = randomShape(settings.cells, rng)
		if not Puzzle.sameUnderRotation(other, target) and not Puzzle.sameUnderRotation(other, mirrored) then
			add(Puzzle.rotate(other, rng.int(0, 3)))
		end
	end
	if #candidates < settings.candidates then
		return nil
	end

	shuffle(candidates, rng)
	local answerKey = key(answerShape)
	local answer = 1
	for i, c in candidates do
		if key(c.shape) == answerKey then
			answer = i
			break
		end
	end
	return { mode = settings.mode, target = target, candidates = candidates, answer = answer }
end

function Puzzle.generate(config: any, chestType: string, rng: any): Puzzle
	local settings = config.puzzle[chestType]
	for _ = 1, MAX_ATTEMPTS do
		local puzzle = build(settings, rng)
		if puzzle then
			return puzzle
		end
	end
	error(`Puzzle.generate could not build a puzzle for "{chestType}"; check Config.puzzle`)
end

-- What the client may see: everything except the answer.
function Puzzle.toClientView(p: Puzzle): { mode: string, target: Shape, candidates: { { shape: Shape } } }
	return { mode = p.mode, target = p.target, candidates = p.candidates }
end

function Puzzle.check(p: Puzzle, choice: any): boolean
	return type(choice) == "number" and choice == p.answer
end

return Puzzle
