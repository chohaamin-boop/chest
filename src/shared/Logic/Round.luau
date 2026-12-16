--!strict
-- One chest from arrival to settlement. A small state machine:
--   "puzzle" --submit(correct)--> "settling" --settle--> "done"
--   "puzzle" --submit(wrong)----> "failed"
-- Every other call is rejected with reason "state" and changes nothing.
-- Collaborators are injected (deps) so this module needs no requires.

export type Round = {
	deps: any,
	state: string,
	adventurer: any,
	chestType: string,
	chainBonus: number,
	puzzle: any,
	pool: { { name: string, value: number } },
}

local Round = {}

function Round.start(deps: any, adventurer: any, chestType: string, chainBonus: number): Round
	return {
		deps = deps,
		state = "puzzle",
		adventurer = adventurer,
		chestType = chestType,
		chainBonus = chainBonus,
		puzzle = deps.Puzzle.generate(deps.config, chestType, deps.rng),
		pool = {},
	}
end

function Round.view(round: Round): any
	return {
		chestType = round.chestType,
		glow = round.deps.config.chests[round.chestType].glow,
		puzzle = round.deps.Puzzle.toClientView(round.puzzle),
	}
end

function Round.submit(round: Round, choice: any): any
	if round.state ~= "puzzle" then
		return { ok = false, reason = "state" }
	end
	local deps = round.deps
	if not deps.Puzzle.check(round.puzzle, choice) then
		round.state = "failed"
		return { ok = true, solved = false }
	end

	local chests = deps.Chain.roll(deps.config, round.chestType, round.chainBonus, deps.rng)
	local pool = {}
	for _, chestType in chests do
		for _, item in deps.Loot.roll(deps.config, chestType, deps.rng) do
			table.insert(pool, item)
		end
	end
	round.pool = pool
	round.state = "settling"
	return { ok = true, solved = true, chests = chests, pool = pool }
end

-- keep must be an array of distinct, whole pool positions.
local function validKeep(keep: any, poolSize: number): boolean
	if type(keep) ~= "table" then
		return false
	end
	local seen: { [number]: boolean } = {}
	local count = 0
	for _, v in keep do
		if type(v) ~= "number" or v % 1 ~= 0 or v < 1 or v > poolSize or seen[v] then
			return false
		end
		seen[v] = true
		count += 1
	end
	for i = 1, count do
		if keep[i] == nil then
			return false
		end
	end
	return true
end

function Round.settle(round: Round, keepIndices: any, now: number): any
	if round.state ~= "settling" then
		return { ok = false, reason = "state" }
	end
	if not validKeep(keepIndices, #round.pool) then
		return { ok = false, reason = "keep" }
	end

	local total, kept = 0, 0
	for _, item in round.pool do
		total += item.value
	end
	for _, index in keepIndices do
		kept += round.pool[index].value
	end

	local deps = round.deps
	-- The adventurer only saw the first chest's glow, so only it sets their expectation.
	local expected = deps.Loot.expectedValue(deps.config, round.chestType)
	local given = total - kept
	local adventurer, caught = deps.Suspicion.settle(deps.config, round.adventurer, expected, given, kept, now)

	round.state = "done"
	return {
		ok = true,
		keptValue = kept,
		givenValue = given,
		adventurer = adventurer,
		caught = caught,
		fine = if caught then deps.config.suspicion.fine else 0,
		coinsGained = kept,
	}
end

return Round
