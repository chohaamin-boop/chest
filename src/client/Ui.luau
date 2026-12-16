-- Placeholder UI built from code. It only displays what the server sends and
-- reports clicks; it never decides anything. Replace with Studio-made UI later
-- by keeping this same function surface.
local Players = game:GetService("Players")

local CELL = 14
local BG = Color3.fromRGB(32, 34, 44)
local PANEL = Color3.fromRGB(48, 52, 66)
local ACCENT = Color3.fromRGB(255, 200, 80)
local TEXT = Color3.fromRGB(240, 240, 240)

local Ui = {}

local function make(className: string, props: { [string]: any }, parent: Instance?): any
	local inst = Instance.new(className)
	for k, v in props do
		inst[k] = v
	end
	inst.Parent = parent
	return inst
end

local function label(parent: Instance, text: string, size: UDim2, pos: UDim2?): any
	return make("TextLabel", {
		Text = text,
		Size = size,
		Position = pos or UDim2.new(),
		BackgroundTransparency = 1,
		TextColor3 = TEXT,
		Font = Enum.Font.GothamMedium,
		TextSize = 18,
		TextWrapped = true,
	}, parent)
end

local function button(parent: Instance, text: string, size: UDim2, onClick: () -> ()): any
	local b = make("TextButton", {
		Text = text,
		Size = size,
		BackgroundColor3 = PANEL,
		TextColor3 = TEXT,
		Font = Enum.Font.GothamMedium,
		TextSize = 16,
		AutoButtonColor = true,
	}, parent)
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
	b.Activated:Connect(onClick)
	return b
end

local function drawShape(parent: Instance, shape: any, color: Color3)
	local maxX, maxY = 0, 0
	for _, c in shape do
		maxX = math.max(maxX, c.x)
		maxY = math.max(maxY, c.y)
	end
	local holder = make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset((maxX + 1) * CELL, (maxY + 1) * CELL),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
	}, parent)
	for _, c in shape do
		make("Frame", {
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(CELL - 2, CELL - 2),
			Position = UDim2.fromOffset(c.x * CELL, c.y * CELL),
		}, holder)
	end
end

function Ui.create()
	local gui = make("ScreenGui", { Name = "ChestUi", ResetOnSpawn = false }, Players.LocalPlayer:WaitForChild("PlayerGui"))

	local top = make("Frame", { Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = BG }, gui)
	local coins = label(top, "코인 0", UDim2.fromOffset(160, 44), UDim2.fromOffset(12, 0))
	coins.TextXAlignment = Enum.TextXAlignment.Left
	local upgradeButton = button(top, "", UDim2.fromOffset(260, 32), function() end)
	-- Top-center: the default Roblox player list covers the top-right corner.
	upgradeButton.AnchorPoint = Vector2.new(0.5, 0)
	upgradeButton.Position = UDim2.new(0.5, 0, 0, 6)
	local upgradeClick: () -> () = function() end
	upgradeButton.Activated:Connect(function()
		upgradeClick()
	end)

	local arrivals = make("Frame", {
		-- Mid-left: the default Roblox chat window sits in the top-left corner.
		Position = UDim2.new(0, 12, 0.45, 0),
		Size = UDim2.fromOffset(230, 300),
		BackgroundTransparency = 1,
	}, gui)
	make("UIListLayout", { Padding = UDim.new(0, 6) }, arrivals)

	local center = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromOffset(560, 350),
		BackgroundColor3 = BG,
		Visible = false,
	}, gui)
	make("UICorner", { CornerRadius = UDim.new(0, 12) }, center)

	-- Big "chain x3" counter shown while the chain plays.
	local chainLabel = label(gui, "", UDim2.fromOffset(400, 60), UDim2.new(0.5, -200, 0, 56))
	chainLabel.TextSize = 40
	chainLabel.Font = Enum.Font.GothamBlack
	chainLabel.TextColor3 = ACCENT
	chainLabel.ZIndex = 5

	local toastLabel = label(gui, "", UDim2.fromOffset(520, 40), UDim2.new(0.5, -260, 1, -70))
	toastLabel.TextColor3 = ACCENT
	local toastId = 0

	local ui = {}
	local arrivalButtons: { [string]: any } = {}

	local poolToken = 0 -- invalidates a loot reveal still running when the panel is replaced
	local function clearCenter()
		for _, child in center:GetChildren() do
			if not child:IsA("UICorner") then
				child:Destroy()
			end
		end
	end

	function ui.toast(text: string)
		toastId += 1
		local id = toastId
		toastLabel.Text = text
		task.delay(4, function()
			if id == toastId then
				toastLabel.Text = ""
			end
		end)
	end

	function ui.setProfile(profile: any, upgradeInfo: any, onBuy: () -> ())
		coins.Text = `코인 {math.floor(profile.coins)}`
		local level = profile.upgrades[upgradeInfo.id] or 0
		upgradeButton.Text = if level >= upgradeInfo.maxLevel
			then `행운의 열쇠 Lv.{level} (최대)`
			else `행운의 열쇠 Lv.{level} 구매 ({upgradeInfo.price}코인)`
		upgradeClick = onBuy
	end

	function ui.addArrival(a: any, onClick: () -> ())
		if arrivalButtons[a.id] then
			arrivalButtons[a.id]:Destroy()
		end
		local text = if a.glow then `✨ {a.name}: 빛나는 상자` else `{a.name}: 상자`
		arrivalButtons[a.id] = button(arrivals, text, UDim2.fromOffset(230, 40), onClick)
	end

	function ui.removeArrival(id: string)
		if arrivalButtons[id] then
			arrivalButtons[id]:Destroy()
			arrivalButtons[id] = nil
		end
	end

	function ui.showPuzzle(view: any, onChoose: (number) -> ())
		clearCenter()
		center.Visible = true
		local title = if view.glow then "✨ 빛나는 상자" else "상자"
		local hint = if view.puzzle.mode == "shadow"
			then "그림자와 같은 모양의 열쇠를 고르세요 (돌려도 되지만 뒤집으면 안 돼요)"
			else "구멍과 같은 모양의 열쇠를 고르세요 (돌려도 되지만 뒤집으면 안 돼요)"
		label(center, title, UDim2.new(1, 0, 0, 36), UDim2.fromOffset(0, 8))
		label(center, hint, UDim2.new(1, -40, 0, 44), UDim2.fromOffset(20, 44))

		local lock = make("Frame", {
			BackgroundColor3 = PANEL,
			Size = UDim2.fromOffset(120, 120),
			Position = UDim2.new(0.5, -60, 0, 84),
		}, center)
		make("UICorner", { CornerRadius = UDim.new(0, 10) }, lock)
		local silhouette = view.puzzle.mode == "shadow"
		drawShape(lock, view.puzzle.target, if silhouette then Color3.new(0, 0, 0) else ACCENT)

		local row = make("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -40, 0, 100),
			Position = UDim2.fromOffset(20, 214),
		}, center)
		make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0, 12),
		}, row)
		for i, candidate in view.puzzle.candidates do
			local b = button(row, "", UDim2.fromOffset(94, 94), function()
				onChoose(i)
			end)
			drawShape(b, candidate.shape, TEXT)
		end
	end

	-- Items pop out one at a time, `interval` seconds apart; onItem fires for each
	-- (used for the pop sound). Confirm only appears once everything is out.
	function ui.showPool(chests: { string }, pool: { any }, onConfirm: ({ number }) -> (), interval: number, onItem: () -> ())
		clearCenter()
		poolToken += 1
		local token = poolToken
		center.Visible = true
		label(center, `열렸어요! 상자 {#chests}개`, UDim2.new(1, 0, 0, 36), UDim2.fromOffset(0, 8))
		label(center, "내가 챙길 것을 고르세요. 나머지는 모험가에게 줘요.", UDim2.new(1, -40, 0, 30), UDim2.fromOffset(20, 44))
		local list = make("ScrollingFrame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -40, 0, 190),
			Position = UDim2.fromOffset(20, 84),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			CanvasSize = UDim2.new(),
		}, center)
		make("UIListLayout", { Padding = UDim.new(0, 4) }, list)
		local keep: { [number]: boolean } = {}
		local confirm = button(center, "확정", UDim2.fromOffset(160, 40), function()
			local indices = {}
			for i = 1, #pool do
				if keep[i] then
					table.insert(indices, i)
				end
			end
			onConfirm(indices)
		end)
		confirm.Position = UDim2.new(0.5, -80, 1, -56)
		confirm.Visible = false
		task.spawn(function()
			for i, item in pool do
				if token ~= poolToken then
					return -- the panel was replaced meanwhile
				end
				local b
				b = button(list, `{item.name} ({item.value})`, UDim2.new(1, -8, 0, 32), function()
					keep[i] = not keep[i]
					b.BackgroundColor3 = if keep[i] then ACCENT else PANEL
					b.TextColor3 = if keep[i] then Color3.new(0, 0, 0) else TEXT
				end)
				list.CanvasPosition = Vector2.new(0, math.huge)
				onItem()
				task.wait(interval)
			end
			if token == poolToken then
				confirm.Visible = true
			end
		end)
	end

	function ui.showSummary(text: string, onClose: () -> ())
		clearCenter()
		center.Visible = true
		label(center, text, UDim2.new(1, -60, 0, 170), UDim2.fromOffset(30, 60))
		button(center, "닫기", UDim2.fromOffset(160, 40), onClose).Position = UDim2.new(0.5, -80, 1, -56)
	end

	function ui.setChain(text: string)
		chainLabel.Text = text
	end

	function ui.hideCenter()
		clearCenter()
		center.Visible = false
	end

	return ui
end

return Ui
