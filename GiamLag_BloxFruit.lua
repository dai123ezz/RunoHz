-- Giảm lag Blox Fruits (Delta Mobile)
-- Bản tối đa: tắt hiệu ứng, ẩn khối hiệu ứng skill, bỏ vân bề mặt
-- Đảo, địa hình, NPC, trái giữ nguyên

local TAT_DEN = true      -- tắt đèn (PointLight, SpotLight, SurfaceLight)
local MOI_KHUNG = 500     -- số vật thể xử lý mỗi khung hình (máy yếu có thể giảm còn 200)

if not game:IsLoaded() then game.Loaded:Wait() end

local Lighting = game:GetService("Lighting")
local StarterGui = game:GetService("StarterGui")
local env = (getgenv and getgenv()) or _G

-- Chạy lại script thì ngắt kết nối cũ để không bị chồng
if env.GiamLagConns then
    for _, c in ipairs(env.GiamLagConns) do c:Disconnect() end
end
env.GiamLagConns = {}

local AN = NumberSequence.new(1) -- trong suốt hoàn toàn

local XOA_VAN = true      -- bỏ vân, hình dán, chuyển mọi khối sang nhựa trơn
local AN_KHOI_SKILL = true -- ẩn khối 3D của skill

-- Thư mục hệ thống trong _WorldOrigin, không được đụng vào
local GIU = { EnemySpawns = true, Locations = true, PlayerSpawns = true }

local function laKhoiHieuUng(obj)
    local goc = workspace:FindFirstChild("_WorldOrigin")
    if not goc or not obj:IsDescendantOf(goc) then return false end
    local cha = obj
    while cha and cha ~= goc do
        if GIU[cha.Name] then return false end
        cha = cha.Parent
    end
    return true
end

local function xuLy(obj)
    pcall(function()
        if obj:IsA("BasePart") and not obj:IsA("Terrain") then
            if AN_KHOI_SKILL and laKhoiHieuUng(obj) then
                -- Chỉ ẩn, không xóa để skill không bị lỗi
                obj.Transparency = 1
                obj.CastShadow = false
            elseif XOA_VAN then
                obj.Material = Enum.Material.SmoothPlastic
                obj.Reflectance = 0
                obj.CastShadow = false
            end
        elseif XOA_VAN and (obj:IsA("Decal") or obj:IsA("Texture")) then
            obj.Transparency = 1
        elseif XOA_VAN and obj:IsA("SurfaceAppearance") then
            obj:Destroy()
        elseif obj:IsA("ParticleEmitter") then
            -- Skill thường gọi :Emit() nên chỉ Enabled = false là chưa đủ
            obj.Enabled = false
            obj.Rate = 0
            obj.Lifetime = NumberRange.new(0)
            obj.Transparency = AN
        elseif obj:IsA("Trail") or obj:IsA("Beam") then
            obj.Enabled = false
        elseif obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") then
            obj.Enabled = false
        elseif obj:IsA("Explosion") then
            obj.Visible = false
        elseif obj:IsA("PostEffect") then -- Blur, Bloom, SunRays, ColorCorrection...
            obj.Enabled = false
        elseif obj:IsA("Atmosphere") then
            obj.Density = 0
            obj.Haze = 0
            obj.Glare = 0
        elseif obj:IsA("Clouds") then
            obj.Enabled = false
        elseif TAT_DEN and obj:IsA("Light") then
            obj.Enabled = false
        end
    end)
end

local function theoDoi(noi)
    if not noi then return end
    -- Hiệu ứng mới xuất hiện (skill, đánh thường...) cũng bị tắt
    table.insert(env.GiamLagConns, noi.DescendantAdded:Connect(xuLy))

    for i, obj in ipairs(noi:GetDescendants()) do
        xuLy(obj)
        if i % MOI_KHUNG == 0 then task.wait() end -- chia nhỏ để không đứng máy
    end
end

-- Đồ họa chung
pcall(function()
    Lighting.GlobalShadows = false
    Lighting.FogEnd = 1e9
end)
pcall(function()
    local t = workspace.Terrain
    t.WaterWaveSize = 0
    t.WaterWaveSpeed = 0
    t.WaterReflectance = 0
    t.Decoration = false
end)
pcall(function()
    settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
end)

theoDoi(Lighting)
theoDoi(workspace)
theoDoi(workspace.CurrentCamera)

pcall(function()
    StarterGui:SetCore("SendNotification", {
        Title = "Giảm Lag",
        Text = "Đã tắt hiệu ứng!",
        Duration = 5,
    })
end)
