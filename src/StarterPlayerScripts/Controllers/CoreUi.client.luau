--!strict
-- Mematikan tampilan bawaan Roblox yang tidak dipakai. Nametag dimatikan lewat StarterPlayer.NameDisplayDistance = 0.

local StarterGui = game:GetService("StarterGui")

-- Gagal selama CoreGui belum siap
for _, name in { "Backpack", "PlayerList" } do
	while not pcall(StarterGui.SetCoreGuiEnabled, StarterGui, (Enum.CoreGuiType :: any)[name], false) do
		task.wait()
	end
end
