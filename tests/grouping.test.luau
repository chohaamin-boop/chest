local T = require("./helpers")
local Grouping = require("../src/shared/Logic/Grouping")

local pool = {
	{ name = "gem", value = 60 },
	{ name = "silver", value = 25 },
	{ name = "gem", value = 60 },
	{ name = "copper", value = 10 },
	{ name = "silver", value = 25 },
	{ name = "gem", value = 60 },
}

T.test("same kinds merge into one group with count, total and pool positions", function()
	local groups = Grouping.byName(pool)
	local gem
	for _, g in groups do
		if g.name == "gem" then
			gem = g
		end
	end
	T.eq(#groups, 3)
	T.eq(gem.count, 3)
	T.eq(gem.total, 180)
	T.eq(gem.indices, { 1, 3, 6 })
end)

T.test("groups come out smallest total first, best last", function()
	local names = {}
	for _, g in Grouping.byName(pool) do
		table.insert(names, g.name)
	end
	T.eq(names, { "copper", "silver", "gem" })
end)

T.test("equal totals keep the order they first appeared in", function()
	local groups = Grouping.byName({
		{ name = "b", value = 10 },
		{ name = "a", value = 10 },
	})
	T.eq(groups[1].name, "b")
	T.eq(groups[2].name, "a")
end)

T.test("an empty pool gives no groups", function()
	T.eq(#Grouping.byName({}), 0)
end)

T.test("every pool position lands in exactly one group", function()
	local seen = 0
	for _, g in Grouping.byName(pool) do
		seen += #g.indices
	end
	T.eq(seen, #pool)
end)
