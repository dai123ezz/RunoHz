-- Giảm Lag + Pity Timer Leviathan (Blox Fruits, Delta Mobile)
-- Bản đã sửa lỗi. Chỗ nào đổi so với bản cũ có ghi chú [SỬA] hoặc [MỚI].

if not game:IsLoaded() then game.Loaded:Wait() end

--==================== PHẦN 1: GIẢM LAG ====================
task.spawn(function()
    -- Bản tối đa: tắt hiệu ứng, ẩn/xóa khối hiệu ứng skill, bỏ vân bề mặt.
    -- Mọi khối (đảo, NPC, nhân vật...) chuyển sang nhựa trơn, Decal/Texture làm trong suốt.

    local TAT_DEN = true       -- tắt đèn (PointLight, SpotLight, SurfaceLight)
    local MOI_KHUNG = 500      -- số vật thể xử lý mỗi khung hình (máy yếu có thể giảm còn 200)

    local XOA_VAN = true       -- bỏ vân, hình dán, chuyển mọi khối sang nhựa trơn
    local AN_KHOI_SKILL = true -- ẩn khối 3D của skill
    local AN_PHU_KIEN = true   -- ẩn phụ kiện, quần áo của người chơi khác và NPC
    local XOA_HIEU_UNG = true  -- [MỚI] hiệu ứng MỚI xuất hiện khi chơi (skill, đánh thường...) bị XÓA HẲN, không chỉ ẩn
                               -- (chỉ xóa ở máy bạn. Nếu skill bị lỗi/đơ thì đổi thành false)
    local THEM_THU_MUC = {}    -- [MỚI] tên thư mục con của workspace cũng chứa hiệu ứng skill, ví dụ {"Effects"}
    local GIAM_MESH = true     -- [MỚI] mesh dùng mức chi tiết thấp nhất (RenderFidelity.Performance)
    local GIOI_HAN_FPS = 0     -- 0 = không đổi; 30 = khóa 30 FPS cho đỡ nóng máy, đỡ giật
    local HIEN_BANG = true     -- hiện số FPS và nút TẮT HÌNH (dùng khi treo máy)

    local Lighting = game:GetService("Lighting")
    local StarterGui = game:GetService("StarterGui")
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local me = Players.LocalPlayer
    local env = (getgenv and getgenv()) or _G

    -- Chạy lại script thì ngắt kết nối cũ để không bị chồng
    if env.GiamLagConns then
        for _, c in ipairs(env.GiamLagConns) do pcall(function() c:Disconnect() end) end
    end
    env.GiamLagConns = {}

    local AN = NumberSequence.new(1) -- trong suốt hoàn toàn

    -- Gán thuộc tính an toàn: thuộc tính nào lỗi thì bỏ qua, không chặn các dòng sau
    local function set(o, p, v)
        pcall(function() o[p] = v end)
    end

    -- Vật thể có thuộc nhân vật của người khác (người chơi hoặc NPC) không
    local function cuaNguoiKhac(obj)
        local m = obj:FindFirstAncestorOfClass("Model")
        while m and not m:FindFirstChildOfClass("Humanoid") do
            m = m:FindFirstAncestorOfClass("Model")
        end
        return m ~= nil and m ~= me.Character and m.Name ~= me.Name
    end

    -- Thư mục hệ thống trong _WorldOrigin, không được đụng vào
    -- (nếu bật xóa mà game lỗi, thử thêm tên thư mục liên quan vào đây)
    local GIU = { EnemySpawns = true, Locations = true, PlayerSpawns = true }

    -- [SỬA 8] Lưu sẵn _WorldOrigin thay vì tìm lại cho từng vật thể
    local goc
    local function layGoc()
        if not goc or not goc.Parent then
            goc = workspace:FindFirstChild("_WorldOrigin")
        end
        return goc
    end

    local cacheVung = {}
    local function layVung(ten)
        local v = cacheVung[ten]
        if not v or not v.Parent then
            v = workspace:FindFirstChild(ten)
            cacheVung[ten] = v
        end
        return v
    end

    -- Khối này có nằm trong vùng chứa hiệu ứng skill không (_WorldOrigin hoặc THEM_THU_MUC)
    local function laKhoiHieuUng(obj)
        local g = layGoc()
        if g and obj:IsDescendantOf(g) then
            local cha = obj
            while cha and cha ~= g do
                if GIU[cha.Name] then return false end
                cha = cha.Parent
            end
            return true
        end
        for _, ten in ipairs(THEM_THU_MUC) do
            local v = layVung(ten)
            if v and obj:IsDescendantOf(v) then return true end
        end
        return false
    end

    -- [MỚI] Xóa hẳn (chỉ ở máy bạn, không ảnh hưởng server hay người chơi khác).
    -- Dùng task.defer để script tạo hiệu ứng chạy xong lượt hiện tại rồi mới xóa, đỡ lỗi "nil" hơn.
    local function huy(obj)
        task.defer(function()
            pcall(function() obj:Destroy() end)
        end)
    end

    -- [SỬA 8] Tách thân hàm ra ngoài để pcall(body, obj, moi) không phải tạo closure mới cho mỗi vật thể
    -- moi = true : vật thể vừa xuất hiện lúc đang chơi (skill, đánh thường...) -> XÓA HẲN nếu XOA_HIEU_UNG
    -- moi = false: vật thể có sẵn từ lúc bật script (bản đồ, nhân vật...) -> chỉ tắt/ẩn như cũ để không hỏng game
    -- Luôn tắt/ẩn trước rồi mới xóa, nên dù script game còn dùng tới trong tích tắc thì cũng không hiện hình.
    local function body(obj, moi)
        local xoa = XOA_HIEU_UNG and moi

        if AN_PHU_KIEN and obj:IsA("BasePart") and obj:FindFirstAncestorOfClass("Accessory") and cuaNguoiKhac(obj) then
            obj.Transparency = 1
            obj.CastShadow = false
        elseif AN_PHU_KIEN and (obj:IsA("Shirt") or obj:IsA("Pants") or obj:IsA("ShirtGraphic")) and cuaNguoiKhac(obj) then
            obj:Destroy()
        elseif obj:IsA("BasePart") and not obj:IsA("Terrain") then
            if AN_KHOI_SKILL and laKhoiHieuUng(obj) then
                obj.Transparency = 1
                obj.CastShadow = false
                if xoa then huy(obj) end
            elseif XOA_VAN then
                obj.Material = Enum.Material.SmoothPlastic
                obj.Reflectance = 0
                obj.CastShadow = false
                if GIAM_MESH and obj:IsA("MeshPart") then
                    obj.RenderFidelity = Enum.RenderFidelity.Performance
                end
            end
        elseif XOA_VAN and (obj:IsA("Decal") or obj:IsA("Texture")) then
            obj.Transparency = 1
            if xoa then huy(obj) end
        elseif XOA_VAN and obj:IsA("SurfaceAppearance") then
            obj:Destroy()
        elseif obj:IsA("ParticleEmitter") then
            -- Skill thường gọi :Emit() nên tắt hẳn trước khi xóa
            obj.Enabled = false
            obj.Rate = 0
            obj.Lifetime = NumberRange.new(0)
            obj.Transparency = AN
            if xoa then huy(obj) end
        elseif obj:IsA("Trail") or obj:IsA("Beam") then
            obj.Enabled = false
            if xoa then huy(obj) end
        elseif obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") then
            obj.Enabled = false
            if xoa then huy(obj) end
        elseif obj:IsA("Explosion") then
            obj.Visible = false
            if xoa then huy(obj) end
        elseif obj:IsA("Highlight") then -- viền sáng tốn GPU
            obj.Enabled = false
            if xoa then huy(obj) end
        elseif obj:IsA("PostEffect") then -- Blur, Bloom, SunRays, ColorCorrection... (chỉ tắt, game hay tham chiếu theo tên)
            obj.Enabled = false
        elseif obj:IsA("Atmosphere") then
            obj.Density = 0
            obj.Haze = 0
            obj.Glare = 0
        elseif obj:IsA("Clouds") then
            obj.Enabled = false
        elseif TAT_DEN and obj:IsA("Light") then
            obj.Enabled = false
            if xoa then huy(obj) end
        end
    end

    local function xuLy(obj, moi)
        pcall(body, obj, moi)
    end

    local function theoDoi(noi)
        if not noi then return end
        -- Hiệu ứng mới xuất hiện (skill, đánh thường...) cũng bị tắt
        table.insert(env.GiamLagConns, noi.DescendantAdded:Connect(function(obj)
            xuLy(obj, true)  -- vật thể mới: có thể bị xóa hẳn
        end))

        for i, obj in ipairs(noi:GetDescendants()) do
            xuLy(obj, false) -- vật thể có sẵn: chỉ ẩn/tắt
            if i % MOI_KHUNG == 0 then task.wait() end -- chia nhỏ để không đứng máy
        end
    end

    -- Đồ họa chung ([SỬA] mỗi thuộc tính một pcall riêng)
    set(Lighting, "GlobalShadows", false)
    set(Lighting, "FogEnd", 1e9)

    pcall(function()
        local t = workspace.Terrain
        set(t, "WaterWaveSize", 0)
        set(t, "WaterWaveSpeed", 0)
        set(t, "WaterReflectance", 0)
        set(t, "Decoration", false)
        -- [SỬA] Decoration có thể không gán trực tiếp được, thử thêm cách dành cho executor
        if sethiddenproperty then
            pcall(sethiddenproperty, t, "Decoration", false)
        end
    end)
    pcall(function()
        settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
    end)

    if GIOI_HAN_FPS > 0 and setfpscap then
        pcall(setfpscap, GIOI_HAN_FPS)
    end

    -- Bảng FPS + nút tắt hình
    if env.GiamLagGui then
        pcall(function() env.GiamLagGui:Destroy() end)
        pcall(function() RunService:Set3dRenderingEnabled(true) end)
    end
    if HIEN_BANG then
        pcall(function()
            local gui = Instance.new("ScreenGui")
            gui.Name = "GiamLagGui"
            gui.ResetOnSpawn = false
            gui.Parent = (gethui and gethui()) or game:GetService("CoreGui")
            env.GiamLagGui = gui

            local nut = Instance.new("TextButton")
            nut.Size = UDim2.fromOffset(150, 36)
            nut.Position = UDim2.new(0.5, -75, 0, 4)
            nut.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
            nut.TextColor3 = Color3.new(1, 1, 1)
            nut.TextSize = 14
            nut.Text = "FPS: ..."
            nut.Parent = gui

            local tatHinh, khung, moc = false, 0, os.clock()
            nut.Activated:Connect(function()
                tatHinh = not tatHinh
                pcall(function() RunService:Set3dRenderingEnabled(not tatHinh) end)
            end)

            table.insert(env.GiamLagConns, RunService.Heartbeat:Connect(function()
                khung += 1
                local t = os.clock()
                if t - moc >= 1 then
                    nut.Text = string.format("FPS: %d | %s", math.floor(khung / (t - moc) + 0.5), tatHinh and "BẬT HÌNH" or "TẮT HÌNH")
                    khung, moc = 0, t
                end
            end))
        end)
    end

    theoDoi(Lighting)
    theoDoi(workspace)
    -- [SỬA 9] Bỏ theoDoi(workspace.CurrentCamera): camera nằm trong workspace nên đã được theo dõi, thêm vào chỉ xử lý trùng

    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = "Giảm Lag",
            Text = "Đã tắt hiệu ứng!",
            Duration = 5,
        })
    end)
end)

--==================== PHẦN 2: PITY TIMER ====================
task.spawn(function()
    --[[
      Pity Timer - Frozen Dimension / Leviathan (Blox Fruits, Sea 3)
      Chỉ ĐỌC dữ liệu phía client: không teleport, không auto, chỉ gọi 1 remote hỏi trạng thái Spy (không mua).
      % là công thức tự quy ước, KHÔNG phải pity thật của server.
    ]]

    local CFG = {
        TARGET_MINUTES = 25,   -- số phút ở DL6 để tính là 100%
        TARGET_ROLLS   = 15,   -- số lượt sự kiện biển để tính là 100%
        BRIBE_BONUS    = 1.15, -- hệ số khi đã hối lộ Spy
        COOLDOWN_NEED  = 20,   -- số Sea Event để hết cooldown hối lộ
        RANGE          = 2000, -- chỉ tính sự kiện trong bán kính này (studs)
        WAVE_GAP       = 25,   -- quái cùng loại ra trong N giây = 1 lượt
        TICK           = 1,
        MAX_DT         = 3,    -- [SỬA 1] mỗi vòng tối đa cộng bấy nhiêu giây (chống nhảy giờ khi treo/ra nền)
        TRANSPARENCY   = 0.55, -- độ mờ chữ: 0 = rõ, 1 = tàng hình
        TOP            = 60,   -- khoảng cách từ mép trên màn hình
        ALWAYS_COUNT   = false, -- đổi thành true nếu % không tăng khi đang ở DL6
        SHOW_STATUS    = true, -- [MỚI] hiện dòng nhỏ: cooldown hối lộ / đã có tin Leviathan

        USE_SPY        = true, -- false = không gọi remote nào của game (chỉ đọc GUI)
        SPY_EVERY      = 15,   -- số giây giữa 2 lần hỏi server về Spy
        SPY_TIMEOUT    = 10,   -- [SỬA 3] quá số giây này mà server không trả lời thì bỏ lượt hỏi đó

        GUI_SCAN_EVERY = 3,    -- [SỬA 7] số giây giữa 2 lần kiểm tra nhãn GUI đã nhớ (rất nhẹ)
        GUI_FULL_EVERY = 10,   -- [SỬA 7] số giây giữa 2 lần quét lại toàn bộ PlayerGui (nặng)

        MIN_DL6_DIST   = 1000, -- [SỬA 2] gần Tiki Outpost hơn mốc này thì chắc chắn không phải DL6
        DL6_DIST       = nil,  -- [SỬA 2] đặt số cố định (studs) nếu muốn bỏ qua việc tự học mốc DL6
        RESET_DIST     = false, -- [SỬA 2] đổi thành true 1 lần để xóa mốc DL6 đã học sai trong file lưu
    }
    local FILE = "PityTimer_state.json"

    local Players = game:GetService("Players")
    local Http = game:GetService("HttpService")
    local LP = Players.LocalPlayer
    local PG = LP:WaitForChild("PlayerGui")

    local env = (getgenv and getgenv()) or _G
    env.PityRun = (env.PityRun or 0) + 1
    local RUN = env.PityRun

    ----------------------------------------------------------------- trạng thái
    local S = {
        job = game.JobId, time = 0, rolls = 0, bribed = false,
        cooling = false, done = 0, dist = false,
    }

    local function save()
        if writefile then pcall(function() writefile(FILE, Http:JSONEncode(S)) end) end
    end

    pcall(function()
        if not (isfile and readfile and isfile(FILE)) then return end
        local d = Http:JSONDecode(readfile(FILE))
        -- cooldown và mốc DL6 giữ qua server; timer chỉ giữ nếu cùng server
        S.cooling, S.done = d.cooling or false, tonumber(d.done) or 0
        -- [SỬA 2] chỉ nhận mốc DL6 hợp lệ (là số, không nhỏ hơn mốc tối thiểu)
        if not CFG.RESET_DIST and type(d.dist) == "number" and d.dist >= CFG.MIN_DL6_DIST then
            S.dist = d.dist
        end
        if d.job == game.JobId then
            S.time, S.rolls, S.bribed = tonumber(d.time) or 0, tonumber(d.rolls) or 0, d.bribed or false
        end
    end)

    ----------------------------------------------------------------- vị trí / DL6
    local function rootPos()
        local c = LP.Character
        local hrp = c and c:FindFirstChild("HumanoidRootPart")
        return hrp and hrp.Position
    end

    local function locations()
        local wo = workspace:FindFirstChild("_WorldOrigin")
        return wo and wo:FindFirstChild("Locations")
    end

    local function posOf(obj)
        if obj:IsA("BasePart") then return obj.Position end
        if obj:IsA("Model") then
            local ok, cf = pcall(function() return obj:GetPivot() end)
            if ok then return cf.Position end
        end
    end

    local function tikiDistance()
        local loc, p = locations(), rootPos()
        local tiki = loc and loc:FindFirstChild("Tiki Outpost")
        local t = tiki and posOf(tiki)
        if t and p then
            return (Vector3.new(p.X, 0, p.Z) - Vector3.new(t.X, 0, t.Z)).Magnitude
        end
    end

    local function inSea3()
        local loc = locations()
        return (loc and loc:FindFirstChild("Tiki Outpost") ~= nil) or game.PlaceId == 7449423635
    end

    local function shown(g)
        while g and g ~= PG do
            if g:IsA("GuiObject") and not g.Visible then return false end
            if g:IsA("ScreenGui") and not g.Enabled then return false end
            g = g.Parent
        end
        return true
    end

    -- [SỬA 7] Quét GUI nhẹ hơn:
    --  * Quét toàn bộ PlayerGui thưa (GUI_FULL_EVERY giây), bỏ qua ScreenGui đang tắt, chỉ nhớ các nhãn cần tìm.
    --  * Các lần còn lại chỉ kiểm tra lại vài nhãn đã nhớ nên gần như không tốn máy.
    local candQ, candL = {}, {}   -- nhãn "????" và nhãn "Leviathan is out there"
    local lastFull = -1e9
    local sawDL6, dl6Streak = false, 0

    local function checkLabel(v)
        local t = v.Text
        if t == "????" then
            candQ[#candQ + 1] = v
        elseif string.find(t, "Leviathan is out there", 1, true) then
            candL[#candL + 1] = v
        end
    end

    local function fullScanGui()
        candQ, candL = {}, {}
        for _, sg in ipairs(PG:GetChildren()) do
            if sg.ClassName == "TextLabel" then
                checkLabel(sg)
            elseif not sg:IsA("ScreenGui") or sg.Enabled then
                for _, v in ipairs(sg:GetDescendants()) do
                    if v.ClassName == "TextLabel" then checkLabel(v) end
                end
            end
        end
    end

    local function scanGui()
        local now = os.clock()
        if now - lastFull >= CFG.GUI_FULL_EVERY then
            lastFull = now
            fullScanGui()
        end
        local found = false
        for _, v in ipairs(candQ) do
            if v.Parent and v.Text == "????" and shown(v) then found = true break end
        end
        for _, v in ipairs(candL) do
            if v.Parent and string.find(v.Text, "Leviathan is out there", 1, true) and shown(v) then
                S.bribed = true
                break
            end
        end
        sawDL6 = found
    end

    -- [SỬA 2] Chống học sai mốc DL6:
    --  * Bỏ qua chữ "????" khi đang ở gần Tiki Outpost (DL6 không thể gần như vậy).
    --  * Chỉ tự học mốc sau khi thấy "????" liên tục vài giây.
    local function inDL6()
        if CFG.ALWAYS_COUNT then return true end
        local d = tikiDistance()
        if sawDL6 and (not d or d >= CFG.MIN_DL6_DIST) then
            dl6Streak = dl6Streak + 1
            if d and not CFG.DL6_DIST and dl6Streak >= 3 and (not S.dist or d < S.dist) then
                S.dist = d
            end
            return true
        end
        dl6Streak = 0
        local th = CFG.DL6_DIST or S.dist
        return (th and d and d >= th) and true or false
    end

    ----------------------------------------------------------------- Spy (dữ liệu server)
    -- "1" = chỉ HỎI trạng thái, không tốn Fragments. 5 = đã có tin Leviathan,
    -- -1 = Spy không biết gì (có thể đang cooldown), số khác = còn phải hối lộ.
    local spyBusy, spyAt, spyToken, spyFail = false, 0, 0, 0

    -- [SỬA 3] Có timeout: InvokeServer treo thì vẫn hỏi lại được, treo liên tục thì giãn dần thời gian hỏi
    local function askSpy()
        if not CFG.USE_SPY or spyBusy then return end
        spyBusy, spyAt = true, os.clock()
        spyToken = spyToken + 1
        local my = spyToken

        task.delay(CFG.SPY_TIMEOUT, function()
            if spyToken == my and spyBusy then
                spyBusy = false
                spyFail = spyFail + 1
            end
        end)

        task.spawn(function()
            local ok, res = pcall(function()
                local rs = game:GetService("ReplicatedStorage")
                return rs.Remotes.CommF_:InvokeServer("InfoLeviathan", "1")
            end)
            if spyToken == my then spyBusy = false end
            if not ok or type(res) ~= "number" then return end
            spyFail = 0
            if res == -1 then
                S.bribed = false
            else
                S.bribed = res == 5
                if res >= 0 and res < 5 then S.cooling = false end -- mua được = hết CD
            end
        end)
    end

    ----------------------------------------------------------------- sự kiện biển
    local MOBS = {"Terrorshark", "Shark", "Piranha", "Fish Crew", "PirateGrandBrigade",
                  "PirateBrigade", "FishBoat", "Ghost Ship"}
    local ISLANDS = {"Mirage Island", "Kitsune Island", "Prehistoric Island", "Frozen Dimension"}
    local MAP_NAMES = {["Mirage Island"] = "MysticIsland", ["Prehistoric Island"] = "PrehistoricIsland"}

    local seen = setmetatable({}, {__mode = "k"})
    local nomatch = setmetatable({}, {__mode = "k"}) -- [MỚI] quái không thuộc MOBS, khỏi so tên lại mỗi giây
    local alive = {}     -- [model] = tên loại
    local conns = {}     -- [model] = các kết nối sự kiện chết
    local lastWave = {}  -- [loại] = thời điểm
    local lastDone = {}
    local islandOn = {}
    local first = true

    local function countRoll(kind)
        local now = os.clock()
        if not lastWave[kind] or now - lastWave[kind] > CFG.WAVE_GAP then
            S.rolls = S.rolls + 1
        end
        lastWave[kind] = now
    end

    local function near(obj)
        local p, q = rootPos(), posOf(obj)
        return p and q and (p - q).Magnitude <= CFG.RANGE
    end

    -- [SỬA 4] Đếm quái chết bằng sự kiện (Humanoid.Died / giá trị Health đổi) thay vì chỉ dò mỗi giây,
    -- nên quái bị xóa ngay sau khi chết vẫn được tính. Quái tự biến mất (không chết) thì không tính.
    local function release(m)
        alive[m] = nil
        local cs = conns[m]
        if cs then
            for _, c in ipairs(cs) do pcall(function() c:Disconnect() end) end
            conns[m] = nil
        end
    end

    local function killed(m)
        local kind = alive[m]
        if not kind then return end -- đã tính rồi
        release(m)
        local now = os.clock()
        if S.cooling and (not lastDone[kind] or now - lastDone[kind] > CFG.WAVE_GAP) then
            S.done = S.done + 1
            if S.done >= CFG.COOLDOWN_NEED then S.cooling = false end
        end
        lastDone[kind] = now
    end

    local function track(obj, kind, active)
        if seen[obj] or not near(obj) then return end
        seen[obj] = true
        alive[obj] = kind

        local cs = {}
        local hum = obj:FindFirstChildOfClass("Humanoid")
        if hum then
            cs[#cs + 1] = hum.Died:Connect(function() killed(obj) end)
        end
        local hp = obj:FindFirstChild("Health")
        if hp and hp:IsA("ValueBase") then
            cs[#cs + 1] = hp.Changed:Connect(function(v)
                local n = tonumber(v)
                if n and n <= 0 then killed(obj) end
            end)
        end
        conns[obj] = cs

        if not first and active then countRoll(kind) end
    end

    local function scanWorld(active)
        local sb = workspace:FindFirstChild("SeaBeasts")
        if sb then
            for _, m in ipairs(sb:GetChildren()) do track(m, "Sea Beast", active) end
        end
        local en = workspace:FindFirstChild("Enemies")
        if en then
            for _, m in ipairs(en:GetChildren()) do
                if not seen[m] and not nomatch[m] then
                    local matched = false
                    for _, n in ipairs(MOBS) do
                        if string.find(m.Name, n, 1, true) then
                            matched = true
                            track(m, n, active)
                            break
                        end
                    end
                    if not matched then nomatch[m] = true end
                end
            end
        end

        local loc = locations()
        for _, n in ipairs(ISLANDS) do
            local map = workspace:FindFirstChild("Map")
            local alt = MAP_NAMES[n]
            local on = (loc and loc:FindFirstChild(n) ~= nil)
                or (map and alt and map:FindFirstChild(alt) ~= nil) or false
            if on and not islandOn[n] and not first then
                if active then S.rolls = S.rolls + 1 end
                if n == "Frozen Dimension" then
                    -- ra đảo: reset pity, bắt đầu đếm cooldown
                    S.time, S.rolls, S.bribed = 0, 0, false
                    S.cooling, S.done = true, 0
                    save() -- [SỬA] lưu ngay để lỡ thoát game cũng không mất mốc reset
                end
            end
            islandOn[n] = on
        end

        -- Dự phòng: quái chết mà sự kiện chưa bắn (hoặc quái chỉ có giá trị Health), và dọn quái đã biến mất
        for m in pairs(alive) do
            if not m.Parent then
                release(m)
            else
                local hum = m:FindFirstChildOfClass("Humanoid")
                local hp = m:FindFirstChild("Health")
                local dead = (hum and hum.Health <= 0)
                    or (hp and hp:IsA("ValueBase") and tonumber(hp.Value) and tonumber(hp.Value) <= 0)
                if dead then killed(m) end
            end
        end
        first = false
    end

    ----------------------------------------------------------------- hiển thị
    -- Chỉ có chữ mờ, không khung, không nút. TextLabel không bắt cảm ứng.
    local parent = (gethui and gethui()) or game:GetService("CoreGui")
    local old = parent:FindFirstChild("PityTimerGui")
    if old then old:Destroy() end

    local gui = Instance.new("ScreenGui")
    gui.Name, gui.ResetOnSpawn = "PityTimerGui", false
    gui.Parent = parent

    local function text(y, size, value, width)
        local t = Instance.new("TextLabel")
        t.AnchorPoint = Vector2.new(0.5, 0)
        t.Position = UDim2.new(0.5, 0, 0, y)
        t.Size = UDim2.fromOffset(width or 220, size + 4)
        t.BackgroundTransparency = 1
        t.Active = false
        t.Font = Enum.Font.GothamBold
        t.TextSize = size
        t.TextColor3 = Color3.new(1, 1, 1)
        t.TextTransparency = CFG.TRANSPARENCY
        t.TextStrokeTransparency = 0.8
        t.Text = value
        t.Parent = gui
        return t
    end

    text(CFG.TOP, 16, "Leviathan")
    local pct = text(CFG.TOP + 20, 22, "⚡      0%      ⚡")
    -- [MỚI] dòng trạng thái nhỏ, dùng các biến cooldown/hối lộ mà trước đây tính ra nhưng không hiển thị
    local status = CFG.SHOW_STATUS and text(CFG.TOP + 48, 12, "", 280) or nil

    ----------------------------------------------------------------- vòng lặp chính
    task.spawn(function()
        local n, prev = 0, os.clock()
        local lastGui, lastErr = -1e9, nil
        while env.PityRun == RUN and gui.Parent do
            local now = os.clock()
            -- [SỬA 1] chặn dt quá lớn (app ra nền, máy đứng hình) để không cộng nhầm hàng phút
            local dt = math.min(now - prev, CFG.MAX_DT)
            prev = now
            n = n + 1

            local ok, err = pcall(function()
                if now - lastGui >= CFG.GUI_SCAN_EVERY then
                    lastGui = now
                    scanGui()
                end
                if CFG.USE_SPY and now - spyAt >= CFG.SPY_EVERY * (1 + math.min(spyFail, 4)) and inSea3() then
                    askSpy()
                end
                local active = inDL6()
                scanWorld(active)
                if active then S.time = S.time + dt end

                -- [SỬA 5] mỗi thành phần tối đa 100% rồi mới lấy trung bình
                local p = (math.min(S.time / (CFG.TARGET_MINUTES * 60), 1)
                        + math.min(S.rolls / CFG.TARGET_ROLLS, 1)) / 2
                if S.bribed then p = p * CFG.BRIBE_BONUS end
                pct.Text = "⚡      " .. math.floor(math.clamp(p, 0, 1) * 100 + 1e-6) .. "%      ⚡"

                if status then
                    local line = S.cooling
                        and string.format("CD hối lộ: %d/%d", math.floor(S.done), CFG.COOLDOWN_NEED)
                        or "CD hối lộ: xong"
                    if S.bribed then line = line .. " | Đã có tin Levi" end
                    status.Text = line
                end
            end)
            -- chỉ báo lỗi khi nội dung lỗi đổi, tránh tràn console mỗi giây
            if not ok and err ~= lastErr then
                lastErr = err
                warn("[PityTimer] " .. tostring(err))
            end
            if n % 10 == 0 then save() end
            task.wait(CFG.TICK)
        end
    end)
end)
