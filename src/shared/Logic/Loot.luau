--!strict
export type LootItem = { name: string, value: number }

local Loot = {}

-- Cumulative weights are computed once per loot table, not on every roll.
type Table = { cumulative: { number }, total: number }
local cache: { [any]: Table } = setmetatable({}, { __mode = "k" }) :: any

local function tableFor(loot: { { name: string, value: number, weight: number } }): Table
	local cached = cache[loot]
	if cached then
		return cached
	end
	local cumulative, total = {}, 0
	for i, entry in loot do
		total += entry.weight
		cumulative[i] = total
	end
	local built = { cumulative = cumulative, total = total }
	cache[loot] = built
	return built
end

function Loot.roll(config: any, chestType: string, rng: any): { LootItem }
	local chest = config.chests[chestType]
	local t = tableFor(chest.loot)
	local items = table.create(chest.rolls)
	for i = 1, chest.rolls do
		local r = rng.float() * t.total
		local pick = #t.cumulative
		for index, bound in t.cumulative do
			if r < bound then
				pick = index
				break
			end
		end
		local entry = chest.loot[pick]
		items[i] = { name = entry.name, value = entry.value }
	end
	return items
end

function Loot.expectedValue(config: any, chestType: string): number
	local chest = config.chests[chestType]
	local t = tableFor(chest.loot)
	local sum = 0
	for _, entry in chest.loot do
		sum += entry.value * entry.weight
	end
	return chest.rolls * sum / t.total
end

return Loot
