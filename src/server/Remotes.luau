-- Creates the folder of remotes the client talks to. Names are the contract.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EVENTS = { "AdventurerArrived", "ProfileUpdated", "Notice" }
local FUNCTIONS = { "GetState", "StartRound", "SubmitKey", "Settle", "BuyUpgrade" }

local folder = Instance.new("Folder")
folder.Name = "Remotes"

local Remotes = {}
for _, name in EVENTS do
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = folder
	Remotes[name] = remote
end
for _, name in FUNCTIONS do
	local remote = Instance.new("RemoteFunction")
	remote.Name = name
	remote.Parent = folder
	Remotes[name] = remote
end
folder.Parent = ReplicatedStorage

return Remotes
