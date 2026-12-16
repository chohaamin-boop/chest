--!strict
-- Per-player saved data and the only place that changes it.

export type AdventurerState = { id: string, suspicion: number, trust: number, absentUntil: number }
export type Profile = {
	coins: number,
	upgrades: { [string]: number },
	adventurers: { [string]: AdventurerState },
}

local Profile = {}

local function isFinite(n: any): boolean
	return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

function Profile.new(): Profile
	return { coins = 0, upgrades = {}, adventurers = {} }
end

function Profile.addCoins(p: Profile, amount: number)
	if isFinite(amount) and amount > 0 then
		p.coins += amount
	end
end

-- Returns the amount actually paid; coins never go below zero.
function Profile.applyFine(p: Profile, fine: number): number
	local paid = math.min(p.coins, math.max(0, fine))
	p.coins -= paid
	return paid
end

function Profile.buyUpgrade(config: any, p: Profile, id: string): (boolean, string?)
	local upgrade = config.upgrades[id]
	if not upgrade then
		return false, "unknown"
	end
	local level = p.upgrades[id] or 0
	if level >= upgrade.maxLevel then
		return false, "maxLevel"
	end
	if p.coins < upgrade.price then
		return false, "coins"
	end
	p.coins -= upgrade.price
	p.upgrades[id] = level + 1
	return true, nil
end

function Profile.chainBonus(config: any, p: Profile): number
	local bonus = 0
	for id, level in p.upgrades do
		local upgrade = config.upgrades[id]
		if upgrade then
			bonus += upgrade.chainChanceBonus * level
		end
	end
	return bonus
end

-- Rebuilds a Profile from untrusted saved data, dropping anything malformed.
function Profile.sanitize(raw: any): Profile
	local p = Profile.new()
	if type(raw) ~= "table" then
		return p
	end
	if isFinite(raw.coins) and raw.coins > 0 then
		p.coins = raw.coins
	end
	if type(raw.upgrades) == "table" then
		for id, level in raw.upgrades do
			if type(id) == "string" and isFinite(level) and level > 0 then
				p.upgrades[id] = level
			end
		end
	end
	if type(raw.adventurers) == "table" then
		for id, a in raw.adventurers do
			if
				type(id) == "string"
				and type(a) == "table"
				and a.id == id
				and isFinite(a.suspicion)
				and isFinite(a.trust)
				and isFinite(a.absentUntil)
			then
				p.adventurers[id] =
					{ id = id, suspicion = a.suspicion, trust = a.trust, absentUntil = a.absentUntil }
			end
		end
	end
	return p
end

return Profile
