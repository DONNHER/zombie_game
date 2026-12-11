local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

Players.CharacterAutoLoads = false
local arena = require(script.Parent.Arena).build()
local enemies = Instance.new("Folder")
enemies.Name = "Infected"
enemies.Parent = workspace

local state = Instance.new("Folder")
state.Name = "RangerRound"
state:SetAttribute("Wave", 0)
state:SetAttribute("Hostiles", 0)
state:SetAttribute("Status", "Waiting for players")
local fire = Instance.new("RemoteEvent")
fire.Name = "Fire"
fire.Parent = state
state.Parent = ReplicatedStorage

local waves = {
	{count = 6, hp = 42, speed = 8, damage = 7},
	{count = 9, hp = 52, speed = 9, damage = 8},
	{count = 12, hp = 62, speed = 10, damage = 9},
}
local infected = {}
local lastShot = {}
local entrants = {}
local roundActive = false
local roundId = 0

local function alive(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and humanoid and humanoid.Health > 0 then
		return root, humanoid
	end
end

local function countHostiles()
	local count = 0
	for _ in infected do
		count += 1
	end
	state:SetAttribute("Hostiles", count)
	return count
end

local function zombiePiece(model, name, size, offset, color)
	local piece = Instance.new("Part")
	piece.Name = name
	piece.Size = size
	piece.Position = offset
	piece.Color = Color3.fromHex(color)
	piece.Anchored = true
	piece.CanCollide = false
	piece.CanTouch = false
	piece.CanQuery = false
	piece.Parent = model
	return piece
end

local function spawnZombie(definition, slot, count, chief)
	local scale = chief and 1.65 or 1
	local model = Instance.new("Model")
	model.Name = chief and "Chief Rotjaw" or "Walker"
	model.PrimaryPart = zombiePiece(model, "Torso", Vector3.new(2.2, 2.5, 1.25) * scale, Vector3.zero, chief and "633D75" or "483F37")
	zombiePiece(model, "Head", Vector3.new(1.45, 1.35, 1.35) * scale, Vector3.new(0, 1.85, -0.12) * scale, "899661")
	for _, side in {-1, 1} do
		zombiePiece(model, "Arm", Vector3.new(0.7, 0.7, 2.45) * scale, Vector3.new(side * 1.35, 0.45, -1.05) * scale, "788654")
		zombiePiece(model, "Leg", Vector3.new(0.85, 1.6, 0.95) * scale, Vector3.new(side * 0.6, -1.95, 0) * scale, "353632")
		zombiePiece(model, "Eye", Vector3.new(0.19, 0.17, 0.1) * scale, Vector3.new(side * 0.29, 1.95, -0.81) * scale, "ECAF55")
	end
	local theta = 2 * math.pi * (slot - 1) / count
	local position = Vector3.new(math.cos(theta) * 64, 2.8 * scale, math.sin(theta) * 64)
	model:PivotTo(CFrame.new(position))
	model.Parent = enemies
	infected[model] = {
		hp = chief and 250 or definition.hp,
		speed = chief and 7 or definition.speed,
		damage = chief and 15 or definition.damage,
		reach = chief and 5 or 3.6,
		attackAt = 0,
	}
	countHostiles()
end

local walls = RaycastParams.new()
walls.FilterType = Enum.RaycastFilterType.Include
walls.FilterDescendantsInstances = {arena}

local function availableTargets()
	local targets = {}
	for player in entrants do
		local root, humanoid = alive(player)
		if root then
			table.insert(targets, {root = root, humanoid = humanoid})
		end
	end
	return targets
end

local function moveInfected(targets, dt)
	for model, zombie in infected do
		local origin = model:GetPivot().Position
		local target, closest
		for _, player in targets do
			local distance = (player.root.Position - origin).Magnitude
			if not closest or distance < closest then
				target, closest = player, distance
			end
		end
		if not target then
			return
		end
		local goal = Vector3.new(target.root.Position.X, origin.Y, target.root.Position.Z)
		local offset = goal - origin
		local blocked = workspace:Raycast(origin, offset, walls)
		if blocked then
			-- Follow the side of obstructions until the direct route opens.
			local tangent = Vector3.yAxis:Cross(blocked.Normal)
			local left = offset:Dot(tangent) >= 0
			if zombie.obstacle ~= blocked.Instance then
				zombie.obstacle = blocked.Instance
				zombie.tangentSign = left and 1 or -1
			end
			local along = tangent * zombie.tangentSign
			-- Keep approaching a distant obstruction before sliding along it.
			if blocked.Distance < 3 then
				offset = along + blocked.Normal * 0.08
			end
		else
			zombie.obstacle = nil
		end
		if closest <= zombie.reach and not blocked then
			if os.clock() >= zombie.attackAt then
				zombie.attackAt = os.clock() + 1.05
				target.humanoid:TakeDamage(zombie.damage)
			end
		elseif offset.Magnitude > 0.1 then
			local direction = offset.Unit
			local step = direction * math.min(offset.Magnitude, zombie.speed * dt)
			if not workspace:Raycast(origin, step + direction * 1.15, walls) then
				model:PivotTo(CFrame.lookAt(origin + step, origin + step + direction))
			end
		end
	end
end

fire.OnServerEvent:Connect(function(player)
	if not roundActive or not entrants[player] then
		return
	end
	local now = os.clock()
	if now - (lastShot[player] or -1) < 0.23 then
		return
	end
	local root = alive(player)
	if not root then
		return
	end
	lastShot[player] = now
	local selected, closest = nil, 64
	for model in infected do
		local offset = model:GetPivot().Position - root.Position
		if offset.Magnitude < closest and not workspace:Raycast(root.Position, offset, walls) then
			selected, closest = model, offset.Magnitude
		end
	end
	if not selected then
		return
	end

	local spot = selected:GetPivot().Position
	local tracer = Instance.new("Part")
	tracer.Name = "Pistol tracer"
	tracer.Size = Vector3.new(0.11, 0.11, closest)
	tracer.CFrame = CFrame.lookAt(root.Position:Lerp(spot, 0.5), spot)
	tracer.Anchored = true
	tracer.CanCollide = false
	tracer.CanQuery = false
	tracer.CanTouch = false
	tracer.Material = Enum.Material.Neon
	tracer.Color = Color3.fromHex("FFC65E")
	tracer.Parent = workspace
	Debris:AddItem(tracer, 0.085)

	local zombie = infected[selected]
	zombie.hp -= 25
	if zombie.hp <= 0 then
		infected[selected] = nil
		selected:Destroy()
		player:SetAttribute("Coins", (player:GetAttribute("Coins") or 0) + 3)
		countHostiles()
	end
end)

Players.PlayerRemoving:Connect(function(player)
	entrants[player] = nil
	lastShot[player] = nil
end)

local function spawnSquad()
	roundId += 1
	local id = roundId
	table.clear(entrants)
	for _, player in Players:GetPlayers() do
		entrants[player] = id
		player:SetAttribute("Coins", 0)
		task.spawn(function()
			local ok, err = pcall(player.LoadCharacterAsync, player)
			if not ok and entrants[player] == id then
				entrants[player] = nil
				warn(err)
			end
		end)
	end
end

while true do
	state:SetAttribute("Wave", 0)
	state:SetAttribute("Status", "Waiting for players")
	if #Players:GetPlayers() == 0 then
		Players.PlayerAdded:Wait()
	end
	state:SetAttribute("Status", "Squad assembling")
	task.wait(6)
	spawnSquad()
	local win = true
	for wave, definition in waves do
		state:SetAttribute("Wave", wave)
		for seconds = (wave == 1 and 8 or 5), 1, -1 do
			state:SetAttribute("Status", string.format("Prepare  %ds", seconds))
			task.wait(1)
		end
		if #availableTargets() == 0 then
			win = false
			break
		end
		state:SetAttribute("Status", wave == #waves and "Chief Rotjaw is here" or "Defend the bunker")
		local count = definition.count + math.max(0, #availableTargets() - 1) * 2
		for slot = 1, count do
			spawnZombie(definition, slot, count, wave == #waves and slot == count)
		end
		roundActive = true
		while next(infected) do
			local dt = task.wait(0.08)
			local targets = availableTargets()
			if #targets == 0 then
				win = false
				break
			end
			moveInfected(targets, math.min(dt, 0.15))
		end
		roundActive = false
		if not win then
			break
		end
	end
	roundId += 1
	table.clear(infected)
	enemies:ClearAllChildren()
	countHostiles()
	state:SetAttribute("Status", win and "Bunker secured  ·  New round soon" or "Squad overrun  ·  New round soon")
	task.wait(7)
end
