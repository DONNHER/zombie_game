local Arena = {}

local function part(parent, name, size, position, color, material)
	local block = Instance.new("Part")
	block.Name = name
	block.Anchored = true
	block.Size = size
	block.Position = position
	block.Color = Color3.fromHex(color)
	block.Material = material or Enum.Material.SmoothPlastic
	block.TopSurface = Enum.SurfaceType.Smooth
	block.BottomSurface = Enum.SurfaceType.Smooth
	block.Parent = parent
	return block
end

function Arena.build()
	local model = Instance.new("Model")
	model.Name = "Timber Watchpost"
	model.Parent = workspace

	part(model, "Village", Vector3.new(146, 2, 146), Vector3.new(0, -1, 0), "39473A", Enum.Material.Grass)
	part(model, "Bunker floor", Vector3.new(36, 0.3, 28), Vector3.new(0, 0.15, 0), "73563C", Enum.Material.WoodPlanks)
	for _, side in {-1, 1} do
		part(model, "Perimeter", Vector3.new(146, 6, 2), Vector3.new(0, 3, side * 72), "444C47", Enum.Material.Concrete)
		part(model, "Perimeter", Vector3.new(2, 6, 146), Vector3.new(side * 72, 3, 0), "444C47", Enum.Material.Concrete)
		part(model, "Bunker side", Vector3.new(2, 5, 28), Vector3.new(side * 18, 2.5, 0), "605744", Enum.Material.WoodPlanks)
		part(model, "Approach", Vector3.new(14, 0.16, 54), Vector3.new(0, 0.08, side * 41), "5F6050", Enum.Material.Ground)
		for _, wing in {-1, 1} do
			part(model, "Bunker front", Vector3.new(12, 5, 2), Vector3.new(wing * 12, 2.5, side * 14), "605744", Enum.Material.WoodPlanks)
			local lamp = part(model, "Door lamp", Vector3.new(1.2, 0.5, 1.2), Vector3.new(wing * 6.6, 5, side * 14), "FFD179", Enum.Material.Neon)
			local light = Instance.new("PointLight")
			light.Color = lamp.Color
			light.Range = 21
			light.Brightness = 2.4
			light.Parent = lamp
			part(model, "Supply crate", Vector3.new(4, 3, 4), Vector3.new(wing * 13, 1.8, side * 9), "86684B", Enum.Material.WoodPlanks)
			part(model, "Abandoned roadblock", Vector3.new(16, 3, 3), Vector3.new(wing * 38, 1.5, side * 31), "555B55", Enum.Material.Concrete)
		end
	end
	for x = -5, 5, 2 do
		part(model, "Road marking", Vector3.new(0.5, 0.05, 3), Vector3.new(0, 0.19, x * 10), "D2BB79")
	end

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Squad spawn"
	spawn.Size = Vector3.new(6, 0.3, 6)
	spawn.Position = Vector3.new(0, 0.5, 4)
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 2
	spawn.Material = Enum.Material.Metal
	spawn.Color = Color3.fromHex("526954")
	spawn.Parent = model

	local lighting = game:GetService("Lighting")
	lighting.ClockTime = 17
	lighting.Ambient = Color3.fromHex("676F83")
	lighting.OutdoorAmbient = Color3.fromHex("838C9F")
	return model
end

return Arena
