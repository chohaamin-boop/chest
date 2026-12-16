-- The 3D stage and the chest model, built from basic parts and only ever
-- created on this client. Swap the part-building inside `spawnChest` for a
-- hand-made model later; the functions it returns (shake, open, burst,
-- destroy) are all the rest of the game relies on.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local ORIGIN = Vector3.new(0, 300, 0) -- far above the baseplate, out of sight of other things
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

function Stage.create()
	local folder = Instance.new("Folder")
	folder.Name = "ChestStage"
	folder.Parent = Workspace

	local floor = newPart(folder, Vector3.new(26, 1, 26), Color3.fromRGB(38, 40, 52), Enum.Material.Slate)
	floor.CFrame = CFrame.new(ORIGIN - Vector3.new(0, 0.5, 0))
	local lamp = newPart(folder, Vector3.new(1, 1, 1), Color3.new(1, 1, 1))
	lamp.Transparency = 1
	lamp.CFrame = CFrame.new(ORIGIN + Vector3.new(0, 14, 6))
	local lampLight = Instance.new("PointLight")
	lampLight.Range = 40
	lampLight.Brightness = 1.2
	lampLight.Parent = lamp

	local stage = {}
	-- Camera sits in front of the chest, slightly above, looking at its lid.
	stage.cameraCFrame = CFrame.lookAt(ORIGIN + Vector3.new(0, 3.4, 7), ORIGIN + Vector3.new(0, 1.7, 0))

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
			local root = CFrame.new(ORIGIN + Vector3.new(0, rootOffset, 0)) * shakeOffset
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

	-- A label that pops out of the chest and settles at `slot` (0..1 across the
	-- arc). It lives in the stage folder, so stage.destroy() removes it too.
	function stage.popItem(text: string, slot: number, slots: number)
		local gap = math.min(3.4, 14 / math.max(slots, 1))
		local x = (slot - (slots + 1) / 2) * gap
		local anchor = newPart(folder, Vector3.new(0.2, 0.2, 0.2), GOLD)
		anchor.Transparency = 1
		anchor.Position = ORIGIN + Vector3.new(0, 2.4, 0)
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromOffset(190, 64)
		gui.AlwaysOnTop = true
		gui.Adornee = anchor
		gui.Parent = anchor
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Text = text
		label.Font = Enum.Font.GothamBlack
		label.TextScaled = true
		label.TextColor3 = Color3.fromRGB(255, 226, 120)
		label.TextStrokeTransparency = 0.3
		label.TextTransparency = 1
		label.Parent = gui
		tween(label, 0.15, { TextTransparency = 0 })
		-- Up and out, overshooting a little before settling.
		tween(anchor, 0.45, { Position = ORIGIN + Vector3.new(x, 4.6, 0) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	end

	function stage.destroy()
		folder:Destroy()
	end

	return stage
end

return Stage
