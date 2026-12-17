-- Placeholder UI built from code. It only displays what the server sends and
-- reports clicks; it never decides anything. Replace with Studio-made UI later
-- by keeping this same function surface.
local Players = game:GetService("Players")
local ItemView = require(script.Parent.ItemView)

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

	-- First-person locks the mouse to the screen centre. An invisible Modal button
	-- gives the cursor back so the panels can be clicked (look around with the
	-- right mouse button held).
	make("TextButton", { Text = "", Modal = true, BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 0) }, gui)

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

	-- No instructions: just the lock with its keyhole, and the keys to try.
	-- A glowing (rare) chest gets a gold lock, a plain one a steel lock.
	function ui.showPuzzle(view: any, onChoose: (number) -> ())
		clearCenter()
		center.Visible = true
		local metal = if view.glow then ACCENT else Color3.fromRGB(150, 160, 180)

		-- Shackle (the U-shaped loop on top), then the body that holds the keyhole.
		local shackle = make("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0),
			Size = UDim2.fromOffset(84, 60),
			Position = UDim2.new(0.5, 0, 0, 16),
		}, center)
		make("UICorner", { CornerRadius = UDim.new(0, 30) }, shackle)
		make("UIStroke", { Color = metal, Thickness = 9 }, shackle)
		local body = make("Frame", {
			BackgroundColor3 = Color3.fromRGB(26, 28, 38),
			AnchorPoint = Vector2.new(0.5, 0),
			Size = UDim2.fromOffset(190, 130),
			Position = UDim2.new(0.5, 0, 0, 62),
		}, center)
		make("UICorner", { CornerRadius = UDim.new(0, 14) }, body)
		make("UIStroke", { Color = metal, Thickness = 5 }, body)
		-- Rare chests show only a shadow of the keyhole; plain ones show it lit.
		local silhouette = view.puzzle.mode == "shadow"
		drawShape(body, view.puzzle.target, if silhouette then Color3.new(0, 0, 0) else ACCENT)
		if silhouette then
			body.BackgroundColor3 = Color3.fromRGB(70, 74, 92)
		end

		local row = make("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -40, 0, 100),
			Position = UDim2.fromOffset(20, 224),
		}, center)
		make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0, 12),
		}, row)
		for i, candidate in view.puzzle.candidates do
			local key = button(row, "", UDim2.fromOffset(94, 94), function()
				onChoose(i)
			end)
			drawShape(key, candidate.shape, TEXT)
		end
	end

	-- One row per kind of loot (already seen coming out of the chest); picking
	-- a row keeps every item of that kind. onConfirm gets the kept pool positions.
	function ui.showPool(chests: { string }, groups: { any }, onConfirm: ({ number }) -> ())
		clearCenter()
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
		for i, group in groups do
			local b
			b = button(list, `      {ItemView.lookup(group.name).label} x{group.count}  ({group.total})`, UDim2.new(1, -8, 0, 32), function()
				keep[i] = not keep[i]
				b.BackgroundColor3 = if keep[i] then ACCENT else PANEL
				b.TextColor3 = if keep[i] then Color3.new(0, 0, 0) else TEXT
			end)
			local box = Instance.new("Frame")
			box.BackgroundTransparency = 1
			box.Size = UDim2.fromOffset(24, 24)
			box.Position = UDim2.fromOffset(10, 4)
			box.Parent = b
			ItemView.addIcon(box, group.name)
		end
		button(center, "확정", UDim2.fromOffset(160, 40), function()
			local indices = {}
			for i, group in groups do
				if keep[i] then
					table.move(group.indices, 1, #group.indices, #indices + 1, indices)
				end
			end
			onConfirm(indices)
		end).Position = UDim2.new(0.5, -80, 1, -56)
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
