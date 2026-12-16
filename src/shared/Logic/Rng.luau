--!strict
-- Small, allocation-free PRNG: deterministic per seed and independent of the
-- global math.random state, so rounds can be replayed and tested.

export type Rng = {
	float: () -> number,
	int: (lo: number, hi: number) -> number,
}

local Rng = {}

local MODULUS = 4294967296 -- 2^32
-- Numerical Recipes LCG; a * state stays below 2^53, so doubles stay exact.
local MULTIPLIER = 1664525
local INCREMENT = 1013904223

local function withInt(float: () -> number): Rng
	return {
		float = float,
		int = function(lo, hi)
			return lo + math.floor(float() * (hi - lo + 1))
		end,
	}
end

function Rng.fromSeed(seed: number): Rng
	local state = math.floor(seed) % MODULUS
	return withInt(function()
		state = (state * MULTIPLIER + INCREMENT) % MODULUS
		return state / MODULUS
	end)
end

-- Test helper: returns the given floats in order, errors when exhausted.
function Rng.fromList(values: { number }): Rng
	local i = 0
	return withInt(function()
		i += 1
		local v = values[i]
		if v == nil then
			error("Rng.fromList exhausted", 2)
		end
		return v
	end)
end

return Rng
