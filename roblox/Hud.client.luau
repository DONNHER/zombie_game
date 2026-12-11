local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local state = ReplicatedStorage:WaitForChild("RangerRound")
local fire = state:WaitForChild("Fire")
local gui = Instance.new("ScreenGui")
gui.Name = "RangerHUD"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Size = UDim2.new(0.88, 0, 0, 107)
panel.Position = UDim2.new(0.5, 0, 0, 12)
panel.AnchorPoint = Vector2.new(0.5, 0)
panel.BackgroundColor3 = Color3.fromHex("131B23")
panel.BackgroundTransparency = 0.08
panel.Parent = gui
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(425, 107)
limit.Parent = panel
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = panel
local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromHex("3E555C")
stroke.Parent = panel

local function label(offset, height, fontSize, color)
	local box = Instance.new("TextLabel")
	box.BackgroundTransparency = 1
	box.Size = UDim2.new(1, -18, 0, height)
	box.Position = UDim2.fromOffset(9, offset)
	box.Font = Enum.Font.GothamMedium
	box.TextSize = fontSize
	box.TextColor3 = Color3.fromHex(color)
	box.Parent = panel
	return box
end

local status = label(10, 23, 17, "FFE0A0")
local objective = label(35, 22, 15, "EBF3F6")
local stats = label(59, 20, 14, "A8D8BA")
local controls = label(80, 20, 12, "BACBD7")
controls.Text = "Hold Fire to aim at the nearest visible infected"

local humanoid
local healthChanged
local function updateHud()
	local wave = state:GetAttribute("Wave") or 0
	status.Text = state:GetAttribute("Status") or "Waiting for players"
	if wave > 0 and not humanoid and #Players:GetPlayers() > 0 then
		status.Text = "Waiting to deploy with the squad"
	end
	objective.Text = string.format("TIMBER WATCHPOST   ·   WAVE %d / 3   ·   INFECTED %d", wave, state:GetAttribute("Hostiles") or 0)
	stats.Text = string.format("HP  %d    ·    COINS  %d", humanoid and math.ceil(humanoid.Health) or 0, player:GetAttribute("Coins") or 0)
end

local function hookCharacter(character)
	if healthChanged then
		healthChanged:Disconnect()
	end
	humanoid = character:WaitForChild("Humanoid")
	healthChanged = humanoid.HealthChanged:Connect(updateHud)
	updateHud()
end

player.CharacterAdded:Connect(hookCharacter)
if player.Character then
	task.spawn(hookCharacter, player.Character)
end
player:GetAttributeChangedSignal("Coins"):Connect(updateHud)
for _, attribute in {"Status", "Wave", "Hostiles"} do
	state:GetAttributeChangedSignal(attribute):Connect(updateHud)
end
updateHud()

local firing = false
ContextActionService:BindAction("FirePistol", function(_, inputState)
	if inputState == Enum.UserInputState.Begin then
		firing = true
	elseif inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel then
		firing = false
	end
	return Enum.ContextActionResult.Sink
end, true, Enum.UserInputType.MouseButton1, Enum.KeyCode.F, Enum.KeyCode.ButtonR2)
ContextActionService:SetTitle("FirePistol", "Fire")
ContextActionService:SetPosition("FirePistol", UDim2.new(1, -115, 1, -180))

local nextShotAt = 0
local focus = Vector3.zero
RunService:BindToRenderStep("RangerCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then
		focus = focus:Lerp(root.Position, 1 - math.exp(-10 * dt))
	end
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 48
	camera.CFrame = CFrame.lookAt(focus + Vector3.new(0, 57, 39), focus)
	camera.Focus = CFrame.new(focus)
	local now = os.clock()
	if firing and now >= nextShotAt and humanoid and humanoid.Health > 0 then
		nextShotAt = now + 0.25
		fire:FireServer()
	end
end)
