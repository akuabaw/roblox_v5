--!strict
-- CATATAN (getar, 2026-12-30): mengurangi salah tebak dari bot dan pemain lain.
-- Masalah: Roblox menebak (predict) karakter yang dekat dengan kita, tetapi arah hadap (Turn) dan roll (Glide) mereka hanya
-- diputuskan server. Tiap salah tebak mengulang SELURUH simulasi, jadi badan dan mobil kita ikut bergetar.
-- Solusi: hanya kedua constraint itu yang tidak ditebak.
-- JANGAN mematikan tebakan badannya (SetPredictionMode Off pada HumanoidRootPart). Pernah dicoba: begitu orang itu duduk di
-- mobil kita, seluruh mobil ikut tidak ditebak, beku di layar, lalu meloncat puluhan studs.
-- Cara mengukur: hitung RunService.Misprediction per detik di client; argumen keduanya berisi benda dan properti yang salah tebak.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local TAG = require(ReplicatedStorage.Simulation.Combat).Tag
local CONSTRAINTS = { "Turn", "Glide" }

local player = Players.LocalPlayer

local function seatOf(character: Instance?): BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return if humanoid then humanoid.SeatPart else nil
end

-- CATATAN (naik mobil bersama bot, 2026-12-30): selama kita di mobil, badan orang lain tidak bertabrakan dengan mobil DI CLIENT.
-- Badan mereka digambar sedikit terlambat, jadi saat naik atau turun masih tertinggal di dalam mobil yang sudah padat, dan
-- mobil kita terdorong. Server tidak terpengaruh. Group dikembalikan saat kita turun.
local FREE_GROUP, SOLID_GROUP = "Rider", "Character" -- sama dengan GROUPS di Simulation.Vehicle
local freed = false
RunService.PreSimulation:Connect(function()
	local riding = seatOf(player.Character) ~= nil
	if not riding and not freed then
		return
	end
	freed = riding
	for _, character in CollectionService:GetTagged(TAG) do
		if character == player.Character then
			continue
		end
		local group = if riding or seatOf(character) then FREE_GROUP else SOLID_GROUP
		for _, part in character:GetChildren() do
			if part:IsA("BasePart") and part.CollisionGroup ~= group then
				part.CollisionGroup = group
			end
		end
	end
end)

while true do
	for _, character in CollectionService:GetTagged(TAG) do
		local root = character:FindFirstChild("HumanoidRootPart")
		if not root or character == player.Character then
			continue
		end
		for _, name in CONSTRAINTS do
			local constraint = root:FindFirstChild(name)
			if constraint and RunService:GetPredictionStatus(constraint) ~= Enum.PredictionStatus.None then -- bisa menyala lagi sendiri
				RunService:SetPredictionMode(constraint, Enum.PredictionMode.Off)
			end
		end
	end
	task.wait(0.25)
end
