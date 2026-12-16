--!strict
-- How hard and how fast each chest of a chain opens. Pure numbers only: the
-- client turns them into shakes, particles and sounds. A chain accelerates
-- (shorter opens, stronger hits, rising pitch) but every value is capped so a
-- long chain stays readable and cheap to render.

local Pacing = {}

export type Step = {
	seconds: number,
	shake: number,
	particles: number,
	pitch: number,
	color: { r: number, g: number, b: number },
}

function Pacing.step(config: any, chestType: string, index: number): Step
	local p = config.presentation
	local n = math.max(1, index) - 1
	local boost = if config.chests[chestType].glow then p.glowBoost else 1
	return {
		seconds = math.max(p.stepFloor, p.stepSeconds * p.stepDecay ^ n),
		shake = math.min(p.shakeMax, p.shakeBase + p.shakeGrow * n) * boost,
		particles = math.floor(math.min(p.particlesMax, p.particlesBase + p.particlesGrow * n) * boost),
		pitch = math.min(p.pitchMax, p.pitchBase + p.pitchStep * n),
		color = p.colors[chestType],
	}
end

function Pacing.totalSeconds(config: any, chests: { string }): number
	local total = 0
	for i, chestType in chests do
		total += Pacing.step(config, chestType, i).seconds
	end
	return total
end

-- Seconds between loot items popping out; shrinks for big pools so the reveal
-- never takes longer than itemTotalMax.
function Pacing.itemInterval(config: any, count: number): number
	local p = config.presentation
	if count <= 0 then
		return p.itemSeconds
	end
	return math.min(p.itemSeconds, p.itemTotalMax / count)
end

-- Sideways offset of the i-th of n loot labels, centred on the chest. Crowded
-- rows squeeze together so they always fit inside itemRowWidth.
function Pacing.itemSlotX(config: any, index: number, count: number): number
	local p = config.presentation
	local gap = math.min(p.itemGap, p.itemRowWidth / math.max(count, 1))
	return (index - (count + 1) / 2) * gap
end

return Pacing
