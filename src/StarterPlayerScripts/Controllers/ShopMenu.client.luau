--!strict
-- Menu Shop di Lobby, isinya dari Config.Shop. Harga dan kepemilikan diperiksa server (Services/Economy); di sini hanya tampilannya.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

if workspace:GetAttribute("WeaponZone") == nil then
	return -- bukan Lobby
end

local Interface = require(ReplicatedStorage:WaitForChild("Interface"))
local Shop = require(ReplicatedStorage.Config:WaitForChild("Shop"))

local COLORS, HEAVY, BOLD = Interface.Colors, Interface.Heavy, Interface.Bold
local LEFT, CENTER, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center, Enum.TextXAlignment.Right
local CONFIRM_TIME = 3 -- detik untuk menekan harga kedua kalinya

local player = Players.LocalPlayer
local economy = ReplicatedStorage.Remotes:WaitForChild("Economy") :: RemoteEvent

local gui = Instance.new("ScreenGui")
gui.Name = "ShopMenu"
gui.ResetOnSpawn = false
gui.DisplayOrder = 11
gui.ScreenInsets = Enum.ScreenInsets.None

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Size = UDim2.fromScale(1, 1)
panel.BackgroundColor3 = COLORS.Shade
panel.BackgroundTransparency = 0.12
panel.BorderSizePixel = 0
panel.Active = true
panel.Visible = false
panel.Parent = gui
local content = Instance.new("Frame")
content.Name = "Content"
content.AnchorPoint = Vector2.new(0.5, 0.5)
content.Position = UDim2.fromScale(0.5, 0.5)
content.Size = UDim2.fromOffset(1640, 860)
content.BackgroundTransparency = 1
content.Parent = panel
Interface.Fit(content, 1740, 940, 0.3)

Interface.Plate("Frame", "Accent1", 40, 16, 40, 88, COLORS.Amber, 0, content)
Interface.Plate("Frame", "Accent2", 64, 16, 56, 88, COLORS.Amber, 0, content)
Interface.Label("Title", "SHOP", 136, 8, 500, 104, HEAVY, COLORS.Bone, LEFT, content)

local function makeCoin(x: number, y: number, size: number, parent: Instance): Frame
	local coin = Instance.new("Frame")
	coin.Name = "Coin"
	coin.Position = UDim2.fromOffset(x, y)
	coin.Size = UDim2.fromOffset(size, size)
	coin.BackgroundColor3 = COLORS.Amber
	coin.BorderSizePixel = 0
	Instance.new("UICorner", coin).CornerRadius = UDim.new(0.5, 0)
	coin.Parent = parent
	return coin
end

local wallet = Interface.Plate("Frame", "Wallet", 1290, 26, 250, 68, COLORS.Ink, 0.1, content)
local topUp = Interface.Plate("TextButton", "TopUp", 1530, 26, 84, 68, COLORS.Amber, 0, content) :: TextButton
Interface.Label("Plus", "+", 0, 8, 84, 52, HEAVY, COLORS.Ink, CENTER, topUp)
makeCoin(38, 21, 26, wallet)
local coins = Interface.Label("Coins", "", 80, 14, 140, 40, HEAVY, COLORS.Bone, RIGHT, wallet)
local function updateCoins()
	coins.Text = tostring(player:GetAttribute("Coins") or "...") -- data belum selesai dimuat
end
player:GetAttributeChangedSignal("Coins"):Connect(updateCoins)
updateCoins()

local close = Interface.Plate("TextButton", "Close", 1330, 784, 270, 68, COLORS.Ink, 0.1, content) :: TextButton
Interface.Label("Title", "CLOSE", 0, 15, 270, 38, HEAVY, COLORS.Bone, CENTER, close)

local tabs: { { Button: TextButton, Label: TextLabel, Page: Frame } } = {}
local function showTab(selected: number)
	for index, tab in tabs do
		local active = index == selected
		tab.Page.Visible = active
		tab.Button.BackgroundColor3 = if active then COLORS.Amber else COLORS.Ink
		tab.Button.BackgroundTransparency = if active then 0 else 0.15
		tab.Label.TextColor3 = if active then COLORS.Ink else COLORS.Bone
	end
end

for index, category in Shop do
	local button = Interface.Plate("TextButton", category.DisplayName, 440 + (index - 1) * 208, 30, 220, 62, COLORS.Ink, 0.15, content) :: TextButton
	local label = Interface.Label("Title", category.DisplayName, 0, 15, 220, 32, HEAVY, COLORS.Bone, CENTER, button)
	local page = Instance.new("Frame")
	page.Name = category.DisplayName .. "Page"
	page.Position = UDim2.fromOffset(0, 150)
	page.Size = UDim2.fromOffset(1640, 620)
	page.BackgroundTransparency = 1
	page.Parent = content
	tabs[index] = { Button = button, Label = label, Page = page }
	button.Activated:Connect(function()
		showTab(index)
	end)
	for position, item in category.Items do
		local x, y = (position - 1) % 4 * 386, (position - 1) // 4 * 300
		local card = Interface.Plate("Frame", item.Id, x, y, 444, 284, COLORS.Ink, 0.15, page)
		Interface.Label("SkinName", item.DisplayName, 86, 16, 320, 36, HEAVY, item.Color, LEFT, card)
		Interface.Label("WeaponName", string.upper(item.Weapon), 78, 54, 320, 22, BOLD, COLORS.Bone, LEFT, card)
		Interface.Silhouette(ReplicatedStorage:WaitForChild(category.Models):WaitForChild(item.Weapon) :: Model, 84, 84, 280, 106, item.Color, card)
		local buy = Interface.Plate("TextButton", "Buy", 18, 216, 368, 52, item.Color, 0, card) :: TextButton
		buy.ZIndex = 2
		local price = Interface.Label("Price", "", 0, 10, 368, 32, HEAVY, COLORS.Ink, CENTER, buy)
		local skins = player:WaitForChild("Skins"):WaitForChild(item.Weapon)
		local function update()
			local owned = skins:GetAttribute(item.Id)
			price.Text = if owned == "Equipped" then "EQUIPPED" elseif owned then "EQUIP" else tostring(item.Price)
		end
		skins:GetAttributeChangedSignal(item.Id):Connect(update)
		update()
		local confirmUntil = 0
		buy.Activated:Connect(function()
			if skins:GetAttribute(item.Id) or os.clock() < confirmUntil then
				confirmUntil = 0
				economy:FireServer("Skin", item.Id) -- yang sudah dimiliki: pasang atau lepas
				return
			end
			local closed = workspace:GetAttribute("Switch_Shop") == "Off" -- dari admin menu
			local enough = (player:GetAttribute("Coins") or 0) >= item.Price
			confirmUntil = if enough and not closed then os.clock() + CONFIRM_TIME else 0
			price.Text = if closed then "SHOP IS CLOSED FOR NOW" elseif enough then "PRESS AGAIN TO BUY" else "NOT ENOUGH COINS"
			task.wait(CONFIRM_TIME)
			update()
		end)
	end
end
showTab(1)

local function setOpen(open: boolean)
	if open and (player:GetAttribute("MenuOpen") or player:GetAttribute("InRange")) then
		return -- menu lain sedang terbuka, atau pemain di shooting range
	end
	panel.Visible = open
	player:SetAttribute("MenuOpen", open)
end

close.Activated:Connect(function()
	setOpen(false)
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if input.KeyCode == Enum.KeyCode.B and not processed and (panel.Visible or not player:GetAttribute("MenuOpen")) then
		setOpen(not panel.Visible)
	end
end)

local playerGui = player:WaitForChild("PlayerGui")
gui.Parent = playerGui
local panels = playerGui:WaitForChild("LobbyPanels")
;(panels:WaitForChild("OpenShop") :: BindableEvent).Event:Connect(function()
	setOpen(true)
end)
topUp.Activated:Connect(function()
	setOpen(false)
	;(panels:WaitForChild("OpenTopUp") :: BindableEvent):Fire()
end)
local button = panels:WaitForChild("Nav"):WaitForChild("Shop") :: TextButton
button.Activated:Connect(function()
	setOpen(true)
end)
