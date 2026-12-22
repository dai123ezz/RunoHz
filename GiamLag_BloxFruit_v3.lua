-- Giảm lag Blox Fruits (Delta Mobile) - v3, tối ưu khi đánh boss
local SIEU_NHUA, AN_SKILL, BIEN_NHUA, TAT_THOI_TIET = true, true, true, true
local MAU_BIEN = Color3.fromRGB(30, 110, 180)
local NGAN_SACH = 0.0015  -- giây xử lý tối đa mỗi khung hình
local NGAN_SACH_DONG = 0.003 -- dùng khi hàng đợi hơn 1500 khối
local MOI_KHUNG = 400

if not game:IsLoaded() then game.Loaded:Wait() end

local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local env = (getgenv and getgenv()) or _G
if env.GiamLagConns then
    for _, c in ipairs(env.GiamLagConns) do c:Disconnect() end
end
env.GiamLagConns = {}
env.GiamLagDaAn = env.GiamLagDaAn or setmetatable({}, { __mode = "k" })
local daAn = env.GiamLagDaAn

local AN = NumberSequence.new(1)
local GIU = { EnemySpawns = true, Locations = true, PlayerSpawns = true }
local BAO_VE = { Map = true, NPCs = true, Enemies = true, Characters = true,
    Boats = true, SeaBeasts = true, SeaEvents = true }
local QUAI_BIEN = { "seabeast", "leviathan", "terrorshark", "piranha", "shark",
    "fishcrew", "ghostship" }

-- Nhớ kết quả theo model để không tìm lại cho từng mảnh
local laQuaiNho = setmetatable({}, { __mode = "k" })
local khongQuaiNho = {} -- xóa mỗi khung hình vì quái có thể tải chậm

local function laModelQuai(m)
    if laQuaiNho[m] then return true end
    if khongQuaiNho[m] then return false end
    local co = m:FindFirstChildOfClass("Humanoid")
        or m:FindFirstChildOfClass("AnimationController")
        or m:FindFirstChild("Health")
    if not co then
        local ten = m.Name:lower():gsub("[%s_%-]", "")
        for _, tu in ipairs(QUAI_BIEN) do
            if ten:find(tu, 1, true) then co = true break end
        end
    end
    if co then laQuaiNho[m] = true else khongQuaiNho[m] = true end
    return co and true or false
end

local function quanTrong(obj)
    local cha = obj
    while cha and cha ~= workspace do
        if cha:IsA("Model") then
            if laModelQuai(cha) then return true end
        elseif cha:IsA("Tool") then
            return true
        end
        local ten = cha.Name
        if BAO_VE[ten] and ten ~= "Map" or ten:find("Fruit", 1, true) or ten:find("Chest", 1, true) then
            return true
        end
        cha = cha.Parent
    end
    return false
end

local BIEN = setmetatable({}, { __mode = "k" })

local function laBien(obj)
    if obj.Name:find("WaterBase", 1, true) then return true end
    local s = obj.Size
    -- Loại mảnh nhỏ ngay từ đầu, hầu hết mảnh skill dừng ở đây
    if s.X < 100 or s.Z < 100 or s.Y >= math.min(s.X, s.Z) / 4 then return false end
    return obj:IsA("MeshPart") and obj:FindFirstChildWhichIsA("Bone", true) ~= nil
        and not quanTrong(obj)
end

local function toBien(obj)
    obj.Material = Enum.Material.SmoothPlastic
    obj.Color = MAU_BIEN
    obj.Reflectance = 0
    obj.CastShadow = false
end

local function nhuaHoaBien(obj)
    BIEN[obj] = true
    toBien(obj)
    if obj:IsA("MeshPart") then obj.TextureID = "" end
    for _, con in ipairs(obj:GetDescendants()) do
        if con:IsA("Bone") or con:IsA("SurfaceAppearance") then
            con:Destroy()
        elseif con:IsA("Texture") or con:IsA("Decal") then
            con.Transparency = 1
        end
    end
end

local function laKhoiSkill(obj, moi)
    local dau = obj
    while dau and dau.Parent ~= workspace do dau = dau.Parent end
    if not dau then return false end

    if dau.Name == "_WorldOrigin" then
        -- Chỉ xét tên thư mục, không tìm Humanoid
        local cha = obj
        while cha ~= dau do
            if GIU[cha.Name] then return false end
            cha = cha.Parent
        end
        return true
    end

    if not moi or BAO_VE[dau.Name] or dau == workspace.CurrentCamera or obj.CanCollide then
        return false
    end
    return not quanTrong(obj)
end

local function anKhoi(obj)
    obj.LocalTransparencyModifier = 1
    obj.CastShadow = false
end

local function laMua(obj)
    local cam = workspace.CurrentCamera
    if not cam or not obj:IsDescendantOf(cam) then return false end
    -- Xét cả Model/Folder cha, vì hạt mưa con thường chỉ tên là Part hay Drop
    local cha = obj
    while cha and cha ~= cam do
        local ten = cha.Name:lower()
        if ten:find("rain") or ten:find("snow") or ten:find("storm") or ten:find("weather") then
            return true
        end
        cha = cha.Parent
    end
    return false
end

local function xuLyKhoi(obj, moi)
    if obj:IsA("Terrain") then return end
    if AN_SKILL and laKhoiSkill(obj, moi) then
        anKhoi(obj)
        daAn[obj] = true
    elseif BIEN_NHUA and laBien(obj) then
        nhuaHoaBien(obj)
    elseif TAT_THOI_TIET and laMua(obj) then
        anKhoi(obj)
    else
        if daAn[obj] then
            obj.LocalTransparencyModifier = 0
            daAn[obj] = nil
        end
        obj.CastShadow = false
        if SIEU_NHUA then
            obj.Material = Enum.Material.SmoothPlastic
            obj.Reflectance = 0
            if obj:IsA("MeshPart") and not quanTrong(obj) then obj.TextureID = "" end
        end
    end
end

-- Hiệu ứng: tắt thẳng, không cần dò cây thư mục
local function xuLyHieuUng(obj)
    if obj:IsA("ParticleEmitter") then
        obj.Enabled = false
        obj.Rate = 0
        obj.Lifetime = NumberRange.new(0)
        obj.Transparency = AN
    elseif obj:IsA("Trail") or obj:IsA("Beam") then
        obj.Enabled = false
        obj.Transparency = AN
    elseif obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") or obj:IsA("Light")
        or obj:IsA("PostEffect") or obj:IsA("Clouds") or obj:IsA("Highlight") then
        obj.Enabled = false
    elseif obj:IsA("Explosion") then
        obj.Visible = false
    elseif obj:IsA("Atmosphere") then
        obj.Density, obj.Haze, obj.Glare = 0, 0, 0
    elseif SIEU_NHUA and (obj:IsA("Decal") or obj:IsA("Texture")) then
        obj.Transparency = 1
    elseif SIEU_NHUA and obj:IsA("SpecialMesh") and not quanTrong(obj) then
        obj.TextureId = ""
    elseif SIEU_NHUA and obj:IsA("SurfaceAppearance") then
        obj:Destroy()
    end
end

local hang, dau, cuoi = {}, 1, 0
local function xepHang(obj)
    cuoi = cuoi + 1
    hang[cuoi] = obj
end

local function themMoi(obj)
    if obj:IsA("BasePart") then
        -- Không xử lý ngay, chia đều qua các khung hình
        xepHang(obj)
    elseif BIEN_NHUA and obj:IsA("Bone") then
        local luoi = obj:FindFirstAncestorWhichIsA("MeshPart")
        if luoi and (BIEN[luoi] or luoi.Size.X >= 100) then xepHang(luoi) end
    else
        pcall(xuLyHieuUng, obj)
        -- Quái tải chậm: hiện lại các mảnh đã ẩn nhầm
        if obj:IsA("Humanoid") or obj:IsA("AnimationController") or obj.Name == "Health" then
            local m = obj.Parent
            if m and m:IsA("Model") then
                khongQuaiNho[m] = nil
                for _, p in ipairs(m:GetDescendants()) do
                    if daAn[p] then xepHang(p) end
                end
            end
        end
    end
end

table.insert(env.GiamLagConns, RunService.Heartbeat:Connect(function()
    table.clear(khongQuaiNho)
    -- Tồn đọng nhiều thì tạm tăng thời gian xử lý để đuổi kịp
    local ngan = (cuoi - dau > 1500) and NGAN_SACH_DONG or NGAN_SACH
    local het = os.clock() + ngan
    while dau <= cuoi and os.clock() < het do
        local obj = hang[dau]
        hang[dau] = nil
        dau = dau + 1
        if obj.Parent then pcall(xuLyKhoi, obj, true) end
    end
    if dau > cuoi then dau, cuoi = 1, 0 end
end))

local function chinhMoiTruong()
    pcall(function()
        Lighting.GlobalShadows = false
        Lighting.FogStart, Lighting.FogEnd = 1e9, 1e9
        Lighting.EnvironmentDiffuseScale = 0
        Lighting.EnvironmentSpecularScale = 0
        local t = workspace.Terrain
        t.WaterWaveSize, t.WaterWaveSpeed, t.WaterReflectance = 0, 0, 0
    end)
end

local function theoDoi(noi)
    table.insert(env.GiamLagConns, noi.DescendantAdded:Connect(themMoi))
    for i, obj in ipairs(noi:GetDescendants()) do
        if obj:IsA("BasePart") then
            pcall(xuLyKhoi, obj, false)
        else
            pcall(xuLyHieuUng, obj)
        end
        if i % MOI_KHUNG == 0 then task.wait() end
    end
end

chinhMoiTruong()
pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
theoDoi(Lighting)
theoDoi(workspace)

-- Bỏ tham chiếu tới vật thể đã rời khỏi game
local function donBang(bang)
    for o in pairs(bang) do
        if not o.Parent then bang[o] = nil end
    end
end

-- Vòng 3 giây chỉ đặt lại vài thuộc tính, không quét GetDescendants
env.GiamLagId = (env.GiamLagId or 0) + 1
local id = env.GiamLagId
task.spawn(function()
    local dem = 0
    while env.GiamLagId == id do
        task.wait(3)
        dem = dem + 1
        -- Mỗi bảng dọn 30 giây một lần, lệch nhau 9-12 giây để không dồn một khung
        local nhip = dem % 10
        if nhip == 0 then
            donBang(daAn)
        elseif nhip == 3 then
            donBang(laQuaiNho)
        elseif nhip == 6 then
            donBang(BIEN)
        end
        if TAT_THOI_TIET then
            chinhMoiTruong()
            for _, o in ipairs(Lighting:GetChildren()) do pcall(xuLyHieuUng, o) end
        end
        for o in pairs(BIEN) do pcall(toBien, o) end
    end
end)
