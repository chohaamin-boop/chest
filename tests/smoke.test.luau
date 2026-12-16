local T = require("./helpers")

T.test("eq compares deeply", function()
	T.eq({ a = { 1, 2 } }, { a = { 1, 2 } })
end)

T.test("eq fails on different values", function()
	T.throws(function()
		T.eq(1, 2)
	end)
end)

T.test("near checks tolerance", function()
	T.near(1.0, 1.0004, 0.001)
	T.throws(function()
		T.near(1, 2, 0.1)
	end)
end)
