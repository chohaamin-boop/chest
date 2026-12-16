--!strict
-- Merges loot of the same kind for display: "gem x3 (180)" instead of three
-- rows. Each group remembers its pool positions, so picking a group is just
-- picking those positions and the server's rules stay untouched.

local Grouping = {}

export type Group = { name: string, count: number, total: number, indices: { number } }

-- Smallest total first so the best find comes out last; ties keep the order
-- the kinds first appeared in.
function Grouping.byName(pool: { { name: string, value: number } }): { Group }
	local groups: { Group } = {}
	local byName: { [string]: Group } = {}
	local firstSeen: { [Group]: number } = {}
	for index, item in pool do
		local group = byName[item.name]
		if not group then
			group = { name = item.name, count = 0, total = 0, indices = {} }
			byName[item.name] = group
			firstSeen[group] = #groups + 1
			table.insert(groups, group)
		end
		group.count += 1
		group.total += item.value
		table.insert(group.indices, index)
	end
	table.sort(groups, function(a, b)
		if a.total ~= b.total then
			return a.total < b.total
		end
		return firstSeen[a] < firstSeen[b]
	end)
	return groups
end

return Grouping
