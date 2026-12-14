-- Giảm lag Blox Fruits (Delta Mobile) - bản siêu nhựa
-- Hiệu ứng skill chỉ bị ẨN, không xóa, nên skill vẫn chạy bình thường

local SIEU_NHUA = true    -- bỏ vân, hình dán, vân mesh
local AN_SKILL = true     -- ẩn hiệu ứng skill
local MOI_KHUNG = 400     -- máy đứng hình lúc chạy thì giảm còn 200

if not game:IsLoaded() then game.Loaded:Wait() end

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local StarterGui = game:GetService("StarterGui")
local env = (getgenv and getgenv()) or _G

-- Chạy lại script thì ngắt kết nối cũ
if env.GiamLagConns then
    for _, c in ipairs(env.GiamLagConns) do c:Disconnect() end
end
env.GiamLagConns = {}

local AN = NumberSequence.new(1)

-- Thư mục hệ thống trong _WorldOrigin
local GIU = { EnemySpawns = true, Locations = true, PlayerSpawns = true }
-- Thư mục chứa đảo, NPC, quái, người chơi, thuyền
local BAO_VE = { Map = true, NPCs = true, Enemies = true, Characters = true, Boats = true }

-- Vật thể thuộc nhân vật, quái, tool, trái ác quỷ, rương
local function quanTrong(obj)
    local cha = obj
    while cha and cha ~= workspace do
        if cha:IsA("Tool") or cha.Name:find("Fruit") or cha.Name:find("Chest") then
            return true
        end
        if cha:IsA("Model") and cha:FindFirstChildOfClass("Humanoid") then
            return true
        end
        cha = cha.Parent
    end
    return false
end

-- moi = true nếu vật thể xuất hiện sau khi chạy script
local function laKhoiSkill(obj, moi)
    if not obj:IsDescendantOf(workspace) then return false end
    local dau = obj
    while dau.Parent ~= workspace do dau = dau.Parent end

    if dau.Name == "_WorldOrigin" then
        local cha = obj
        while cha ~= dau do
            if GIU[cha.Name] then return false end
            cha = cha.Parent
        end
        return true
    end

    -- Khối skill nằm ngoài: mới xuất hiện, đi xuyên được, không thuộc thứ quan trọng
    if not moi or BAO_VE[dau.Name] or dau == workspace.CurrentCamera then return false end
    return not obj.CanCollide and not quanTrong(obj)
end

local function xuLy(obj, moi)
    pcall(function()
        if obj:IsA("BasePart") then
            if obj:IsA("Terrain") then return end
            if AN_SKILL and laKhoiSkill(obj, moi) then
                -- LocalTransparencyModifier không bị hiệu ứng tween của skill ghi đè
                obj.LocalTransparencyModifier = 1
                obj.CastShadow = false
                return
            end
            obj.CastShadow = false
            if SIEU_NHUA then
                obj.Material = Enum.Material.SmoothPlastic
                obj.Reflectance = 0
                if obj:IsA("MeshPart") and not quanTrong(obj) then
                    obj.TextureID = ""
                end
            end
        elseif obj:IsA("ParticleEmitter") then
            obj.Enabled = false
            obj.Rate = 0
            obj.Lifetime = NumberRange.new(0)
            obj.Transparency = AN
        elseif obj:IsA("Trail") or obj:IsA("Beam") then
            obj.Enabled = false
            obj.Transparency = AN
        elseif obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles")
            or obj:IsA("Light") or obj:IsA("PostEffect") or obj:IsA("Clouds") then
            obj.Enabled = false
        elseif obj:IsA("Highlight") then
            obj.Enabled = false
        elseif obj:IsA("Explosion") then
            obj.Visible = false
        elseif obj:IsA("Atmosphere") then
            obj.Density = 0
            obj.Haze = 0
            obj.Glare = 0
        elseif SIEU_NHUA and (obj:IsA("Decal") or obj:IsA("Texture")) then
            obj.Transparency = 1
        elseif SIEU_NHUA and obj:IsA("SpecialMesh") and not quanTrong(obj) then
            obj.TextureId = ""
        elseif SIEU_NHUA and obj:IsA("SurfaceAppearance") then
            obj:Destroy()
        end
    end)
end

local function theoDoi(noi)
    if not noi then return end
    table.insert(env.GiamLagConns, noi.DescendantAdded:Connect(function(obj)
        xuLy(obj, true)
        -- Xử lý lại sau một nhịp, phòng khi skill chỉnh thuộc tính sau khi tạo
        task.defer(xuLy, obj, true)
    end))

    for i, obj in ipairs(noi:GetDescendants()) do
        xuLy(obj, false)
        if i % MOI_KHUNG == 0 then task.wait() end
    end
end

pcall(function()
    Lighting.GlobalShadows = false
    Lighting.FogEnd = 1e9
    Lighting.EnvironmentDiffuseScale = 0
    Lighting.EnvironmentSpecularScale = 0
end)
pcall(function()
    local t = workspace.Terrain
    t.WaterWaveSize = 0
    t.WaterWaveSpeed = 0
    t.WaterReflectance = 0
end)
pcall(function()
    settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
end)

theoDoi(Lighting)
theoDoi(workspace)

pcall(function()
    StarterGui:SetCore("SendNotification", {
        Title = "Giảm Lag",
        Text = "Đã bật chế độ siêu nhựa!",
        Duration = 5,
    })
end)
