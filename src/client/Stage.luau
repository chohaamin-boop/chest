-- The chest and its loot, built from basic parts right in the player's world
-- (no separate room) and only ever created on this client. Swap the part-building inside `spawnChest` for a
-- hand-made model later; the functions it returns (shake, open, burst,
-- destroy) are all the rest of the game relies on.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Pacing = require(Shared.Logic.Pacing)
local ItemView = require(script.Parent.ItemView)

local OPEN_ANGLE = math.rad(112)
local HINGE = CFrame.new(0, 1, -1.5) -- back edge of the base, where the lid pivots
local LID_CENTER = CFrame.new(0, 0.5, 1.5)

local WOOD = Color3.fromRGB(121, 78, 45)
local GOLD = Color3.fromRGB(235, 185, 60)

local Stage = {}

local function newPart(parent: Instance, size: Vector3, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function tween(instance: Instance, seconds: number, goal: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	local t = TweenService:Create(instance, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end

-- Runs a tween and yields until it finishes.
local function tweenWait(instance: Instance, seconds: number, goal: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	local t = tween(instance, seconds, goal, style, dir)
	t.Completed:Wait()
end

local function toColor(c: { r: number, g: number, b: number }): Color3
	return Color3.fromRGB(c.r, c.g, c.b)
end

-- `origin` is where the chest stands on the ground; its +Z side faces the viewer.
function Stage.create(origin: CFrame)
	local folder = Instance.new("Folder")
	folder.Name = "ChestStage"
	folder.Parent = Workspace

	local stage = {}
	-- Camera sits in front of the chest, slightly above, looking at its lid.
	stage.cameraCFrame = origin * CFrame.lookAt(Vector3.new(0, 4.4, 7), Vector3.new(0, 2.2, 0))

	function stage.spawnChest(colorRgb: { r: number, g: number, b: number }, glow: boolean, rise: boolean)
		local color = toColor(colorRgb)
		local model = Instance.new("Model")
		model.Name = "Chest"
		model.Parent = folder

		local base = newPart(model, Vector3.new(4, 2, 3), WOOD, Enum.Material.Wood)
		local bandFront = newPart(model, Vector3.new(4.1, 2.05, 0.25), GOLD, Enum.Material.Metal)
		local bandBack = newPart(model, Vector3.new(4.1, 2.05, 0.25), GOLD, Enum.Material.Metal)
		local beam = newPart(model, Vector3.new(3.4, 0.15, 2.4), color, Enum.Material.Neon)
		beam.Transparency = 1
		local lid = newPart(model, Vector3.new(4, 1, 3), WOOD, Enum.Material.Wood)
		local lidBandF = newPart(model, Vector3.new(4.1, 1.05, 0.25), GOLD, Enum.Material.Metal)
		local lidBandB = newPart(model, Vector3.new(4.1, 1.05, 0.25), GOLD, Enum.Material.Metal)
		local lock = newPart(model, Vector3.new(0.7, 0.9, 0.3), GOLD, Enum.Material.Metal)

		local attachment = Instance.new("Attachment")
		attachment.Position = Vector3.new(0, 1.2, 0)
		attachment.Parent = base
		local emitter = Instance.new("ParticleEmitter")
		emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		emitter.Rate = 0
		emitter.Color = ColorSequence.new(color)
		emitter.LightEmission = 1
		emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) })
		emitter.Lifetime = NumberRange.new(0.8, 1.5)
		emitter.Speed = NumberRange.new(14, 30)
		emitter.SpreadAngle = Vector2.new(60, 60)
		emitter.Acceleration = Vector3.new(0, -18, 0)
		emitter.Parent = attachment

		local light = Instance.new("PointLight")
		light.Color = color
		light.Range = 24
		light.Brightness = 0
		light.Parent = beam

		if glow then
			local highlight = Instance.new("Highlight")
			highlight.FillTransparency = 1
			highlight.OutlineColor = color
			highlight.OutlineTransparency = 0.1
			highlight.Adornee = model
			highlight.Parent = model
		end

		-- All motion goes through one function so shaking, rising and the lid never fight.
		local rootOffset = rise and -2.6 or 0
		local shakeOffset = CFrame.identity
		local angle = 0
		local function apply()
			local root = origin * CFrame.new(0, rootOffset, 0) * shakeOffset
			base.CFrame = root * CFrame.new(0, 1, 0)
			bandFront.CFrame = root * CFrame.new(0, 1, 1.0)
			bandBack.CFrame = root * CFrame.new(0, 1, -1.0)
			beam.CFrame = root * CFrame.new(0, 1.9, 0)
			local lidRoot = root * HINGE * CFrame.Angles(-angle, 0, 0) * LID_CENTER
			lid.CFrame = lidRoot
			lidBandF.CFrame = lidRoot * CFrame.new(0, 0, 1.0)
			lidBandB.CFrame = lidRoot * CFrame.new(0, 0, -1.0)
			lock.CFrame = lidRoot * CFrame.new(0, -0.35, 1.6)
		end
		apply()

		local state = Instance.new("Folder") -- tween targets must be Instances
		local rootValue = Instance.new("NumberValue")
		rootValue.Value = rootOffset
		rootValue.Parent = state
		local angleValue = Instance.new("NumberValue")
		angleValue.Parent = state
		rootValue.Changed:Connect(function(v)
			rootOffset = v
			apply()
		end)
		angleValue.Changed:Connect(function(v)
			angle = v
			apply()
		end)

		local chest = {}

		if rise then
			tweenWait(rootValue, 0.22, { Value = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		end

		-- Rattle the chest for `seconds`, growing stronger toward the end.
		function chest.shake(seconds: number, intensity: number)
			local elapsed = 0
			while elapsed < seconds do
				local dt = RunService.Heartbeat:Wait()
				elapsed += dt
				local power = intensity * (elapsed / seconds) * 0.12
				shakeOffset = CFrame.Angles(
					(math.random() - 0.5) * power,
					(math.random() - 0.5) * power,
					(math.random() - 0.5) * power
				)
				apply()
			end
			shakeOffset = CFrame.identity
			apply()
		end

		function chest.open(seconds: number)
			beam.Transparency = 0.15
			tween(light, seconds, { Brightness = 8 })
			tweenWait(angleValue, seconds, { Value = OPEN_ANGLE }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		end

		function chest.burst(count: number)
			emitter:Emit(count)
			tween(light, 0.7, { Brightness = 0 })
		end

		function chest.destroy()
			model:Destroy()
			state:Destroy()
		end

		return chest
	end

	-- Loot of one kind flies out of the open chest in an arc and hangs above it:
	-- icon, with "x3" underneath. It lives in the stage folder, so
	-- stage.destroy() removes it too.
	function stage.popItem(group: { name: string, count: number }, slot: number, slots: number)
		local landing = Vector3.new(Pacing.itemSlotX(Config, slot, slots), 4.8, 1.2)
		local start = Vector3.new(0, 2.4, 0)
		local anchor = newPart(folder, Vector3.new(0.2, 0.2, 0.2), GOLD)
		anchor.Transparency = 1
		anchor.CFrame = origin * CFrame.new(start)

		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromOffset(110, 120)
		gui.AlwaysOnTop = true
		gui.Adornee = anchor
		gui.Parent = anchor
		local scale = Instance.new("UIScale")
		scale.Scale = 0.2
		scale.Parent = gui
		local iconBox = Instance.new("Frame")
		iconBox.BackgroundTransparency = 1
		iconBox.Size = UDim2.fromOffset(84, 84)
		iconBox.Position = UDim2.fromOffset(13, 0)
		iconBox.Parent = gui
		ItemView.addIcon(iconBox, group.name)
		local count = Instance.new("TextLabel")
		count.BackgroundTransparency = 1
		count.Size = UDim2.fromOffset(110, 32)
		count.Position = UDim2.fromOffset(0, 86)
		count.Text = `x{group.count}`
		count.Font = Enum.Font.GothamBlack
		count.TextSize = 30
		count.TextColor3 = Color3.fromRGB(255, 226, 120)
		count.TextStrokeTransparency = 0.2
		count.Parent = gui

		tween(scale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		-- Straight line from chest to landing spot plus a hump on top = a throw.
		local duration, hump = 0.6, 3.2
		task.spawn(function()
			local elapsed = 0
			while elapsed < duration do
				elapsed += RunService.Heartbeat:Wait()
				local t = math.min(elapsed / duration, 1)
				local eased = 1 - (1 - t) * (1 - t)
				local pos = start:Lerp(landing, eased) + Vector3.new(0, hump * math.sin(math.pi * t), 0)
				anchor.CFrame = origin * CFrame.new(pos)
			end
		end)
	end

	function stage.destroy()
		folder:Destroy()
	end

	return stage
end

return Stage
