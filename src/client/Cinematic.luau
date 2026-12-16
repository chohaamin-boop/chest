-- Plays the opening of a whole chain: camera flies to the stage, each chest
-- rattles, bursts open, and the next one pops out faster and harder. Timing
-- and strength come from Pacing (tested); this file only performs them.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Pacing = require(Shared.Logic.Pacing)
local Stage = require(script.Parent.Stage)
local Sfx = require(script.Parent.Sfx)

local FLY_SECONDS = 0.6
-- The chest appears this far in front of the *camera*, i.e. between the camera
-- and the player. The stage camera then sits about one stud ahead of the normal
-- one, so it barely moves and never has to swim through the character.
local STAGE_DISTANCE = 8
local HOLD_SECONDS = 0.9
local PUNCH_FOV = 8

local Cinematic = {}

-- The chest stands on the ground right in front of the camera.
local function stageOrigin(camera: Camera): CFrame
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local look = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
	look = if look.Magnitude > 0.01 then look.Unit else Vector3.new(0, 0, -1)
	local cameraPosition = camera.CFrame.Position
	local spot = cameraPosition + look * STAGE_DISTANCE

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = if character then { character } else {}
	local hit = Workspace:Raycast(spot + Vector3.new(0, 30, 0), Vector3.new(0, -80, 0), params)
	local ground = if hit then hit.Position.Y elseif root then root.Position.Y - 3 else cameraPosition.Y - 6
	local position = Vector3.new(spot.X, ground, spot.Z)
	return CFrame.lookAt(position, position + look)
end

local function run(camera: Camera, chests: { string }, onStep: (number, number) -> (), groups: { any })
	local stage = Stage.create(stageOrigin(camera))
	local sounds = Config.presentation.sounds

	-- The camera is driven every frame from one base CFrame plus a shake offset.
	local base = Instance.new("CFrameValue")
	base.Value = camera.CFrame
	local shakePower, shakeLeft = 0, 0
	local frame = RunService.RenderStepped:Connect(function(dt)
		local offset = CFrame.identity
		if shakeLeft > 0 then
			shakeLeft -= dt
			local power = shakePower * math.clamp(shakeLeft / 0.3, 0, 1)
			offset = CFrame.new((math.random() - 0.5) * power, (math.random() - 0.5) * power, 0)
		end
		camera.CFrame = base.Value * offset
	end)

	local savedCFrame, savedFov, savedType = camera.CFrame, camera.FieldOfView, camera.CameraType
	local function restore()
		frame:Disconnect()
		camera.FieldOfView = savedFov
		camera.CameraType = savedType
		base:Destroy()
		stage.destroy()
	end

	local ok, err = pcall(function()
		camera.CameraType = Enum.CameraType.Scriptable
		TweenService:Create(base, TweenInfo.new(FLY_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
			Value = stage.cameraCFrame,
		}):Play()
		task.wait(FLY_SECONDS)

		local chest = nil
		for index, chestType in chests do
			local step = Pacing.step(Config, chestType, index)
			if chest then
				chest.destroy()
			end
			chest = stage.spawnChest(step.color, Config.chests[chestType].glow, index > 1)
			onStep(index, #chests)

			chest.shake(step.seconds * 0.55, step.shake * 10)
			Sfx.play(sounds.open, step.pitch)
			chest.open(step.seconds * 0.45)
			chest.burst(step.particles)
			Sfx.play(sounds.burst, step.pitch)
			if index > 1 then
				Sfx.play(sounds.chain, step.pitch)
			end

			shakePower, shakeLeft = step.shake * 1.2, 0.3
			camera.FieldOfView = savedFov - PUNCH_FOV
			TweenService:Create(camera, TweenInfo.new(0.3, Enum.EasingStyle.Quad), { FieldOfView = savedFov }):Play()
		end

		-- Loot of one kind comes out together as one label, smallest haul first.
		local interval = Pacing.itemInterval(Config, #groups)
		task.wait(0.3)
		for i, group in groups do
			stage.popItem(group, i, #groups)
			Sfx.play(sounds.item, 1 + 0.05 * (i - 1))
			task.wait(interval)
		end

		task.wait(HOLD_SECONDS)
		TweenService:Create(base, TweenInfo.new(FLY_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
			Value = savedCFrame,
		}):Play()
		task.wait(FLY_SECONDS)
	end)
	restore()
	if not ok then
		warn(`[Cinematic] {err}`)
	end
end

-- Yields until the whole chain has played and the camera is back.
function Cinematic.play(chests: { string }, onStep: (number, number) -> (), groups: { any })
	local camera = Workspace.CurrentCamera
	if not camera or #chests == 0 then
		return
	end
	run(camera, chests, onStep, groups)
end

return Cinematic
