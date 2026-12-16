-- Decides when adventurers arrive with a chest and cools their suspicion down.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Suspicion = require(Shared.Logic.Suspicion)

local TICK_SECONDS = 1

local Adventurers = {}

function Adventurers.stateFor(profile: any, id: string): any
	local state = profile.adventurers[id]
	if not state then
		state = Suspicion.newState(id)
		profile.adventurers[id] = state
	end
	return state
end

function Adventurers.arrivalPayload(config: any, id: string, chestType: string): any
	local name = id
	for _, a in config.adventurers do
		if a.id == id then
			name = a.name
		end
	end
	return { id = id, name = name, chestType = chestType, glow = config.chests[chestType].glow }
end

local function tryArrive(deps: any, remotes: any, player: Player, session: any, now: number)
	local config = deps.config
	local available = {}
	for _, a in config.adventurers do
		local busy = session.arrived[a.id] ~= nil or (session.round ~= nil and session.round.advId == a.id)
		if not busy and not Suspicion.isAway(Adventurers.stateFor(session.profile, a.id), now) then
			table.insert(available, a.id)
		end
	end
	-- Everyone is away or waiting: no chest arrives and the timer simply retries.
	if #available == 0 then
		return
	end
	local id = available[deps.rng.int(1, #available)]
	local chestType = if deps.rng.float() < config.rareChestChance then "rare" else "common"
	session.arrived[id] = chestType
	remotes.AdventurerArrived:FireClient(player, Adventurers.arrivalPayload(config, id, chestType))
end

function Adventurers.start(deps: any, remotes: any, sessions: { [Player]: any })
	task.spawn(function()
		while true do
			task.wait(TICK_SECONDS)
			local now = os.time()
			for player, session in sessions do
				for id, state in session.profile.adventurers do
					session.profile.adventurers[id] = Suspicion.decay(deps.config, state, TICK_SECONDS)
				end
				if now >= session.nextArrival then
					session.nextArrival = now + deps.config.arrivalSeconds
					tryArrive(deps, remotes, player, session, now)
				end
			end
		end
	end)
end

return Adventurers
