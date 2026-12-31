--!strict
-- Sakelar fitur dari admin menu (GDD: Admin menu), disimpan di DataStore "AdminSwitches" untuk semua server. Tiap server membacanya
-- berkala ke attribute Workspace Switch_<Id>: "Off", "Open", atau kosong = aturan biasa. Client hanya menampilkannya; yang menolak
-- adalah script server fitur itu.

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Config.Admin)

local READ_TIME = 30 -- detik; paling lama sebelum server lain ikut berubah

local Switches = {}

local function store(): DataStore
	return DataStoreService:GetDataStore("AdminSwitches" .. (if RunService:IsStudio() then "_Studio" else ""))
end

local function show(states: any)
	for _, feature in Config.Switches do
		workspace:SetAttribute("Switch_" .. feature.Id, states and states[feature.Id])
	end
end

-- false = gagal disimpan. Yield
function Switches.Set(id: string, state: string): boolean
	local ok, states = pcall(function()
		return (store():UpdateAsync("States", function(old: any)
			local new = old or {}
			new[id] = if state == "Default" then nil else state
			return new
		end))
	end)
	if ok then
		show(states)
	else
		warn(`Switch failed: {states}`)
	end
	return ok
end

task.spawn(function()
	while true do
		local ok, states = pcall(function()
			local options = Instance.new("DataStoreGetOptions")
			options.UseCache = false
			return (store():GetAsync("States", options))
		end)
		if ok then
			show(states)
		else
			warn(`Switches could not be read: {states}`) -- keadaan terakhir tetap berlaku
		end
		task.wait(READ_TIME)
	end
end)

return Switches
