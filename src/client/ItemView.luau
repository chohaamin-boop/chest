-- How one kind of loot is drawn: a picture when Config.items[kind].icon is set,
-- otherwise its emoji. Used by the 3D pop-out and by the pick list.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)

local ItemView = {}

-- Unknown kinds still get a readable fallback instead of erroring.
function ItemView.lookup(name: string)
	return Config.items[name] or { label = name, emoji = "❔", icon = "" }
end

-- Puts the icon (or emoji) into `parent`, filling it. Returns the new object.
function ItemView.addIcon(parent: Instance, name: string): GuiObject
	local item = ItemView.lookup(name)
	if item.icon ~= "" then
		local image = Instance.new("ImageLabel")
		image.BackgroundTransparency = 1
		image.Size = UDim2.fromScale(1, 1)
		image.Image = item.icon
		image.ScaleType = Enum.ScaleType.Fit
		image.Parent = parent
		return image
	end
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(1, 1)
	text.Text = item.emoji
	text.TextScaled = true
	text.Parent = parent
	return text
end

return ItemView
