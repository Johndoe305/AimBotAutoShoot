--// AUTO SHOT LOBO — Multi-Crossbow v2.0
-- Funciona com: DefaultCrossbow, TwinstringStriker, SilverwarpBow, SavageBow,
-- MysticArbalest, MilitaryGradeCrossbow, ExquisiteCrossbow, ExperimentalCrossbow,
-- EvilEnderCrossbow, DoomcasterCrossbow

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer

local CONFIG = {
    TAG_LOBO = "WolfTag",
    PARTE_ALVO = "HumanoidRootPart",
    DISTANCIA_MAX = 500,
    INTERVALO_TIRO = 0.35,
    FOV_TIRO = 19,
    
    ARMAS = {
        "DefaultCrossbow",
        "TwinstringStriker",
        "SilverwarpBow",
        "SavageBow",
        "MysticArbalest",
        "MilitaryGradeCrossbow",
        "ExquisiteCrossbow",
        "ExperimentalCrossbow",
        "EvilEnderCrossbow",
        "DoomcasterCrossbow"
    }
}

--// ============================================
--// INTERFACE COM ESPAÇO PARA ARRASTAR
--// ============================================

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "AutoShotLobo"
screenGui.Parent = CoreGui
screenGui.ResetOnSpawn = false

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 200, 0, 80)
frame.Position = UDim2.new(0, 20, 0, 140)
frame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
frame.BackgroundTransparency = 0
frame.BorderSizePixel = 0
frame.Parent = screenGui
frame.Active = true
frame.Draggable = true

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = frame

-- TÍTULO (Área de arraste)
local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 24)
title.Position = UDim2.new(0, 0, 0, 0)
title.BackgroundTransparency = 1
title.TextColor3 = Color3.fromRGB(150, 150, 180)
title.Text = "Auto Aim"
title.Font = Enum.Font.GothamBold
title.TextSize = 13
title.Parent = frame

-- Botão Único
local toggleBtn = Instance.new("TextButton")
toggleBtn.Size = UDim2.new(0.85, 0, 0, 38)
toggleBtn.Position = UDim2.new(0.075, 0, 0.35, 0)
toggleBtn.BackgroundColor3 = Color3.fromRGB(80, 50, 180) -- Roxo (ATIVAR)
toggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
toggleBtn.Text = "▶ ATIVAR"
toggleBtn.Font = Enum.Font.GothamBold
toggleBtn.TextSize = 15
toggleBtn.BorderSizePixel = 0
toggleBtn.Parent = frame

local btnCorner = Instance.new("UICorner")
btnCorner.CornerRadius = UDim.new(0, 8)
btnCorner.Parent = toggleBtn

-- ============================================
-- LÓGICA
-- ============================================

local ativo = false
local connLoop = nil
local ultimoTiro = 0

local function getArmaEquipada()
    local character = LocalPlayer.Character
    local backpack = LocalPlayer:FindFirstChild("Backpack")
    
    if character then
        for _, nome in ipairs(CONFIG.ARMAS) do
            local arma = character:FindFirstChild(nome)
            if arma then return arma, nome end
        end
    end
    
    if backpack then
        for _, nome in ipairs(CONFIG.ARMAS) do
            local arma = backpack:FindFirstChild(nome)
            if arma then return arma, nome end
        end
    end
    
    return nil, nil
end

local function getWeaponEvent()
    local arma = getArmaEquipada()
    if not arma then return nil end
    return arma:FindFirstChild("WeaponEvent")
end

local function getLobosVivos()
    local lobos = {}
    local camera = Workspace.CurrentCamera
    
    for _, player in ipairs(Players:GetPlayers()) do
        if player == LocalPlayer then continue end
        
        local character = player.Character
        if not character then continue end
        
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        if not humanoid or humanoid.Health <= 0 then continue end
        
        local loboTag = character:FindFirstChild(CONFIG.TAG_LOBO, true)
        if not loboTag then continue end
        
        local alvo = character:FindFirstChild(CONFIG.PARTE_ALVO)
        if not alvo then continue end
        
        local distancia = (alvo.Position - camera.CFrame.Position).Magnitude
        if distancia > CONFIG.DISTANCIA_MAX then continue end
        
        table.insert(lobos, {
            player = player,
            character = character,
            alvo = alvo,
            distancia = distancia
        })
    end
    
    table.sort(lobos, function(a, b) return a.distancia < b.distancia end)
    return lobos
end

local function getLoboMaisProximoNaMira(lobos)
    local camera = Workspace.CurrentCamera
    local mouse = LocalPlayer:GetMouse()
    local centro = Vector2.new(mouse.X, mouse.Y)
    
    local melhor = nil
    local menorDistancia = CONFIG.FOV_TIRO
    
    for _, lobo in ipairs(lobos) do
        local pos, naTela = camera:WorldToViewportPoint(lobo.alvo.Position)
        if naTela then
            local distanciaTela = (Vector2.new(pos.X, pos.Y) - centro).Magnitude
            if distanciaTela < menorDistancia then
                menorDistancia = distanciaTela
                melhor = lobo
            end
        end
    end
    
    if not melhor and #lobos > 0 then return lobos[1] end
    return melhor
end

local function atirar(lobo)
    local weaponEvent = getWeaponEvent()
    if not weaponEvent then return false end
    
    local alvo = lobo.alvo
    local posicaoLocal = alvo.CFrame:PointToObjectSpace(alvo.Position)
    
    local ok, err = pcall(function()
        weaponEvent:FireServer("Fire", posicaoLocal, alvo)
    end)
    
    if not ok then
        warn("❌ Erro ao atirar: " .. tostring(err))
        return false
    end
    return true
end

local function atualizarMira(lobo)
    if not lobo then return end
    local camera = Workspace.CurrentCamera
    local alvo = lobo.alvo
    local novaCFrame = CFrame.new(camera.CFrame.Position, alvo.Position)
    camera.CFrame = camera.CFrame:Lerp(novaCFrame, 0.4)
end

local function loopAutoShot()
    if not ativo then return end
    
    local agora = tick()
    if agora - ultimoTiro < CONFIG.INTERVALO_TIRO then return end
    
    local lobos = getLobosVivos()
    local loboAlvo = getLoboMaisProximoNaMira(lobos)
    
    if loboAlvo then
        atualizarMira(loboAlvo)
        atirar(loboAlvo)
        ultimoTiro = agora
    end
end

-- ============================================
-- FUNÇÕES UI
-- ============================================

local function atualizarUI(estado)
    if estado then
        toggleBtn.Text = "⏹ DESATIVAR"
        toggleBtn.BackgroundColor3 = Color3.fromRGB(180, 40, 40) -- Vermelho
    else
        toggleBtn.Text = "▶ ATIVAR"
        toggleBtn.BackgroundColor3 = Color3.fromRGB(80, 50, 180) -- Roxo
    end
end

local function ativar()
    if ativo then return end
    
    local weaponEvent = getWeaponEvent()
    if not weaponEvent then
        warn("❌ Equipe uma crossbow primeiro!")
        return
    end
    
    ativo = true
    atualizarUI(true)
    
    if connLoop then connLoop:Disconnect() end
    connLoop = RunService.RenderStepped:Connect(loopAutoShot)
    
    print("✅ Auto Shot Lobo ativado!")
end

local function desativar()
    if not ativo then return end
    ativo = false
    
    atualizarUI(false)
    
    if connLoop then
        connLoop:Disconnect()
        connLoop = nil
    end
    
    print("⏹️ Auto Shot Lobo desativado!")
end

-- Evento do botão
toggleBtn.MouseButton1Click:Connect(function()
    if ativo then desativar() else ativar() end
end)

print("✅ Auto Shot Lobo carregado!")
