local fs = require("@lune/fs")
local T = require("./helpers")

-- Discover every tests/*.test.luau so new test files need no registration.
for _, name in fs.readDir("tests") do
	local base = string.match(name, "^(.+)%.test%.luau$")
	if base then
		require(`./{base}.test`)
	end
end

T.finish()
