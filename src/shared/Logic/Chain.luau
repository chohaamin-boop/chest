--!strict
local Chain = {}

-- Returns the chest types opened in order, first chest included.
-- The first chest is opened by the player; each further chest is a chance roll
-- (base chance + upgrade bonus), capped by config.chain.maxChests.
function Chain.roll(config: any, firstChestType: string, chainChanceBonus: number, rng: any): { string }
	local chests = { firstChestType }
	local chance = config.chests[firstChestType].chainChance + chainChanceBonus
	if chance <= 0 then
		return chests
	end
	local maxChests = config.chain.maxChests
	while #chests < maxChests and rng.float() < chance do
		table.insert(chests, firstChestType)
	end
	return chests
end

return Chain
