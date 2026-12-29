--[[
    Foxname — Criminal Simulator
    UI library: WindUI (https://github.com/Footagesus/WindUI)
    Game: Criminal Simulator (Pigged Out Studios)

    Tabs:
      Auto Farm -> full money loop: start night -> fly to unlocked houses -> walk in -> grab & stash
                   high-value loot -> wait for the night to end -> sell at the Hideout Sell Box lever -> repeat.
      ESP       -> loot / NPC ESP with value-coloured tracers, labels and glow outlines.
      Stamina   -> infinite stamina (uses the same local "God" attribute flag the game's SprintClient reads).
      God Mode  -> client-side anti-damage (health lock + stun/slow override + local God flag).
                   The real server God Mode is Robux-gated; the "Try Real God Mode" button is there if you own it.
      Movement  -> anti-cheat aware Fly (55-stud legs with ground syncs) + Noclip.

    Notes from live research:
      * The server rewinds the character when it moves too far from its last trusted "grounded" anchor
        (about 80 studs). Landing (unanchored, on the ground) for ~1 second refreshes that anchor.
      * Interiors cannot be entered by teleport from outside: open an unlocked door and walk in with
        Humanoid:MoveTo. Once inside, the loot can be grabbed and stashed.
      * Interactive remotes (ShopBuy, JobBoard, UseGodMode, SaveNow...) are proximity-gated server-side.
]]

---@diagnostic disable

local function loadWindUI()
    local urls = {
        "https://github.com/Footagesus/WindUI/releases/latest/download/main.lua",
        "https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua",
        "https://cdn.jsdelivr.net/gh/Footagesus/WindUI@main/dist/main.lua",
    }
    for _, url in ipairs(urls) do
        local ok, res = pcall(function()
            return loadstring(game:HttpGet(url))()
        end)
        if ok and res then
            return res
        end
    end
    return nil
end

local WindUI = loadWindUI()
if not WindUI then
    error("Foxname: failed to load WindUI")
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local CollectionService = game:GetService("CollectionService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local HttpService = game:GetService("HttpService")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")

local LP = Players.LocalPlayer
local GENV = (typeof(getgenv) == "function" and getgenv()) or _G
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

-- Replace a previous instance if the script is executed twice ------------------
if GENV.FoxnameCrimUnload then
    pcall(GENV.FoxnameCrimUnload)
end

-- =============================================================================
--  THEMES (from the Foxname template)
-- =============================================================================
WindUI:AddTheme({Name="Mid Summer",Accent=WindUI:Gradient({["0"]={Color=Color3.fromHex("#FFD194"),Transparency=0},["50"]={Color=Color3.fromHex("#FF7E5F"),Transparency=0},["100"]={Color=Color3.fromHex("#FF5F6D"),Transparency=0}},{Rotation=45}),Dialog=WindUI:Gradient({["0"]={Color=Color3.fromHex("#FFF3E0"),Transparency=0},["50"]={Color=Color3.fromHex("#FFE0B2"),Transparency=0},["100"]={Color=Color3.fromHex("#FFD194"),Transparency=0}},{Rotation=45}),Outline=WindUI:Gradient({["0"]={Color=Color3.fromHex("#FF8C42"),Transparency=0},["50"]={Color=Color3.fromHex("#FF7E5F"),Transparency=0},["100"]={Color=Color3.fromHex("#FF6A88"),Transparency=0}},{Rotation=45}),Text=WindUI:Gradient({["0"]={Color=Color3.fromHex("#6B4226"),Transparency=0},["50"]={Color=Color3.fromHex("#8B4513"),Transparency=0},["100"]={Color=Color3.fromHex("#A0522D"),Transparency=0}},{Rotation=45}),Placeholder=WindUI:Gradient({["0"]={Color=Color3.fromHex("#D9B08C"),Transparency=0},["50"]={Color=Color3.fromHex("#C68642"),Transparency=0},["100"]={Color=Color3.fromHex("#B5651D"),Transparency=0}},{Rotation=45}),Background=WindUI:Gradient({["0"]={Color=Color3.fromHex("#FFE5B4"),Transparency=0},["50"]={Color=Color3.fromHex("#FFC87C"),Transparency=0},["100"]={Color=Color3.fromHex("#FFAA5C"),Transparency=0}},{Rotation=45}),Button=WindUI:Gradient({["0"]={Color=Color3.fromHex("#FFAA5C"),Transparency=0},["50"]={Color=Color3.fromHex("#FF7E5F"),Transparency=0},["100"]={Color=Color3.fromHex("#FF5F6D"),Transparency=0}},{Rotation=45}),Icon=WindUI:Gradient({["0"]={Color=Color3.fromHex("#FF7F50"),Transparency=0},["50"]={Color=Color3.fromHex("#FF6A88"),Transparency=0},["100"]={Color=Color3.fromHex("#FF5F6D"),Transparency=0}},{Rotation=45})})
WindUI:AddTheme({Name="Lunar Moon",Accent=WindUI:Gradient({["0"]={Color=Color3.fromHex("#232526"),Transparency=0},["50"]={Color=Color3.fromHex("#636363"),Transparency=0},["100"]={Color=Color3.fromHex("#E0E0E0"),Transparency=0}},{Rotation=90}),Dialog=WindUI:Gradient({["0"]={Color=Color3.fromHex("#1C1C1C"),Transparency=0},["50"]={Color=Color3.fromHex("#3A3A3A"),Transparency=0},["100"]={Color=Color3.fromHex("#636363"),Transparency=0}},{Rotation=90}),Outline=WindUI:Gradient({["0"]={Color=Color3.fromHex("#B0B0B0"),Transparency=0},["50"]={Color=Color3.fromHex("#C0C0C0"),Transparency=0},["100"]={Color=Color3.fromHex("#E0E0E0"),Transparency=0}},{Rotation=90}),Text=WindUI:Gradient({["0"]={Color=Color3.fromHex("#FFFFFF"),Transparency=0},["50"]={Color=Color3.fromHex("#D9D9D9"),Transparency=0},["100"]={Color=Color3.fromHex("#BFBFBF"),Transparency=0}},{Rotation=90}),Placeholder=WindUI:Gradient({["0"]={Color=Color3.fromHex("#A0A0A0"),Transparency=0},["50"]={Color=Color3.fromHex("#B0B0B0"),Transparency=0},["100"]={Color=Color3.fromHex("#C0C0C0"),Transparency=0}},{Rotation=90}),Background=WindUI:Gradient({["0"]={Color=Color3.fromHex("#101010"),Transparency=0},["50"]={Color=Color3.fromHex("#3A3A3A"),Transparency=0},["100"]={Color=Color3.fromHex("#636363"),Transparency=0}},{Rotation=90}),Button=WindUI:Gradient({["0"]={Color=Color3.fromHex("#3A3A3A"),Transparency=0},["50"]={Color=Color3.fromHex("#636363"),Transparency=0},["100"]={Color=Color3.fromHex("#A2A2A2"),Transparency=0}},{Rotation=90}),Icon=WindUI:Gradient({["0"]={Color=Color3.fromHex("#C0C0C0"),Transparency=0},["50"]={Color=Color3.fromHex("#E0E0E0"),Transparency=0},["100"]={Color=Color3.fromHex("#FFFFFF"),Transparency=0}},{Rotation=90})})
WindUI:AddTheme({Name="Winter Frost",Accent=WindUI:Gradient({["0"]={Color=Color3.fromHex("#D0E8F2"),Transparency=0},["50"]={Color=Color3.fromHex("#A0D4F2"),Transparency=0},["100"]={Color=Color3.fromHex("#70C0F2"),Transparency=0}},{Rotation=45}),Dialog=WindUI:Gradient({["0"]={Color=Color3.fromHex("#E0F7FF"),Transparency=0},["50"]={Color=Color3.fromHex("#B0EFFF"),Transparency=0},["100"]={Color=Color3.fromHex("#80E7FF"),Transparency=0}},{Rotation=45}),Outline=WindUI:Gradient({["0"]={Color=Color3.fromHex("#70C0F2"),Transparency=0},["50"]={Color=Color3.fromHex("#50B0E0"),Transparency=0},["100"]={Color=Color3.fromHex("#30A0D0"),Transparency=0}},{Rotation=45}),Text=WindUI:Gradient({["0"]={Color=Color3.fromHex("#0D3B66"),Transparency=0},["50"]={Color=Color3.fromHex("#145DA0"),Transparency=0},["100"]={Color=Color3.fromHex("#1E81B0"),Transparency=0}},{Rotation=45}),Placeholder=WindUI:Gradient({["0"]={Color=Color3.fromHex("#7FB3D5"),Transparency=0},["50"]={Color=Color3.fromHex("#5FA2C5"),Transparency=0},["100"]={Color=Color3.fromHex("#3F91B5"),Transparency=0}},{Rotation=45}),Background=WindUI:Gradient({["0"]={Color=Color3.fromHex("#E6F0FA"),Transparency=0},["50"]={Color=Color3.fromHex("#CDE0F5"),Transparency=0},["100"]={Color=Color3.fromHex("#B4D1F0"),Transparency=0}},{Rotation=45}),Button=WindUI:Gradient({["0"]={Color=Color3.fromHex("#50B0E0"),Transparency=0},["50"]={Color=Color3.fromHex("#30A0D0"),Transparency=0},["100"]={Color=Color3.fromHex("#108FC0"),Transparency=0}},{Rotation=45}),Icon=WindUI:Gradient({["0"]={Color=Color3.fromHex("#30A0D0"),Transparency=0},["50"]={Color=Color3.fromHex("#108FC0"),Transparency=0},["100"]={Color=Color3.fromHex("#0D81B0"),Transparency=0}},{Rotation=45})})
WindUI:AddTheme({Name="Elegant Night",Accent=WindUI:Gradient({["0"]={Color=Color3.fromHex("#3B0D5C"),Transparency=0},["50"]={Color=Color3.fromHex("#6A1B9A"),Transparency=0},["100"]={Color=Color3.fromHex("#9C27B0"),Transparency=0}},{Rotation=45}),Dialog=WindUI:Gradient({["0"]={Color=Color3.fromHex("#1A001A"),Transparency=0},["50"]={Color=Color3.fromHex("#3D003D"),Transparency=0},["100"]={Color=Color3.fromHex("#6A006A"),Transparency=0}},{Rotation=45}),Outline=WindUI:Gradient({["0"]={Color=Color3.fromHex("#9C27B0"),Transparency=0},["50"]={Color=Color3.fromHex("#7B1FA2"),Transparency=0},["100"]={Color=Color3.fromHex("#6A1B9A"),Transparency=0}},{Rotation=45}),Text=WindUI:Gradient({["0"]={Color=Color3.fromHex("#FFFFFF"),Transparency=0},["50"]={Color=Color3.fromHex("#E0E0E0"),Transparency=0},["100"]={Color=Color3.fromHex("#C0C0C0"),Transparency=0}},{Rotation=45}),Placeholder=WindUI:Gradient({["0"]={Color=Color3.fromHex("#B0A0B5"),Transparency=0},["50"]={Color=Color3.fromHex("#9C8FA0"),Transparency=0},["100"]={Color=Color3.fromHex("#7B6F8C"),Transparency=0}},{Rotation=45}),Background=WindUI:Gradient({["0"]={Color=Color3.fromHex("#10001A"),Transparency=0},["50"]={Color=Color3.fromHex("#1A0033"),Transparency=0},["100"]={Color=Color3.fromHex("#30004D"),Transparency=0}},{Rotation=45}),Button=WindUI:Gradient({["0"]={Color=Color3.fromHex("#6A1B9A"),Transparency=0},["50"]={Color=Color3.fromHex("#9C27B0"),Transparency=0},["100"]={Color=Color3.fromHex("#B55BC5"),Transparency=0}},{Rotation=45}),Icon=WindUI:Gradient({["0"]={Color=Color3.fromHex("#9C27B0"),Transparency=0},["50"]={Color=Color3.fromHex("#B55BC5"),Transparency=0},["100"]={Color=Color3.fromHex("#D084E0"),Transparency=0}},{Rotation=45})})
WindUI:AddTheme({Name="Lunar Abyss",Accent=WindUI:Gradient({["0"]={Color=Color3.fromHex("#0D0D1A"),Transparency=0},["50"]={Color=Color3.fromHex("#1A1A33"),Transparency=0},["100"]={Color=Color3.fromHex("#2E2E5C"),Transparency=0}},{Rotation=90}),Dialog=WindUI:Gradient({["0"]={Color=Color3.fromHex("#101026"),Transparency=0},["50"]={Color=Color3.fromHex("#1A1A3D"),Transparency=0},["100"]={Color=Color3.fromHex("#333366"),Transparency=0}},{Rotation=90}),Outline=WindUI:Gradient({["0"]={Color=Color3.fromHex("#2E2E5C"),Transparency=0},["50"]={Color=Color3.fromHex("#404080"),Transparency=0},["100"]={Color=Color3.fromHex("#5050A0"),Transparency=0}},{Rotation=90}),Text=WindUI:Gradient({["0"]={Color=Color3.fromHex("#A0A0FF"),Transparency=0},["50"]={Color=Color3.fromHex("#C0C0FF"),Transparency=0},["100"]={Color=Color3.fromHex("#E0E0FF"),Transparency=0}},{Rotation=90}),Placeholder=WindUI:Gradient({["0"]={Color=Color3.fromHex("#6060A0"),Transparency=0},["50"]={Color=Color3.fromHex("#8080C0"),Transparency=0},["100"]={Color=Color3.fromHex("#A0A0E0"),Transparency=0}},{Rotation=90}),Background=WindUI:Gradient({["0"]={Color=Color3.fromHex("#0A0A1A"),Transparency=0},["50"]={Color=Color3.fromHex("#1A1A33"),Transparency=0},["100"]={Color=Color3.fromHex("#2E2E5C"),Transparency=0}},{Rotation=90}),Button=WindUI:Gradient({["0"]={Color=Color3.fromHex("#404080"),Transparency=0},["50"]={Color=Color3.fromHex("#5050A0"),Transparency=0},["100"]={Color=Color3.fromHex("#6060C0"),Transparency=0}},{Rotation=90}),Icon=WindUI:Gradient({["0"]={Color=Color3.fromHex("#6060C0"),Transparency=0},["50"]={Color=Color3.fromHex("#8080E0"),Transparency=0},["100"]={Color=Color3.fromHex("#A0A0FF"),Transparency=0}},{Rotation=90})})
WindUI:AddTheme({Name="Lunar Eclipse",Accent=WindUI:Gradient({["0"]={Color=Color3.fromHex("#33001A"),Transparency=0},["50"]={Color=Color3.fromHex("#660033"),Transparency=0},["100"]={Color=Color3.fromHex("#99004D"),Transparency=0}},{Rotation=45}),Dialog=WindUI:Gradient({["0"]={Color=Color3.fromHex("#1A0014"),Transparency=0},["50"]={Color=Color3.fromHex("#330028"),Transparency=0},["100"]={Color=Color3.fromHex("#66003F"),Transparency=0}},{Rotation=45}),Outline=WindUI:Gradient({["0"]={Color=Color3.fromHex("#99004D"),Transparency=0},["50"]={Color=Color3.fromHex("#CC3366"),Transparency=0},["100"]={Color=Color3.fromHex("#FF6699"),Transparency=0}},{Rotation=45}),Text=WindUI:Gradient({["0"]={Color=Color3.fromHex("#FFE6F0"),Transparency=0},["50"]={Color=Color3.fromHex("#FFB3CC"),Transparency=0},["100"]={Color=Color3.fromHex("#FF80A0"),Transparency=0}},{Rotation=45}),Placeholder=WindUI:Gradient({["0"]={Color=Color3.fromHex("#CC6699"),Transparency=0},["50"]={Color=Color3.fromHex("#FF99CC"),Transparency=0},["100"]={Color=Color3.fromHex("#FFB3D9"),Transparency=0}},{Rotation=45}),Background=WindUI:Gradient({["0"]={Color=Color3.fromHex("#1A0014"),Transparency=0},["50"]={Color=Color3.fromHex("#330028"),Transparency=0},["100"]={Color=Color3.fromHex("#66003F"),Transparency=0}},{Rotation=45}),Button=WindUI:Gradient({["0"]={Color=Color3.fromHex("#66003F"),Transparency=0},["50"]={Color=Color3.fromHex("#99004D"),Transparency=0},["100"]={Color=Color3.fromHex("#CC3366"),Transparency=0}},{Rotation=45}),Icon=WindUI:Gradient({["0"]={Color=Color3.fromHex("#99004D"),Transparency=0},["50"]={Color=Color3.fromHex("#CC3366"),Transparency=0},["100"]={Color=Color3.fromHex("#FF6699"),Transparency=0}},{Rotation=45})})

-- =============================================================================
--  HELPERS
-- =============================================================================
local function gradient(text, startColor, endColor)
    local result = ""
    local length = #text
    for i = 1, length do
        local t = (i - 1) / math.max(length - 1, 1)
        local r = math.floor(startColor.R * 255 + (endColor.R * 255 - startColor.R * 255) * t)
        local g = math.floor(startColor.G * 255 + (endColor.G * 255 - startColor.G * 255) * t)
        local b = math.floor(startColor.B * 255 + (endColor.B * 255 - startColor.B * 255) * t)
        local char = text:sub(i, i)
        result = result .. string.format('<font color="rgb(%d,%d,%d)">%s</font>', r, g, b, char)
    end
    return result
end

local function formatNum(n)
    local s = tostring(math.floor(tonumber(n) or 0))
    local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
    return out
end

local function Notify(title, content, icon, duration)
    pcall(function()
        WindUI:Notify({
            Title = title or "Foxname",
            Content = content or "",
            Icon = icon or "check",
            Duration = duration or 4,
            Background = "rbxassetid://78131090774816",
        })
    end)
end

local function getChar()
    return LP.Character
end

local function getHRP()
    local ch = LP.Character
    return ch and ch:FindFirstChild("HumanoidRootPart")
end

local function getHum()
    local ch = LP.Character
    return ch and ch:FindFirstChildOfClass("Humanoid")
end

local function hasTag(inst, tag)
    local ok, res = pcall(function()
        return CollectionService:HasTag(inst, tag)
    end)
    return ok and res == true
end

local function getLootPrimary(m)
    if not m or not m.Parent then
        return nil
    end
    local ok, p = pcall(function()
        if m:IsA("Model") then
            return m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart", true)
        elseif m:IsA("BasePart") then
            return m
        end
        return m:FindFirstChildWhichIsA("BasePart", true)
    end)
    if ok then
        return p
    end
    return nil
end

local function getBox(model)
    local ok, cf, sz = pcall(function()
        local c, s = model:GetBoundingBox()
        return c, s
    end)
    if ok and cf and sz then
        return { CFrame = cf, Size = sz }
    end
    return nil
end

local function boxContains(box, pos)
    if not box then
        return false
    end
    local rel = box.CFrame:PointToObjectSpace(pos)
    local hs = box.Size / 2
    return math.abs(rel.X) <= hs.X + 1 and math.abs(rel.Y) <= hs.Y + 1 and math.abs(rel.Z) <= hs.Z + 1
end

local function rayClear(from, to, exclude)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = exclude
    local res = Workspace:Raycast(from, to - from, params)
    return res == nil
end

local function pressButton(btn)
    local ok = pcall(function()
        firesignal(btn.Activated)
    end)
    if ok then
        return true
    end
    local ok2 = pcall(function()
        for _, c in ipairs(getconnections(btn.Activated)) do
            if c.Fire then
                pcall(c.Fire, c)
            end
        end
    end)
    return ok2
end

-- =============================================================================
--  STATE
-- =============================================================================
local State = {
    Session = 0,
    AutoFarm = false,
    AutoSell = true,
    MinLootValue = 300,
    FlySpeed = 55,
    FlySafe = true,
    FarmFlying = false,
    Phase = "Idle",
    Status = "Idle",

    -- feature toggles
    FlyEnabled = false,
    Noclip = false,
    InfStamina = false,
    ClientGod = false,
    FreeCursor = true,
    MobileFly = true,
    FlyAbort = false,
    NoGuard = false,
    Escaping = false,
    MoveGoal = nil,
}

State.Log = {}
local function logLine(text)
    local m = math.floor(tonumber(ReplicatedStorage:GetAttribute("NightMinutes")) or 0)
    State.Log[#State.Log + 1] = "[" .. m .. "m] " .. tostring(text)
    if #State.Log > 120 then
        table.remove(State.Log, 1)
    end
end

local function fmtPos(p)
    if not p then
        return "nil"
    end
    return string.format("%.0f,%.0f,%.0f", p.X, p.Y, p.Z)
end

-- forward declarations for UI status paragraphs
local farmStatus, espStatus, staminaStatus, godStatus, flyStatus

local function setFarmStatus(text)
    State.Status = text
    if State.Phase ~= nil then
        State.Phase = text
    end
    if farmStatus then
        pcall(function()
            farmStatus:SetDesc(text)
        end)
    end
end

-- =============================================================================
--  ANTI-CHEAT-AWARE FLIGHT (shared by Auto Farm)
-- =============================================================================
local dangerActive -- defined below (forward declaration for flyTo)
local blinkToward -- defined below (forward declaration for flyTo)

local HOP_LEN = 5.2
local HOP_WAIT = 0.2

-- Anti-cheat-safe travel: small anchored CFrame hops (<=5.2 studs, 0.2 s apart).
-- The server's movement check follows small hops (verified: 40 hops / 208 studs
-- with zero rewinds) and hops pass through walls, fences and floors.
local function hopToward(targetPos, opts)
    opts = opts or {}
    local stopDist = opts.stopDist or 1.6
    local maxHops = opts.maxHops or 600
    local ch = getChar()
    local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
    if not hrp then
        return false
    end
    local prevNoGuard = State.NoGuard
    State.NoGuard = true
    local arrived = false
    local fails = 0
    hrp.Anchored = true
    for _ = 1, maxHops do
        if State.FlyAbort then
            break
        end
        local h2 = getHRP()
        if not h2 then
            break
        end
        local cur = h2.Position
        local delta = targetPos - cur
        local dist = delta.Magnitude
        if dist <= stopDist then
            arrived = true
            break
        end
        local dest = cur + delta.Unit * math.min(HOP_LEN, dist)
        local flat = Vector3.new(delta.X, 0, delta.Z)
        if flat.Magnitude > 0.05 then
            h2.CFrame = CFrame.lookAt(dest, dest + flat)
        else
            h2.CFrame = CFrame.new(dest) * (h2.CFrame - h2.CFrame.Position)
        end
        task.wait(HOP_WAIT)
        local h3 = getHRP()
        if h3 and (h3.Position - dest).Magnitude > 7 then
            fails = fails + 1
            if fails >= 4 then
                break
            end
            task.wait(0.3)
        else
            fails = 0
        end
    end
    local hEnd = getHRP()
    if hEnd then
        hEnd.AssemblyLinearVelocity = Vector3.zero
        hEnd.Anchored = false
    end
    State.NoGuard = prevNoGuard
    return arrived
end

local function getBuildingBoxes()
    local list = {}
    local town = Workspace:FindFirstChild("Town")
    local b = town and town:FindFirstChild("Buildings")
    if b then
        for _, h in ipairs(b:GetChildren()) do
            local box = getBox(h)
            if box then
                list[#list + 1] = { house = h, box = box }
            end
        end
    end
    return list
end

-- The server rejects landings inside building interiors (teleports/hops into
-- houses get rewound). Transit legs check their landing spot against every
-- building footprint and shorten or sidestep when blocked.
local function blockedAt(pos, boxes)
    for _, e in ipairs(boxes) do
        local box = e.box
        local rel = box.CFrame:PointToObjectSpace(Vector3.new(pos.X, box.CFrame.Position.Y, pos.Z))
        local hs = box.Size / 2
        if math.abs(rel.X) <= hs.X + 1.5 and math.abs(rel.Z) <= hs.Z + 1.5 then
            return e
        end
    end
    return nil
end

-- Fly to a position in legs of <= 55 studs, landing between legs so the server
-- refreshes its trusted anchor. Returns false if the server keeps rewinding.
-- Grid A* path around building footprints + string pulling. Returns a list of
-- waypoints (ending with `to`), or nil if no route was found.
local function buildNavPath(from, to, boxes)
    local function segFree(a, b)
        local seg = b - a
        local len = seg.Magnitude
        if len < 0.5 then
            return true
        end
        local st = math.max(1, math.ceil(len / 4))
        for k = 1, st - 1 do
            if blockedAt(a + seg * (k / st), boxes) then
                return false
            end
        end
        return true
    end
    if segFree(from, to) then
        return { to }
    end

    local stepSize = 24
    local pad = 64
    local minX = math.min(from.X, to.X) - pad
    local maxX = math.max(from.X, to.X) + pad
    local minZ = math.min(from.Z, to.Z) - pad
    local maxZ = math.max(from.Z, to.Z) + pad
    local nx = math.max(2, math.ceil((maxX - minX) / stepSize) + 1)
    local nz = math.max(2, math.ceil((maxZ - minZ) / stepSize) + 1)
    local function cellPos(ix, iz)
        return Vector3.new(minX + (ix - 1) * stepSize, from.Y, minZ + (iz - 1) * stepSize)
    end
    local function toCell(pt)
        local ix = math.clamp(math.floor((pt.X - minX) / stepSize + 0.5) + 1, 1, nx)
        local iz = math.clamp(math.floor((pt.Z - minZ) / stepSize + 0.5) + 1, 1, nz)
        return ix, iz
    end
    local blockCache = {}
    local function cellBlocked(ix, iz)
        local key = ix * 100000 + iz
        local c = blockCache[key]
        if c == nil then
            c = blockedAt(cellPos(ix, iz), boxes) ~= nil
            blockCache[key] = c
        end
        return c
    end

    local sx, sz = toCell(from)
    local gx, gz = toCell(to)
    local open = {}
    local nodes = {}
    local function addOpen(px, pz, g, parent)
        local key = px * 100000 + pz
        local node = nodes[key]
        if not node then
            node = { x = px, z = pz, g = math.huge, f = math.huge, parent = nil }
            nodes[key] = node
        end
        if g < node.g then
            node.g = g
            node.parent = parent
            node.f = g + (math.abs(px - gx) + math.abs(pz - gz))
            table.insert(open, node)
        end
    end
    addOpen(sx, sz, 0, nil)
    local closed = {}
    local goalNode = nil
    local guard = 0
    while #open > 0 and guard < 6000 do
        guard = guard + 1
        local bi = 1
        for i = 2, #open do
            if open[i].f < open[bi].f then
                bi = i
            end
        end
        local cur = table.remove(open, bi)
        local ck = cur.x * 100000 + cur.z
        if not closed[ck] then
            closed[ck] = true
            if cur.x == gx and cur.z == gz then
                goalNode = cur
                break
            end
            for dx = -1, 1 do
                for dz = -1, 1 do
                    if dx ~= 0 or dz ~= 0 then
                        local nx2, nz2 = cur.x + dx, cur.z + dz
                        if nx2 >= 1 and nx2 <= nx and nz2 >= 1 and nz2 <= nz then
                            local nk = nx2 * 100000 + nz2
                            if not closed[nk] then
                                local isGoal = nx2 == gx and nz2 == gz
                                -- Blocked cells are passable with a big penalty, so the
                                -- search can always leave/enter a footprint (roof, yard,
                                -- ramp) while still preferring free streets.
                                local pen = 0
                                if not isGoal and cellBlocked(nx2, nz2) then
                                    pen = 18
                                end
                                local step = (dx ~= 0 and dz ~= 0) and 1.414 or 1
                                addOpen(nx2, nz2, cur.g + step + pen, cur)
                            end
                        end
                    end
                end
            end
        end
    end
    if not goalNode then
        return nil
    end
    local raw = {}
    local n = goalNode
    while n do
        table.insert(raw, 1, cellPos(n.x, n.z))
        n = n.parent
    end
    -- string pull: keep only waypoints needed to stay in free space
    local path = {}
    local curP = from
    local idx = 1
    while idx <= #raw do
        local far = idx
        for j = #raw, idx, -1 do
            if segFree(curP, raw[j]) then
                far = j
                break
            end
        end
        curP = raw[far]
        path[#path + 1] = curP
        idx = far + 1
    end
    path[#path] = to
    return path
end

local function flyTo(target, opts)
    opts = opts or {}
    State.FarmFlying = true
    local flyHum = getHum()
    if flyHum then
        pcall(function()
            if flyHum:GetState() == Enum.HumanoidStateType.Climbing then
                flyHum:ChangeState(Enum.HumanoidStateType.Running)
            end
            flyHum:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
        end)
    end
    local ok = true
    local boxes = getBuildingBoxes()
    local path = nil
    local wpIdx = 1
    local pathTries = 0
    local lastDist = math.huge
    local lastProgress = os.clock()
    for _ = 1, 120 do
        if State.FlyAbort then
            ok = false
            break
        end
        local hrp = getHRP()
        if not hrp then
            ok = false
            break
        end
        local humNow = getHum()
        if humNow then
            if humNow.SeatPart then
                pcall(function()
                    humNow.Sit = false
                end)
            end
            if humNow:GetState() == Enum.HumanoidStateType.Climbing then
                pcall(function()
                    humNow:ChangeState(Enum.HumanoidStateType.Running)
                end)
            end
        end
        local cur = hrp.Position
        local overall = (target - cur).Magnitude
        if overall <= 2.5 then
            break
        end
        if path == nil then
            path = buildNavPath(cur, target, boxes)
            wpIdx = 1
            if path == nil then
                logLine("flyTo: no path from " .. fmtPos(cur) .. " - hopping straight")
                path = { target }
            end
            while wpIdx < #path and (path[wpIdx] - cur).Magnitude < 4 do
                wpIdx = wpIdx + 1
            end
        end
        while wpIdx <= #path and (path[wpIdx] - cur).Magnitude <= 3.5 do
            wpIdx = wpIdx + 1
        end
        if wpIdx > #path then
            if overall <= 6 then
                break
            end
            path = nil
            pathTries = pathTries + 1
            if pathTries > 3 then
                ok = false
                break
            end
        else
            local wp = path[wpIdx]
            local arrived = hopToward(wp, { stopDist = 1.8, maxHops = 500 })
            if not arrived then
                local h2 = getHRP()
                logLine("flyTo: hop to " .. fmtPos(wp) .. " interrupted at " .. fmtPos(h2 and h2.Position))
            end
        end
        local hrp2 = getHRP()
        overall = hrp2 and (target - hrp2.Position).Magnitude or overall
        if overall < lastDist - 3 then
            lastDist = overall
            lastProgress = os.clock()
        elseif os.clock() - lastProgress > 12 then
            if pathTries < 2 then
                pathTries = pathTries + 1
                path = nil
                lastProgress = os.clock()
                logLine("flyTo re-pathing at " .. fmtPos(hrp2 and hrp2.Position))
            else
                logLine("flyTo stuck at " .. fmtPos(hrp2 and hrp2.Position))
                ok = false
                break
            end
        end
    end
    State.FarmFlying = false
    if flyHum then
        pcall(function()
            flyHum:SetStateEnabled(Enum.HumanoidStateType.Climbing, true)
        end)
    end
    return ok
end

local function inTown()
    local hrp = getHRP()
    if not hrp then
        return false
    end
    local town = Workspace:FindFirstChild("Town")
    local truck = town and town:FindFirstChild("Truck")
    local cz = truck and truck:FindFirstChild("CargoZone")
    if cz then
        local p = hrp.Position
        local insideTruck = false
        local rel = cz.CFrame:PointToObjectSpace(p)
        local hs = cz.Size / 2
        insideTruck = math.abs(rel.X) <= hs.X and math.abs(rel.Y) <= hs.Y and math.abs(rel.Z) <= hs.Z
        if insideTruck then
            return true
        end
    end
    return p_z_check(hrp)
end

function p_z_check(hrp)
    return hrp.Position.Z > 700
end

local function inTownTruck()
    local hrp = getHRP()
    if not hrp then
        return false
    end
    local town = Workspace:FindFirstChild("Town")
    local truck = town and town:FindFirstChild("Truck")
    local cz = truck and truck:FindFirstChild("CargoZone")
    if not cz then
        return false
    end
    local rel = cz.CFrame:PointToObjectSpace(hrp.Position)
    local hs = cz.Size / 2
    return math.abs(rel.X) <= hs.X - 0.5 and math.abs(rel.Y) <= hs.Y - 0.5 and math.abs(rel.Z) <= hs.Z - 0.5
end

-- Leave the truck interior by hopping to its ramp landing (this is where the
-- server drops the player at the start of a night, often wedged on the ladder).
local function exitTownTruck()
    local town = Workspace:FindFirstChild("Town")
    local truck = town and town:FindFirstChild("Truck")
    local ramp = truck and truck:FindFirstChild("RampLanding")
    local ch = getChar()
    local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
    if not (ramp and ch and hrp) then
        return false
    end
    local target = ramp.Position + Vector3.new(1, 1.7, 0)
    hrp.AssemblyLinearVelocity = Vector3.zero
    ch:PivotTo(CFrame.new(target))
    task.wait(1.1)
    local h2 = getHRP()
    return h2 ~= nil and (h2.Position - target).Magnitude < 14
end

-- =============================================================================
--  AUTO FARM
-- =============================================================================
local function hotbarCapacity()
    local pockets = tonumber(LP:GetAttribute("Shop_Pockets")) or 0
    local cap = 4 + math.clamp(pockets, 0, 5)
    if LP:GetAttribute("Pass_HotbarSlots") then
        cap = 9
    end
    return math.clamp(cap, 4, 9)
end

local function maxLiftWeight()
    local lifter = tonumber(LP:GetAttribute("Shop_Lifter")) or 0
    return math.clamp(1 + lifter, 1, 3)
end

local function countStashed()
    local n = 0
    local bp = LP:FindFirstChild("Backpack")
    if bp then
        for _, t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") and hasTag(t, "StashedLoot") then
                n = n + 1
            end
        end
    end
    return n
end

local function collectLoot(minV, maxW)
    local list = {}
    local lootFolder = Workspace:FindFirstChild("Loot")
    if not lootFolder then
        return list
    end
    for _, m in ipairs(lootFolder:GetChildren()) do
        if m:GetAttribute("HeldBy") == nil then
            local v = tonumber(m:GetAttribute("Value")) or 0
            local w = tonumber(m:GetAttribute("Weight")) or 1
            if v >= minV and w <= maxW then
                local pp = getLootPrimary(m)
                if pp then
                    list[#list + 1] = { model = m, pos = pp.Position, value = v, weight = w, name = m.Name }
                end
            end
        end
    end
    return list
end

-- Build a list of houses that have an UNLOCKED exterior door and valuable loot
-- inside their bounding box. Sorted by value / distance.
local function buildPlans()
    local plans = {}
    local loot = collectLoot(State.MinLootValue, maxLiftWeight())
    if #loot == 0 then
        return plans
    end
    local allPlans = {}
    local seen = {}
    local cap = hotbarCapacity()
    for _, door in ipairs(CollectionService:GetTagged("HouseDoor")) do
        pcall(function()
            if not door:IsDescendantOf(Workspace) then return end
            if door.Name ~= "Door" then return end
            local shell = door.Parent
            if not (shell and shell.Name == "Shell") then return end
            local house = shell.Parent
            if not house or seen[house] then return end
            if door:GetAttribute("Locked") ~= false then return end
            local box = getBox(house)
            if not box then return end
            -- skip guarded houses (armed guards down you fast)
            local guarded = false
            local guards = Workspace:FindFirstChild("Guards")
            if guards then
                for _, g in ipairs(guards:GetChildren()) do
                    local gp = g:FindFirstChild("HumanoidRootPart") or g:FindFirstChildWhichIsA("BasePart", true)
                    if gp then
                        local relG = box.CFrame:PointToObjectSpace(Vector3.new(gp.Position.X, box.CFrame.Position.Y, gp.Position.Z))
                        local hsG = box.Size / 2
                        if math.abs(relG.X) <= hsG.X + 12 and math.abs(relG.Z) <= hsG.Z + 12 then
                            guarded = true
                            break
                        end
                    end
                end
            end
            if guarded then return end
            local prompt = door:FindFirstChildWhichIsA("ProximityPrompt", true)
            if not prompt then return end
            local items, total = {}, 0
            for _, it in ipairs(loot) do
                if boxContains(box, it.pos) then
                    items[#items + 1] = it
                    total = total + it.value
                end
            end
            if #items > 0 then
                -- only the best `cap` items from a house matter (hotbar slots)
                local vals = {}
                for _, it in ipairs(items) do
                    vals[#vals + 1] = it.value
                end
                table.sort(vals, function(a, b) return a > b end)
                local top = 0
                for i = 1, math.min(cap, #vals) do
                    top = top + vals[i]
                end
                seen[house] = true
                allPlans[#allPlans + 1] = {
                    house = house,
                    box = box,
                    door = door,
                    prompt = prompt,
                    items = items,
                    value = top,
                    total = total,
                }
            end
        end)
    end
    -- Prefer houses near the Town truck (safe, quick flights). Far houses like
    -- the Villa / Hill House sit on the map edge and are risky to fly to.
    local ref = Vector3.zero
    local town = Workspace:FindFirstChild("Town")
    local truck = town and town:FindFirstChild("Truck")
    local ramp = truck and truck:FindFirstChild("RampLanding")
    local hrp = getHRP()
    if ramp then
        ref = ramp.Position
    elseif hrp then
        ref = hrp.Position
    end
    local nearPlans = {}
    for _, plan in ipairs(allPlans) do
        local d = (Vector3.new(plan.door.Position.X, ref.Y, plan.door.Position.Z) - Vector3.new(ref.X, ref.Y, ref.Z)).Magnitude
        plan.dist = d
        if d <= 300 then
            nearPlans[#nearPlans + 1] = plan
        end
    end
    local plans = #nearPlans > 0 and nearPlans or allPlans
    table.sort(plans, function(a, b)
        if a.value ~= b.value then
            return a.value > b.value
        end
        return a.dist < b.dist
    end)
    return plans
end

local function findStance(itemPos, exclude, box)
    local offsets = {
        Vector3.new(2.4, 0, 0), Vector3.new(-2.4, 0, 0),
        Vector3.new(0, 0, 2.4), Vector3.new(0, 0, -2.4),
        Vector3.new(1.9, 0, 1.9), Vector3.new(-1.9, 0, 1.9),
        Vector3.new(1.9, 0, -1.9), Vector3.new(-1.9, 0, -1.9),
    }
    local floorParams = RaycastParams.new()
    floorParams.FilterType = Enum.RaycastFilterType.Exclude
    floorParams.FilterDescendantsInstances = exclude
    for _, off in ipairs(offsets) do
        local cand = itemPos + off
        local hit = Workspace:Raycast(cand + Vector3.new(0, 7, 0), Vector3.new(0, -11, 0), floorParams)
        if hit then
            local stand = Vector3.new(cand.X, hit.Position.Y + 3.0, cand.Z)
            local eye = stand + Vector3.new(0, 1.6, 0)
            if (not box or boxContains(box, stand)) and rayClear(eye, itemPos, exclude) then
                return stand
            end
        end
    end
    return nil
end

dangerActive = function()
    return LP:GetAttribute("Wanted") == true
        or LP:GetAttribute("PoliceArriveAt") ~= nil
        or LP:GetAttribute("SearchEndsAt") ~= nil
        or LP:GetAttribute("BackupArriveAt") ~= nil
        or LP:GetAttribute("BackupSearchEndsAt") ~= nil
        or LP:GetAttribute("SwatArriveAt") ~= nil
        or LP:GetAttribute("SwatHunted") == true
        or LP:GetAttribute("Arrested") == true
        or LP:GetAttribute("Downed") == true
end

local function insideHouse(plan)
    local hrp = getHRP()
    if not hrp then
        return false
    end
    local p = hrp.Position
    if not boxContains(plan.box, p) then
        return false
    end
    local door = plan.door
    local inward = Vector3.new(plan.box.CFrame.Position.X - door.Position.X, 0, plan.box.CFrame.Position.Z - door.Position.Z)
    if inward.Magnitude < 0.5 then
        return false
    end
    inward = inward.Unit
    local rel = p - door.Position
    -- must actually be past the door plane, not just standing in front of it
    return (rel.X * inward.X + rel.Z * inward.Z) > 1.6
end

-- Teleport in small 5.2-stud hops straight through walls / floors toward a target.
-- Hops are anchored CFrame steps (no gravity mid-hop); the server accepts small
-- jumps, so this replaces walking (Humanoid:MoveTo kept getting stuck on walls).
blinkToward = function(targetPos, maxHops)
    return hopToward(targetPos, { stopDist = 2.4, maxHops = maxHops or 10 })
end

local function lootHouse(plan, session)
    local function active()
        return State.AutoFarm and State.Session == session and ReplicatedStorage:GetAttribute("NightActive") == true
    end
    local exclude = {
        false,
        Workspace:FindFirstChild("Loot"),
        Workspace:FindFirstChild("Npcs"),
        Workspace:FindFirstChild("Guards"),
        Workspace:FindFirstChild("Police"),
    }
    local tried = {}
    local dirs8 = { {1,0}, {-1,0}, {0,1}, {0,-1}, {0.7,0.7}, {-0.7,0.7}, {0.7,-0.7}, {-0.7,-0.7} }
    for _ = 1, 30 do
        if not active() then return end
        if countStashed() >= hotbarCapacity() then return end
        if dangerActive() then
            logLine("loot: danger - aborting " .. plan.house.Name)
            return
        end
        local ch = getChar()
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        local head = ch and ch:FindFirstChild("Head")
        if not (ch and hrp and head) then return end
        exclude[1] = ch

        local best, bestPos
        local remaining = 0
        for _, it in ipairs(plan.items) do
            if not tried[it.model] and it.model.Parent ~= nil and it.model:GetAttribute("HeldBy") == nil then
                remaining = remaining + 1
                local pp = getLootPrimary(it.model)
                if pp then
                    local p = pp.Position
                    if (p - hrp.Position).Magnitude <= 80 then
                        if not best or it.value > best.value then
                            best, bestPos = it, p
                        end
                    end
                end
            end
        end
        if not best then
            logLine("loot: done " .. plan.house.Name .. " remaining=" .. remaining .. " stashed=" .. countStashed())
            return
        end

        -- find a standing spot with clear line of sight to the item
        local stance = nil
        local bestD2 = math.huge
        for _, rad in ipairs({ 2.4, 3.4, 1.6, 4.6 }) do
            for _, o in ipairs(dirs8) do
                local cand = Vector3.new(bestPos.X + o[1] * rad, bestPos.Y + 1.7, bestPos.Z + o[2] * rad)
                local eye = cand + Vector3.new(0, 1.4, 0)
                if rayClear(eye, bestPos, exclude) then
                    local dd = (cand - hrp.Position).Magnitude
                    if dd < bestD2 then
                        bestD2 = dd
                        stance = cand
                    end
                end
            end
            if stance then break end
        end
        if not stance then
            tried[best.model] = true
            logLine("loot: no stance for " .. best.name .. " at " .. fmtPos(bestPos))
        else
            hopToward(stance, { stopDist = 1.3, maxHops = 80 })
            task.wait(0.35)
            local ch2 = getChar()
            local h2 = ch2 and ch2:FindFirstChild("HumanoidRootPart")
            local head2 = ch2 and ch2:FindFirstChild("Head")
            local hum2 = ch2 and ch2:FindFirstChildOfClass("Humanoid")
            if h2 and head2 then
                local tw0 = os.clock()
                while hum2 and hum2.FloorMaterial == Enum.Material.Air and os.clock() - tw0 < 0.7 do
                    task.wait(0.08)
                end
                local ppNow = getLootPrimary(best.model)
                local tp = ppNow and ppNow.Position or bestPos
                local face = Vector3.new(tp.X, h2.Position.Y, tp.Z)
                if (face - h2.Position).Magnitude > 0.05 then
                    h2.CFrame = CFrame.lookAt(h2.Position, face)
                end
                task.wait(0.2)
                local d = (tp - h2.Position).Magnitude
                local clear = rayClear(head2.Position, tp, exclude)
                Remotes.LootGrab:FireServer(best.model)
                task.wait(0.45)
                if best.model.Parent ~= nil and best.model:GetAttribute("HeldBy") == LP.UserId then
                    Remotes.Hotbar:FireServer("Stash")
                    task.wait(0.45)
                    if best.model.Parent == nil then
                        logLine("loot: +" .. best.name .. " $" .. best.value .. " d=" .. string.format("%.1f", d))
                        setFarmStatus("Looting " .. plan.house.Name .. " (+$" .. best.value .. ")")
                    else
                        tried[best.model] = true
                        logLine("loot: stash failed " .. best.name)
                    end
                else
                    -- one retry
                    task.wait(0.3)
                    if best.model.Parent ~= nil and best.model:GetAttribute("HeldBy") == nil then
                        Remotes.LootGrab:FireServer(best.model)
                        task.wait(0.45)
                    end
                    if best.model.Parent ~= nil and best.model:GetAttribute("HeldBy") == LP.UserId then
                        Remotes.Hotbar:FireServer("Stash")
                        task.wait(0.45)
                        if best.model.Parent == nil then
                            logLine("loot: +" .. best.name .. " $" .. best.value .. " (retry)")
                            setFarmStatus("Looting " .. plan.house.Name .. " (+$" .. best.value .. ")")
                        else
                            tried[best.model] = true
                        end
                    else
                        tried[best.model] = true
                        logLine("loot: grab failed " .. best.name .. " $" .. best.value .. " d=" .. string.format("%.1f", d) .. " ray=" .. tostring(clear) .. " floor=" .. tostring(hum2 and hum2.FloorMaterial))
                    end
                end
            else
                tried[best.model] = true
            end
        end
    end
end

local function leaveHouse(plan, outward)
    local d = plan.door
    local hrp = getHRP()
    if not hrp then
        return
    end
    local outPos = d.Position + outward * 8.0
    hopToward(Vector3.new(outPos.X, hrp.Position.Y, outPos.Z), { stopDist = 1.6, maxHops = 30 })
    task.wait(0.3)
end

local function farmHouse(plan, session)
    local function active()
        return State.AutoFarm and State.Session == session and ReplicatedStorage:GetAttribute("NightActive") == true
    end
    if not active() then return end
    if countStashed() >= hotbarCapacity() then return end

    local door = plan.door
    local boxC = Vector3.new(plan.box.CFrame.Position.X, door.Position.Y, plan.box.CFrame.Position.Z)
    local outward = door.Position - boxC
    outward = Vector3.new(outward.X, 0, outward.Z)
    if outward.Magnitude < 0.5 then
        local lv = door.CFrame.LookVector
        outward = Vector3.new(lv.X, 0, lv.Z)
    end
    outward = outward.Unit

    local stand = door.Position + outward * 5.2
    setFarmStatus("Flying to " .. plan.house.Name .. " ($" .. formatNum(plan.value) .. ")")
    logLine("approach " .. plan.house.Name .. " door=" .. fmtPos(door.Position) .. " outward=" .. fmtPos(outward) .. " stand=" .. fmtPos(stand) .. " from " .. fmtPos(getHRP() and getHRP().Position))
    local okFly = flyTo(Vector3.new(stand.X, door.Position.Y - 1.9, stand.Z), { pause = 1.7 })
    if not active() then return end
    if not okFly then
        setFarmStatus("Flight interrupted - trying next house")
        logLine("fly to " .. plan.house.Name .. " failed")
        return
    end
    local hrp = getHRP()
    if not hrp then return end
    logLine("arrived " .. plan.house.Name .. " at " .. fmtPos(hrp.Position) .. " doorDist=" .. string.format("%.1f", (door.Position - hrp.Position).Magnitude) .. " doorOpen=" .. tostring(door:GetAttribute("Open")))
    -- Open the door
    if door:GetAttribute("Open") ~= true then
        local prompt = plan.prompt
        local pd = (prompt.Parent.Position - hrp.Position).Magnitude
        local maxd = (prompt.MaxActivationDistance or 8) - 0.3
        if pd > maxd then
            local dir = prompt.Parent.Position - hrp.Position
            dir = Vector3.new(dir.X, 0, dir.Z)
            if dir.Magnitude > 0.1 then
                local np = hrp.Position + dir.Unit * math.max(0, pd - maxd + 1.2)
                hrp.AssemblyLinearVelocity = Vector3.zero
                getChar():PivotTo(CFrame.new(np))
                task.wait(0.4)
            end
        end
        hrp = getHRP()
        if hrp and (prompt.Parent.Position - hrp.Position).Magnitude <= (prompt.MaxActivationDistance or 8) then
            pcall(fireproximityprompt, prompt)
            local t0 = os.clock()
            while os.clock() - t0 < 1.6 do
                if door:GetAttribute("Open") == true then break end
                task.wait(0.1)
            end
        end
        if door:GetAttribute("Open") ~= true then
            setFarmStatus("Door didn't open: " .. plan.house.Name)
            local h3 = getHRP()
            logLine("door failed " .. plan.house.Name .. " prompt=" .. tostring(prompt and prompt.Name) .. " enabled=" .. tostring(prompt and prompt.Enabled) .. " dist=" .. (h3 and prompt and string.format("%.1f", (prompt.Parent.Position - h3.Position).Magnitude) or "?"))
            return
        end
        logLine("door opened " .. plan.house.Name)
    end

    -- Hop inside (through the open door; hops pass walls so a blocked doorway
    -- doesn't matter)
    if not insideHouse(plan) then
        hrp = getHRP()
        if hrp then
            local houseHoriz = Vector3.new(plan.box.CFrame.Position.X, door.Position.Y, plan.box.CFrame.Position.Z)
            local inward = houseHoriz - door.Position
            inward = Vector3.new(inward.X, 0, inward.Z)
            if inward.Magnitude < 0.5 then
                inward = -outward
            end
            inward = inward.Unit
            local spot = door.Position + inward * 7.5
            hopToward(Vector3.new(spot.X, hrp.Position.Y, spot.Z), { stopDist = 1.6, maxHops = 20 })
            task.wait(0.4)
        end
    end
    if not insideHouse(plan) then
        local h4 = getHRP()
        setFarmStatus("Couldn't get into " .. plan.house.Name)
        logLine("not inside " .. plan.house.Name .. " pos=" .. fmtPos(h4 and h4.Position) .. " boxC=" .. fmtPos(plan.box.CFrame.Position) .. " boxS=" .. fmtPos(plan.box.Size))
        return
    end

    logLine("inside " .. plan.house.Name .. " at " .. fmtPos(getHRP() and getHRP().Position))
    setFarmStatus("Looting " .. plan.house.Name)
    lootHouse(plan, session)
    logLine("loot done " .. plan.house.Name .. " stashed=" .. countStashed())

    if active() and not dangerActive() then
        leaveHouse(plan, outward)
        logLine("left " .. plan.house.Name .. " pos=" .. fmtPos(getHRP() and getHRP().Position))
    end
end

-- When the cops are called: leave the house and hop far away (toward the town
-- truck side), then wait for the search to expire. No hovering, no map-wide
-- teleports.
local function escapeDanger(plan, session)
    local function active()
        return State.AutoFarm and State.Session == session and ReplicatedStorage:GetAttribute("NightActive") == true
    end
    local hrp = getHRP()
    if not hrp then return end
    local from = (plan and plan.box.CFrame.Position) or hrp.Position
    local truck = Workspace:FindFirstChild("Town") and Workspace.Town:FindFirstChild("Truck")
    local base = truck and truck:GetPivot().Position or Vector3.new(-224, 4, 1482)
    local dir = Vector3.new(base.X - from.X, 0, base.Z - from.Z)
    if dir.Magnitude < 1 then
        dir = Vector3.new(1, 0, 0)
    else
        dir = dir.Unit
    end
    local goal = Vector3.new(from.X + dir.X * 140, hrp.Position.Y, from.Z + dir.Z * 140)
    logLine("escape: running from " .. fmtPos(hrp.Position) .. " to " .. fmtPos(goal))
    setFarmStatus("Wanted - escaping...")
    hopToward(goal, { stopDist = 4, maxHops = 80 })
    local tw = os.clock()
    while active() and dangerActive() and os.clock() - tw < 55 do
        task.wait(0.4)
    end
    if active() then
        logLine("escape: alert cleared")
        setFarmStatus("Alert cleared - continuing")
    end
end

local function farmNight(session)
    local function active()
        return State.AutoFarm and State.Session == session and ReplicatedStorage:GetAttribute("NightActive") == true
    end
    State.FlyAbort = false
    local hum = getHum()
    if hum and hum:GetState() == Enum.HumanoidStateType.Climbing then
        pcall(function()
            hum:ChangeState(Enum.HumanoidStateType.Running)
        end)
    end
    -- Wait for the town to settle: loot, houses and doors are created a few
    -- seconds after arrival (Town attribute "CitySettling").
    local tw = os.clock()
    while active() and os.clock() - tw < 25 do
        local town = Workspace:FindFirstChild("Town")
        local lootFolder = Workspace:FindFirstChild("Loot")
        local b = town and town:FindFirstChild("Buildings")
        local settling = town and town:GetAttribute("CitySettling") == true
        if not settling and lootFolder and #lootFolder:GetChildren() > 100 and b and #b:GetChildren() > 0 then
            break
        end
        setFarmStatus("Waiting for town to load...")
        task.wait(0.6)
    end
    if not active() then return end
    if inTownTruck() then
        State.NoGuard = true
        exitTownTruck()
        State.NoGuard = false
    end
    if not active() then return end
    local plans = buildPlans()
    if #plans == 0 then
        for _ = 1, 4 do
            task.wait(1.0)
            if not active() then return end
            plans = buildPlans()
            if #plans > 0 then break end
        end
    end
    if #plans == 0 then
        setFarmStatus("No unlocked-house loot >= $" .. State.MinLootValue .. " - waiting for night end")
        logLine("farmNight: no plans")
        return
    end
    local names = {}
    for i = 1, math.min(5, #plans) do
        names[i] = plans[i].house.Name .. "($" .. plans[i].value .. ")"
    end
    logLine("farmNight start, plans=" .. #plans .. ": " .. table.concat(names, ", "))
    for _, plan in ipairs(plans) do
        if not active() then break end
        if countStashed() >= hotbarCapacity() then
            setFarmStatus("Hotbar full - waiting for night end")
            break
        end
        farmHouse(plan, session)
        if not active() then break end
        if dangerActive() then
            logLine("danger after " .. plan.house.Name .. " - escaping")
            escapeDanger(plan, session)
        end
    end
end

local function startNight()
    State.NoGuard = true
    State.FlyAbort = false
    local hideout = Workspace:FindFirstChild("Hideout")
    if not hideout then
        return false
    end
    local truck = hideout:FindFirstChild("Truck")
    local jbModel = truck and truck:FindFirstChild("JobBoard")
    local board = jbModel and jbModel:FindFirstChild("Board")
    local prompt = board and board:FindFirstChildWhichIsA("ProximityPrompt", true)
    if not (board and prompt) then
        return false
    end
    local stand = Vector3.new(board.Position.X, 7.9, board.Position.Z - 4.2)
    flyTo(stand, { pause = 1.7 })
    local hrp = getHRP()
    if not hrp then
        return false
    end
    local pg = LP:FindFirstChild("PlayerGui")
    local jb = pg and pg:FindFirstChild("JobBoardGui")
    -- Close a stale board window first so the prompt can be triggered fresh
    -- (the server needs the prompt trigger, not just an already-open GUI).
    if jb and jb.Enabled then
        local closeBtn = jb:FindFirstChild("Board")
        closeBtn = closeBtn and closeBtn:FindFirstChild("Close")
        if closeBtn then
            pressButton(closeBtn)
            task.wait(0.3)
        end
        jb = pg:FindFirstChild("JobBoardGui")
    end
    if not (jb and jb.Enabled) then
        if (prompt.Parent.Position - hrp.Position).Magnitude > (prompt.MaxActivationDistance or 9) - 0.5 then
            flyTo(stand, { pause = 1.7 })
        end
        pcall(fireproximityprompt, prompt)
        local t0 = os.clock()
        while os.clock() - t0 < 2.5 do
            task.wait(0.1)
            jb = pg:FindFirstChild("JobBoardGui")
            if jb and jb.Enabled then
                break
            end
        end
    end
    if not (jb and jb.Enabled) then
        logLine("startNight: board gui not open, pos=" .. fmtPos(getHRP() and getHRP().Position) .. " promptEnabled=" .. tostring(prompt.Enabled) .. " dist=" .. string.format("%.1f", (prompt.Parent.Position - hrp.Position).Magnitude))
        return false
    end
    local btn = jb:FindFirstChild("Board")
    btn = btn and btn:FindFirstChild("Cork")
    btn = btn and btn:FindFirstChild("Start")
    if not btn then
        return false
    end
    pressButton(btn)
    logLine("startNight: clicked Start")
    local t0 = os.clock()
    while os.clock() - t0 < 12 do
        if ReplicatedStorage:GetAttribute("NightActive") == true then
            break
        end
        task.wait(0.2)
    end
    if ReplicatedStorage:GetAttribute("NightActive") ~= true then
        logLine("startNight: night did not start")
        return false
    end
    logLine("startNight: night " .. tostring(ReplicatedStorage:GetAttribute("RunNight")) .. " started")
    task.wait(1.8)
    exitTownTruck()
    task.wait(0.5)
    return true
end

local function sellPhase(session, force)
    local function active()
        return force or (State.AutoFarm and State.Session == session)
    end
    local hideout = Workspace:FindFirstChild("Hideout")
    local sellBox = hideout and hideout:FindFirstChild("SellBox")
    local sellZone = sellBox and sellBox:FindFirstChild("SellZone")
    local lever = hideout and hideout:FindFirstChild("SellLever")
    local prompt = lever and lever:FindFirstChildWhichIsA("ProximityPrompt", true)
    if not (sellZone and prompt) then
        return false
    end
    local function stashed()
        local list = {}
        local bp = LP:FindFirstChild("Backpack")
        if bp then
            for _, t in ipairs(bp:GetChildren()) do
                if t:IsA("Tool") and hasTag(t, "StashedLoot") then
                    list[#list + 1] = t
                end
            end
        end
        return list
    end
    local tools = stashed()
    if #tools == 0 then
        return true
    end
    State.NoGuard = true
    logLine("sellPhase start, tools=" .. #tools .. " pos=" .. fmtPos(getHRP() and getHRP().Position))
    setFarmStatus("Selling " .. #tools .. " item(s)...")
    local zonePos = sellZone.Position
    local hrp = getHRP()
    if hrp and (hrp.Position - zonePos).Magnitude > 22 then
        flyTo(Vector3.new(zonePos.X - 4, zonePos.Y + 1.5, zonePos.Z + 7), { pause = 1.7 })
    end
    local sold = 0
    for _, tool in ipairs(tools) do
        if not active() then break end
        local bp = LP:FindFirstChild("Backpack")
        if bp and tool.Parent == bp then
            -- equip the stashed tool first (DropStashed needs the hotbar item equipped)
            pcall(function()
                local humNow = getHum()
                if humNow and tool.Parent == bp then
                    humNow:EquipTool(tool)
                end
            end)
            task.wait(0.35)
            local before = {}
            local lootFolder = Workspace:FindFirstChild("Loot")
            if lootFolder then
                for _, m in ipairs(lootFolder:GetChildren()) do
                    if m:GetAttribute("HeldBy") == LP.UserId then
                        before[m] = true
                    end
                end
            end
            Remotes.Hotbar:FireServer("DropStashed")
            local item
            local t0 = os.clock()
            while os.clock() - t0 < 2.2 do
                task.wait(0.1)
                lootFolder = Workspace:FindFirstChild("Loot")
                if lootFolder then
                    for _, m in ipairs(lootFolder:GetChildren()) do
                        if not before[m] and m:GetAttribute("HeldBy") == LP.UserId then
                            item = m
                            break
                        end
                    end
                end
                if item then break end
            end
            if item then
                local ch = getChar()
                local h = getHRP()
                if ch and h then
                    h.AssemblyLinearVelocity = Vector3.zero
                    ch:PivotTo(CFrame.new(zonePos.X, zonePos.Y + 2.6, zonePos.Z))
                    task.wait(0.45)
                    Remotes.LootRelease:FireServer()
                    task.wait(0.5)
                    local lpos = prompt.Parent.Position
                    local h2 = getHRP()
                    if h2 and ch then
                        h2.AssemblyLinearVelocity = Vector3.zero
                        ch:PivotTo(CFrame.new(lpos.X + 2, lpos.Y + 2.5, lpos.Z - 1.5))
                        task.wait(0.6)
                        local h3 = getHRP()
                        if h3 and (lpos - h3.Position).Magnitude <= (prompt.MaxActivationDistance or 8) then
                            pcall(fireproximityprompt, prompt)
                            task.wait(0.9)
                            sold = sold + 1
                            logLine("sold " .. tostring(item.Name) .. " cash=" .. tostring(LP:GetAttribute("Cash")) .. " quota=" .. tostring(ReplicatedStorage:GetAttribute("QuotaProgress")))
                        else
                            logLine("lever out of range pos=" .. fmtPos(h3 and h3.Position) .. " lpos=" .. fmtPos(lpos))
                        end
                    end
                end
            else
                logLine("DropStashed produced no held item for " .. tostring(tool.Name))
            end
        end
    end
    State.NoGuard = false
    setFarmStatus("Sold " .. sold .. " item(s) - cash $" .. formatNum(LP:GetAttribute("Cash") or 0))
    logLine("sellPhase done sold=" .. sold)
    return true
end

local function autoFarmLoop(session)
    while State.AutoFarm and State.Session == session do
        -- If the run was lost (quota / days), the game shows the RunLost screen
        -- and the Job Board won't start any more nights: stop instead of looping.
        if ReplicatedStorage:GetAttribute("RunFailing") == true or ReplicatedStorage:GetAttribute("RunLostAt") ~= nil then
            logLine("run lost (" .. tostring(ReplicatedStorage:GetAttribute("RunLostWhy")) .. ") - auto farm stopped")
            setFarmStatus("Run lost - click Lobby / start a new run")
            State.AutoFarm = false
            break
        end
        local night = ReplicatedStorage:GetAttribute("NightActive") == true
        local hrp = getHRP()
        if not hrp then
            task.wait(0.5)
            continue
        end
        local town = hrp.Position.Z > 700
        if not night then
            if town or not Workspace:FindFirstChild("Hideout") then
                setFarmStatus("Waiting to return to Hideout...")
                task.wait(1.0)
                continue
            end
            if State.AutoSell then
                sellPhase(session)
                State.NoGuard = false
            end
            if not (State.AutoFarm and State.Session == session) then
                break
            end
            setFarmStatus("Starting next night...")
            State.FarmPhase = nil
            local ok = startNight()
            State.NoGuard = false
            if not ok then
                setFarmStatus("Couldn't start night - retrying in 2s")
                task.wait(2.0)
            end
        else
            if not town then
                setFarmStatus("Waiting for map...")
                task.wait(1.0)
                continue
            end
            if State.FarmPhase ~= session then
                State.FarmPhase = session
                farmNight(session)
            end
            if State.AutoFarm and State.Session == session and ReplicatedStorage:GetAttribute("NightActive") == true then
                if countStashed() >= hotbarCapacity() then
                    setFarmStatus("Hotbar full - waiting for night to end...")
                end
                while State.AutoFarm and State.Session == session and ReplicatedStorage:GetAttribute("NightActive") == true do
                    task.wait(0.5)
                end
            end
        end
    end
    if State.Session == session then
        setFarmStatus("Idle")
    end
end

local function startAutoFarm()
    if State.AutoFarm then
        return
    end
    if not Workspace:FindFirstChild("Hideout") then
        Notify("Auto Farm", "Join a Criminal Simulator game first.", "x", 4)
        return
    end
    State.AutoFarm = true
    State.Session = State.Session + 1
    State.FarmPhase = nil
    State.FlyAbort = false
    State.NoGuard = false
    local session = State.Session
    task.spawn(function()
        local ok, err = pcall(autoFarmLoop, session)
        if not ok then
            setFarmStatus("Auto Farm error: " .. tostring(err))
            logLine("Auto Farm error: " .. tostring(err))
            State.AutoFarm = false
            State.NoGuard = false
            State.Escaping = false
            local h = getHRP()
            if h then
                h.Anchored = false
            end
        end
    end)
end

local function stopAutoFarm()
    State.AutoFarm = false
    State.Session = State.Session + 1
    State.FarmPhase = nil
    State.FlyAbort = true
    State.NoGuard = false
    State.Escaping = false
    setFarmStatus("Idle")
end

-- =============================================================================
--  ESP (pretty tracers, value labels, glow outlines)
-- =============================================================================
local ESP = {
    Enabled = false,
    Loot = true,
    Npc = true,
    Tracers = true,
    Labels = true,
    Glow = true,
    MinValue = 300,
    MaxDistance = 500,
    Gui = nil,
    Layer = nil,
    LabelPool = {},
    TracerPool = {},
    Highlights = {},
}

local function espColorForValue(v)
    if v >= 2000 then
        return Color3.fromRGB(255, 92, 240)
    elseif v >= 800 then
        return Color3.fromRGB(255, 209, 102)
    elseif v >= 300 then
        return Color3.fromRGB(79, 209, 255)
    end
    return Color3.fromRGB(175, 195, 215)
end

local function espParent()
    local ok, res = pcall(function()
        if gethui then
            return gethui()
        end
        return nil
    end)
    if ok and res then
        return res
    end
    ok, res = pcall(function()
        return game:GetService("CoreGui")
    end)
    if ok and res then
        return res
    end
    return LP:WaitForChild("PlayerGui")
end

local function espCreateLabel()
    local frame = Instance.new("Frame")
    frame.Name = "espLabel"
    frame.AnchorPoint = Vector2.new(0.5, 0.5)
    frame.AutomaticSize = Enum.AutomaticSize.X
    frame.Size = UDim2.fromOffset(40, 20)
    frame.BackgroundColor3 = Color3.fromRGB(8, 10, 16)
    frame.BackgroundTransparency = 0.18
    frame.BorderSizePixel = 0
    frame.ZIndex = 6
    frame.Visible = false
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 5)
    corner.Parent = frame
    local pad = Instance.new("UIPadding")
    pad.PaddingLeft = UDim.new(0, 6)
    pad.PaddingRight = UDim.new(0, 6)
    pad.PaddingTop = UDim.new(0, 2)
    pad.PaddingBottom = UDim.new(0, 2)
    pad.Parent = frame
    local stroke = Instance.new("UIStroke")
    stroke.Thickness = 1
    stroke.Color = Color3.fromRGB(120, 160, 255)
    stroke.Transparency = 0.2
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Parent = frame
    local text = Instance.new("TextLabel")
    text.Name = "Text"
    text.BackgroundTransparency = 1
    text.AutomaticSize = Enum.AutomaticSize.X
    text.Size = UDim2.fromOffset(0, 17)
    text.Font = Enum.Font.GothamBold
    text.TextSize = 12
    text.TextColor3 = Color3.fromRGB(235, 240, 250)
    text.RichText = true
    text.Text = ""
    text.Parent = frame
    frame.Parent = ESP.Layer
    return { frame = frame, text = text, stroke = stroke }
end

local function espCreateTracer()
    local f = Instance.new("Frame")
    f.Name = "espTracer"
    f.AnchorPoint = Vector2.new(0.5, 0.5)
    f.BorderSizePixel = 0
    f.BackgroundColor3 = Color3.new(1, 1, 1)
    f.BackgroundTransparency = 0.2
    f.ZIndex = 5
    f.Visible = false
    local grad = Instance.new("UIGradient")
    grad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.65),
        NumberSequenceKeypoint.new(0.5, 0.05),
        NumberSequenceKeypoint.new(1, 0.65),
    })
    grad.Parent = f
    f.Parent = ESP.Layer
    return f
end

local function espStart()
    if ESP.Enabled then
        return
    end
    ESP.Enabled = true
    local gui = Instance.new("ScreenGui")
    gui.Name = "FoxnameCriminalESP"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 9999
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = espParent()
    ESP.Gui = gui
    local layer = Instance.new("Frame")
    layer.Name = "Layer"
    layer.BackgroundTransparency = 1
    layer.Size = UDim2.fromScale(1, 1)
    layer.Parent = gui
    ESP.Layer = layer
    task.spawn(function()
        while ESP.Enabled do
            local ok, err = pcall(function()
                espUpdate()
            end)
            if not ok then
                -- swallow transient errors (streaming, character respawn)
            end
            task.wait(0.06)
        end
    end)
end

function espUpdate()
    local cam = Workspace.CurrentCamera
    if not cam or not ESP.Layer then
        return
    end
    local vp = cam.ViewportSize
    local ox, oy = vp.X * 0.5, vp.Y
    local hrp = getHRP()
    local origin = (hrp and hrp.Position) or cam.CFrame.Position
    local targets = {}

    if ESP.Loot then
        local lootFolder = Workspace:FindFirstChild("Loot")
        if lootFolder then
            for _, m in ipairs(lootFolder:GetChildren()) do
                if m:GetAttribute("HeldBy") == nil then
                    local v = tonumber(m:GetAttribute("Value")) or 0
                    if v >= ESP.MinValue then
                        local pp = getLootPrimary(m)
                        if pp then
                            local dist = (pp.Position - origin).Magnitude
                            if dist <= ESP.MaxDistance then
                                targets[#targets + 1] = {
                                    inst = m,
                                    pos = pp.Position,
                                    dist = dist,
                                    kind = "loot",
                                    color = espColorForValue(v),
                                    text = "$" .. formatNum(v) .. "  " .. m.Name,
                                }
                            end
                        end
                    end
                end
            end
        end
    end

    if ESP.Npc then
        local function addNpc(folderName, label, color)
            local folder = Workspace:FindFirstChild(folderName)
            if not folder then return end
            for _, m in ipairs(folder:GetChildren()) do
                local root = m:FindFirstChild("HumanoidRootPart") or m:FindFirstChild("UpperTorso") or m:FindFirstChild("Torso") or m:FindFirstChildWhichIsA("BasePart", true)
                if root and root:IsDescendantOf(Workspace) then
                    local dist = (root.Position - origin).Magnitude
                    if dist <= ESP.MaxDistance then
                        targets[#targets + 1] = {
                            inst = m,
                            pos = root.Position + Vector3.new(0, 1.4, 0),
                            dist = dist,
                            kind = "npc",
                            color = color,
                            text = label,
                        }
                    end
                end
            end
        end
        addNpc("Npcs", "Resident", Color3.fromRGB(190, 220, 255))
        addNpc("Guards", "Guard", Color3.fromRGB(255, 176, 84))
        addNpc("Police", "Police", Color3.fromRGB(255, 84, 84))
    end

    table.sort(targets, function(a, b)
        return a.dist < b.dist
    end)

    local limit = 120
    local active = {}
    local labelIdx, tracerIdx = 0, 0
    for i = 1, math.min(#targets, limit) do
        local t = targets[i]
        active[t.inst] = true
        local sp, onScreen = cam:WorldToViewportPoint(t.pos)
        if onScreen and sp.Z > 0 then
            if ESP.Tracers then
                tracerIdx = tracerIdx + 1
                local tr = ESP.TracerPool[tracerIdx]
                if not tr then
                    tr = espCreateTracer()
                    ESP.TracerPool[tracerIdx] = tr
                end
                local dx, dy = sp.X - ox, sp.Y - oy
                local len = math.sqrt(dx * dx + dy * dy)
                if len > 4 then
                    tr.Visible = true
                    tr.Size = UDim2.fromOffset(len, 1.6)
                    tr.Position = UDim2.fromOffset((ox + sp.X) * 0.5, (oy + sp.Y) * 0.5)
                    tr.Rotation = math.deg(math.atan2(dy, dx))
                    tr.BackgroundColor3 = t.color
                else
                    tr.Visible = false
                end
            end
            if ESP.Labels then
                labelIdx = labelIdx + 1
                local lb = ESP.LabelPool[labelIdx]
                if not lb then
                    lb = espCreateLabel()
                    ESP.LabelPool[labelIdx] = lb
                end
                lb.frame.Visible = true
                lb.frame.Position = UDim2.fromOffset(sp.X, sp.Y - 18)
                lb.stroke.Color = t.color
                lb.text.Text = string.format('<font color="#%s">%s</font>  <font color="#9AA6B2">%dm</font>', t.color:ToHex(), t.text, math.floor(t.dist))
            end
            if ESP.Glow then
                local hl = ESP.Highlights[t.inst]
                if not hl then
                    hl = Instance.new("Highlight")
                    hl.Name = "FoxnameESP"
                    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    hl.FillTransparency = 0.78
                    hl.OutlineTransparency = 0
                    hl.Adornee = t.inst
                    hl.Parent = Workspace.CurrentCamera
                    ESP.Highlights[t.inst] = hl
                end
                hl.FillColor = t.color
                hl.OutlineColor = t.color
                hl.Enabled = true
            end
        end
    end

    for i = tracerIdx + 1, #ESP.TracerPool do
        local tr = ESP.TracerPool[i]
        if tr then tr.Visible = false end
    end
    for i = labelIdx + 1, #ESP.LabelPool do
        local lb = ESP.LabelPool[i]
        if lb then lb.frame.Visible = false end
    end
    for inst, hl in pairs(ESP.Highlights) do
        if not active[inst] or not ESP.Glow then
            pcall(function()
                hl:Destroy()
            end)
            ESP.Highlights[inst] = nil
        end
    end
end

local function espStop()
    ESP.Enabled = false
    for inst, hl in pairs(ESP.Highlights) do
        pcall(function()
            hl:Destroy()
        end)
    end
    ESP.Highlights = {}
    ESP.LabelPool = {}
    ESP.TracerPool = {}
    if ESP.Gui then
        pcall(function()
            ESP.Gui:Destroy()
        end)
        ESP.Gui = nil
        ESP.Layer = nil
    end
end

-- =============================================================================
--  CUSTOM CURSOR
--  The game keeps UserInputService.MouseBehavior locked to LockCenter (shift
--  lock / first-person), so the normal mouse can't reach the WindUI window.
--  This feature unlocks the mouse, hides the default pointer and draws a custom
--  neon crosshair cursor. Press RightControl (or toggle it in Settings) to
--  switch it on/off. Enabled by default when the script loads.
-- =============================================================================
local Cursor = {
    Enabled = false,
    Gui = nil,
    Root = nil,
    Hooked = false,
    OldNewIndex = nil,
    Mt = nil,
    Loop = false,
    Over = false,
}

local function cursorBuildGui()
    local parent = espParent()
    local gui = Instance.new("ScreenGui")
    gui.Name = "FoxnameCustomCursor"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 2147483000
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = parent

    local root = Instance.new("Frame")
    root.Name = "Cursor"
    root.AnchorPoint = Vector2.new(0.5, 0.5)
    root.Size = UDim2.fromOffset(44, 44)
    root.BackgroundTransparency = 1
    root.Active = false
    root.Visible = false
    root.Parent = gui

    local ring = Instance.new("Frame")
    ring.Name = "Ring"
    ring.AnchorPoint = Vector2.new(0.5, 0.5)
    ring.Position = UDim2.fromScale(0.5, 0.5)
    ring.Size = UDim2.fromOffset(18, 18)
    ring.BackgroundTransparency = 1
    ring.Parent = root
    local corner1 = Instance.new("UICorner")
    corner1.CornerRadius = UDim.new(1, 0)
    corner1.Parent = ring
    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(0, 191, 255)
    stroke.Thickness = 1.8
    stroke.Transparency = 0.05
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Parent = ring

    local dot = Instance.new("Frame")
    dot.Name = "Dot"
    dot.AnchorPoint = Vector2.new(0.5, 0.5)
    dot.Position = UDim2.fromScale(0.5, 0.5)
    dot.Size = UDim2.fromOffset(4, 4)
    dot.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    dot.BorderSizePixel = 0
    dot.Parent = root
    local corner2 = Instance.new("UICorner")
    corner2.CornerRadius = UDim.new(1, 0)
    corner2.Parent = dot

    local function tick(name, size, offset, color)
        local t = Instance.new("Frame")
        t.Name = name
        t.AnchorPoint = Vector2.new(0.5, 0.5)
        t.Position = UDim2.new(0.5, offset.X, 0.5, offset.Y)
        t.Size = UDim2.fromOffset(size.X, size.Y)
        t.BackgroundColor3 = color
        t.BorderSizePixel = 0
        t.Parent = root
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(1, 0)
        c.Parent = t
        return t
    end
    local cyan = Color3.fromRGB(0, 191, 255)
    local pink = Color3.fromRGB(255, 105, 180)
    tick("Top", Vector2.new(2, 7), Vector2.new(0, -15), cyan)
    tick("Bottom", Vector2.new(2, 7), Vector2.new(0, 15), cyan)
    tick("Left", Vector2.new(7, 2), Vector2.new(-15, 0), pink)
    tick("Right", Vector2.new(7, 2), Vector2.new(15, 0), pink)

    Cursor.Gui = gui
    Cursor.Root = root
end

local function cursorHook()
    if Cursor.Hooked then
        return
    end
    local ok, mt = pcall(getrawmetatable, game)
    if not ok or not mt then
        return
    end
    local old = mt.__newindex
    Cursor.Mt = mt
    Cursor.OldNewIndex = old
    local function patched(self, prop, value)
        if Cursor.Enabled and self == UserInputService then
            -- swallow the game's mouse-lock requests while the custom cursor is on
            if prop == "MouseBehavior" and value ~= Enum.MouseBehavior.Default then
                return
            end
        end
        return old(self, prop, value)
    end
    pcall(setreadonly, mt, false)
    local ok2 = pcall(function()
        mt.__newindex = patched
    end)
    pcall(setreadonly, mt, true)
    if ok2 then
        Cursor.Hooked = true
    end
end

local function cursorUnhook()
    if Cursor.Mt and Cursor.OldNewIndex then
        pcall(setreadonly, Cursor.Mt, false)
        pcall(function()
            Cursor.Mt.__newindex = Cursor.OldNewIndex
        end)
        pcall(setreadonly, Cursor.Mt, true)
    end
    Cursor.Hooked = false
    Cursor.Mt = nil
    Cursor.OldNewIndex = nil
end

local function cursorRectHit(pos, obj)
    local ap, as = obj.AbsolutePosition, obj.AbsoluteSize
    return pos.X >= ap.X and pos.X <= ap.X + as.X and pos.Y >= ap.Y and pos.Y <= ap.Y + as.Y
end

-- True while the pointer is over the hub's WindUI UI (main window, floating open
-- button, dropdown list or tooltip). The neon cross is only shown there.
local function isPointerOverScriptUI(pos)
    local parent = espParent()
    local g = parent:FindFirstChild("WindUI")
    if not g then
        return false
    end
    local winFolder = g:FindFirstChild("Window")
    if winFolder then
        for _, c in ipairs(winFolder:GetChildren()) do
            if c:IsA("GuiObject") and c.Visible and c.AbsoluteSize.X > 8 and c.AbsoluteSize.Y > 8 then
                if cursorRectHit(pos, c) then
                    return true
                end
            end
        end
    end
    for _, nm in ipairs({ "WindUI/Dropdowns", "WindUI/Tooltips" }) do
        local dg = parent:FindFirstChild(nm)
        if dg then
            for _, c in ipairs(dg:GetChildren()) do
                if c:IsA("GuiObject") and c.Visible and c.AbsoluteSize.X > 20 and c.AbsoluteSize.Y > 20 then
                    if cursorRectHit(pos, c) then
                        return true
                    end
                end
            end
        end
    end
    return false
end

local function cursorLoop()
    if Cursor.Loop then
        return
    end
    Cursor.Loop = true
    task.spawn(function()
        while Cursor.Enabled do
            local root = Cursor.Root
            if root then
                if UserInputService.MouseBehavior ~= Enum.MouseBehavior.Default then
                    pcall(function()
                        UserInputService.MouseBehavior = Enum.MouseBehavior.Default
                    end)
                end
                local loc = UserInputService:GetMouseLocation()
                local over = false
                local ok, res = pcall(isPointerOverScriptUI, loc)
                if ok and res then
                    over = true
                end
                if over ~= Cursor.Over then
                    Cursor.Over = over
                    root.Visible = over
                end
                -- cross only over our UI: hide the system arrow there, show it elsewhere.
                -- Re-assert every tick in case another script flips MouseIconEnabled.
                local wantIcon = not over
                if UserInputService.MouseIconEnabled ~= wantIcon then
                    pcall(function()
                        UserInputService.MouseIconEnabled = wantIcon
                    end)
                end
                root.Position = UDim2.fromOffset(loc.X, loc.Y)
            end
            task.wait()
        end
        Cursor.Loop = false
    end)
end

local function setFreeCursor(v, silent)
    v = v and true or false
    if v == Cursor.Enabled then
        State.FreeCursor = v
        return
    end
    State.FreeCursor = v
    if v then
        cursorHook()
        Cursor.Enabled = true
        Cursor.Over = false
        -- normal arrow outside our UI; the cross replaces it only over the hub UI
        pcall(function()
            UserInputService.MouseIconEnabled = true
        end)
        pcall(function()
            UserInputService.MouseBehavior = Enum.MouseBehavior.Default
        end)
        cursorBuildGui()
        cursorLoop()
    else
        Cursor.Enabled = false
        if Cursor.Gui then
            pcall(function()
                Cursor.Gui:Destroy()
            end)
        end
        Cursor.Gui = nil
        Cursor.Root = nil
        pcall(function()
            UserInputService.MouseIconEnabled = true
        end)
        -- the game's camera script re-locks the mouse by itself (shift lock / FPS)
    end
    if not silent then
        Notify("Cursor", v and "Custom cursor ON - mouse unlocked (RightControl to toggle)" or "Custom cursor OFF - camera lock restored", "info", 3)
    end
end

UserInputService.InputBegan:Connect(function(input, _)
    if input.KeyCode == Enum.KeyCode.RightControl then
        setFreeCursor(not Cursor.Enabled)
    end
end)

-- =============================================================================
--  INFINITE STAMINA / CLIENT GOD MODE
-- =============================================================================
local infStaminaRunning = false
local clientGodRunning = false

local function restoreGodAttr()
    if not State.InfStamina and not State.ClientGod then
        pcall(function()
            LP:SetAttribute("God", nil)
        end)
    end
end

local function infStaminaLoop()
    if infStaminaRunning then
        return
    end
    infStaminaRunning = true
    task.spawn(function()
        while State.InfStamina do
            pcall(function()
                LP:SetAttribute("God", true)
            end)
            task.wait(0.3)
        end
        infStaminaRunning = false
        restoreGodAttr()
    end)
end

local function clientGodLoop()
    if clientGodRunning then
        return
    end
    clientGodRunning = true
    task.spawn(function()
        while State.ClientGod do
            pcall(function()
                LP:SetAttribute("God", true)
                LP:SetAttribute("StunnedUntil", 0)
                LP:SetAttribute("BittenUntil", 0)
                LP:SetAttribute("SlowedUntil", 0)
                local hum = getHum()
                if hum and hum.Health > 0 then
                    if hum.Health < hum.MaxHealth then
                        hum.Health = hum.MaxHealth
                    end
                    hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
                    hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
                end
            end)
            task.wait(0.05)
        end
        clientGodRunning = false
        restoreGodAttr()
    end)
end

-- =============================================================================
--  NOCLIP (+ "wall hop" teleport through walls)
--  The server pushes a character back out when it overlaps wall geometry, which
--  is why plain CanCollide=false "sticks" on walls. Walking into a wall now
--  teleports 5 studs to the other side (landing in open room space, which the
--  server accepts), plus the anti-rewind guard.
-- =============================================================================
local noclipRunning = false
local NoclipState = { Pos = nil, SamplePos = nil, SampleT = 0, HopCooldown = 0 }

local function noclipDesiredDir(hrp)
    -- 1) keyboard (camera relative)
    local cam = Workspace.CurrentCamera
    if cam then
        local look = cam.CFrame.LookVector
        local fwd = Vector3.new(look.X, 0, look.Z)
        if fwd.Magnitude < 0.01 then
            fwd = Vector3.new(0, 0, -1)
        else
            fwd = fwd.Unit
        end
        local r = cam.CFrame.RightVector
        local rgt = Vector3.new(r.X, 0, r.Z)
        if rgt.Magnitude < 0.01 then
            rgt = Vector3.new(1, 0, 0)
        else
            rgt = rgt.Unit
        end
        local dir = Vector3.zero
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir = dir + fwd end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir = dir - fwd end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir = dir + rgt end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir = dir - rgt end
        if dir.Magnitude > 0.05 then
            return dir.Unit, "keys"
        end
    end
    -- 2) Humanoid movement (game controls / mobile stick / MoveTo)
    local hum = getHum()
    if hum and hum.MoveDirection.Magnitude > 0.05 then
        local md = hum.MoveDirection
        return Vector3.new(md.X, 0, md.Z).Unit, "move"
    end
    -- 3) script MoveTo goal (auto farm)
    local goal = State.MoveGoal
    if goal then
        local d = goal - hrp.Position
        if d.Magnitude > 2.0 then
            return d.Unit, "goal"
        end
    end
    return Vector3.zero, nil
end

local function noclipLoop()
    if noclipRunning then
        return
    end
    noclipRunning = true
    NoclipState.Pos = nil
    NoclipState.SamplePos = nil
    NoclipState.SampleT = 0
    NoclipState.HopCooldown = 0
    task.spawn(function()
        local lastTick = 0
        while State.Noclip do
            local now = os.clock()
            local ch = getChar()
            local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            if ch and now - lastTick >= 0.1 then
                lastTick = now
                for _, d in ipairs(ch:GetDescendants()) do
                    if d:IsA("BasePart") and d.CanCollide then
                        d.CanCollide = false
                    end
                end
                if hum then
                    if hum:GetState() == Enum.HumanoidStateType.Climbing then
                        pcall(function()
                            hum:ChangeState(Enum.HumanoidStateType.Running)
                        end)
                    end
                    pcall(function()
                        hum:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
                    end)
                end
            end
            if hrp and hum then
                local guardOk = not State.FarmFlying and not State.NoGuard and not State.FlyEnabled and not State.Escaping
                if guardOk then
                    local actual = hrp.Position
                    -- anti-rewind guard (server snap-back while standing in a wall)
                    local last = NoclipState.Pos
                    if last then
                        local drift = (actual - last).Magnitude
                        if drift > 150 then
                            NoclipState.Pos = actual
                        elseif drift > 22 then
                            local rot = hrp.CFrame - hrp.CFrame.Position
                            hrp.CFrame = CFrame.new(last) * rot
                            actual = hrp.Position
                            logLine("noclip guard: rewound " .. string.format("%.0f", drift) .. " -> restored")
                        else
                            NoclipState.Pos = actual
                        end
                    else
                        NoclipState.Pos = actual
                    end
                    -- wall hop when movement is blocked
                    if now - NoclipState.SampleT >= 0.3 then
                        local dir, src = noclipDesiredDir(hrp)
                        local hopped = false
                        if dir.Magnitude > 0.05 then
                            local moved = NoclipState.SamplePos and (actual - NoclipState.SamplePos).Magnitude or 999
                            if moved < 0.8 and now >= NoclipState.HopCooldown then
                                local hopDir = dir
                                if src == "goal" and State.MoveGoal then
                                    local d3 = State.MoveGoal - actual
                                    if d3.Magnitude > 0.1 then
                                        hopDir = d3.Unit
                                    end
                                end
                                local dest = actual + hopDir * 5.2 + Vector3.new(0, 0.25, 0)
                                hrp.AssemblyLinearVelocity = Vector3.zero
                                ch:PivotTo(CFrame.new(dest))
                                NoclipState.Pos = dest
                                NoclipState.SamplePos = dest
                                NoclipState.SampleT = now
                                NoclipState.HopCooldown = now + 0.12
                                hopped = true
                                logLine("noclip hop (" .. tostring(src) .. ")")
                            end
                        end
                        if not hopped then
                            NoclipState.SamplePos = actual
                            NoclipState.SampleT = now
                        end
                    end
                else
                    NoclipState.Pos = hrp.Position
                    NoclipState.SamplePos = hrp.Position
                    NoclipState.SampleT = now
                end
            end
            RunService.Heartbeat:Wait()
        end
        local ch = getChar()
        if ch then
            for _, d in ipairs(ch:GetDescendants()) do
                if d:IsA("BasePart") then
                    d.CanCollide = true
                end
            end
            local hum = ch:FindFirstChildOfClass("Humanoid")
            if hum then
                pcall(function()
                    hum:SetStateEnabled(Enum.HumanoidStateType.Climbing, true)
                end)
            end
        end
        NoclipState.Pos = nil
        NoclipState.SamplePos = nil
        noclipRunning = false
    end)
end

-- =============================================================================
--  MOBILE FLY PAD (touch buttons for Fly on phones / tablets)
--  Shown automatically when Fly is enabled on a touch device. A D-pad moves
--  relative to the camera, and UP / DOWN control altitude.
-- =============================================================================
local MobileFly = {
    Forward = false,
    Back = false,
    Left = false,
    Right = false,
    Up = false,
    Down = false,
    Gui = nil,
    Buttons = {},
    Touches = {},
    Shown = false,
}

local function mobileFlySetButton(btn, pressed)
    local key = MobileFly.Buttons[btn]
    if not key then
        return
    end
    MobileFly[key] = pressed
    if pressed then
        btn.BackgroundColor3 = Color3.fromRGB(0, 110, 180)
        btn.BackgroundTransparency = 0.05
    else
        btn.BackgroundColor3 = Color3.fromRGB(8, 10, 16)
        btn.BackgroundTransparency = 0.25
    end
end

local function mobileFlyReleaseAll()
    for btn in pairs(MobileFly.Buttons) do
        mobileFlySetButton(btn, false)
    end
    MobileFly.Touches = {}
end

local function mobileFlyBuild()
    if MobileFly.Gui then
        return
    end
    local parent = espParent()
    local gui = Instance.new("ScreenGui")
    gui.Name = "FoxnameFlyMobile"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 2147482000
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Enabled = false
    gui.Parent = parent
    MobileFly.Gui = gui

    local function makeButton(holder, name, key, glyph, sub, pos, size, accent)
        local b = Instance.new("TextButton")
        b.Name = name
        b.AnchorPoint = Vector2.new(0.5, 0.5)
        b.Position = pos
        b.Size = size
        b.BackgroundColor3 = Color3.fromRGB(8, 10, 16)
        b.BackgroundTransparency = 0.25
        b.Text = ""
        b.AutoButtonColor = false
        b.BorderSizePixel = 0
        b.Active = true
        b.Parent = holder
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 16)
        c.Parent = b
        local st = Instance.new("UIStroke")
        st.Color = accent or Color3.fromRGB(0, 191, 255)
        st.Thickness = 1.6
        st.Transparency = 0.15
        st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        st.Parent = b
        local g = Instance.new("TextLabel")
        g.Name = "Glyph"
        g.BackgroundTransparency = 1
        g.AnchorPoint = Vector2.new(0.5, 0.5)
        g.Position = sub and UDim2.fromScale(0.5, 0.4) or UDim2.fromScale(0.5, 0.5)
        g.Size = UDim2.new(1, 0, 0, 34)
        g.Font = Enum.Font.GothamBold
        g.TextSize = sub and 22 or 26
        g.TextColor3 = Color3.fromRGB(235, 240, 250)
        g.Text = glyph
        g.Parent = b
        if sub then
            local l = Instance.new("TextLabel")
            l.Name = "Sub"
            l.BackgroundTransparency = 1
            l.AnchorPoint = Vector2.new(0.5, 0.5)
            l.Position = UDim2.fromScale(0.5, 0.76)
            l.Size = UDim2.new(1, 0, 0, 14)
            l.Font = Enum.Font.GothamBold
            l.TextSize = 12
            l.TextColor3 = accent or Color3.fromRGB(0, 191, 255)
            l.Text = sub
            l.Parent = b
        end
        MobileFly.Buttons[b] = key
        return b
    end

    -- D-pad on the left (above the movement thumbstick)
    local pad = Instance.new("Frame")
    pad.Name = "DPad"
    pad.AnchorPoint = Vector2.new(0, 1)
    pad.Position = UDim2.new(0, 22, 1, -160)
    pad.Size = UDim2.fromOffset(186, 186)
    pad.BackgroundTransparency = 1
    pad.Parent = gui
    makeButton(pad, "Forward", "Forward", "▲", nil, UDim2.new(0.5, 0, 0, 33), UDim2.fromOffset(64, 64))
    makeButton(pad, "Back", "Back", "▼", nil, UDim2.new(0.5, 0, 1, -33), UDim2.fromOffset(64, 64))
    makeButton(pad, "Left", "Left", "◀", nil, UDim2.new(0, 33, 0.5, 0), UDim2.fromOffset(64, 64))
    makeButton(pad, "Right", "Right", "▶", nil, UDim2.new(1, -33, 0.5, 0), UDim2.fromOffset(64, 64))
    local hub = Instance.new("Frame")
    hub.AnchorPoint = Vector2.new(0.5, 0.5)
    hub.Position = UDim2.fromScale(0.5, 0.5)
    hub.Size = UDim2.fromOffset(26, 26)
    hub.BackgroundColor3 = Color3.fromRGB(8, 10, 16)
    hub.BackgroundTransparency = 0.45
    hub.BorderSizePixel = 0
    hub.Parent = pad
    local hc = Instance.new("UICorner")
    hc.CornerRadius = UDim.new(1, 0)
    hc.Parent = hub

    -- UP / DOWN column on the right (above the jump / camera area)
    local col = Instance.new("Frame")
    col.Name = "Vertical"
    col.AnchorPoint = Vector2.new(1, 1)
    col.Position = UDim2.new(1, -22, 1, -160)
    col.Size = UDim2.fromOffset(78, 172)
    col.BackgroundTransparency = 1
    col.Parent = gui
    local pink = Color3.fromRGB(255, 105, 180)
    makeButton(col, "Up", "Up", "▲", "UP", UDim2.new(0.5, 0, 0, 40), UDim2.fromOffset(78, 72), pink)
    makeButton(col, "Down", "Down", "▼", "DOWN", UDim2.new(0.5, 0, 1, -40), UDim2.fromOffset(78, 72), pink)

    -- Touch hit-testing against the button rects (works even when several
    -- fingers are down and when a finger slides off a button).
    local function findButtonAt(pos)
        for btn in pairs(MobileFly.Buttons) do
            if btn.Visible then
                local ap, as = btn.AbsolutePosition, btn.AbsoluteSize
                if pos.X >= ap.X and pos.X <= ap.X + as.X and pos.Y >= ap.Y and pos.Y <= ap.Y + as.Y then
                    return btn
                end
            end
        end
        return nil
    end

    UserInputService.InputBegan:Connect(function(input, _)
        if not MobileFly.Gui or not MobileFly.Gui.Enabled then
            return
        end
        if input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end
        local btn = findButtonAt(input.Position)
        if btn then
            MobileFly.Touches[input] = btn
            mobileFlySetButton(btn, true)
        end
    end)

    UserInputService.InputChanged:Connect(function(input, _)
        if input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end
        local btn = MobileFly.Touches[input]
        if btn then
            local ap, as = btn.AbsolutePosition, btn.AbsoluteSize
            local p = input.Position
            local inside = p.X >= ap.X and p.X <= ap.X + as.X and p.Y >= ap.Y and p.Y <= ap.Y + as.Y
            mobileFlySetButton(btn, inside)
        end
    end)

    UserInputService.InputEnded:Connect(function(input, _)
        if input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end
        local btn = MobileFly.Touches[input]
        if btn then
            MobileFly.Touches[input] = nil
            local still = false
            for _, other in pairs(MobileFly.Touches) do
                if other == btn then
                    still = true
                    break
                end
            end
            if not still then
                mobileFlySetButton(btn, false)
            end
        end
    end)
end

local function isTouchDevice()
    local ok, res = pcall(function()
        return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
    end)
    return ok and res == true
end

-- forceShow (optional): true = show even on PC (preview), false = hide
local function updateMobileFlyPad(forceShow)
    local show
    if forceShow == true then
        show = true
    elseif forceShow == false then
        show = false
    else
        show = State.MobileFly == true and State.FlyEnabled == true and isTouchDevice()
    end
    if show then
        mobileFlyBuild()
    end
    if MobileFly.Gui then
        MobileFly.Gui.Enabled = show
    end
    MobileFly.Shown = show
    if not show then
        mobileFlyReleaseAll()
    end
end

-- =============================================================================
--  MANUAL FLY (anti-cheat aware: ground sync every <= 50 studs)
-- =============================================================================
local FlyManual = { Running = false, LastSyncPos = nil }

local function getFlyDir()
    local cam = Workspace.CurrentCamera
    if not cam then
        return Vector3.zero
    end
    -- W/S follow the full camera look direction (look down + W = dive, look up + W = climb),
    -- A/D strafe horizontally, Space = up, Ctrl / C = down, Shift = boost.
    local look3 = cam.CFrame.LookVector
    local look = cam.CFrame.LookVector
    local fwd = Vector3.new(look.X, 0, look.Z)
    if fwd.Magnitude < 0.01 then
        fwd = Vector3.new(0, 0, -1)
    else
        fwd = fwd.Unit
    end
    local r = cam.CFrame.RightVector
    local rgt = Vector3.new(r.X, 0, r.Z)
    if rgt.Magnitude < 0.01 then
        rgt = Vector3.new(1, 0, 0)
    else
        rgt = rgt.Unit
    end
    local m = Vector3.zero
    if UserInputService:IsKeyDown(Enum.KeyCode.W) then m = m + look3 end
    if UserInputService:IsKeyDown(Enum.KeyCode.S) then m = m - look3 end
    if UserInputService:IsKeyDown(Enum.KeyCode.D) then m = m + rgt end
    if UserInputService:IsKeyDown(Enum.KeyCode.A) then m = m - rgt end
    if UserInputService:IsKeyDown(Enum.KeyCode.Space) then m = m + Vector3.new(0, 1, 0) end
    if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.C) then
        m = m - Vector3.new(0, 1, 0)
    end
    -- mobile fly pad buttons (D-pad is camera-relative horizontal, UP/DOWN vertical)
    if MobileFly.Forward then m = m + fwd end
    if MobileFly.Back then m = m - fwd end
    if MobileFly.Right then m = m + rgt end
    if MobileFly.Left then m = m - rgt end
    if MobileFly.Up then m = m + Vector3.new(0, 1, 0) end
    if MobileFly.Down then m = m - Vector3.new(0, 1, 0) end
    return m
end

local function manualFlyLoop()
    if FlyManual.Running then
        return
    end
    FlyManual.Running = true
    local h0 = getHRP()
    FlyManual.LastSyncPos = h0 and h0.Position or Vector3.zero
    local hum0 = getHum()
    if hum0 then
        pcall(function()
            hum0:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
        end)
    end
    local lastT = os.clock()
    local syncStart, landAt = nil, nil
    while State.FlyEnabled and FlyManual.Running do
        local ch = getChar()
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        local now = os.clock()
        local dt = math.clamp(now - lastT, 0.001, 0.05)
        lastT = now
        if hrp and hum and not State.FarmFlying and not State.AutoFarm then
            local rot = hrp.CFrame - hrp.CFrame.Position
            if syncStart then
                -- Ground sync: stay unanchored until we land and the server
                -- refreshes its trusted anchor (~1s on the ground).
                if hum.FloorMaterial ~= Enum.Material.Air then
                    landAt = landAt or now
                    if now - landAt >= 1.0 then
                        syncStart, landAt = nil, nil
                        FlyManual.LastSyncPos = hrp.Position
                        hrp.Anchored = true
                    end
                else
                    landAt = nil
                    if now - syncStart > 3.0 then
                        syncStart, landAt = nil, nil
                        FlyManual.LastSyncPos = hrp.Position
                        hrp.Anchored = true
                    end
                end
            else
                local dir = getFlyDir()
                if dir.Magnitude > 0.01 then
                    local speed = math.clamp(State.FlySpeed or 55, 20, 70)
                    if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.RightShift) then
                        speed = speed * 1.8
                    end
                    local want = hrp.Position + dir.Unit * speed * dt
                    if State.FlySafe and FlyManual.LastSyncPos and (want - FlyManual.LastSyncPos).Magnitude > 50 then
                        hrp.Anchored = false
                        syncStart = now
                        landAt = nil
                    else
                        hrp.Anchored = true
                        hrp.CFrame = CFrame.new(want) * rot
                    end
                else
                    -- Hover: hold the exact position every frame so server rewinds
                    -- can't move us while Fly is on.
                    hrp.Anchored = true
                    hrp.CFrame = CFrame.new(hrp.Position) * rot
                end
            end
        end
        if State.FarmFlying and hrp then
            FlyManual.LastSyncPos = hrp.Position
        end
        RunService.Heartbeat:Wait()
    end
    FlyManual.Running = false
    local h2 = getHRP()
    if h2 then
        h2.Anchored = false
    end
    local hum2 = getHum()
    if hum2 then
        pcall(function()
            hum2:SetStateEnabled(Enum.HumanoidStateType.Climbing, true)
        end)
    end
end

-- =============================================================================
--  WINDOW / UI
-- =============================================================================
local windowTitle = gradient("Foxname - Criminal Simulator", Color3.fromRGB(0, 191, 255), Color3.fromRGB(255, 105, 180))

local Window = WindUI:CreateWindow({
    Title = windowTitle,
    Author = "discord.gg/Foxname",
    Theme = "Lunar Abyss",
    Size = UDim2.fromOffset(660, 430),
    Folder = "FoxnameCrimSim",
    SideBarWidth = 180,
    ScrollBarEnabled = true,
    Icon = "rbxassetid://82225829203828",
    BackgroundImageTransparency = 0.6,
    Background = "rbxassetid://133610205520685",
})

Window:SetToggleKey(nil)

Window:EditOpenButton({
    Title = "Open Foxname",
    Icon = "rbxassetid://86146615808159",
    CornerRadius = UDim.new(0, 16),
    StrokeThickness = 2,
    Draggable = true,
    Color = ColorSequence.new(Color3.fromRGB(0, 191, 255), Color3.fromRGB(255, 105, 180)),
    Enabled = true,
})

local GAME_ICON = "rbxthumb://type=GameIcon&id=10769851460&w=150&h=150"

-- =============================================================================
--  TAB: AUTO FARM
-- =============================================================================
local FarmTab = Window:Tab({ Title = "Auto Farm", Icon = "route" })

FarmTab:Paragraph({
    Title = "Foxname - Criminal Simulator",
    Desc = "Auto loot loop: night -> unlocked houses -> grab & stash -> sell at Sell Box -> repeat",
    Image = GAME_ICON,
    ImageSize = 56,
})

FarmTab:Section({ Title = "Money Loop", TextSize = 16, FontWeight = Enum.FontWeight.SemiBold })

FarmTab:Toggle({
    Title = "Enable Auto Farm",
    Value = false,
    Callback = function(v)
        if v then
            startAutoFarm()
        else
            stopAutoFarm()
        end
    end,
})

FarmTab:Slider({
    Title = "Min Loot Value",
    Step = 50,
    Value = { Min = 50, Max = 5000, Default = 300 },
    Callback = function(value)
        State.MinLootValue = value
    end,
})

FarmTab:Slider({
    Title = "Farm Fly Speed",
    Step = 5,
    Value = { Min = 30, Max = 70, Default = 55 },
    Callback = function(value)
        State.FlySpeed = value
    end,
})

FarmTab:Toggle({
    Title = "Auto Sell Stashed Items",
    Value = true,
    Callback = function(v)
        State.AutoSell = v
    end,
})

FarmTab:Section({ Title = "Manual Actions", TextSize = 16, FontWeight = Enum.FontWeight.SemiBold })

FarmTab:Button({
    Title = "Start Night Now",
    Icon = "play",
    Justify = "Center",
    Callback = function()
        if State.AutoFarm then
            Notify("Auto Farm", "Turn Auto Farm off first (it starts nights itself).", "info", 4)
            return
        end
        if ReplicatedStorage:GetAttribute("NightActive") == true then
            Notify("Auto Farm", "A night is already running.", "info", 4)
            return
        end
        task.spawn(function()
            local ok = startNight()
            State.NoGuard = false
            if ok then
                Notify("Auto Farm", "Night started.", "check", 3)
            else
                Notify("Auto Farm", "Couldn't start the night.", "x", 4)
            end
        end)
    end,
})

FarmTab:Button({
    Title = "Sell Stashed Now",
    Icon = "dollar-sign",
    Justify = "Center",
    Callback = function()
        if State.AutoFarm then
            Notify("Auto Farm", "Auto Farm is already handling selling.", "info", 4)
            return
        end
        task.spawn(function()
            local ok = sellPhase(0, true)
            if ok then
                Notify("Auto Farm", "Sell pass finished.", "check", 3)
            else
                Notify("Auto Farm", "Nothing to sell here.", "x", 4)
            end
        end)
    end,
})

FarmTab:Button({
    Title = "Force Stop Auto Farm",
    Icon = "square",
    Justify = "Center",
    Callback = function()
        stopAutoFarm()
    end,
})

farmStatus = FarmTab:Paragraph({ Title = "Status", Desc = "Idle" })

FarmTab:Section({ Title = "How it works", TextSize = 16, FontWeight = Enum.FontWeight.SemiBold })
FarmTab:Paragraph({
    Title = "Anti-cheat safe",
    Desc = "Flies in 55-stud legs with a short landing between each (the server rewinds jumps over ~80 studs). "
        .. "Enters only unlocked houses by opening the door and walking in. Grabs & stashes loot up to your hotbar slots "
        .. "(4, +1 per Hotbar Slots upgrade). When the night ends you return to the Hideout automatically and every stashed "
        .. "item is dropped into the Sell Zone and sold with the lever.",
})

-- =============================================================================
--  TAB: ESP
-- =============================================================================
local EspTab = Window:Tab({ Title = "ESP", Icon = "eye" })

EspTab:Paragraph({
    Title = "ESP",
    Desc = "Value-coloured tracers, labels and glow outlines for loot, residents, guards and police.",
})

EspTab:Section({ Title = "Visuals", TextSize = 16, FontWeight = Enum.FontWeight.SemiBold })

EspTab:Toggle({
    Title = "Enable ESP",
    Value = false,
    Callback = function(v)
        if v then
            espStart()
        else
            espStop()
        end
    end,
})

EspTab:Toggle({
    Title = "Loot ESP",
    Value = true,
    Callback = function(v)
        ESP.Loot = v
    end,
})

EspTab:Toggle({
    Title = "NPC ESP",
    Value = true,
    Callback = function(v)
        ESP.Npc = v
    end,
})

EspTab:Toggle({
    Title = "Tracers",
    Value = true,
    Callback = function(v)
        ESP.Tracers = v
    end,
})

EspTab:Toggle({
    Title = "Labels",
    Value = true,
    Callback = function(v)
        ESP.Labels = v
    end,
})

EspTab:Toggle({
    Title = "Glow Outlines",
    Value = true,
    Callback = function(v)
        ESP.Glow = v
    end,
})

EspTab:Slider({
    Title = "Min Value",
    Step = 50,
    Value = { Min = 0, Max = 5000, Default = 300 },
    Callback = function(value)
        ESP.MinValue = value
    end,
})

EspTab:Slider({
    Title = "Max Distance",
    Step = 25,
    Value = { Min = 100, Max = 2000, Default = 500 },
    Callback = function(value)
        ESP.MaxDistance = value
    end,
})

espStatus = EspTab:Paragraph({
    Title = "Colours",
    Desc = "$0-299 steel  |  $300-799 cyan  |  $800-1999 gold  |  $2000+ magenta",
})

-- =============================================================================
--  TAB: STAMINA
-- =============================================================================
local StamTab = Window:Tab({ Title = "Stamina", Icon = "zap" })

StamTab:Paragraph({
    Title = "Infinite Stamina",
    Desc = "Sprint forever. The game's SprintClient reads the local God attribute to skip stamina drain and breathing.",
})

StamTab:Toggle({
    Title = "Infinite Stamina",
    Value = false,
    Callback = function(v)
        State.InfStamina = v
        if v then
            infStaminaLoop()
        else
            restoreGodAttr()
        end
    end,
})

staminaStatus = StamTab:Paragraph({
    Title = "Status",
    Desc = "Off. Toggle on to sprint without draining stamina.",
})

-- =============================================================================
--  TAB: GOD MODE
-- =============================================================================
local GodTab = Window:Tab({ Title = "God Mode", Icon = "shield" })

GodTab:Paragraph({
    Title = "God Mode",
    Desc = "Server God Mode (UseGodMode remote) needs Forever God / God Mode charges (Robux). "
        .. "Attempts to spoof the pass (StudioBuyPass, local attributes, AdminPanel) are rejected server-side, "
        .. "so this tab gives you a client-side God Mode plus a shortcut to use the real one if you own it.",
})

GodTab:Section({ Title = "Client God Mode", TextSize = 16, FontWeight = Enum.FontWeight.SemiBold })

GodTab:Toggle({
    Title = "Enable Client God Mode",
    Value = false,
    Callback = function(v)
        State.ClientGod = v
        if v then
            clientGodLoop()
        else
            restoreGodAttr()
        end
    end,
})

GodTab:Button({
    Title = "Try Real God Mode (needs computer proximity)",
    Icon = "shield",
    Justify = "Center",
    Callback = function()
        task.spawn(function()
            local ok, res, msg = pcall(function()
                return Remotes.UseGodMode:InvokeServer()
            end)
            if not ok then
                Notify("God Mode", "Request failed.", "x", 4)
            elseif res then
                Notify("God Mode", "God Mode activated!", "check", 4)
            else
                Notify("God Mode", tostring(msg or "Not available"), "x", 5)
            end
        end)
    end,
})

godStatus = GodTab:Paragraph({
    Title = "What Client God Mode does",
    Desc = "Sets the local God flag (infinite stamina), keeps Health topped up every frame, "
        .. "clears local StunnedUntil / BittenUntil / SlowedUntil so tasers, dogs and slowdowns don't stop you.",
})

-- =============================================================================
--  TAB: MOVEMENT (Fly + Noclip)
-- =============================================================================
local MoveTab = Window:Tab({ Title = "Movement", Icon = "move" })

MoveTab:Paragraph({
    Title = "Fly + Noclip",
    Desc = "Anti-cheat aware flight: WASD to move, Space up, Ctrl / C down. "
        .. "Every 50 studs the fly takes a short ground-sync pause so the server's trusted anchor follows you.",
})

MoveTab:Section({ Title = "Fly", TextSize = 16, FontWeight = Enum.FontWeight.SemiBold })

MoveTab:Toggle({
    Title = "Enable Fly",
    Value = false,
    Callback = function(v)
        State.FlyEnabled = v
        if v then
            -- Fly steers with the camera, so turn the custom cursor off (mouse-look on).
            if Cursor.Enabled then
                setFreeCursor(false, true)
            end
            manualFlyLoop()
            if isTouchDevice() then
                Notify("Fly", "Mobile fly pad enabled (D-pad + UP/DOWN).", "info", 3)
            else
                Notify("Fly", "Fly ON: mouse = camera, W/S = look direction, A/D strafe, Space/Ctrl = up/down, Shift = boost. RightControl brings the cursor back.", "info", 5)
            end
        end
        updateMobileFlyPad()
    end,
})

MoveTab:Toggle({
    Title = "Mobile Fly Pad (touch controls)",
    Value = true,
    Callback = function(v)
        State.MobileFly = v
        updateMobileFlyPad()
    end,
})

MoveTab:Slider({
    Title = "Fly Speed (studs/s)",
    Step = 5,
    Value = { Min = 25, Max = 70, Default = 55 },
    Callback = function(value)
        State.FlySpeed = value
    end,
})

MoveTab:Toggle({
    Title = "Anti-cheat Safe Sync (recommended)",
    Value = true,
    Callback = function(v)
        State.FlySafe = v
        Notify("Fly", "Safe sync " .. (v and "enabled" or "disabled - server may rewind you"), "info", 4)
    end,
})

MoveTab:Toggle({
    Title = "Enable Noclip",
    Value = false,
    Callback = function(v)
        State.Noclip = v
        if v then
            noclipLoop()
        end
    end,
})

MoveTab:Paragraph({
    Title = "Noclip = CanCollide off + Wall Hop",
    Desc = "The server pushes a character back out when it overlaps wall geometry, so plain noclip sticks on walls. "
        .. "Now, when walking is blocked, it teleports 5 studs to the other side of the wall (accepted by the server), "
        .. "and a rewind guard snaps you back if the server ever pulls you. Auto Farm uses the same hops to walk to loot.",
})

flyStatus = MoveTab:Paragraph({
    Title = "Fly controls & anti-cheat note",
    Desc = "Fly ON turns the custom cursor off so the mouse controls the camera. "
        .. "W/S = camera look direction, A/D = strafe, Space = up, LeftCtrl / C = down, Shift = speed boost. "
        .. "Safe Sync lands you every 50 studs so the server accepts the new position; "
        .. "Auto Farm pauses the manual Fly while it is running. "
        .. "On phones/tablets a separate on-screen fly pad (D-pad + UP/DOWN) appears while Fly is enabled.",
})

-- =============================================================================
--  TAB: INFO
-- =============================================================================
local InfoTab = Window:Tab({ Title = "Info", Icon = "info" })

InfoTab:Paragraph({
    Title = "Foxname - Criminal Simulator",
    Desc = "Game place: 73251213967624 (Pigged Out Studios)  |  Theme: WindUI",
    Image = GAME_ICON,
    ImageSize = 64,
})

InfoTab:Paragraph({
    Title = "Auto Farm loop",
    Desc = "1. Fly to the Hideout truck job board, open it and press Start.\n"
        .. "2. Arrive in Town, hop off the truck, fly (55-stud legs) to unlocked houses with valuable loot.\n"
        .. "3. Open the door, walk in, grab items with line of sight and stash them (Hotbar).\n"
        .. "4. When the night ends you return to the Hideout automatically.\n"
        .. "5. Each stashed item is dropped, put in the Sell Zone, and sold with the Sell lever.\n"
        .. "6. Repeat. Cash = your cut of every sale (15% base); Quota also goes up, giving XP/levels.",
})

InfoTab:Paragraph({
    Title = "Colour legend",
    Desc = "ESP value tiers: steel < $300, cyan $300+, gold $800+, magenta $2000+.",
})

InfoTab:Paragraph({
    Title = "Custom Cursor",
    Desc = "The game locks the mouse to the camera (LockCenter), so the script window can't be clicked. "
        .. "The hub unlocks the mouse on load. The neon cross cursor is shown ONLY over the hub's own UI; "
        .. "over the game you get the normal arrow. Press RightControl (or use Settings) to switch between free cursor (UI) and locked camera (gameplay).",
})

-- =============================================================================
--  TAB: SETTINGS
-- =============================================================================
local SettingsTab = Window:Tab({ Title = "Settings", Icon = "settings" })

local themeNames = {}
for name in pairs(WindUI:GetThemes()) do
    table.insert(themeNames, name)
end
table.sort(themeNames)

SettingsTab:Dropdown({
    Title = "Theme",
    Values = themeNames,
    Value = "Lunar Abyss",
    Callback = function(option)
        local name = option
        if type(option) == "table" then
            name = option.Title or option.Value or name
        end
        pcall(function()
            WindUI:SetTheme(name)
        end)
    end,
})

SettingsTab:Section({ Title = "Cursor", TextSize = 16, FontWeight = Enum.FontWeight.SemiBold })

SettingsTab:Toggle({
    Title = "Custom Cursor (Unlock Mouse)",
    Value = true,
    Callback = function(v)
        setFreeCursor(v)
    end,
})

SettingsTab:Paragraph({
    Title = "Custom Cursor",
    Desc = "The game locks the mouse to the camera (LockCenter), so you can't click this window. "
        .. "While this is ON the mouse is unlocked: the neon cross cursor appears ONLY while the pointer is over this hub's UI "
        .. "(window, open button, dropdowns); elsewhere you get the normal arrow. "
        .. "Press RightControl (or this toggle) to switch back to the locked game camera.",
})

SettingsTab:Button({
    Title = "Toggle Custom Cursor (RightControl)",
    Icon = "mouse-pointer",
    Justify = "Center",
    Callback = function()
        setFreeCursor(not Cursor.Enabled)
    end,
})

SettingsTab:Section({ Title = "Session", TextSize = 16, FontWeight = Enum.FontWeight.SemiBold })

SettingsTab:Button({
    Title = "Unload Foxname",
    Icon = "power",
    Justify = "Center",
    Callback = function()
        if GENV.FoxnameCrimUnload then
            pcall(GENV.FoxnameCrimUnload)
        end
    end,
})

-- The mouse is locked by the game (LockCenter), so unlock it with the custom
-- cursor by default. RightControl / Settings toggles it off for camera lock.
setFreeCursor(true, true)

-- =============================================================================
--  EXTERNAL API (for console testing / other scripts)
-- =============================================================================
GENV.FoxnameCrimAPI = {
    State = State,
    ESP = ESP,
    FlyManual = FlyManual,
    Cursor = Cursor,
    SetCursor = setFreeCursor,
    MobileFly = MobileFly,
    ShowFlyPad = updateMobileFlyPad,
    FlyTo = function(t, o)
        State.FlyAbort = false
        return flyTo(t, o)
    end,
    StartAutoFarm = startAutoFarm,
    StopAutoFarm = stopAutoFarm,
    SetAutoFarm = function(v)
        if v then
            startAutoFarm()
        else
            stopAutoFarm()
        end
    end,
    StartNight = function()
        local ok = startNight()
        State.NoGuard = false
        return ok
    end,
    SellNow = function()
        local ok = sellPhase(0, true)
        State.NoGuard = false
        return ok
    end,
    EspStart = espStart,
    EspStop = espStop,
    SetEsp = function(v)
        if v then
            espStart()
        else
            espStop()
        end
    end,
    SetInfStamina = function(v)
        State.InfStamina = v
        if v then
            infStaminaLoop()
        else
            restoreGodAttr()
        end
    end,
    SetClientGod = function(v)
        State.ClientGod = v
        if v then
            clientGodLoop()
        else
            restoreGodAttr()
        end
    end,
    SetNoclip = function(v)
        State.Noclip = v
        if v then
            noclipLoop()
        end
    end,
    SetFly = function(v)
        State.FlyEnabled = v
        if v then
            manualFlyLoop()
        end
    end,
    TryRealGodMode = function()
        local ok, res, msg = pcall(function()
            return Remotes.UseGodMode:InvokeServer()
        end)
        if not ok then return false, "request failed" end
        return res, msg
    end,
}

-- =============================================================================
--  UNLOAD
-- =============================================================================
GENV.FoxnameCrimUnload = function()
    State.AutoFarm = false
    State.Session = State.Session + 1
    State.FlyEnabled = false
    State.Noclip = false
    State.InfStamina = false
    State.ClientGod = false
    State.FlyAbort = true
    State.NoGuard = false
    State.Escaping = false
    pcall(setFreeCursor, false, true)
    pcall(cursorUnhook)
    pcall(espStop)
    pcall(restoreGodAttr)
    if MobileFly.Gui then
        pcall(function()
            MobileFly.Gui:Destroy()
        end)
        MobileFly.Gui = nil
    end
    local h = getHRP()
    if h then
        h.Anchored = false
        pcall(function()
            h.CanCollide = true
        end)
    end
    local ch = getChar()
    if ch then
        for _, d in ipairs(ch:GetDescendants()) do
            if d:IsA("BasePart") then
                d.CanCollide = true
            end
        end
    end
    pcall(function()
        Window:Destroy()
    end)
    GENV.FoxnameCrimAPI = nil
    GENV.FoxnameCrimUnload = nil
end

Notify("Foxname", "Criminal Simulator hub loaded", "check", 4)
