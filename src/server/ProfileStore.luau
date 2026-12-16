-- DataStore access. Load failures never fall back to an empty saved profile:
-- the caller gets nil and must play without saving, so a flaky load can never
-- overwrite real progress.
local DataStoreService = game:GetService("DataStoreService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Profile = require(Shared.Logic.Profile)

-- GetDataStore itself throws in an unpublished place or without API access, so
-- it must not run unguarded at require time. nil means "no saving available".
local okStore, store = pcall(DataStoreService.GetDataStore, DataStoreService, "ChestProfile_v1")
if not okStore then
	warn(`[ProfileStore] DataStore unavailable, progress will not be saved: {store}`)
	store = nil
end

local ATTEMPTS = 3

local ProfileStore = {}

local function keyFor(player: Player): string
	return `Player_{player.UserId}`
end

-- Returns (profile, nil) or (nil, "load_failed").
function ProfileStore.load(player: Player): (any?, string?)
	if not store then
		return nil, "load_failed" -- retrying cannot help
	end
	for attempt = 1, ATTEMPTS do
		local ok, data = pcall(store.GetAsync, store, keyFor(player))
		if ok then
			return Profile.sanitize(data), nil
		end
		warn(`[ProfileStore] load attempt {attempt} failed for {player.Name}: {data}`)
		if attempt < ATTEMPTS then
			task.wait(attempt)
		end
	end
	return nil, "load_failed"
end

function ProfileStore.save(player: Player, profile: any): boolean
	if not store then
		return false
	end
	for attempt = 1, ATTEMPTS do
		local ok, err = pcall(store.UpdateAsync, store, keyFor(player), function()
			return profile
		end)
		if ok then
			return true
		end
		warn(`[ProfileStore] save attempt {attempt} failed for {player.Name}: {err}`)
		if attempt < ATTEMPTS then
			task.wait(attempt)
		end
	end
	return false
end

return ProfileStore
