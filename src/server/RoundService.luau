-- Server-side handlers for everything the client can ask. The client only
-- sends choices; every check, roll and payout happens here, and every
-- argument is validated because exploiters can send anything.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Profile = require(Shared.Logic.Profile)
local Round = require(Shared.Logic.Round)
local Adventurers = require(script.Parent.Adventurers)

local RoundService = {}

function RoundService.start(deps: any, remotes: any, sessions: { [Player]: any })
	local config = deps.config

	local function profileUpdated(player: Player, session: any)
		remotes.ProfileUpdated:FireClient(player, session.profile)
	end

	remotes.GetState.OnServerInvoke = function(player)
		local session = sessions[player]
		if not session then
			return nil
		end
		local arrivals = {}
		for id, chestType in session.arrived do
			table.insert(arrivals, Adventurers.arrivalPayload(config, id, chestType))
		end
		return { profile = session.profile, arrivals = arrivals, notice = session.notice }
	end

	remotes.StartRound.OnServerInvoke = function(player, adventurerId)
		local session = sessions[player]
		if not session or type(adventurerId) ~= "string" then
			return { ok = false, reason = "bad_request" }
		end
		if session.round then
			return { ok = false, reason = "busy" }
		end
		local chestType = session.arrived[adventurerId]
		if not chestType then
			return { ok = false, reason = "none" }
		end
		session.arrived[adventurerId] = nil
		local adventurer = Adventurers.stateFor(session.profile, adventurerId)
		local round = Round.start(deps, adventurer, chestType, Profile.chainBonus(config, session.profile))
		session.round = { round = round, advId = adventurerId }
		return { ok = true, view = Round.view(round) }
	end

	remotes.SubmitKey.OnServerInvoke = function(player, choice)
		local session = sessions[player]
		if not session or not session.round then
			return { ok = false, reason = "state" }
		end
		local result = Round.submit(session.round.round, choice)
		if result.ok and not result.solved then
			session.round = nil -- wrong key: the chest stays shut, the adventurer leaves
		end
		return result
	end

	remotes.Settle.OnServerInvoke = function(player, keepIndices)
		local session = sessions[player]
		if not session or not session.round then
			return { ok = false, reason = "state" }
		end
		local result = Round.settle(session.round.round, keepIndices, os.time())
		if not result.ok then
			return { ok = false, reason = result.reason }
		end
		local profile = session.profile
		profile.adventurers[session.round.advId] = result.adventurer
		Profile.addCoins(profile, result.coinsGained)
		local paid = Profile.applyFine(profile, result.fine)
		session.round = nil
		profileUpdated(player, session)
		return {
			ok = true,
			keptValue = result.keptValue,
			givenValue = result.givenValue,
			coinsGained = result.coinsGained,
			caught = result.caught,
			fine = paid,
			suspicion = result.adventurer.suspicion,
		}
	end

	remotes.BuyUpgrade.OnServerInvoke = function(player, upgradeId)
		local session = sessions[player]
		if not session or type(upgradeId) ~= "string" then
			return { ok = false, reason = "bad_request" }
		end
		local ok, reason = Profile.buyUpgrade(config, session.profile, upgradeId)
		if ok then
			profileUpdated(player, session)
		end
		return { ok = ok, reason = reason, profile = session.profile }
	end
end

return RoundService
