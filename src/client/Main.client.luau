-- Client flow: show what the server sends, report choices, show the outcome.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Ui = require(script.Parent.Ui)
local Cinematic = require(script.Parent.Cinematic)
local Sfx = require(script.Parent.Sfx)
local Pacing = require(Shared.Logic.Pacing)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local ui = Ui.create()

local UPGRADE_ID = "luckyKey"
local upgradeInfo = {
	id = UPGRADE_ID,
	price = Config.upgrades[UPGRADE_ID].price,
	maxLevel = Config.upgrades[UPGRADE_ID].maxLevel,
}

local busy = false

local function applyProfile(profile: any)
	ui.setProfile(profile, upgradeInfo, function()
		local result = Remotes.BuyUpgrade:InvokeServer(UPGRADE_ID)
		if not result.ok then
			ui.toast(if result.reason == "coins" then "코인이 부족해요" else "더 이상 살 수 없어요")
		end
	end)
end

local function finishRound()
	busy = false
	ui.hideCenter()
end

local function settle(chests: { string }, pool: { any })
	ui.showPool(chests, pool, function(indices)
		local r = Remotes.Settle:InvokeServer(indices)
		if not r.ok then
			ui.toast("처리하지 못했어요. 다시 시도해 주세요.")
			return
		end
		local text = `모험가에게 {r.givenValue}, 내 몫 {r.keptValue}.\n코인 +{r.coinsGained}`
		if r.caught then
			text ..= `\n\n들켰어요! 모험가가 한동안 떠나요. 벌금 {r.fine}코인.`
		else
			text ..= `\n\n의심도 {math.floor(r.suspicion)}`
		end
		ui.showSummary(text, finishRound)
	end, Pacing.itemInterval(Config, #pool), function()
		Sfx.play(Config.presentation.sounds.item, 1)
	end)
end

local function startRound(adventurerId: string)
	if busy then
		return
	end
	busy = true
	local started = Remotes.StartRound:InvokeServer(adventurerId)
	if not started.ok then
		busy = false
		ui.toast("지금은 열 수 없어요")
		ui.removeArrival(adventurerId)
		return
	end
	ui.removeArrival(adventurerId)
	ui.showPuzzle(started.view, function(choice)
		local r = Remotes.SubmitKey:InvokeServer(choice)
		if not r.ok then
			ui.toast("잠시 후 다시 시도해 주세요")
			finishRound()
		elseif not r.solved then
			ui.showSummary("열리지 않았어요… 이 상자의 보상은 없어요.", finishRound)
		else
			ui.hideCenter()
			Cinematic.play(r.chests, function(index, total)
				ui.setChain(if total > 1 then `연쇄 x{index}` else "")
			end)
			ui.setChain("")
			settle(r.chests, r.pool)
		end
	end)
end

local function addArrival(a: any)
	ui.addArrival(a, function()
		startRound(a.id)
	end)
end

Remotes.AdventurerArrived.OnClientEvent:Connect(addArrival)
Remotes.ProfileUpdated.OnClientEvent:Connect(applyProfile)
Remotes.Notice.OnClientEvent:Connect(function(text)
	ui.toast(text)
end)

-- The server creates our session after loading data, so ask until it exists.
local state = Remotes.GetState:InvokeServer()
for _ = 1, 120 do
	if state then
		break
	end
	task.wait(0.5)
	state = Remotes.GetState:InvokeServer()
end
if state then
	applyProfile(state.profile)
	for _, a in state.arrivals do
		addArrival(a)
	end
	if state.notice then
		ui.toast(state.notice)
	end
end
