-- Giảm lag Blox Fruits v4: xử lý một lần, sau đó chỉ theo dõi vài thư mục
-- KHÔNG đụng tới SeaBeasts và Enemies
if not game:IsLoaded() then game.Loaded:Wait() end

local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local env = (getgenv and getgenv()) or _G
if env.GiamLagConns then
    for _, c in ipairs(env.GiamLagConns) do c:Disconnect() end
end
env.GiamLagConns = {}
env.GiamLagId = (env.GiamLagId or 0) + 1 -- dừng vòng lặp của v3
local function noi(tinHieu, ham)
    table.insert(env.GiamLagConns, tinHieu:Connect(ham))
end

local AN = NumberSequence.new(1)
local MAU_BIEN = Color3.fromRGB(30, 110, 180)

local function tatHieuUng(o)
    if o:IsA("ParticleEmitter") then
        o.Enabled = false
        o.Transparency = AN
    elseif o:IsA("Trail") or o:IsA("Beam") or o:IsA("Smoke") or o:IsA("Fire")
        or o:IsA("Sparkles") or o:IsA("Light") or o:IsA("PostEffect") or o:IsA("Clouds") then
        o.Enabled = false
    elseif o:IsA("Atmosphere") then
        o.Density, o.Haze, o.Glare = 0, 0, 0
    end
end

-- Mặt biển: Camera.Part.Part1/Part2 (nhìn thấy) và _WorldOrigin.WaterBase-Plane (bên dưới)
local BIEN = {}
local function laBien(o)
    if not o:IsA("BasePart") then return false end
    if o.Name == "WaterBase-Plane" then return true end
    local cha = o.Parent
    return cha ~= nil and cha.Name == "Part" and cha.Parent == workspace.CurrentCamera
        and o.Size.X >= 400 and o.Size.Z >= 400
end

local function nhuaBien(o)
    BIEN[o] = true
    o.Material = Enum.Material.SmoothPlastic
    o.Color = MAU_BIEN
    o.Reflectance = 0
    o.CastShadow = false
    if o:IsA("MeshPart") then o.TextureID = "" end
    for _, con in ipairs(o:GetDescendants()) do
        -- Vân sóng chạy là Texture/Decal, xóa hẳn để game không bật lại
        if con:IsA("Texture") or con:IsA("Decal") or con:IsA("SurfaceAppearance")
            or con:IsA("Beam") or con:IsA("ParticleEmitter") then
            con:Destroy()
        end
    end
end

local function nhua(o)
    if laBien(o) then
        nhuaBien(o)
    elseif o:IsA("BasePart") then
        if o:IsA("Terrain") then return end
        o.Material = Enum.Material.SmoothPlastic
        o.Reflectance = 0
        o.CastShadow = false
        if o:IsA("MeshPart") then o.TextureID = "" end
    elseif o:IsA("Texture") or o:IsA("Decal") then
        o.Transparency = 1
    elseif o:IsA("SurfaceAppearance") then
        o:Destroy()
    else
        tatHieuUng(o)
    end
end

local function anHieuUng(o)
    if laBien(o) then
        nhuaBien(o) -- không được ẩn nước như hiệu ứng skill
    elseif o:IsA("BasePart") then
        local cha = o.Parent
        while cha and cha ~= workspace do
            local t = cha.Name
            if t == "EnemySpawns" or t == "Locations" or t == "PlayerSpawns" then return end
            cha = cha.Parent
        end
        o.LocalTransparencyModifier = 1
        o.CastShadow = false
    else
        tatHieuUng(o)
    end
end

-- Đảo tải thêm khi dịch chuyển: chia đều, mỗi khung 150 vật thể
local hang = {}
noi(RunService.Heartbeat, function()
    for _ = 1, 150 do
        local o = table.remove(hang)
        if not o then break end
        if o.Parent then pcall(nhua, o) end
    end
end)

local function quet(goc, ham)
    for i, o in ipairs(goc:GetDescendants()) do
        pcall(ham, o)
        if i % 500 == 0 then task.wait() end
    end
end

pcall(function()
    Lighting.GlobalShadows = false
    Lighting.FogStart, Lighting.FogEnd = 1e9, 1e9
    local t = workspace.Terrain
    t.WaterWaveSize, t.WaterWaveSpeed, t.WaterReflectance = 0, 0, 0
    for _, o in ipairs(t:GetChildren()) do tatHieuUng(o) end
end)
noi(Lighting.DescendantAdded, function(o) pcall(tatHieuUng, o) end)
quet(Lighting, tatHieuUng)

for _, f in ipairs(workspace:GetChildren()) do
    if f.Name == "Map" then
        noi(f.DescendantAdded, function(o) table.insert(hang, o) end)
        quet(f, nhua)
    elseif f.Name == "_WorldOrigin" then
        noi(f.DescendantAdded, function(o) pcall(anHieuUng, o) end)
        quet(f, anHieuUng)
    elseif f.Name == "Characters" then
        noi(f.DescendantAdded, function(o) pcall(tatHieuUng, o) end)
        quet(f, tatHieuUng)
    elseif f:IsA("BasePart") and laBien(f) then
        pcall(nhua, f)
    end
end

local function xetCamera(o)
    if o:IsA("BasePart") then
        local ten = o.Name:lower()
        if laBien(o) then
            nhuaBien(o)
        elseif ten:find("rain") or ten:find("snow") then
            o.LocalTransparencyModifier = 1
        end
    elseif o.Parent and laBien(o.Parent) then
        nhuaBien(o.Parent) -- vân sóng được gắn thêm sau
    else
        tatHieuUng(o)
    end
end
local cam = workspace.CurrentCamera
if cam then
    noi(cam.DescendantAdded, function(o) pcall(xetCamera, o) end)
    quet(cam, xetCamera)
end

-- Mỗi giây đặt lại vài tấm biển, phòng khi game đổi màu hoặc vật liệu
local id = env.GiamLagId
task.spawn(function()
    while env.GiamLagId == id do
        for o in pairs(BIEN) do
            if o.Parent then pcall(nhuaBien, o) else BIEN[o] = nil end
        end
        task.wait(1)
    end
end)
