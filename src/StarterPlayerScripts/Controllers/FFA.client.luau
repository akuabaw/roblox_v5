--!strict
-- Skor, waktu, dan hasil match FFA. Tampilan placeholder, final menyusul dari Figma. Angkanya dari Services/FFA.
-- Di Lobby hanya tampil selama pemain berada di arena (attribute InArena).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage.Config.Rules)

while not workspace:GetAttribute("MapSiap") do
	task.wait()
end
local everyone = workspace:GetAttribute("Mode") == "FFA"
if not everyone and not workspace:GetAttribute("ArenaZone") then
	return
end

local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "FFA"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20

local function makeLabel(name: string, position: UDim2, size: UDim2): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = position
	label.Size = size
	label.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
	label.BackgroundTransparency = 0.3
	label.BorderSizePixel = 0
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.Parent = gui
	return label
end

local score = makeLabel("Score", UDim2.fromScale(0.5, 0.05), UDim2.fromScale(0.26, 0.05))
local result = makeLabel("Result", UDim2.fromScale(0.5, 0.35), UDim2.fromScale(0.5, 0.3))
gui.Parent = player:WaitForChild("PlayerGui")

local function kills(target: Player): number
	local object = target:FindFirstChild("Kills", true) :: IntValue?
	return if object then object.Value else 0
end

while true do
	gui.Enabled = everyone or player:GetAttribute("InArena") == true
	local top = 0
	for _, other in Players:GetPlayers() do
		top = math.max(top, kills(other)) -- pemain di luar arena selalu 0
	end
	local text = workspace:GetAttribute("MatchResult") :: string?
	local left = math.max(0, math.ceil((workspace:GetAttribute("MatchEndsAt") or 0) :: number - workspace:GetServerTimeNow()))
	score.Text = `KILLS {kills(player)}/{Rules.FFA.KillsToWin}  |  TOP {top}  |  {left // 60}:{string.format("%02d", left % 60)}`
	result.Visible = text ~= nil
	result.Text = text or ""
	task.wait(0.2)
end
