--!strict
-- Efek tembakan semua pemain: jejak peluru dari Muzzle. Hanya membaca attribute simulasi.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local TAG = require(ReplicatedStorage.Simulation.Combat).Tag

local shownShots: { [Instance]: number } = {}

local function showTracer(from: Vector3, to: Vector3)
	local tracer = Instance.new("Part")
	tracer.Anchored = true
	tracer.CanCollide = false
	tracer.CanQuery = false
	tracer.CanTouch = false
	tracer.CastShadow = false
	tracer.Material = Enum.Material.Neon
	tracer.Color = Color3.fromRGB(255, 220, 120)
	tracer.Size = Vector3.new(0.08, 0.08, (to - from).Magnitude)
	tracer.CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -tracer.Size.Z / 2)
	tracer.Parent = workspace
	Debris:AddItem(tracer, 0.05)
end

RunService.RenderStepped:Connect(function()
	for _, model in CollectionService:GetTagged(TAG) do
		local root = model:FindFirstChild("HumanoidRootPart")
		local count = root and root:GetAttribute("ShotCount")
		if not (root and count) then
			continue
		end
		local shown = shownShots[model]
		if shown == nil then
			shownShots[model] = count
		elseif count > shown then -- setelah rollback count bisa turun sebentar; jangan gambar ulang
			shownShots[model] = count
			local weapons = model:FindFirstChild("Weapons")
			local body = weapons and weapons:FindFirstChild(root:GetAttribute(root:GetAttribute("Slot")))
			local muzzle = body and body:FindFirstChild("Muzzle") :: Attachment?
			if muzzle then
				showTracer(muzzle.WorldPosition, root:GetAttribute("ShotAt"))
			end
		end
	end
end)

CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(model)
	shownShots[model] = nil
end)
