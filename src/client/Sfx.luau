-- One-shot sound effects. An empty id means "no sound yet", so slots in
-- Config.presentation.sounds can be filled in whenever an asset is ready.
local SoundService = game:GetService("SoundService")

local Sfx = {}

function Sfx.play(id: string, pitch: number?)
	if id == "" then
		return
	end
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.PlaybackSpeed = pitch or 1
	sound.Parent = SoundService
	sound.Ended:Once(function()
		sound:Destroy()
	end)
	sound:Play()
end

return Sfx
