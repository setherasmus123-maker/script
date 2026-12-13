-- Aether Menu v3 | Universal Client-Side (Delta)
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")

local player = Players.LocalPlayer

-- ============ CONFIG ============
local WALK_SPEED = 16
local JUMP_POWER = 50

-- ============ STATE ============
local states = {
    ClickTeleport = false,
    FPSBoost = false,
    Fly = false,
    Fullbright = false,
    InfiniteJump = false,
    JumpPower = false,
    NoFog = false,
    Noclip = false,
    SpeedHack = false,
}
local flying = false
local flyVel, flyGyro, flyConn
local flySpeed, walkSpeedMult = 50, 2

-- ============ CORE FUNCTIONS ============
local function getChar()
    return player.Character or player.CharacterAdded:Wait()
end
local function getHRP()
    local char = getChar()
    return char:FindFirstChild("HumanoidRootPart"), char:FindFirstChildOfClass("Humanoid")
end

-- Fly
local function startFly()
    local hrp = getHRP()
    if not hrp or flyVel then return end
    flying = true
    flyVel = Instance.new("BodyVelocity")
    flyVel.MaxForce = Vector3.new(1e9, 1e9, 1e9)
    flyVel.Velocity = Vector3.zero
    flyVel.Parent = hrp
    flyGyro = Instance.new("BodyGyro")
    flyGyro.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
    flyGyro.P = 9e4
    flyGyro.Parent = hrp
    flyConn = RunService.RenderStepped:Connect(function()
        if not flying or not flyVel or not flyVel.Parent then
            if flyConn then flyConn:Disconnect() end
            return
        end
        local cam = workspace.CurrentCamera.CFrame
        local dir = Vector3.zero
        if UIS:IsKeyDown(Enum.KeyCode.W) then dir += cam.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.S) then dir -= cam.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.A) then dir -= cam.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.D) then dir += cam.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.new(0,1,0) end
        if UIS:IsKeyDown(Enum.KeyCode.LeftShift) then dir -= Vector3.new(0,1,0) end
        if dir.Magnitude > 0 then
            flyVel.Velocity = dir.Unit * flySpeed
        else
            flyVel.Velocity = Vector3.zero
        end
        flyGyro.CFrame = CFrame.new(hrp.Position, hrp.Position + cam.LookVector)
    end)
end

local function stopFly()
    flying = false
    if flyConn then flyConn:Disconnect() flyConn = nil end
    if flyVel then flyVel:Destroy() flyVel = nil end
    if flyGyro then flyGyro:Destroy() flyGyro = nil end
end

-- Noclip
RunService.Stepped:Connect(function()
    if states.Noclip then
        local char = player.Character
        if char then
            for _, p in pairs(char:GetDescendants()) do
                if p:IsA("BasePart") then p.CanCollide = false end
            end
        end
    end
end)

-- Infinite Jump
UIS.JumpRequest:Connect(function()
    if states.InfiniteJump then
        local char = player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
    end
end)

-- Click Teleport
local mouse = player:GetMouse()
mouse.Button1Down:Connect(function()
    if states.ClickTeleport and mouse.Hit then
        local hrp = getHRP()
        if hrp then hrp.CFrame = CFrame.new(mouse.Hit.Position + Vector3.new(0, 5, 0)) end
    end
end)

-- Fullbright / No Fog / FPS Boost
local origLighting = {
    Brightness = Lighting.Brightness,
    Ambient = Lighting.Ambient,
    OutdoorAmbient = Lighting.OutdoorAmbient,
    FogEnd = Lighting.FogEnd,
    FogStart = Lighting.FogStart,
    GlobalShadows = Lighting.GlobalShadows,
}
local fbLight = Instance.new("Light")
fbLight.Name = "AetherFullbright"
fbLight.Brightness = 1
fbLight.Range = 100

local function applyVisuals()
    if states.Fullbright then
        Lighting.Brightness = 3
        Lighting.Ambient = Color3.fromRGB(180, 180, 180)
        Lighting.OutdoorAmbient = Color3.fromRGB(180, 180, 180)
        Lighting.GlobalShadows = false
    else
        Lighting.Brightness = origLighting.Brightness
        Lighting.Ambient = origLighting.Ambient
        Lighting.OutdoorAmbient = origLighting.OutdoorAmbient
        Lighting.GlobalShadows = origLighting.GlobalShadows
    end
    if states.NoFog then
        Lighting.FogEnd = 1e9
        Lighting.FogStart = 1e9
    else
        Lighting.FogEnd = origLighting.FogEnd
        Lighting.FogStart = origLighting.FogStart
    end
end

local fpsConn
local function setFPSBoost(on)
    local char = player.Character
    if on then
        Lighting.GlobalShadows = false
        for _, d in pairs(workspace:GetDescendants()) do
            if d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Smoke") or d:IsA("Fire") or d:IsA("Sparkles") then
                d.Enabled = false
            end
        end
        fpsConn = workspace.DescendantAdded:Connect(function(d)
            if d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Smoke") or d:IsA("Fire") or d:IsA("Sparkles") then
                d.Enabled = false
            end
        end)
        -- hide grass detail meshes locally
        for _, d in pairs(workspace:GetDescendants()) do
            if d:IsA("Decal") and d.Texture == "rbxasset://textures/Grass.png" then d.Transparency = 1 end
        end
    else
        if fpsConn then fpsConn:Disconnect() fpsConn = nil end
        -- note: disabled particles won't re-enable until they respawn; rejoin to fully reset
    end
    applyVisuals()
end

-- Respawn reapplier
player.CharacterAdded:Connect(function(char)
    task.wait(0.5)
    local hum = char:WaitForChild("Humanoid", 5)
    if not hum then return end
    if states.SpeedHack then hum.WalkSpeed = WALK_SPEED * walkSpeedMult end
    if states.JumpPower then hum.UseJumpPower = true; hum.JumpPower = JUMP_POWER * 2 end
    if states.Fly and flying then stopFly() startFly() end
end)

-- ============ GUI ============
local parent = (gethui and gethui()) or game:GetService("CoreGui")
local gui = Instance.new("ScreenGui")
gui.Name = "AetherMenu"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = parent

local frame = Instance.new("Frame", gui)
frame.Size = UDim2.new(0, 280, 0, 480)
frame.Position = UDim2.new(0.05, 0, 0.15, 0)
frame.BackgroundColor3 = Color3.fromRGB(10, 12, 24)
frame.BackgroundTransparency = 0.15
frame.BorderSizePixel = 0
frame.Active = true
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 12)
local stroke = Instance.new("UIStroke", frame)
stroke.Color = Color3.fromRGB(0, 255, 200)
stroke.Thickness = 1.5

local title = Instance.new("TextLabel", frame)
title.Size = UDim2.new(1, 0, 0, 40)
title.BackgroundTransparency = 1
title.Text = "AETHER MENU"
title.TextColor3 = Color3.fromRGB(0, 255, 200)
title.Font = Enum.Font.GothamBold
title.TextSize = 18

local closeBtn = Instance.new("TextButton", frame)
closeBtn.Size = UDim2.new(0, 28, 0, 28)
closeBtn.Position = UDim2.new(1, -34, 0, 6)
closeBtn.Text = "X"
closeBtn.BackgroundColor3 = Color3.fromRGB(40, 10, 20)
closeBtn.TextColor3 = Color3.fromRGB(255, 80, 80)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 14
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(1, 0)

-- Draggable mini icon (hidden while menu open)
local icon = Instance.new("TextButton", gui)
icon.Size = UDim2.new(0, 44, 0, 44)
icon.Position = UDim2.new(0.9, 0, 0.5, 0)
icon.Text = "A"
icon.TextSize = 22
icon.BackgroundColor3 = Color3.fromRGB(10, 12, 24)
icon.TextColor3 = Color3.fromRGB(0, 255, 200)
icon.Visible = false
Instance.new("UICorner", icon).CornerRadius = UDim.new(1, 0)
local istroke = Instance.new("UIStroke", icon)
istroke.Color = Color3.fromRGB(0, 255, 200)

local iconDragging = false
icon.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        iconDragging = true
    end
end)
UIS.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        iconDragging = false
    end
end)
UIS.InputChanged:Connect(function(i)
    if iconDragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
        icon.Position = UDim2.new(0, icon.AbsolutePosition.X + i.Delta.X, 0, icon.AbsolutePosition.Y + i.Delta.Y)
    end
end)

closeBtn.MouseButton1Click:Connect(function()
    frame.Visible = false
    icon.Visible = true
end)
icon.MouseButton1Click:Connect(function()
    if iconDragging then return end
    frame.Visible = true
    icon.Visible = false
end)

-- ============ SCROLLING CONTAINER ============
local container = Instance.new("ScrollingFrame", frame)
container.Position = UDim2.new(0, 12, 0, 45)
container.Size = UDim2.new(1, -24, 1, -57)
container.BackgroundTransparency = 1
container.BorderSizePixel = 0
container.ScrollBarThickness = 4
container.CanvasSize = UDim2.new(0, 0, 0, 0)
container.AutomaticCanvasSize = Enum.AutomaticSize.Y
local list = Instance.new("UIListLayout", container)
list.Padding = UDim.new(0, 8)

-- ============ HELPERS ============
local function makeRow(height)
    local row = Instance.new("Frame", container)
    row.Size = UDim2.new(1, 0, 0, height or 36)
    row.BackgroundColor3 = Color3.fromRGB(20, 24, 44)
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)
    return row
end

local function makeLabel(row, text)
    local label = Instance.new("TextLabel", row)
    label.Size = UDim2.new(1, -60, 1, 0)
    label.Position = UDim2.new(0, 10, 0, 0)
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = Color3.fromRGB(230, 240, 255)
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Font = Enum.Font.Gotham
    label.TextSize = 14
    return label
end

local function makeToggle(row, callback)
    local toggle = Instance.new("TextButton", row)
    toggle.Size = UDim2.new(0, 44, 0, 22)
    toggle.Position = UDim2.new(1, -52, 0.5, -11)
    toggle.Text = "OFF"
    toggle.TextSize = 11
    toggle.Font = Enum.Font.GothamBold
    toggle.TextColor3 = Color3.fromRGB(255, 255, 255)
    toggle.BackgroundColor3 = Color3.fromRGB(200, 40, 40)
    Instance.new("UICorner", toggle).CornerRadius = UDim.new(1, 0)
    local isOn = false
    toggle.MouseButton1Click:Connect(function()
        isOn = not isOn
        toggle.BackgroundColor3 = isOn and Color3.fromRGB(40, 200, 90) or Color3.fromRGB(200, 40, 40)
        toggle.Text = isOn and "ON" or "OFF"
        callback(isOn)
    end)
    return toggle
end

local function makeSlider(row, labelText, min, max, default, callback, suffix)
    local label = makeLabel(row, labelText)
    label.Size = UDim2.new(1, -10, 0, 16)
    label.Text = labelText .. ": " .. tostring(default) .. (suffix or "")

    local track = Instance.new("TextButton", row) -- TextButton so touch works
    track.Size = UDim2.new(1, -20, 0, 10)
    track.Position = UDim2.new(0, 10, 1, -18)
    track.Text = ""
    track.BackgroundColor3 = Color3.fromRGB(40, 46, 80)
    track.AutoButtonColor = false
    Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

    local fill = Instance.new("Frame", track)
    fill.Size = UDim2.new((default - min) / (max - min), 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(0, 255, 200)
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

    local dragging = false
    local function setFromX(x)
        local rel = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
        fill.Size = UDim2.new(rel, 0, 1, 0)
        local val = math.floor(min + rel * (max - min))
        label.Text = labelText .. ": " .. tostring(val) .. (suffix or "")
        callback(val)
    end
    track.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            setFromX(i.Position.X)
        end
    end)
    track.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    UIS.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            setFromX(i.Position.X)
        end
    end)
end

-- ============ FEATURES (alphabetical) ============
local features = {
    {"Click Teleport", function(s) states.ClickTeleport = s end},
    {"FPS Boost", function(s)
        states.FPSBoost = s
        setFPSBoost(s)
    end},
    {"Fly", function(s) states.Fly = s; if s then startFly() else stopFly() end end},
    {"Fullbright", function(s)
        states.Fullbright = s
        applyVisuals()
    end},
    {"Infinite Jump", function(s) states.InfiniteJump = s end},
    {"Jump Power", function(s)
        states.JumpPower = s
        local char = player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum then
            hum.UseJumpPower = true
            hum.JumpPower = s and JUMP_POWER * 2 or 50
        end
    end},
    {"No Fog", function(s)
        states.NoFog = s
        applyVisuals()
    end},
    {"Noclip", function(s) states.Noclip = s end},
    {"Speed Hack", function(s)
        states.SpeedHack = s
        local char = player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum then hum.WalkSpeed = s and WALK_SPEED * walkSpeedMult or WALK_SPEED end
    end},
}

for _, feat in ipairs(features) do
    local row = makeRow(36)
    makeLabel(row, feat[1])
    makeToggle(row, feat[2])
end

-- Sliders (below the toggles)
local flyRow = makeRow(50)
makeSlider(flyRow, "Fly Speed", 10, 300, 50, function(v) flySpeed = v end, " spd")

local spdRow = makeRow(50)
makeSlider(spdRow, "Speed Multiplier", 1, 10, 2, function(v)
    walkSpeedMult = v
    if states.SpeedHack then
        local char = player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum then hum.WalkSpeed = WALK_SPEED * v end
    end
end, "x")

print("[Aether] v3 Loaded OK")
game:GetService("StarterGui"):SetCore("SendNotification", {
    Title = "Aether Menu v3", Text = "Loaded successfully!", Duration = 4
})
