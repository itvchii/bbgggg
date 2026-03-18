-- WHAT YOU LOOKING AT HZEGYHZEGHGZEHZEGHZEGHYEGFEZ$

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer

local ScriptEnabled = false
local originalSizes = {}
local auraConnection = nil
local antiRagdollConnection = nil
local antiFlingConnection = nil
local lastAttackTime = 0
local isMinimized = false

local targetPlayerNames = ""
local headSitPlayerNames = ""
local friendPlayerNames = ""
local targetList = {}
local headSitTargetList = {}
local friendList = {}

local attacksPerSecond = 3000
local attackCooldown = 0 / attacksPerSecond
local attackRange = 250

local HitRemote = game:GetService("ReplicatedStorage")
    :WaitForChild("Packages")
    :WaitForChild("Knit")
    :WaitForChild("Services")
    :WaitForChild("CombatService")
    :WaitForChild("RF")
    :WaitForChild("Hit")

local function updateTargetList()
    targetList = {}
    if targetPlayerNames == "" then return end
    for name in targetPlayerNames:gmatch("%S+") do
        local t = name:lower()
        if t ~= "" then targetList[t] = true end
    end
end

local function updateHeadSitTargetList()
    headSitTargetList = {}
    if headSitPlayerNames == "" then return end
    for name in headSitPlayerNames:gmatch("%S+") do
        local t = name:lower()
        if t ~= "" then headSitTargetList[t] = true end
    end
end

local function updateFriendList()
    friendList = {}
    if friendPlayerNames == "" then return end
    for name in friendPlayerNames:gmatch("%S+") do
        local t = name:lower()
        if t ~= "" then friendList[t] = true end
    end
end

local function nameMatchesTerm(pName, pDisplayName, term)
    local nl = pName:lower()
    local dl = pDisplayName:lower()
    if nl == term or dl == term then return true end
    local exactExists = false
    for _, p in pairs(Players:GetPlayers()) do
        if p.Name:lower() == term or p.DisplayName:lower() == term then
            exactExists = true
            break
        end
    end
    if exactExists then return false end
    return nl:sub(1, #term) == term or dl:sub(1, #term) == term
end

local function nameMatchesList(pName, pDisplayName, list)
    for term in pairs(list) do
        if nameMatchesTerm(pName, pDisplayName, term) then
            return true
        end
    end
    return false
end

local function setupAntiFling()
    if antiFlingConnection then antiFlingConnection:Disconnect() end
    antiFlingConnection = RunService.Heartbeat:Connect(function()
        if not player.Character then return end
        local hrp = player.Character:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        local vel = hrp.Velocity
        local spd = vel.Magnitude
        if spd > 100 then
            hrp.Velocity = vel * 0.8
            hrp.Velocity = hrp.Velocity + (-vel.Unit * math.min(spd * 0.5, 200))
        end
        if hrp.AssemblyAngularVelocity.Magnitude > 20 then
            hrp.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
        end
    end)
end

local function setupAntiRagdoll()
    if antiRagdollConnection then antiRagdollConnection:Disconnect() end
    antiRagdollConnection = RunService.Heartbeat:Connect(function()
        if not player.Character then return end
        local hum = player.Character:FindFirstChildOfClass("Humanoid")
        if not hum then return end
        if hum:GetState() == Enum.HumanoidStateType.FallingDown or
           hum:GetState() == Enum.HumanoidStateType.Ragdoll then
            hum:ChangeState(Enum.HumanoidStateType.Running)
        end
        if hum.Health <= 0 then hum.Health = 1 end
    end)
end

local function ensureCharacterSafety()
    if not player.Character then return end
    local hum = player.Character:FindFirstChildOfClass("Humanoid")
    if hum then
        if hum.Health <= 0 then hum.Health = 100 end
        hum.AutoRotate = true
        hum.AutoJumpEnabled = true
        if hum.WalkSpeed < 16 then hum.WalkSpeed = 16 end
    end
end

local function isPlayerTarget(p)
    if p == player then return false end
    if nameMatchesList(p.Name, p.DisplayName, friendList) then return false end
    if targetPlayerNames == "" then return true end
    return nameMatchesList(p.Name, p.DisplayName, targetList)
end

local function getHeadSitTarget()
    if headSitPlayerNames == "" then return nil end
    for _, p in pairs(Players:GetPlayers()) do
        if p == player then continue end
        if nameMatchesList(p.Name, p.DisplayName, friendList) then continue end
        if nameMatchesList(p.Name, p.DisplayName, headSitTargetList) then return p end
    end
    return nil
end

local FULL_W = 165
local FULL_H = 238
local MINI_H = 30

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "KillAuraGUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, FULL_W, 0, FULL_H)
MainFrame.Position = UDim2.new(0.5, -(FULL_W/2), 0.5, -(FULL_H/2))
MainFrame.BackgroundColor3 = Color3.fromRGB(14, 14, 14)
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = true
MainFrame.Parent = ScreenGui

local MFC = Instance.new("UICorner")
MFC.CornerRadius = UDim.new(0, 12)
MFC.Parent = MainFrame

local RainbowStroke = Instance.new("UIStroke")
RainbowStroke.Thickness = 2.5
RainbowStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
RainbowStroke.Color = Color3.fromRGB(255, 0, 0)
RainbowStroke.Parent = MainFrame

local rainbowHue = 0
RunService.Heartbeat:Connect(function(dt)
    rainbowHue = (rainbowHue + dt * 0.6) % 1
    RainbowStroke.Color = Color3.fromHSV(rainbowHue, 1, 1)
end)

local TitleLabel = Instance.new("TextLabel")
TitleLabel.Size = UDim2.new(1, -30, 0, MINI_H)
TitleLabel.Position = UDim2.new(0, 4, 0, 0)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Text = "🌹 🌹 🌹 🌹 🌹 🌹"
TitleLabel.TextColor3 = Color3.fromRGB(230, 230, 230)
TitleLabel.Font = Enum.Font.GothamBold
TitleLabel.TextSize = 12
TitleLabel.Parent = MainFrame

local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.new(0, 22, 0, 22)
MinBtn.Position = UDim2.new(1, -26, 0, 4)
MinBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
MinBtn.Text = "−"
MinBtn.TextColor3 = Color3.fromRGB(200, 200, 200)
MinBtn.Font = Enum.Font.GothamBold
MinBtn.TextSize = 15
MinBtn.BorderSizePixel = 0
MinBtn.ZIndex = 5
MinBtn.Parent = MainFrame
Instance.new("UICorner", MinBtn).CornerRadius = UDim.new(0, 6)

MinBtn.MouseButton1Click:Connect(function()
    isMinimized = not isMinimized
    MinBtn.Text = isMinimized and "+" or "−"
    TweenService:Create(
        MainFrame,
        TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        { Size = UDim2.new(0, FULL_W, 0, isMinimized and MINI_H or FULL_H) }
    ):Play()
end)

local dragging, dragInput, dragStart, startPos
TitleLabel.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or
       input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = MainFrame.Position
    end
end)
TitleLabel.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or
       input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and input == dragInput then
        local d = input.Position - dragStart
        MainFrame.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + d.X,
            startPos.Y.Scale, startPos.Y.Offset + d.Y
        )
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or
       input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

local Divider = Instance.new("Frame")
Divider.Size = UDim2.new(0.88, 0, 0, 1)
Divider.Position = UDim2.new(0.06, 0, 0, 31)
Divider.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
Divider.BorderSizePixel = 0
Divider.Parent = MainFrame

local ToggleBtn = Instance.new("TextButton")
ToggleBtn.Size = UDim2.new(0.88, 0, 0, 28)
ToggleBtn.Position = UDim2.new(0.06, 0, 0, 37)
ToggleBtn.BackgroundColor3 = Color3.fromRGB(28, 28, 28)
ToggleBtn.Text = "Killaura: OFF"
ToggleBtn.TextColor3 = Color3.fromRGB(255, 75, 75)
ToggleBtn.Font = Enum.Font.GothamBold
ToggleBtn.TextSize = 13
ToggleBtn.BorderSizePixel = 0
ToggleBtn.Parent = MainFrame
local TBC = Instance.new("UICorner"); TBC.CornerRadius = UDim.new(0, 8); TBC.Parent = ToggleBtn
local TBS = Instance.new("UIStroke"); TBS.Color = Color3.fromRGB(55, 55, 55); TBS.Thickness = 1.5; TBS.Parent = ToggleBtn

local function MakeSection(labelText, placeholder, yOffset, callback)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0.88, 0, 0, 13)
    lbl.Position = UDim2.new(0.06, 0, 0, yOffset)
    lbl.BackgroundTransparency = 1
    lbl.Text = labelText
    lbl.TextColor3 = Color3.fromRGB(170, 170, 170)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 10
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = MainFrame

    local cont = Instance.new("Frame")
    cont.Size = UDim2.new(0.88, 0, 0, 35)
    cont.Position = UDim2.new(0.06, 0, 0, yOffset + 14)
    cont.BackgroundColor3 = Color3.fromRGB(22, 22, 22)
    cont.BorderSizePixel = 0
    cont.Parent = MainFrame
    Instance.new("UICorner", cont).CornerRadius = UDim.new(0, 7)
    local cs = Instance.new("UIStroke", cont)
    cs.Color = Color3.fromRGB(50, 50, 50)
    cs.Thickness = 1

    local box = Instance.new("TextBox")
    box.Size = UDim2.new(1, -8, 1, -6)
    box.Position = UDim2.new(0, 4, 0, 3)
    box.BackgroundTransparency = 1
    box.Text = ""
    box.PlaceholderText = placeholder
    box.PlaceholderColor3 = Color3.fromRGB(90, 90, 110)
    box.TextColor3 = Color3.fromRGB(210, 210, 210)
    box.Font = Enum.Font.Gotham
    box.TextSize = 10
    box.TextXAlignment = Enum.TextXAlignment.Left
    box.TextYAlignment = Enum.TextYAlignment.Top
    box.ClearTextOnFocus = false
    box.MultiLine = true
    box.TextWrapped = true
    box.BorderSizePixel = 0
    box.Parent = cont

    box.FocusLost:Connect(function()
        if callback then callback(box.Text) end
    end)

    return box
end

local HeadSitBox = MakeSection("HeadSit Target:", "hygzefehgzehzgez name2", 71, function(txt)
    headSitPlayerNames = txt
    updateHeadSitTargetList()
end)

local TargetsBox = MakeSection("Targets:", "name1 name2", 125, function(txt)
    targetPlayerNames = txt
    updateTargetList()
end)

local FriendsBox = MakeSection("Friends:", "name1 name2", 179, function(txt)
    friendPlayerNames = txt
    updateFriendList()
end)

player:WaitForChild("PlayerGui")
ScreenGui.Parent = player.PlayerGui

local function toggleScript()
    ScriptEnabled = not ScriptEnabled

    if ScriptEnabled then
        ToggleBtn.Text = "Killaura: ON"
        ToggleBtn.TextColor3 = Color3.fromRGB(80, 255, 80)
        ToggleBtn.BackgroundColor3 = Color3.fromRGB(18, 45, 18)
        TBS.Color = Color3.fromRGB(60, 120, 60)

        setupAntiRagdoll()
        setupAntiFling()
        ensureCharacterSafety()

        for _, p in pairs(Players:GetPlayers()) do
            if p ~= player and p.Character and isPlayerTarget(p) then
                local hrp = p.Character:FindFirstChild("HumanoidRootPart")
                if hrp then
                    originalSizes[hrp] = hrp.Size
                    hrp.Size = Vector3.new(40, 40, 40)
                end
            end
        end

        auraConnection = RunService.Heartbeat:Connect(function()
            if not ScriptEnabled then return end
            if not player.Character or not player.Character:FindFirstChild("HumanoidRootPart") then return end

            local now = tick()
            if now - lastAttackTime < attackCooldown then return end

            local myHRP = player.Character.HumanoidRootPart

            local headTarget = getHeadSitTarget()
            if headTarget and headTarget.Character then
                local head = headTarget.Character:FindFirstChild("Head")
                if head and (head.Position - myHRP.Position).Magnitude <= attackRange then
                    myHRP.CFrame = CFrame.new(head.Position + Vector3.new(0, 3, 0))
                end
            end

            if targetPlayerNames ~= "" then
                for _, p in pairs(Players:GetPlayers()) do
                    if not isPlayerTarget(p) then continue end
                    if not p.Character then continue end
                    local hum = p.Character:FindFirstChild("Humanoid")
                    local hrp = p.Character:FindFirstChild("HumanoidRootPart")
                    if hum and hrp and hum.Health > 0 then
                        if (hrp.Position - myHRP.Position).Magnitude <= attackRange then
                            pcall(function()
                                HitRemote:InvokeServer(
                                    hum,
                                    vector.create(myHRP.Position.X, myHRP.Position.Y, myHRP.Position.Z)
                                )
                            end)
                        end
                    end
                end
                lastAttackTime = now
            else
                local closest, closestDist = nil, attackRange
                for _, p in pairs(Players:GetPlayers()) do
                    if not isPlayerTarget(p) then continue end
                    if not p.Character then continue end
                    local hum = p.Character:FindFirstChild("Humanoid")
                    local hrp = p.Character:FindFirstChild("HumanoidRootPart")
                    if hum and hrp and hum.Health > 0 then
                        local dist = (hrp.Position - myHRP.Position).Magnitude
                        if dist <= attackRange and dist < closestDist then
                            closestDist = dist
                            closest = p
                        end
                    end
                end
                if closest and closest.Character then
                    local hum = closest.Character:FindFirstChild("Humanoid")
                    if hum then
                        pcall(function()
                            HitRemote:InvokeServer(
                                hum,
                                vector.create(myHRP.Position.X, myHRP.Position.Y, myHRP.Position.Z)
                            )
                        end)
                    end
                end
                lastAttackTime = now
            end

            ensureCharacterSafety()
        end)

    else
        ToggleBtn.Text = "Killaura: OFF"
        ToggleBtn.TextColor3 = Color3.fromRGB(255, 75, 75)
        ToggleBtn.BackgroundColor3 = Color3.fromRGB(28, 28, 28)
        TBS.Color = Color3.fromRGB(55, 55, 55)

        if auraConnection then auraConnection:Disconnect() end
        if antiRagdollConnection then antiRagdollConnection:Disconnect() end
        if antiFlingConnection then antiFlingConnection:Disconnect() end

        for hrp, oldSize in pairs(originalSizes) do
            if hrp and hrp.Parent then hrp.Size = oldSize end
        end
        originalSizes = {}
        lastAttackTime = 0
    end
end

ToggleBtn.MouseButton1Click:Connect(toggleScript)

ScreenGui.Destroying:Connect(function()
    if auraConnection then auraConnection:Disconnect() end
    if antiRagdollConnection then antiRagdollConnection:Disconnect() end
    if antiFlingConnection then antiFlingConnection:Disconnect() end
end)

updateTargetList()
updateHeadSitTargetList()
updateFriendList()

print("AHAHAHAHAH")
