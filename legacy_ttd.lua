-- Legacy TTD wrapper: adds working Auto Skip + Cursor/Settings fix + 240 FPS alongside Kero Legacy Hub
if not game:IsLoaded() then game.Loaded:Wait() end

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local P = Players.LocalPlayer
while not P do task.wait(0.1); P = Players.LocalPlayer end

do
    local setCap = setfpscap or set_fps_cap or setfps
    if type(setCap) == "function" then pcall(setCap, 240) end
end

local ENV = (type(getgenv) == "function" and getgenv()) or _G
if ENV.__LegacyTTDFix and type(ENV.__LegacyTTDFix.Destroy) == "function" then
    pcall(ENV.__LegacyTTDFix.Destroy)
end

local Fix = {
    Running = true,
    AutoSkip = true,
    LastSkipAt = 0,
}
ENV.__LegacyTTDFix = Fix

local function isVisible(obj)
    local cur = obj
    while cur do
        if cur:IsA("GuiObject") and not cur.Visible then return false end
        if cur:IsA("ScreenGui") and not cur.Enabled then return false end
        cur = cur.Parent
    end
    return true
end

local function isRedColor(c)
    return typeof(c) == "Color3" and c.R > 0.55 and c.G < 0.35 and c.B < 0.35
end

local function isObjRed(obj)
    if not obj or not obj:IsA("GuiObject") then return false end
    if obj.BackgroundTransparency < 1 and isRedColor(obj.BackgroundColor3) then return true end
    if (obj:IsA("ImageButton") or obj:IsA("ImageLabel")) and isRedColor(obj.ImageColor3) then return true end
    return false
end

local function findRedAutoSkipButton()
    local pg = P:FindFirstChildOfClass("PlayerGui")
    if not pg then return nil end
    local matchGui = pg:FindFirstChild("Match")
    local topFrame = matchGui and matchGui:FindFirstChild("TopFrame")
    local autoSkipFrame = topFrame and topFrame:FindFirstChild("AutoSkip")
    local onAndOff = autoSkipFrame and autoSkipFrame:FindFirstChild("OnAndOff")
    if onAndOff and onAndOff:IsA("GuiButton") and isVisible(onAndOff) and isObjRed(onAndOff) then
        return onAndOff
    end
    for _, desc in ipairs(pg:GetDescendants()) do
        if (desc:IsA("TextLabel") or desc:IsA("TextButton")) and type(desc.Text) == "string" and desc.Text:lower():find("auto skip", 1, true) and isVisible(desc) then
            local container = desc.Parent
            if container then
                for _, scope in ipairs({container, container.Parent}) do
                    if scope then
                        for _, item in ipairs(scope:GetDescendants()) do
                            if item:IsA("GuiButton") and isVisible(item) then
                                if isObjRed(item) then return item end
                                for _, sub in ipairs(item:GetDescendants()) do
                                    if isObjRed(sub) then return item end
                                end
                            end
                        end
                        if scope:IsA("GuiButton") and isVisible(scope) and isObjRed(scope) then
                            return scope
                        end
                    end
                end
            end
        end
    end
    return nil
end

local function findSkipButton()
    local pg = P:FindFirstChildOfClass("PlayerGui")
    if not pg then return nil end
    local matchGui = pg:FindFirstChild("Match")
    local topFrame = matchGui and matchGui:FindFirstChild("TopFrame")
    local skipWave = topFrame and topFrame:FindFirstChild("SkipWave")
    if skipWave and skipWave:IsA("GuiButton") and isVisible(skipWave) then
        return skipWave
    end
    for _, desc in ipairs(pg:GetDescendants()) do
        if (desc:IsA("TextLabel") or desc:IsA("TextButton")) and type(desc.Text) == "string" and desc.Text:find("Skip Wave", 1, true) and isVisible(desc) then
            if desc:IsA("GuiButton") then return desc end
            local parentBtn = desc:FindFirstAncestorWhichIsA("GuiButton")
            if parentBtn and isVisible(parentBtn) then return parentBtn end
            return desc
        end
    end
    return nil
end

local function fireGuiButton(button)
    if not button then return false end
    if not button:IsA("GuiButton") then
        button = button:FindFirstChildWhichIsA("GuiButton", true) or button:FindFirstAncestorWhichIsA("GuiButton")
        if not button then return false end
    end
    local fired = false
    for _, sigName in ipairs({"Activated", "MouseButton1Click", "MouseButton1Down", "MouseButton1Up"}) do
        local okSig, sig = pcall(function() return button[sigName] end)
        if okSig and sig then
            if type(firesignal) == "function" then
                if pcall(firesignal, sig) then fired = true end
            end
            if type(getconnections) == "function" then
                local okConn, conns = pcall(getconnections, sig)
                if okConn and type(conns) == "table" then
                    for _, conn in ipairs(conns) do
                        if conn and conn.Fire then
                            pcall(function() conn:Fire() end)
                            fired = true
                        end
                    end
                end
            end
        end
    end
    if not fired then
        pcall(function()
            local vim = game:GetService("VirtualInputManager")
            local inset = GuiService:GetGuiInset()
            local pos = button.AbsolutePosition
            local sz = button.AbsoluteSize
            local x = pos.X + sz.X * 0.5 + inset.X
            local y = pos.Y + sz.Y * 0.5 + inset.Y
            vim:SendMouseButtonEvent(x, y, 0, true, game, 1)
            vim:SendMouseButtonEvent(x, y, 0, false, game, 1)
            fired = true
        end)
    end
    return fired
end

-- Small floating Auto Skip toggle (DisplayOrder = 5, Modal = false)
local gui = Instance.new("ScreenGui")
gui.Name = "LegacyAutoSkipFix"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.DisplayOrder = 50

-- Уничтожаем любые старые дубликаты GUI по имени (на случай двойного запуска)
local function killOldGuis()
    local targets = {}
    if type(gethui) == "function" then
        local ok, h = pcall(gethui)
        if ok and h then targets[#targets+1] = h end
    end
    local okCG, cg = pcall(function() return game:GetService("CoreGui") end)
    if okCG and cg then targets[#targets+1] = cg end
    local pg0 = P:FindFirstChildOfClass("PlayerGui")
    if pg0 then targets[#targets+1] = pg0 end
    for _, container in ipairs(targets) do
        for _, ch in ipairs(container:GetChildren()) do
            if ch.Name == "LegacyAutoSkipFix" then
                pcall(function() ch:Destroy() end)
            end
        end
    end
end
killOldGuis()

local guiParent -- запоминаем куда запарентили
local function parentGui()
    if type(gethui) == "function" then
        local ok, h = pcall(gethui)
        if ok and h and pcall(function() gui.Parent = h end) and gui.Parent == h then
            guiParent = h; return
        end
    end
    local okCG, cg = pcall(function() return game:GetService("CoreGui") end)
    if okCG and cg and pcall(function() gui.Parent = cg end) and gui.Parent == cg then
        guiParent = cg; return
    end
    local pg2 = P:FindFirstChildOfClass("PlayerGui") or P:WaitForChild("PlayerGui", 10)
    if pg2 then pcall(function() gui.Parent = pg2 end); guiParent = pg2 end
end
parentGui()

-- Репарент только если gui реально потерял родителя (не nil-parent у gethui!)
local function checkAndReparent()
    if not Fix.Running or not gui then return end
    -- gui потерян если его родитель не тот же что был, либо gui.Parent == nil
    if gui.Parent == nil then parentGui() end
end

P:GetPropertyChangedSignal("Character"):Connect(function()
    task.delay(0.5, checkAndReparent)
end)
task.spawn(function()
    while Fix.Running do
        task.wait(3)
        checkAndReparent()
    end
end)

local btn = Instance.new("TextButton")
btn.Size = UDim2.fromOffset(135, 32)
btn.Position = UDim2.new(0, 14, 0, 80)
btn.BorderSizePixel = 0
btn.Font = Enum.Font.GothamBold
btn.TextSize = 12
btn.Modal = false
btn.Active = true
btn.Draggable = true
btn.Parent = gui
Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

local function refreshBtn()
    btn.Text = "Auto Skip: " .. (Fix.AutoSkip and "ON" or "OFF")
    btn.BackgroundColor3 = Fix.AutoSkip and Color3.fromRGB(46, 125, 78) or Color3.fromRGB(60, 45, 50)
    btn.TextColor3 = Color3.fromRGB(245, 248, 255)
end
refreshBtn()

btn.Activated:Connect(function()
    Fix.AutoSkip = not Fix.AutoSkip
    refreshBtn()
end)

function Fix.Destroy()
    Fix.Running = false
    pcall(function() gui:Destroy() end)
end

-- Instant Auto Skip + Cursor/Settings loop
local function tryInstantSkip()
    if not Fix.Running or not Fix.AutoSkip then return end
    if (os.clock() - Fix.LastSkipAt) < 0.25 then return end
    pcall(function()
        local redAuto = findRedAutoSkipButton()
        if redAuto then
            Fix.LastSkipAt = os.clock()
            fireGuiButton(redAuto)
            return
        end
        local skipBtn = findSkipButton()
        if skipBtn then
            Fix.LastSkipAt = os.clock()
            fireGuiButton(skipBtn)
        end
    end)
end

-- Hook Match.TopFrame signals for 0ms reaction
task.spawn(function()
    local pg = P:FindFirstChildOfClass("PlayerGui") or P:WaitForChild("PlayerGui", 10)
    if not pg then return end
    local matchGui = pg:FindFirstChild("Match") or pg:WaitForChild("Match", 15)
    local topFrame = matchGui and (matchGui:FindFirstChild("TopFrame") or matchGui:WaitForChild("TopFrame", 10))
    if not topFrame or not Fix.Running then return end

    local autoSkipFrame = topFrame:FindFirstChild("AutoSkip")
    local onAndOff = autoSkipFrame and autoSkipFrame:FindFirstChild("OnAndOff")
    if onAndOff then
        onAndOff:GetPropertyChangedSignal("BackgroundColor3"):Connect(tryInstantSkip)
        onAndOff:GetPropertyChangedSignal("Visible"):Connect(tryInstantSkip)
    end
    local skipWave = topFrame:FindFirstChild("SkipWave")
    if skipWave then
        skipWave:GetPropertyChangedSignal("Visible"):Connect(tryInstantSkip)
    end
    tryInstantSkip()
end)

task.spawn(function()
    while Fix.Running do
        pcall(function()
            if UIS.MouseBehavior == Enum.MouseBehavior.LockCenter then
                UIS.MouseBehavior = Enum.MouseBehavior.Default
            end
            UIS.MouseIconEnabled = true
        end)
        tryInstantSkip()
        task.wait(0.15)
    end
end)

-- Auto re-inject on Replay/teleport
local _origQueue
for _, name in ipairs({"queue_on_teleport","queueonteleport"}) do
    if type(rawget and rawget(getfenv and getfenv() or _G, name) or _G[name]) == "function" then
        _origQueue = _G[name]; break
    end
end
if not _origQueue and type(getgenv) == "function" then
    local g = pcall(getgenv) and getgenv() or {}
    _origQueue = g.queue_on_teleport or g.queueonteleport
end
if not _origQueue then _origQueue = queue_on_teleport or queueonteleport end
if not _origQueue and syn then _origQueue = syn.queue_on_teleport end

local _qCode = [[if not game:IsLoaded() then game.Loaded:Wait() end
local lp = game:GetService("Players").LocalPlayer
while not lp do task.wait(0.1); lp=game:GetService("Players").LocalPlayer end
task.wait(3)
for i=1,6 do
    local ok,s=pcall(function() return game:HttpGet("https://raw.githubusercontent.com/Bludik/53rgwrgqe/main/legacy_ttd.lua?v=11",true) end)
    if ok and type(s)=="string" and #s>200 then
        local fn,err=loadstring(s)
        if fn then fn(); break end
    end
    task.wait(2)
end]]

local function reQueue()
    if type(_origQueue) == "function" then
        pcall(_origQueue, _qCode)
    end
end

-- Показываем предупреждение если queue_on_teleport не поддерживается
if type(_origQueue) ~= "function" then
    -- Нет queue_on_teleport — создаём видимое сообщение на кнопке
    task.spawn(function()
        task.wait(1)
        btn.Text = "⚠ NO queue_on_teleport"
        btn.BackgroundColor3 = Color3.fromRGB(180, 60, 0)
        task.wait(4)
        refreshBtn()
    end)
else
    -- Перезаписываем в getgenv — wrappedQueue ВСЕГДА ставит наш код
    -- (Kero Hub тоже загрузится — наш qCode грузит legacy_ttd.lua, а та грузит Kero Hub)
    local function wrappedQueue(_code)
        return _origQueue(_qCode)
    end
    pcall(function()
        if type(getgenv) == "function" then
            local g = getgenv()
            if g.queue_on_teleport ~= nil then g.queue_on_teleport = wrappedQueue end
            if g.queueonteleport ~= nil then g.queueonteleport = wrappedQueue end
            if g.syn and type(g.syn) == "table" then g.syn.queue_on_teleport = wrappedQueue end
        end
    end)
    -- Ставим в очередь сразу и на каждый TeleportState.Started
    reQueue()
    if P.OnTeleport then
        P.OnTeleport:Connect(function(tpState)
            if tpState == Enum.TeleportState.Started then
                reQueue()
                task.delay(0.5, reQueue)
            end
        end)
    end
end

-- Run Kero Legacy TTD Hub (retry HttpGet up to 3 times on slow match loads)
-- reQueue() уже вызван ДО загрузки Kero Hub — Kero Hub заблокирует поток навсегда
local source
for i = 1, 3 do
    local ok, res = pcall(function()
        return game:HttpGet("https://raw.githubusercontent.com/KeroTwT/Kero-Hub/refs/heads/main/Sources/Legacy%20Toilet%20Tower%20Defense", true)
    end)
    if ok and type(res) == "string" and #res > 100 then
        source = res
        break
    end
    task.wait(1.5)
end
if source then
    assert(loadstring(source, "KeroLegacyTDRelease"))()
end
