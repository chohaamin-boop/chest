--!strict
-- Per-adventurer suspicion and trust. All functions are pure: they return a
-- new state and never modify the one passed in.

export type AdventurerState = {
	id: string,
	suspicion: number,
	trust: number,
	absentUntil: number,
}

local Suspicion = {}

function Suspicion.newState(id: string): AdventurerState
	return { id = id, suspicion = 0, trust = 0, absentUntil = 0 }
end

function Suspicion.isAway(state: AdventurerState, now: number): boolean
	return now < state.absentUntil
end

-- Returns (newState, caught). `caught` means suspicion hit the maximum: the
-- adventurer leaves for leaveSeconds and suspicion/trust start over.
function Suspicion.settle(
	config: any,
	state: AdventurerState,
	expectedValue: number,
	givenValue: number,
	keptValue: number,
	now: number
): (AdventurerState, boolean)
	local c = config.suspicion
	local shortfall = 0
	if expectedValue > 0 then
		shortfall = math.max(0, expectedValue - givenValue) / expectedValue
	end
	local trustFactor = 1 - c.trustMaxReduction * state.trust / c.trustMax
	local suspicion = state.suspicion + shortfall * c.gainScale * trustFactor
	local trust = state.trust
	if keptValue == 0 then
		trust = math.min(c.trustMax, trust + c.trustGain)
	end

	if suspicion >= c.max then
		return { id = state.id, suspicion = 0, trust = 0, absentUntil = now + c.leaveSeconds }, true
	end
	return { id = state.id, suspicion = suspicion, trust = trust, absentUntil = state.absentUntil }, false
end

function Suspicion.decay(config: any, state: AdventurerState, seconds: number): AdventurerState
	local lowered = math.max(0, state.suspicion - config.suspicion.decayPerSecond * seconds)
	return { id = state.id, suspicion = lowered, trust = state.trust, absentUntil = state.absentUntil }
end

return Suspicion
