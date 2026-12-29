--!strict
-- Suara semua tombol UI, termasuk yang dibuat belakangan. Attribute "NoSound" pada tombol mematikannya (tombol START).
-- Tombol sentuh untuk bertarung (TouchControls dan TouchGui bawaan Roblox) tidak berbunyi.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local KEY_WINDOW = 0.2 -- detik; menu yang terbuka atau tertutup sesaat setelah tombol keyboard dianggap karena pintasan

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local sound = Instance.new("Sound")
sound.Name = "Button"
sound.SoundId = "rbxassetid://87168298816388"
sound.Volume = 0.3
sound.Parent = SoundService

local function play()
	sound:Play() -- pendek, jadi menekan cepat cukup mengulang dari awal
end

local function connect(item: Instance)
	if not item:IsA("GuiButton") or item:FindFirstAncestor("TouchControls") or item:FindFirstAncestor("TouchGui") then
		return
	end
	item.Activated:Connect(function()
		if not item:GetAttribute("NoSound") then
			play()
		end
	end)
end
playerGui.DescendantAdded:Connect(connect)
for _, item in playerGui:GetDescendants() do
	connect(item)
end

-- Pintasan keyboard yang membuka atau menutup menu berbunyi sama
local keyAt = -math.huge
UserInputService.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Keyboard then
		keyAt = os.clock()
	end
end)
player:GetAttributeChangedSignal("MenuOpen"):Connect(function()
	if os.clock() - keyAt < KEY_WINDOW then
		play()
	end
end)

ContentProvider:PreloadAsync({ sound })
