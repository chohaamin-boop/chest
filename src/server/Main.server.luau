-- Wires the game together: sessions, saving, services.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Rng = require(Shared.Logic.Rng)
local Loot = require(Shared.Logic.Loot)
local Chain = require(Shared.Logic.Chain)
local Puzzle = require(Shared.Logic.Puzzle)
local Suspicion = require(Shared.Logic.Suspicion)
local Profile = require(Shared.Logic.Profile)

local Remotes = require(script.Parent.Remotes)
local ProfileStore = require(script.Parent.ProfileStore)
local Adventurers = require(script.Parent.Adventurers)
local RoundService = require(script.Parent.RoundService)

local AUTOSAVE_SECONDS = 120
local SHUTDOWN_SAVE_TIMEOUT = 25
local inflightSaves = 0

local deps = {
	config = Config,
	rng = Rng.fromSeed(Random.new():NextInteger(1, 2147483646)),
	Loot = Loot,
	Chain = Chain,
	Puzzle = Puzzle,
	Suspicion = Suspicion,
}

-- sessions[player] = { profile, saveable, round, arrived, nextArrival }
local sessions: { [Player]: any } = {}

local function onPlayerAdded(player: Player)
	local profile, failure = ProfileStore.load(player)
	if not player.Parent then
		return -- left while loading
	end
	local saveable = profile ~= nil
	local notice: string? = nil
	if not profile then
		-- Never overwrite real progress with an empty profile: play, but don't save.
		profile = Profile.new()
		warn(`[Main] {player.Name}: {failure}; playing without saving`)
		notice = "데이터를 불러오지 못해서 이번 플레이는 저장되지 않아요."
		Remotes.Notice:FireClient(player, notice)
	end
	sessions[player] = {
		profile = profile,
		saveable = saveable,
		notice = notice,
		round = nil,
		arrived = {},
		nextArrival = os.time() + 3,
	}
end

-- Every save goes through here so shutdown can wait for the ones still running.
local function saveSession(player: Player, session: any)
	if not session.saveable then
		return
	end
	inflightSaves += 1
	ProfileStore.save(player, session.profile)
	inflightSaves -= 1
end

local function onPlayerRemoving(player: Player)
	local session = sessions[player]
	sessions[player] = nil -- any unfinished round is dropped; suspicion is untouched
	if session then
		saveSession(player, session)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

RoundService.start(deps, Remotes, sessions)
Adventurers.start(deps, Remotes, sessions)

task.spawn(function()
	while true do
		task.wait(AUTOSAVE_SECONDS)
		for player, session in sessions do
			task.spawn(saveSession, player, session)
		end
	end
end)

game:BindToClose(function()
	for player, session in sessions do
		task.spawn(saveSession, player, session)
	end
	-- PlayerRemoving saves may still be running too, so wait for all of them.
	local deadline = os.clock() + SHUTDOWN_SAVE_TIMEOUT
	while inflightSaves > 0 and os.clock() < deadline do
		task.wait(0.1)
	end
end)
