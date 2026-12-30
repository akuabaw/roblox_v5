--!strict
-- Nama buatan sendiri di atas kepala, dengan tag crew di atasnya. Dipakai Controllers/Nametag (Lobby) dan Controllers/RoundHud
-- (rekan setim). Tag, nama, dan warna crew dibaca dari attribute pemain yang diisi ServerScriptService/CrewData.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Interface = require(ReplicatedStorage:WaitForChild("Interface"))
local Config = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("Crew"))

local COLORS, CENTER = Interface.Colors, Enum.TextXAlignment.Center
local WIDTH, HEIGHT = 220, 42 -- piksel
local RANGE = 60 -- studs nama masih terlihat, kecuali yang menembus tembok

local Nametag = {}

function Nametag.ColorOf(owner: Player?): Color3
	return Config.Colors[owner and owner:GetAttribute("CrewColor") or 0] or COLORS.Bone
end

-- "[TAG] nama"; owner nil = bot, atau pemain yang sudah keluar
function Nametag.Tagged(name: string, owner: Player?): string
	local tag = owner and owner:GetAttribute("CrewTag")
	return if tag then `[{tag}] {name}` else name
end

-- through = terlihat menembus tembok dari jarak berapa pun
function Nametag.Show(head: Instance, name: string, owner: Player?, color: Color3, through: boolean)
	local gui = head:FindFirstChild("Nametag") :: any
	if not gui then
		gui = Instance.new("BillboardGui")
		gui.Name = "Nametag"
		gui.AlwaysOnTop = through
		gui.MaxDistance = if through then math.huge else RANGE
		gui.LightInfluence = 0
		gui.Size = UDim2.fromOffset(WIDTH, HEIGHT)
		gui.SizeOffset = Vector2.new(0, 0.5) -- tepi bawahnya diam di atas kepala, jadi nama tidak masuk ke badan saat dilihat dari jauh
		gui.StudsOffsetWorldSpace = Vector3.new(0, 2.3, 0)
		local crew = Interface.Plate("Frame", "Crew", (WIDTH - 60) / 2, 0, 60, 20, COLORS.Bone, 0, gui)
		Interface.Label("Tag", "", 0, 3, 60, 14, Interface.Heavy, COLORS.Ink, CENTER, crew)
		local label = Interface.Label("PlayerName", "", 0, 23, WIDTH, 17, Interface.Bold, color, CENTER, gui)
		label.TextStrokeTransparency = 0.6
		label.TextTruncate = Enum.TextTruncate.AtEnd
		gui.Parent = head
	end
	local tag = owner and owner:GetAttribute("CrewTag")
	gui.Crew.Visible = tag ~= nil
	gui.Crew.Tag.Text = tag or ""
	gui.Crew.BackgroundColor3 = Nametag.ColorOf(owner)
	gui.PlayerName.Text = name
	gui.PlayerName.TextColor3 = color
	gui.Enabled = true
end

function Nametag.Hide(head: Instance)
	local gui = head:FindFirstChild("Nametag") :: BillboardGui?
	if gui then
		gui.Enabled = false
	end
end

return Nametag
