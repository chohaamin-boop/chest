local process = require("@lune/process")

local T = {}

local passed = 0
local failures: { string } = {}

local function deepEqual(a: any, b: any): boolean
	if a == b then
		return true
	end
	if type(a) ~= "table" or type(b) ~= "table" then
		return false
	end
	for k, v in a do
		if not deepEqual(v, b[k]) then
			return false
		end
	end
	for k in b do
		if a[k] == nil then
			return false
		end
	end
	return true
end

local function show(v: any): string
	if type(v) ~= "table" then
		return tostring(v)
	end
	local parts = {}
	for k, x in v do
		table.insert(parts, `{tostring(k)}={show(x)}`)
	end
	table.sort(parts)
	return "{" .. table.concat(parts, ", ") .. "}"
end

function T.eq(actual: any, expected: any, msg: string?)
	if not deepEqual(actual, expected) then
		error(`{msg or "eq failed"}: expected {show(expected)}, got {show(actual)}`, 2)
	end
end

function T.near(a: number, b: number, eps: number)
	if math.abs(a - b) > eps then
		error(`near failed: {a} vs {b} (eps {eps})`, 2)
	end
end

function T.throws(fn: () -> ())
	if pcall(fn) then
		error("expected the function to throw", 2)
	end
end

function T.test(name: string, fn: () -> ())
	local ok, err = pcall(fn)
	if ok then
		passed += 1
	else
		table.insert(failures, `FAIL {name}: {tostring(err)}`)
	end
end

function T.finish()
	for _, line in failures do
		print(line)
	end
	print(`{passed} passed, {#failures} failed`)
	if #failures > 0 then
		process.exit(1)
	end
end

return T
