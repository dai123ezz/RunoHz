local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")
local TextService = game:GetService("TextService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
do
    local waited = 0
    while not player and waited < 10 do
        task.wait(0.2)
        waited = waited + 0.2
        player = Players.LocalPlayer
    end
end
if not player then error("[Aether UI] Khong co LocalPlayer - UI chi chay o phia client.", 0) end

local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local C = {
    bg = rgb(9, 6, 24), side = rgb(22, 14, 50), card = rgb(31, 21, 66), off = rgb(72, 58, 118),
    violet = rgb(150, 108, 255), pink = rgb(255, 104, 196), cyan = rgb(96, 220, 255),
    core = rgb(255, 218, 160), text = rgb(246, 243, 255), muted = rgb(182, 172, 222),
}
local GLASS = 10

local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do o[k] = v end
    o.Parent = parent
    return o
end
local function corner(p, px) new("UICorner", {CornerRadius = UDim.new(0, px)}, p) end
local function stroke(p, color, t, thick)
    return new("UIStroke", {Color = color, Transparency = t, Thickness = thick or 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, p)
end
local function tw(o, d, props, style)
    TweenService:Create(o, TweenInfo.new(d, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out), props):Play()
end
local function label(parent, text, size, color, font, props)
    local l = new("TextLabel", {BackgroundTransparency = 1, Text = text, TextSize = size,
        TextColor3 = color, Font = font or Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
        TextStrokeColor3 = C.bg, TextStrokeTransparency = 0.7}, parent)
    for k, v in pairs(props or {}) do l[k] = v end
    return l
end
local function button(props, parent, radius)
    props.AutoButtonColor = false
    props.BorderSizePixel = 0
    local b = new("TextButton", props, parent)
    corner(b, radius)
    return b
end
-- Dải màu chia đều, dùng cho mọi chỗ cần chuyển sắc
local function gradient(parent, colors, rotation)
    local keys = {}
    for i, color in ipairs(colors) do
        keys[i] = ColorSequenceKeypoint.new((i - 1) / (#colors - 1), color)
    end
    return new("UIGradient", {Color = ColorSequence.new(keys), Rotation = rotation or 0}, parent)
end
local function circle(parent, size, color, t, position, z)
    local d = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = position or UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(size, size), BackgroundColor3 = color, BackgroundTransparency = t or 0,
        BorderSizePixel = 0, ZIndex = z or 1}, parent)
    if size > 2 then corner(d, size) end
    return d
end

-- Gắn GUI: gethui -> PlayerGui -> CoreGui
local gui = new("ScreenGui", {Name = "AetherNanoUI", ResetOnSpawn = false, IgnoreGuiInset = true,
    DisplayOrder = 50, ZIndexBehavior = Enum.ZIndexBehavior.Sibling})
local function attach(getParent)
    if gui.Parent then return end
    pcall(function()
        local p = getParent()
        local old = p:FindFirstChild(gui.Name)
        if old then old:Destroy() end -- chạy lại script không bị chồng UI
        gui.Parent = p
    end)
end
attach(function() return gethui() end)
attach(function() return player:WaitForChild("PlayerGui", 5) end)
attach(function() return CoreGui end)
if not gui.Parent then warn("[Aether UI] Không gắn được ScreenGui.") return end

-- Chạy callback của người dùng: lỗi chỉ in cảnh báo, vòng lặp bên trong không làm đứng UI
local function safe(fn, ...)
    if not fn then return end
    task.spawn(function(...)
        local ok, err = pcall(fn, ...)
        if not ok then warn("[Aether UI] " .. tostring(err)) end
    end, ...)
end

local connections = {}
local function connect(signal, fn) table.insert(connections, signal:Connect(fn)) end
gui.Destroying:Connect(function()
    for _, c in ipairs(connections) do c:Disconnect() end
end)

local function viewport()
    local cam = workspace.CurrentCamera
    return cam and cam.ViewportSize or Vector2.new(800, 600)
end

-- Một hàm kéo dùng chung cho cửa sổ, góc đổi cỡ và nút tròn
local function draggable(handle, onStart, onMove, onEnd)
    local active, origin, moved
    handle.InputBegan:Connect(function(i)
        if active then return end
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            active, origin, moved = i, i.Position, false
            onStart(i)
        end
    end)
    connect(UIS.InputChanged, function(i)
        if not active then return end
        local mouse = active.UserInputType == Enum.UserInputType.MouseButton1
            and i.UserInputType == Enum.UserInputType.MouseMovement
        if i == active or mouse then
            local d = i.Position - origin
            if d.Magnitude > 6 then moved = true end
            if moved then onMove(d) end
        end
    end)
    connect(UIS.InputEnded, function(i)
        if active and (i == active or (i.UserInputType == Enum.UserInputType.MouseButton1
            and active.UserInputType == Enum.UserInputType.MouseButton1)) then
            active = nil
            if onEnd then onEnd(moved) end
        end
    end)
end

local vp = viewport()
local main = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(math.clamp(vp.X * 0.86, 310, 480), math.clamp(vp.Y * 0.8, 240, 350)),
    BackgroundColor3 = C.bg, BackgroundTransparency = 0.45, BorderSizePixel = 0, ClipsDescendants = true,
    Active = true, ZIndex = 2}, gui)
corner(main, 18)
local scale = new("UIScale", {Scale = 0.85}, main)

-- Mọi hiệu ứng lặp đều gom vào loops để nút "Hiệu ứng chuyển động" tắt được
local loops = {}
local function loop(o, time, props, reverses, style)
    local t = TweenService:Create(o, TweenInfo.new(time, style or Enum.EasingStyle.Sine,
        Enum.EasingDirection.InOut, -1, reverses or false), props)
    t:Play()
    table.insert(loops, t)
end
local function spin(o, time) loop(o, time, {Rotation = 360}, false, Enum.EasingStyle.Linear) end

-- Hào quang tinh vân quanh cửa sổ
local glows = {}
for i, alpha in ipairs({0.6, 0.8, 0.92}) do
    local g = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 1}, gui)
    corner(g, 18 + (i - 1) * 4)
    spin(gradient(stroke(g, WHITE, alpha, 4), {C.violet, C.pink, C.violet, C.cyan, C.violet}), 9)
    glows[i] = g
end
local function syncGlow()
    for i, g in ipairs(glows) do
        local extra = (i - 1) * 8
        g.Position, g.Visible = main.Position, main.Visible
        g.Size = UDim2.fromOffset(main.Size.X.Offset * scale.Scale + extra,
            main.Size.Y.Offset * scale.Scale + extra)
    end
end
for _, prop in ipairs({"Position", "Size", "Visible"}) do
    main:GetPropertyChangedSignal(prop):Connect(syncGlow)
end
scale:GetPropertyChangedSignal("Scale"):Connect(syncGlow)
syncGlow()

-- Viền cực quang xoay chậm
spin(gradient(stroke(main, WHITE, 0, 1.6), {C.violet, C.pink, C.core, C.cyan, C.violet}), 7)

-- ===== BẦU TRỜI THIÊN HÀ (nằm sau nội dung) =====
-- CanvasGroup cắt đúng theo góc bo, kể cả vật thể bị xoay
local sky = new("CanvasGroup", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
    BorderSizePixel = 0, ZIndex = 0}, main)
corner(sky, 18)
local space = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE,
    BackgroundTransparency = GLASS, BorderSizePixel = 0, ZIndex = 0}, sky)
gradient(space, {rgb(7, 5, 22), rgb(38, 14, 68), rgb(14, 12, 46), rgb(6, 26, 50)}, 32)

local rng = Random.new(7)

-- Tinh vân: các dải màu tan dần (không có viền), lệch nhẹ qua lại như đang trôi
for i, n in ipairs({ -- màu, góc, {vị trí, độ trong}...
    {C.pink, 130, {0, 0.74}, {0.3, 0.9}, {0.55, 1}, {1, 1}},
    {C.cyan, -48, {0, 0.8}, {0.25, 0.93}, {0.5, 1}, {1, 1}},
    {C.violet, 62, {0, 1}, {0.3, 0.97}, {0.52, 0.84}, {0.74, 0.97}, {1, 1}},
}) do
    local wash = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = n[1],
        BorderSizePixel = 0, ZIndex = 1}, sky)
    local keys = {}
    for k = 3, #n do table.insert(keys, NumberSequenceKeypoint.new(n[k][1], n[k][2])) end
    local fade = new("UIGradient", {Rotation = n[2], Transparency = NumberSequence.new(keys),
        Offset = Vector2.new(-0.07, 0)}, wash)
    loop(fade, 6 + i * 2, {Offset = Vector2.new(0.07, 0)}, true)
end
-- Vài cụm khí rất nhạt tạo độ loang
for i, n in ipairs({{0.86, 0.14, C.pink}, {0.14, 0.88, C.cyan}, {0.5, 0.45, C.violet}}) do
    for _ = 1, 7 do
        local size = rng:NextInteger(50, 120)
        local at = UDim2.new(n[1], rng:NextInteger(-60, 60), n[2], rng:NextInteger(-38, 38))
        for _, k in ipairs({1, 0.6}) do circle(sky, size * k, n[3], 0.982, at) end
    end
end

-- Lớp sao xa trôi rất chậm (2 bản nối nhau nên cuộn liền mạch)
local far = new("Frame", {Size = UDim2.fromScale(2, 1), BackgroundTransparency = 1, ZIndex = 2}, sky)
for i = 1, 80 do
    local x, y, fade = rng:NextNumber(), rng:NextNumber(), rng:NextNumber(0.25, 0.7)
    local color = i % 5 == 0 and C.cyan or i % 7 == 0 and C.pink or C.text
    for copy = 0, 1 do circle(far, 1, color, fade, UDim2.fromScale((x + copy) / 2, y)) end
end
loop(far, 140, {Position = UDim2.fromScale(-1, 0)}, false, Enum.EasingStyle.Linear)

local stars = {}
for i = 1, 34 do
    local size = i % 8 == 0 and 3 or 2
    local color = i % 5 == 0 and C.core or i % 3 == 0 and C.cyan or C.text
    local star = circle(sky, size, color, 0.3,
        UDim2.fromScale(rng:NextNumber(0.03, 0.97), rng:NextNumber(0.04, 0.96)), 2)
    stars[i] = {dot = star, size = size}
end

-- ===== Điểm nhấn: thiên hà xoắn ốc nghiêng, xoay chậm =====
local GX, GY, TILT = 0.69, 0.66, -20 -- tâm (theo tỉ lệ cửa sổ) và góc nghiêng
for i, s in ipairs({112, 94, 78, 63, 49, 36, 24, 12}) do -- quầng sáng ở lõi, sáng dần vào trong
    local halo = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(GX, GY),
        Size = UDim2.fromOffset(s * 1.18, s * 0.7), Rotation = TILT, ZIndex = 3, BorderSizePixel = 0,
        BackgroundColor3 = i > 5 and C.core or i > 3 and C.pink or C.violet,
        BackgroundTransparency = ({0.975, 0.965, 0.955, 0.94, 0.915, 0.86, 0.72, 0.25})[i]}, sky)
    corner(halo, s)
end
local galaxy = {}
local function addGalaxyStar(radius, theta, size, color, fade)
    table.insert(galaxy, {r = radius, a = theta, dot = circle(sky, size, color, fade, UDim2.fromScale(GX, GY), 3)})
end
local hues = {C.core, C.text, C.pink, C.violet, C.cyan} -- màu từ lõi ra rìa
local function hue(k) -- k: 0 ở lõi, 1 ở rìa
    local x = k * (#hues - 1)
    local h = math.min(math.floor(x) + 1, #hues - 1)
    return hues[h]:Lerp(hues[h + 1], x - h + 1)
end
local function jitter(spread) return (rng:NextNumber() + rng:NextNumber() - 1) * spread end
for arm = 0, 1 do
    for i = 1, 24 do -- dải mây mờ dọc nhánh để hình xoắn hiện rõ
        local k = i / 24
        addGalaxyStar(18 + k * 150, arm * math.pi + k * 4.2, 34 - math.floor(k * 14), hue(k), 0.968)
    end
    for i = 1, 78 do
        local k = i / 78
        addGalaxyStar(12 + k * 168 + jitter(12), arm * math.pi + k * 4.2 + jitter(0.34),
            i % 11 == 0 and 4 or rng:NextInteger(1, 2) + (i % 3 == 0 and 1 or 0), hue(k), k * 0.4)
    end
end
for i = 1, 30 do -- chòm sao dày ở lõi
    addGalaxyStar(rng:NextNumber() ^ 1.5 * 40, rng:NextNumber(0, math.pi * 2), 2,
        i % 2 == 0 and C.core or C.text, rng:NextNumber(0, 0.35))
end
for _ = 1, 26 do -- bụi sao rải giữa hai nhánh
    addGalaxyStar(rng:NextNumber(20, 165), rng:NextNumber(0, math.pi * 2), 1, C.text, rng:NextNumber(0.3, 0.6))
end
local function placeGalaxy(turn)
    local w, h = main.Size.X.Offset, main.Size.Y.Offset
    local cos, sin = math.cos(math.rad(TILT)), math.sin(math.rad(TILT))
    for _, s in ipairs(galaxy) do
        local a, r = s.a - turn, s.r * w / 480
        local x, y = math.cos(a) * r, math.sin(a) * r * 0.46
        s.dot.Position = UDim2.fromScale(GX + (x * cos - y * sin) / w, GY + (x * sin + y * cos) / h)
    end
end
placeGalaxy(0)

local motionOn = true
local busy = false -- đang chạy hiệu ứng đóng/mở
-- Sao nhấp nháy: thỉnh thoảng một ngôi sao loé sáng thành hình chữ thập
local function twinkle(star)
    local d, base = star.dot, star.size
    if star.busy then return end
    star.busy = true
    local rays = {}
    for _, size in ipairs({UDim2.fromOffset(15, 1), UDim2.fromOffset(1, 15)}) do
        local ray = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(0, 0), BackgroundColor3 = C.text, BorderSizePixel = 0}, d)
        tw(ray, 0.25, {Size = size})
        table.insert(rays, ray)
    end
    tw(d, 0.25, {BackgroundTransparency = 0, Size = UDim2.fromOffset(base + 2, base + 2)})
    task.delay(0.35, function()
        for _, ray in ipairs(rays) do tw(ray, 0.4, {Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1}) end
        tw(d, 0.4, {BackgroundTransparency = 0.3, Size = UDim2.fromOffset(base, base)})
        task.wait(0.4)
        for _, ray in ipairs(rays) do ray:Destroy() end
        star.busy = false
    end)
end
task.spawn(function()
    while gui.Parent do
        task.wait(rng:NextNumber(0.15, 0.5))
        if motionOn and main.Visible and gui.Parent then
            twinkle(stars[rng:NextInteger(1, #stars)])
        end
    end
end)

-- 3 sao băng đầu sáng đuôi tím, mỗi cái một vùng trời và nhịp riêng
for index = 1, 3 do
    local color = index == 2 and C.cyan or index == 3 and C.pink or C.text
    local comet = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(40 + index * 14, 2),
        Rotation = 24, BackgroundColor3 = WHITE, BorderSizePixel = 0, Visible = false, ZIndex = 4}, sky)
    gradient(comet, {C.violet, color}).Transparency = NumberSequence.new(1, 0)
    local head = circle(comet, 4, color, 0, UDim2.fromScale(1, 0.5))
    task.spawn(function()
        task.wait(index * 1.3)
        while gui.Parent do
            if motionOn and main.Visible then
                local x = rng:NextNumber((index - 1) * 0.24, (index - 1) * 0.24 + 0.22)
                local y = rng:NextNumber(0.04, 0.5)
                comet.Position, comet.Visible = UDim2.fromScale(x, y), true
                comet.BackgroundTransparency, head.BackgroundTransparency = 0, 0
                tw(comet, 1.1, {Position = UDim2.new(x, 165, y, 73), BackgroundTransparency = 1},
                    Enum.EasingStyle.Sine)
                tw(head, 1.1, {BackgroundTransparency = 1}, Enum.EasingStyle.Sine)
                task.wait(1.1)
                comet.Visible = false
            end
            task.wait(rng:NextNumber(2.5, 5.5))
        end
    end)
end

local header = new("Frame", {Size = UDim2.new(1, 0, 0, 52), BackgroundTransparency = 1, Active = true}, main)
local logo = new("Frame", {Position = UDim2.fromOffset(13, 10), Size = UDim2.fromOffset(32, 32),
    BackgroundColor3 = WHITE, BackgroundTransparency = 0.1, BorderSizePixel = 0}, header)
corner(logo, 16)
gradient(logo, {C.violet, rgb(34, 14, 74)}, 55)
stroke(logo, C.violet, 0.15)
label(logo, "A", 18, C.text, Enum.Font.GothamBold,
    {Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center})
local orbit = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1}, logo)
circle(orbit, 6, C.cyan, 0, UDim2.fromScale(0.5, 0))
spin(orbit, 5)
local title = label(header, "Aether", 21, WHITE, Enum.Font.Garamond,
    {Position = UDim2.fromOffset(55, 9), Size = UDim2.fromOffset(74, 20)})
local shine = gradient(title, {C.text, C.text, C.violet, C.pink, C.cyan})
shine.Offset = Vector2.new(-0.3, 0)
loop(shine, 3.5, {Offset = Vector2.new(0.3, 0)}, true)
label(header, "Dai123ezz", 10, C.muted, nil,
    {Position = UDim2.fromOffset(55, 29), Size = UDim2.new(1, -110, 0, 13)})
local hide = button({AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
    Size = UDim2.fromOffset(30, 30), BackgroundColor3 = C.card, Text = "–", TextSize = 18,
    TextColor3 = C.text, Font = Enum.Font.GothamBold}, header, 15)

local horizon = new("Frame", {Position = UDim2.new(0, 12, 0, 49), Size = UDim2.new(1, -24, 0, 1),
    BackgroundColor3 = WHITE, BorderSizePixel = 0}, main)
gradient(horizon, {C.violet, C.pink, C.cyan}).Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1)})

local rail = new("ScrollingFrame", {ScrollBarThickness = 0, CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y,
    Position = UDim2.fromOffset(10, 54), Size = UDim2.new(0, 88, 1, -64),
    BackgroundColor3 = C.side, BackgroundTransparency = 0.45, BorderSizePixel = 0}, main)
corner(rail, 12)
stroke(rail, C.violet, 0.75)
local pill = new("Frame", {Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 0, 36),
    BackgroundColor3 = WHITE, BackgroundTransparency = 0.55, BorderSizePixel = 0}, rail)
corner(pill, 9)
gradient(pill, {C.violet, C.pink}, 20)
stroke(pill, C.pink, 0.35)
local content = new("Frame", {Position = UDim2.fromOffset(108, 54), Size = UDim2.new(1, -116, 1, -64),
    BackgroundTransparency = 1, ClipsDescendants = true}, main)

-- Thông báo góc dưới
local notifyOn = true
local toasts = new("Frame", {AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -12),
    Size = UDim2.fromOffset(220, 200), BackgroundTransparency = 1, ZIndex = 10}, gui)
new("UIListLayout", {Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Bottom}, toasts)
local function toast(text, force)
    if not (notifyOn or force) then return end
    local slot = new("Frame", {Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1}, toasts)
    local card = new("Frame", {Position = UDim2.fromScale(1.1, 0), Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = C.card, BorderSizePixel = 0, ClipsDescendants = true}, slot)
    corner(card, 4)
    stroke(card, C.violet, 0.2)
    label(card, "•  " .. text, 12, C.text, Enum.Font.GothamMedium,
        {Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -16, 1, -2)})
    local timer = new("Frame", {Position = UDim2.new(0, 0, 1, -2), Size = UDim2.new(1, 0, 0, 2),
        BackgroundColor3 = WHITE, BorderSizePixel = 0}, card)
    gradient(timer, {C.cyan, C.violet, C.pink})
    tw(card, 0.35, {Position = UDim2.fromScale(0, 0)})
    tw(timer, 2.2, {Size = UDim2.new(0, 0, 0, 2)}, Enum.EasingStyle.Linear)
    task.delay(2.2, function()
        tw(card, 0.3, {Position = UDim2.fromScale(1.1, 0)})
        task.wait(0.3)
        slot:Destroy()
    end)
end

local pages, tabs, count = {}, {}, 0
local function select(index)
    tw(pill, 0.3, {Position = UDim2.fromOffset(6, tabs[index].Position.Y.Offset)})
    for i, page in ipairs(pages) do
        page.Visible = i == index
        tabs[i].TextColor3 = i == index and C.text or C.muted
    end
    pages[index].Position = UDim2.fromOffset(0, 10)
    tw(pages[index], 0.25, {Position = UDim2.fromOffset(0, 0)})
end

local icons, orders, names = {}, {}, {}
local current = 1
-- Trang chủ đứng đầu, sau đó là các tab của bạn
local function arrange()
    local list = {}
    for i = 1, count do list[i] = i end
    table.sort(list, function(a, b) return orders[a] < orders[b] end)
    local slot = 0
    for _, i in ipairs(list) do
        if tabs[i].Visible then -- tab bị ẩn thì không chiếm chỗ trên thanh bên
            slot = slot + 1
            tabs[i].Position = UDim2.fromOffset(6, 6 + (slot - 1) * 42)
        end
    end
    rail.CanvasSize = UDim2.fromOffset(0, slot * 42 + 6)
    pill.Position = UDim2.fromOffset(6, tabs[current].Position.Y.Offset)
end
local function addTab(name, icon, order)
    count = count + 1
    local index = count
    icons[index], orders[index] = icon, order or index
    local tab = button({Size = UDim2.new(1, -12, 0, 36),
        BackgroundTransparency = 1, Text = icon .. "  " .. name, TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Font = Enum.Font.GothamMedium, ZIndex = 2}, rail, 9)
    local page = new("ScrollingFrame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageColor3 = C.violet,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false}, content)
    new("UIListLayout", {Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder}, page)
    new("UIPadding", {PaddingTop = UDim.new(0, 1), PaddingLeft = UDim.new(0, 1),
        PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 18)}, page)
    new("UIPadding", {PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 5)}, tab)
    pages[index], tabs[index], names[index] = page, tab, name
    tab.TextColor3 = C.muted
    tab.Activated:Connect(function()
        current = index
        select(index)
    end)
    arrange()
    return page
end

local function glass(box)
    local edge = stroke(box, WHITE, 0.4)
    gradient(edge, {C.violet, C.off, C.cyan}, 25)
    box.MouseEnter:Connect(function() tw(edge, 0.2, {Transparency = 0}) end)
    box.MouseLeave:Connect(function() tw(edge, 0.3, {Transparency = 0.4}) end)
end
local glyphs = {["Thông báo"] = "🔔", ["Hiệu ứng chuyển động"] = "✨", ["Thử nhanh"] = "🚀",
    ["Aether Nano"] = "🪐", ["Tác giả"] = "✍️", ["Gỡ giao diện"] = "🚪"}

local function row(page, title, desc, right, height)
    local box = new("Frame", {Size = UDim2.new(1, 0, 0, height or 54),
        BackgroundColor3 = C.card, BackgroundTransparency = 0.4, BorderSizePixel = 0}, page)
    corner(box, 12)
    new("UIGradient", {Rotation = 20, Color = ColorSequence.new(Color3.new(1, 1, 1), rgb(170, 140, 225))}, box)
    glass(box)
    label(box, title, 12, C.text, Enum.Font.GothamMedium,
        {Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -(right or 16), 0, 16)})
    label(box, desc, 10, C.muted, nil,
        {Position = UDim2.fromOffset(12, 29), Size = UDim2.new(1, -(right or 16), 0, 14)})
    if glyphs[title] then
        for _, child in ipairs(box:GetChildren()) do
            if child:IsA("TextLabel") then
                child.Position = child.Position + UDim2.fromOffset(40, 0)
                child.Size = child.Size - UDim2.fromOffset(40, 0)
            end
        end
        local medal = label(box, glyphs[title], 15, C.text, nil, {AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(32, 32), BackgroundColor3 = C.violet,
            BackgroundTransparency = 0.65, TextXAlignment = Enum.TextXAlignment.Center})
        corner(medal, 16)
        stroke(medal, C.violet, 0.2)
    end
    return box
end

local function ripple(b)
    b.ClipsDescendants = true
    local wave = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(0, 0), BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 0.35, BorderSizePixel = 0}, b)
    corner(wave, 80)
    tw(wave, 0.5, {Size = UDim2.fromOffset(90, 90), BackgroundTransparency = 1})
    task.delay(0.5, function() wave:Destroy() end)
end

local function addToggle(page, title, desc, state, callback)
    local box = row(page, title, desc, 70)
    local t = button({AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(42, 24), Text = "", BackgroundColor3 = C.off}, box, 12)
    local lit = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE,
        BackgroundTransparency = state and 0 or 1, BorderSizePixel = 0}, t)
    corner(lit, 12)
    gradient(lit, {C.violet, C.pink})
    local knob = circle(t, 18, C.text, 0, UDim2.fromOffset(state and 30 or 12, 12), 2)
    local function set(v)
        if v == state then return end
        state = v
        tw(lit, 0.2, {BackgroundTransparency = state and 0 or 1})
        tw(knob, 0.25, {Position = UDim2.fromOffset(state and 30 or 12, 12)}, Enum.EasingStyle.Back)
        callback(state)
        toast(title .. (state and ": bật" or ": tắt"))
    end
    t.Activated:Connect(function() set(not state) end)
    return set
end

local function addButton(page, title, desc, caption, callback)
    local box = row(page, title, desc, 90)
    local b = button({AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(68, 30), BackgroundColor3 = WHITE, Text = ""}, box, 9)
    gradient(b, {C.violet, C.pink}, 15)
    label(b, caption, 11, C.text, Enum.Font.GothamBold,
        {Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 2})
    b.Activated:Connect(function()
        ripple(b)
        callback(b)
    end)
end

local home = addTab("Trang chủ", "🔭", 0)
local hour = tonumber(os.date("%H")) or 12
local greeting = hour < 11 and "Chào buổi sáng," or hour < 18 and "Chào buổi chiều," or "Chào buổi tối,"
local hero = new("Frame", {Size = UDim2.new(1, 0, 0, 100), BackgroundColor3 = WHITE,
    BackgroundTransparency = 0.22, BorderSizePixel = 0}, home)
corner(hero, 14)
gradient(hero, {rgb(76, 34, 150), rgb(146, 40, 136), rgb(16, 72, 138)}, 15)
glass(hero)
for _ = 1, 18 do -- sao li ti trong thẻ chào
    circle(hero, rng:NextInteger(1, 2), C.text, rng:NextNumber(0.2, 0.7),
        UDim2.fromScale(rng:NextNumber(0.34, 0.97), rng:NextNumber(0.1, 0.9)), 0)
end
-- Vành đai nghiêng kiểu Sao Thổ: nửa xa nằm sau avatar, nửa gần nằm trước
local function orbitPoint(a, radius)
    local cos, sin = math.cos(math.rad(-18)), math.sin(math.rad(-18))
    local x, y = math.cos(a) * radius, math.sin(a) * radius * 0.36
    return UDim2.fromOffset(52 + x * cos - y * sin, 50 + x * sin + y * cos), math.sin(a) > 0 and 4 or 0
end
for i = 1, 60 do
    local position, z = orbitPoint(i / 60 * math.pi * 2, 45)
    circle(hero, 2, i % 2 == 0 and C.cyan or C.text, 0.15, position, z)
end
local function disc(size, props)
    local d = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(52, 50),
        Size = UDim2.fromOffset(size, size), BorderSizePixel = 0}, hero)
    for k, v in pairs(props) do d[k] = v end
    corner(d, size)
    return d
end
local back = disc(54, {BackgroundColor3 = WHITE})
gradient(back, {rgb(110, 76, 200), rgb(30, 36, 100)}, 60)
local avatar = new("ImageLabel", {AnchorPoint = back.AnchorPoint, Position = back.Position, Size = back.Size,
    BackgroundTransparency = 1, ZIndex = 2,
    Image = "rbxthumb://type=AvatarHeadShot&id=" .. player.UserId .. "&w=150&h=150"}, hero)
corner(avatar, 27)
spin(gradient(stroke(avatar, WHITE, 0, 2.5), {C.violet, C.pink, C.cyan, C.violet}), 4)
local moons = {{radius = 45, speed = 1.1, size = 7, color = C.core},
    {radius = 51, speed = -0.6, size = 5, color = C.cyan}}
for _, m in ipairs(moons) do m.dot = disc(m.size, {BackgroundColor3 = m.color}) end
local function heroText(text, size, color, font, y, h)
    label(hero, text, size, color, font, {Position = UDim2.fromOffset(110, y), Size = UDim2.new(1, -118, 0, h)})
end
heroText(greeting, 11, C.cyan, Enum.Font.GothamMedium, 19, 14)
heroText(player.DisplayName, 26, C.text, Enum.Font.Garamond, 36, 28)
heroText("@" .. player.Name, 11, C.muted, Enum.Font.Gotham, 68, 14)

local grid = new("Frame", {Size = UDim2.new(1, 0, 0, 112), BackgroundTransparency = 1}, home)
new("UIGridLayout", {CellSize = UDim2.new(0.5, -4, 0, 52), CellPadding = UDim2.fromOffset(8, 8),
    SortOrder = Enum.SortOrder.LayoutOrder}, grid)
local function tile(order, name, color)
    local box = new("Frame", {BackgroundColor3 = C.card, BackgroundTransparency = 0.4,
        BorderSizePixel = 0, LayoutOrder = order}, grid)
    corner(box, 12)
    glass(box)
    label(box, name, 10, C.muted, Enum.Font.GothamMedium,
        {Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -18, 0, 12)})
    local value = label(box, "--", 21, color, Enum.Font.Garamond,
        {Position = UDim2.fromOffset(12, 19), Size = UDim2.new(1, -18, 0, 22)})
    local track = new("Frame", {Position = UDim2.new(0, 12, 1, -8), Size = UDim2.new(1, -24, 0, 3),
        BackgroundColor3 = C.off, BorderSizePixel = 0}, box)
    corner(track, 2)
    local fill = new("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0}, track)
    corner(fill, 2)
    gradient(fill, {C.violet, color})
    return function(text, ratio)
        value.Text = text
        tw(fill, 0.5, {Size = UDim2.fromScale(math.clamp(ratio, 0, 1), 1)})
    end
end
local setFps = tile(1, "FPS", C.cyan)
local setPing = tile(2, "Độ trễ (ms)", C.pink)
local setCount = tile(3, "Người chơi", C.core)
local setTime = tile(4, "Thời gian phiên", rgb(196, 170, 255))

local started, since, frames, angle = os.clock(), os.clock(), 0, 0
local turn, warp, acc = 0, 0, 0 -- warp: thiên hà xoáy nhanh một nhịp mỗi khi mở cửa sổ
connect(RunService.RenderStepped, function(dt)
    if motionOn then
        angle = angle + dt
        turn = turn + dt * 0.09 * (1 + warp)
        warp = warp * math.exp(-3.5 * dt)
    end
    acc = acc + dt
    if acc >= 1 / 30 and motionOn and main.Visible and not busy then -- 30 lần/giây là đủ mượt, đỡ tốn máy
        acc = 0
        placeGalaxy(turn)
    end
    for i, m in ipairs(moons) do -- trăng đi trên vành nghiêng: vòng ra sau rồi ra trước avatar
        local position, z = orbitPoint(angle * m.speed + i * 2.5, m.radius)
        m.dot.Position, m.dot.ZIndex = position, z
    end
    frames = frames + 1
    local passed = os.clock() - since
    if passed < 1 then return end
    local fps = math.floor(frames / passed + 0.5)
    frames, since = 0, os.clock()
    setFps(tostring(fps), fps / 60)
    local ok, ping = pcall(function() return math.floor(player:GetNetworkPing() * 1000 + 0.5) end)
    setPing(ok and tostring(ping) or "--", ok and ping / 300 or 0)
    local online, limit = #Players:GetPlayers(), math.max(Players.MaxPlayers, 1)
    setCount(online .. " / " .. limit, online / limit)
    local total = math.floor(os.clock() - started)
    setTime(string.format("%02d:%02d", math.floor(total / 60), total % 60), (total % 60) / 60)
end)
select(1)

-- Độ rộng cột tab: tự vừa tên dài nhất, kéo vạch để chỉnh
local railWidth = 96
local splitter = button({Size = UDim2.new(0, 14, 1, -84), BackgroundTransparency = 1, Text = "",
    ZIndex = 5}, main, 0)
local bar = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(3, 34), BackgroundColor3 = C.violet, BackgroundTransparency = 0.2,
    BorderSizePixel = 0}, splitter)
corner(bar, 2)
local function setRail(w)
    local limit = math.max(76, math.min(200, main.Size.X.Offset - 190))
    railWidth = math.clamp(w, 76, limit)
    rail.Size = UDim2.new(0, railWidth, 1, -64)
    splitter.Position = UDim2.fromOffset(railWidth + 7, 64)
    content.Position = UDim2.fromOffset(railWidth + 22, 54)
    content.Size = UDim2.new(1, -(railWidth + 30), 1, -64)
end
local function fitRail()
local longest = 0
for i, name in ipairs(names) do
    local size = TextService:GetTextSize(icons[i] .. "  " .. name, 11,
        Enum.Font.GothamMedium, Vector2.new(1000, 36))
    longest = math.max(longest, size.X)
end
setRail(longest + 30)
end
fitRail()
local railStart
draggable(splitter, function() railStart = railWidth end, function(d) setRail(railStart + d.X) end)

-- Nút tròn khi thu nhỏ: một thiên hà tí hon
local orb = button({Position = UDim2.fromOffset(16, 120), Size = UDim2.fromOffset(46, 46),
    BackgroundColor3 = WHITE, Text = "", Visible = false, ZIndex = 10}, gui, 23)
gradient(orb, {rgb(72, 30, 134), rgb(12, 8, 34)}, 60)
spin(gradient(stroke(orb, WHITE, 0, 2), {C.violet, C.pink, C.cyan, C.violet}), 4)
local swirl = {}
for arm = 0, 1 do
    for i = 1, 9 do
        local color = i < 4 and C.core or i < 7 and C.pink or C.cyan
        table.insert(swirl, {r = 4 + i * 1.7, a = arm * math.pi + i * 0.38,
            dot = circle(orb, i < 5 and 3 or 2, color, i * 0.06)})
    end
end
local function placeSwirl(t)
    for _, s in ipairs(swirl) do
        local a = s.a - t * 1.4
        s.dot.Position = UDim2.new(0.5, math.cos(a) * s.r, 0.5, math.sin(a) * s.r)
    end
end
placeSwirl(0)
label(orb, "A", 18, C.text, Enum.Font.GothamBold,
    {Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 2})
connect(RunService.RenderStepped, function()
    if orb.Visible then placeSwirl(angle) end
end)

-- ===== HIỆU ỨNG NỨT → VỠ → TAN BIẾN =====
-- Đường nứt và mảnh vỡ dùng CHUNG một bộ đỉnh, nên mảnh vỡ đúng theo vết nứt.
local shatter = (function()
    local CRACK_TIME, HOLD_TIME, FALL_TIME = 0.45, 0.18, 1.15
    local DUST_TIME, REWIND_SPEED = 0.4, 1.15
    local BUDGET = 0.004 -- thời gian dựng mảnh mỗi khung hình (tự chỉnh theo FPS trong tune())
    local FADE_STEPS = 20 -- số nấc mờ dần (mắt không phân biệt được với mờ liên tục)
    local RAYS, RINGS = 16, {0.06, 0.13, 0.25, 0.43, 0.66, 3} -- tỉ lệ theo đường chéo cửa sổ
    local STEP, DETAILS = 3, 110 -- độ cao dải màu; số chữ/sao tối đa đi theo mảnh

    -- Đo FPS thật của máy rồi chọn mức chi tiết: máy mạnh vỡ nhiều mảnh, máy yếu ít mảnh hơn
    local frameDt = 1 / 60
    connect(RunService.RenderStepped, function(dt)
        frameDt = frameDt * 0.9 + math.min(dt, 0.2) * 0.1
    end)
    local TIERS = {
        {rays = 14, rings = {0.07, 0.16, 0.32, 0.6, 3}, step = 4, fade = 12, details = 110},
        {rays = 11, rings = {0.08, 0.2, 0.45, 3}, step = 6, fade = 8, details = 70},
        {rays = 8, rings = {0.12, 0.35, 3}, step = 9, fade = 6, details = 40},
    }
    local function tune()
        local fps = 1 / frameDt
        local tier = fps >= 48 and 1 or (fps >= 28 and 2 or 3)
        if UIS.TouchEnabled then tier = math.max(tier, 2) end
        local t = TIERS[tier]
        RAYS, RINGS, STEP, FADE_STEPS, DETAILS = t.rays, t.rings, t.step, t.fade, t.details
        -- máy càng chậm càng cho phép dựng lâu hơn trong mỗi khung (trước đây cố định 4ms nên rất lâu)
        BUDGET = math.clamp(frameDt * 0.6, 0.006, 0.024)
    end
    local CORNER = 18
    local fxRng = Random.new()

    local function vec(x, y) return Vector2.new(x, y) end

    -- Điểm giữa bị lệch ngang một chút để vết nứt gãy khúc tự nhiên
    local function kink(a, b)
        local d = b - a
        local len = d.Magnitude
        if len < 1 then return a end
        local amount = math.min(len * 0.12, 9)
        return (a + b) / 2 + vec(-d.Y, d.X) / len * fxRng:NextNumber(-amount, amount)
    end

    -- Điểm trên viền cửa sổ, đi theo chiều kim đồng hồ (p tính bằng pixel chu vi)
    local function border(p, w, h)
        p = p % (2 * (w + h))
        if p < w then return vec(p, 0) end
        p = p - w
        if p < h then return vec(w, p) end
        p = p - h
        if p < w then return vec(w - p, h) end
        return vec(0, h - (p - w))
    end

    local function buildWeb(impact, diag, w, h)
        local verts, angles = {}, {}
        -- Chia tia đều theo viền cửa sổ: nút nằm sát góc vẫn vỡ đều khắp UI
        local shift = fxRng:NextNumber()
        for i = 1, RAYS do
            local at = (i + shift + fxRng:NextNumber(-0.25, 0.25)) / RAYS * 2 * (w + h)
            local d = border(at, w, h) - impact
            angles[i] = math.atan2(d.Y, d.X)
        end
        for i = 1, RAYS do
            verts[i] = {[0] = impact}
            for j, r in ipairs(RINGS) do
                local radius = diag * r * (j < #RINGS and fxRng:NextNumber(0.82, 1.18) or 1)
                verts[i][j] = impact + vec(math.cos(angles[i]), math.sin(angles[i])) * radius
            end
        end
        local radial, around = {}, {}
        for i = 1, RAYS do
            local n = i % RAYS + 1
            radial[i], around[i] = {}, {}
            for j = 1, #RINGS do
                radial[i][j] = j < #RINGS and kink(verts[i][j - 1], verts[i][j])
                    or (verts[i][j - 1] + verts[i][j]) / 2
                around[i][j] = j < #RINGS and kink(verts[i][j], verts[n][j])
                    or (verts[i][j] + verts[n][j]) / 2
            end
        end
        local cells = {}
        for i = 1, RAYS do
            local n = i % RAYS + 1
            for j = 1, #RINGS do
                local poly = {verts[i][j - 1], radial[i][j], verts[i][j], around[i][j],
                    verts[n][j], radial[n][j]}
                if j > 1 then
                    table.insert(poly, verts[n][j - 1])
                    table.insert(poly, around[i][j - 1])
                end
                table.insert(cells, {poly = poly, ring = j})
            end
        end
        return cells
    end

    -- Cắt đoạn thẳng cho nằm gọn trong cửa sổ
    local function clip(a, b, w, h)
        local t0, t1, d = 0, 1, b - a
        for _, e in ipairs({{-d.X, a.X - 1}, {d.X, w - 1 - a.X}, {-d.Y, a.Y - 1}, {d.Y, h - 1 - a.Y}}) do
            local p, q = e[1], e[2]
            if p == 0 then
                if q < 0 then return end
            else
                local t = q / p
                if p < 0 then t0 = math.max(t0, t) else t1 = math.min(t1, t) end
                if t0 > t1 then return end
            end
        end
        return a + d * t0, a + d * t1
    end

    -- Các đoạn [x1, x2] mà đa giác chiếm trên một hàng ngang
    local function scan(poly, y)
        local xs = {}
        for i = 1, #poly do
            local a, b = poly[i], poly[i % #poly + 1]
            if (a.Y <= y) ~= (b.Y <= y) then
                table.insert(xs, a.X + (y - a.Y) / (b.Y - a.Y) * (b.X - a.X))
            end
        end
        table.sort(xs)
        return xs
    end

    local function colorAt(seq, t)
        local keys = seq.Keypoints
        t = math.clamp(t, 0, 1)
        for i = 2, #keys do
            local a, b = keys[i - 1], keys[i]
            if t <= b.Time then
                return a.Value:Lerp(b.Value, (t - a.Time) / math.max(b.Time - a.Time, 1e-4))
            end
        end
        return keys[#keys].Value
    end

    local function shown(o)
        while o and o ~= main do
            if o:IsA("GuiObject") and not o.Visible then return false end
            o = o.Parent
        end
        return true
    end

    -- Vùng còn nhìn thấy sau khi bị khung cha cắt
    local function visibleRect(o, origin, w, h)
        local p, s = o.AbsolutePosition - origin, o.AbsoluteSize
        local x1, y1, x2, y2 = p.X, p.Y, p.X + s.X, p.Y + s.Y
        local a = o.Parent
        while a and a ~= main do
            if a:IsA("GuiObject") and a.ClipsDescendants then
                local ap, as = a.AbsolutePosition - origin, a.AbsoluteSize
                x1, y1 = math.max(x1, ap.X), math.max(y1, ap.Y)
                x2, y2 = math.min(x2, ap.X + as.X), math.min(y2, ap.Y + as.Y)
            end
            a = a.Parent
        end
        return math.max(x1, 0), math.max(y1, 0), math.min(x2, w), math.min(y2, h)
    end

    -- "Chụp" lại giao diện: các khối màu, chữ, ảnh và sao
    local function snapshot(origin, w, h)
        local rects, details, dots = {}, {}, 0
        for _, o in ipairs(main:GetDescendants()) do
            if o:IsA("GuiObject") and shown(o) then
                local x1, y1, x2, y2 = visibleRect(o, origin, w, h)
                local size = o.AbsoluteSize
                if x2 > x1 and y2 > y1 then
                    if o:IsDescendantOf(sky) then
                        if size.X <= 4 and size.Y <= 4 and o.BackgroundTransparency < 0.7 then
                            dots = dots + 1
                            if dots % 3 == 0 then table.insert(details, o) end
                        end
                    else
                        if o.BackgroundTransparency < 0.95 and size.X >= 8 and size.Y >= 3 then
                            local g = o:FindFirstChildOfClass("UIGradient")
                            table.insert(rects, {x1 = x1, y1 = y1, x2 = x2, y2 = y2,
                                color = o.BackgroundColor3, alpha = 1 - o.BackgroundTransparency,
                                seq = g and g.Color})
                        end
                        if ((o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox")) and o.Text ~= "")
                            or o:IsA("ImageLabel") then
                            table.insert(details, o)
                        end
                    end
                end
            end
        end
        return rects, details
    end

    local base = ColorSequence.new({
        ColorSequenceKeypoint.new(0, rgb(14, 10, 38)), ColorSequenceKeypoint.new(0.35, rgb(52, 22, 88)),
        ColorSequenceKeypoint.new(0.65, rgb(24, 20, 66)), ColorSequenceKeypoint.new(1, rgb(12, 40, 72))})

    local function paint(rects, x, y, w, h)
        local color = colorAt(base, x / w * 0.8 + y / h * 0.2)
        for _, r in ipairs(rects) do
            if x >= r.x1 and x < r.x2 and y >= r.y1 and y < r.y2 then
                local c = r.color
                if r.seq then
                    local g = colorAt(r.seq, (x - r.x1) / (r.x2 - r.x1))
                    c = Color3.new(c.R * g.R, c.G * g.G, c.B * g.B)
                end
                color = color:Lerp(c, r.alpha)
            end
        end
        return color
    end

    local function lineFrame(parent, a, b, thick, color, z)
        local d = b - a
        return new("Frame", {AnchorPoint = vec(0.5, 0.5), BorderSizePixel = 0, ZIndex = z,
            BackgroundColor3 = color, Rotation = math.deg(math.atan2(d.Y, d.X)),
            Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2),
            Size = UDim2.fromOffset(d.Magnitude + 1, thick)}, parent)
    end

    return function(source)
        tune()
        -- đưa cửa sổ về đúng tỉ lệ 1 trước khi đo
        tw(scale, 0, {Scale = 1})
        scale.Scale = 1
        RunService.RenderStepped:Wait()

        local layer = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 8}, gui)
        local origin, size = main.AbsolutePosition, main.AbsoluteSize
        local w, h = size.X, size.Y
        local holder = new("Frame", {Position = UDim2.fromOffset(origin.X - layer.AbsolutePosition.X,
            origin.Y - layer.AbsolutePosition.Y), Size = UDim2.fromOffset(w, h),
            BackgroundTransparency = 1}, layer)
        local body = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
            Visible = false}, holder)

        -- tâm va đập: đúng tâm nút người chơi vừa bấm
        local hit = source.AbsolutePosition + source.AbsoluteSize / 2 - origin
        hit = vec(math.clamp(hit.X, 3, w - 3), math.clamp(hit.Y, 3, h - 3))
        local far = vec(math.max(hit.X, w - hit.X), math.max(hit.Y, h - hit.Y)).Magnitude
        local diag = size.Magnitude
        local cells = buildWeb(hit, diag, w, h)

        -- 1) NỨT: vẽ từng cạnh, lan dần từ tâm ra
        local cracks, seen = {}, {}
        for _, cell in ipairs(cells) do
            local poly = cell.poly
            cell.edges = {}
            for i = 1, #poly do
                local a, b = clip(poly[i], poly[i % #poly + 1], w, h)
                if a then
                    if (b - hit).Magnitude < (a - hit).Magnitude then a, b = b, a end
                    table.insert(cell.edges, {a, b})
                    local mid = (a + b) / 2
                    local key = math.floor(mid.X + 0.5) .. ":" .. math.floor(mid.Y + 0.5)
                    if not seen[key] then
                        seen[key] = true
                        local line = lineFrame(holder, a, a, 1, WHITE, 20)
                        line.Visible = false
                        table.insert(cracks, {line = line, a = a, b = b,
                            start = math.min((a - hit).Magnitude / far, 1) * 0.75})
                    end
                end
            end
        end
        -- 2) Dựng mảnh vỡ theo đúng các đa giác trên
        local rects, details = snapshot(origin, w, h)
        local step = STEP
        do -- chữ và ảnh luôn giữ; chỉ bớt sao nền cho vừa số lượng cho phép
            local important, stars = {}, {}
            for _, o in ipairs(details) do
                if o:IsA("Frame") then stars[#stars + 1] = o else important[#important + 1] = o end
            end
            local room = math.max(DETAILS - #important, 0)
            if #stars > room then
                local kept, stride, i = {}, #stars / math.max(room, 1), 1
                while #kept < room and i <= #stars do
                    kept[#kept + 1] = stars[math.floor(i)]
                    i = i + stride
                end
                stars = kept
            end
            for _, o in ipairs(stars) do important[#important + 1] = o end
            details = important
        end
        -- mỗi hàng chỉ có vài khối màu chạm tới: lọc một lần rồi dùng lại cho mọi mảnh
        local rowCache = {}
        local function rowList(row, y)
            local list = rowCache[row]
            if not list then
                list = {}
                for _, r in ipairs(rects) do
                    if y >= r.y1 and y < r.y2 then list[#list + 1] = r end
                end
                rowCache[row] = list
            end
            return list
        end
        local shards = {}

        local function add(shard, obj, center, fadeText)
            local off = center - shard.center
            obj.Position = UDim2.fromOffset(off.X + 1, off.Y + 1)
            if fadeText then obj.TextStrokeTransparency = 1 end
            obj.Parent = shard.node
            table.insert(shard.pieces, {obj = obj, alpha = obj.BackgroundTransparency, text = fadeText,
                image = obj:IsA("ImageLabel")})
        end

        -- Chia việc ra nhiều khung hình để không bị khựng
        local slice = os.clock()
        local function breathe()
            if os.clock() - slice > BUDGET then
                RunService.RenderStepped:Wait()
                slice = os.clock()
            end
        end

        local function build()
        for _, cell in ipairs(cells) do
            local sum, count = Vector2.zero, 0
            for _, e in ipairs(cell.edges) do sum, count = sum + e[1] + e[2], count + 2 end
            if count > 0 then
                local shard = {poly = cell.poly, pieces = {}, center = sum / count, level = 0}
                shard.node = new("Frame", {AnchorPoint = vec(0.5, 0.5), BackgroundTransparency = 1,
                    Position = UDim2.fromOffset(shard.center.X, shard.center.Y), Size = UDim2.fromOffset(2, 2)})
                for top = 0, h - 0.1, step do
                    local y = math.min(top + step / 2, h - 0.5)
                    local xs = scan(cell.poly, y)
                    local rowRects = rowList(math.floor(top / step + 0.5), y)
                    -- thụt vào ở 4 góc bo tròn
                    local edge = math.max(CORNER - y, y - (h - CORNER), 0)
                    local inset = CORNER - math.sqrt(math.max(CORNER * CORNER - edge * edge, 0))
                    for i = 1, #xs - 1, 2 do
                        local x1, x2 = math.max(xs[i], inset), math.min(xs[i + 1], w - inset)
                        if x2 - x1 > 0.5 then
                            local cuts = {x1, x2}
                            for _, r in ipairs(rowRects) do
                                if r.x1 > x1 and r.x1 < x2 then table.insert(cuts, r.x1) end
                                if r.x2 > x1 and r.x2 < x2 then table.insert(cuts, r.x2) end
                            end
                            for x = math.floor(x1 / 64 + 1) * 64, x2, 64 do table.insert(cuts, x) end
                            table.sort(cuts)
                            for c = 1, #cuts - 1 do
                                local a, b = cuts[c], cuts[c + 1]
                                if b - a > 0.5 then
                                    add(shard, new("Frame", {AnchorPoint = vec(0.5, 0.5), BorderSizePixel = 0,
                                        ZIndex = 1, BackgroundTransparency = 0.08,
                                        BackgroundColor3 = paint(rowRects, (a + b) / 2, y, w, h),
                                        Position = UDim2.fromOffset((a + b) / 2, y),
                                        Size = UDim2.fromOffset(b - a + 0.6, step + 0.6)}), vec((a + b) / 2, y))
                                end
                            end
                        end
                    end
                end
                if #shard.pieces == 0 then
                    shard.node:Destroy()
                else
                    for _, e in ipairs(cell.edges) do
                        add(shard, lineFrame(nil, e[1], e[2], 1.2, C.cyan:Lerp(WHITE, 0.4), 6), (e[1] + e[2]) / 2)
                    end
                    local away = shard.center - hit
                    local dir = away.Magnitude > 1 and away.Unit or vec(0, 1)
                    shard.vel = dir * fxRng:NextNumber(50, 150) + vec(fxRng:NextNumber(-30, 30), fxRng:NextNumber(-70, 10))
                    shard.spin = fxRng:NextNumber(-150, 150)
                    shard.delay = (cell.ring - 1) * 0.05 + fxRng:NextNumber(0, 0.06)
                    shard.zoom = new("UIScale", {}, shard.node)
                    shard.node.Parent = body
                    table.insert(shards, shard)
                end
            end
            breathe()
        end

        -- Chữ, avatar, sao đi theo đúng mảnh chứa nó
        for _, o in ipairs(details) do
            local mid = o.AbsolutePosition - origin + o.AbsoluteSize / 2
            for _, shard in ipairs(shards) do
                local xs, inside = scan(shard.poly, mid.Y), false
                for i = 1, #xs - 1, 2 do
                    if mid.X >= xs[i] and mid.X < xs[i + 1] then inside = true end
                end
                if inside then
                    local copy
                    local props = {AnchorPoint = vec(0.5, 0.5), BorderSizePixel = 0, ZIndex = 4,
                        BackgroundTransparency = 1, Position = UDim2.fromOffset(mid.X, mid.Y),
                        Size = UDim2.fromOffset(o.AbsoluteSize.X, o.AbsoluteSize.Y)}
                    local isText = o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox")
                    if isText then
                        for _, k in ipairs({"Text", "TextSize", "TextColor3", "Font", "TextXAlignment", "TextTruncate"}) do
                            props[k] = o[k]
                        end
                        local pad = o:FindFirstChildOfClass("UIPadding")
                        if pad then
                            local left, right = pad.PaddingLeft.Offset, pad.PaddingRight.Offset
                            props.Position = UDim2.fromOffset(mid.X + (left - right) / 2, mid.Y)
                            props.Size = UDim2.fromOffset(o.AbsoluteSize.X - left - right, o.AbsoluteSize.Y)
                            mid = vec(mid.X + (left - right) / 2, mid.Y)
                        end
                        copy = new("TextLabel", props)
                    elseif o:IsA("ImageLabel") then
                        props.Image = o.Image
                        copy = new("ImageLabel", props)
                        corner(copy, o.AbsoluteSize.X / 2)
                    else
                        props.BackgroundTransparency = o.BackgroundTransparency
                        props.BackgroundColor3 = o.BackgroundColor3
                        copy = new("Frame", props)
                    end
                    add(shard, copy, mid, isText)
                    breathe()
                    break
                end
            end
        end

        -- bụi sao cho từng mảnh (tạo sẵn để tua ngược được)
        for _, sh in ipairs(shards) do
            sh.dust = circle(holder, fxRng:NextInteger(2, 4), fxRng:NextInteger(1, 2) == 1 and C.cyan or C.pink,
                1, nil, 7)
            sh.drift = fxRng:NextNumber(-20, 20)
            sh.dust.Visible = false
        end
        end -- build

        local BREAK = CRACK_TIME + HOLD_TIME
        local DURATION = BREAK + FALL_TIME + 0.35 + DUST_TIME

        local function at(s, t) -- vị trí tâm mảnh sau t giây rơi
            return s.center + s.vel * t + vec(0, 260 * t * t)
        end

        local ready = false

        -- Toàn bộ hiệu ứng chỉ phụ thuộc vào "time", nên chạy xuôi hay tua ngược đều khớp
        local function render(time)
            local broken = ready and time >= BREAK
            main.Visible = not broken
            body.Visible = broken

            local p = math.clamp(time / CRACK_TIME, 0, 1)
            for _, c in ipairs(cracks) do
                local k = math.clamp((p - c.start) / 0.25, 0, 1)
                local visible = not broken and k > 0
                if visible ~= c.visible then
                    c.visible = visible
                    c.line.Visible = visible
                end
                if visible and k ~= c.last then -- vết nứt đã mọc xong thì khỏi cập nhật
                    c.last = k
                    local tip = c.a:Lerp(c.b, k)
                    local d = tip - c.a
                    c.line.Position = UDim2.fromOffset((c.a.X + tip.X) / 2, (c.a.Y + tip.Y) / 2)
                    c.line.Size = UDim2.fromOffset(d.Magnitude + 1, 1.5)
                    c.line.Rotation = math.deg(math.atan2(d.Y, d.X))
                end
            end
            if not ready then return end

            for _, s in ipairs(shards) do
                local t = math.max(time - BREAK - s.delay, 0)
                local k = math.min(t / FALL_TIME, 1)
                local d = (t - FALL_TIME) / DUST_TIME
                local dusty = d >= 0 and d < 1
                if dusty then
                    local pos = at(s, FALL_TIME)
                    s.dust.Position = UDim2.fromOffset(pos.X + s.drift * d, pos.Y - 24 * d)
                    s.dust.BackgroundTransparency = d
                end
                if dusty ~= s.dusty then
                    s.dusty = dusty
                    s.dust.Visible = dusty
                end
                -- mảnh đã tan thì ẩn đi (không xoá, để còn tua lại)
                local gone = k >= 1
                if gone ~= s.gone then
                    s.gone = gone
                    s.node.Visible = not gone
                end
                if broken and not gone and k ~= s.last then
                    s.last = k
                    -- chỉ di chuyển khung của cả mảnh, các dải bên trong đi theo
                    local pos = at(s, t)
                    local fade = math.clamp((k - 0.2) / 0.8, 0, 1)
                    s.node.Position = UDim2.fromOffset(pos.X, pos.Y)
                    s.node.Rotation = s.spin * t
                    s.zoom.Scale = 1 - 0.55 * fade * fade
                    local level = math.floor(fade * FADE_STEPS + 0.5) / FADE_STEPS
                    if level ~= s.level then
                        s.level = level
                        for _, piece in ipairs(s.pieces) do
                            local o = piece.obj
                            if piece.text then
                                o.TextTransparency = level
                            else
                                if piece.alpha < 1 then
                                    o.BackgroundTransparency = piece.alpha + (1 - piece.alpha) * level
                                end
                                if piece.image then o.ImageTransparency = level end
                            end
                        end
                    end
                end
            end
        end

        local replay = {}
        function replay.play(reverse)
            -- màn hình có thể đã xoay trong lúc menu đóng: canh lại theo cửa sổ
            local p = main.AbsolutePosition - layer.AbsolutePosition
            holder.Position = UDim2.fromOffset(p.X, p.Y)
            layer.Visible = true
            local failed
            if not ready then -- dựng mảnh song song với lúc vết nứt đang lan
                task.spawn(function()
                    local ok, err = pcall(build)
                    if ok then ready = true else failed = err end
                end)
            end
            local elapsed = 0
            while elapsed < DURATION do
                if failed then error(failed) end
                render(reverse and DURATION - elapsed or elapsed)
                elapsed = elapsed + RunService.RenderStepped:Wait() * (reverse and REWIND_SPEED or 1)
                if not ready then elapsed = math.min(elapsed, BREAK - 0.01) end
            end
            render(reverse and 0 or DURATION)
            layer.Visible = false
        end
        function replay.destroy() -- xoá dần để lúc mở xong không bị giật
            layer.Visible = false
            task.spawn(function()
                for i, sh in ipairs(shards) do
                    sh.node:Destroy()
                    if i % 4 == 0 then task.wait() end
                end
                layer:Destroy()
            end)
        end
        return replay
    end
end)()

local saved -- lần vỡ gần nhất, dùng để tua ngược khi mở lại

local function closeUI(source, done)
    if busy then return end
    busy = true
    local function finish()
        busy = false
        main.Visible = false
        done()
    end
    if not motionOn then -- tắt hiệu ứng thì đóng nhanh như cũ
        tw(scale, 0.18, {Scale = 0.8})
        task.delay(0.18, finish)
        return
    end
    task.spawn(function()
        local ok, err = pcall(function()
            saved = shatter(source)
            saved.play(false)
        end)
        if not ok then -- lỗi hiệu ứng cũng không được làm kẹt UI
            warn("[Aether UI] " .. tostring(err))
            if saved then saved.destroy() saved = nil end
        end
        finish()
    end)
end

-- Trả về true nếu đã mở bằng hiệu ứng tua ngược
local function rewindUI()
    local replay = saved
    if not replay then return false end
    saved, busy = nil, true
    orb.Visible = false
    task.spawn(function()
        local ok, err = pcall(replay.play, true)
        if not ok then warn("[Aether UI] " .. tostring(err)) end
        replay.destroy()
        scale.Scale = 1
        main.Visible = true
        warp, busy = 28, false
    end)
    return true
end

local function open()
    if busy or rewindUI() then return end
    orb.Visible = false
    main.Visible = true
    warp = 28
    scale.Scale = 0.85
    tw(scale, 0.35, {Scale = 1}, Enum.EasingStyle.Back)
end
hide.Activated:Connect(function()
    closeUI(hide, function() orb.Visible = true end)
end)

local orbStart
draggable(orb, function() orbStart = orb.Position end, function(d)
    local s = viewport()
    orb.Position = UDim2.fromOffset(math.clamp(orbStart.X.Offset + d.X, 4, s.X - 50),
        math.clamp(orbStart.Y.Offset + d.Y, 4, s.Y - 50))
end, function(moved) if not moved then open() end end)

local startPos, startSize
draggable(header, function() startPos = main.Position end, function(d)
    local s = viewport()
    local x = math.clamp(startPos.X.Offset + d.X, -s.X / 2 + 40, s.X / 2 - 40)
    local y = math.clamp(startPos.Y.Offset + d.Y, -s.Y / 2 + 40, s.Y / 2 - 40)
    main.Position = UDim2.new(0.5, x, 0.5, y)
end)

local grip = button({AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1),
    Size = UDim2.fromOffset(24, 24), BackgroundTransparency = 1, Text = "◢",
    TextColor3 = C.muted, TextSize = 11, ZIndex = 10}, main, 6)
draggable(grip, function() startPos, startSize = main.Position, main.AbsoluteSize end, function(d)
    local s = viewport()
    local w = math.clamp(startSize.X + d.X, 300, math.max(300, s.X - 16))
    local h = math.clamp(startSize.Y + d.Y, 230, math.max(230, s.Y - 16))
    main.Size = UDim2.fromOffset(w, h)
    setRail(railWidth)
    placeGalaxy(turn)
    -- giữ góc trên trái đứng yên khi đổi cỡ
    main.Position = startPos + UDim2.fromOffset((w - startSize.X) / 2, (h - startSize.Y) / 2)
end)


-- ===================================================================
--  LỚP TƯƠNG THÍCH BLOXKID  (thêm vào giao diện Aether)
--  Giữ nguyên giao diện Aether, nhưng cung cấp đúng các hàm mà script
--  BloxKid đang gọi (Shin.new, Core.Toggle/Slider/Dropdown/..., ShinTabs...).
-- ===================================================================
local Shin = {Toggles = {}, Perf = {Mode = "High", Light = false, NoSheen = false, NoLoops = false}}

-- Bảng dịch Anh -> Việt (lấy nguyên từ UI cũ)
local Vi = (function()
local VIDICT = {
  ["Accept Quest While Farming"] = "Nhận Nhiệm Vụ Khi Cày",
  ["Bring Distance"] = "Khoảng Cách Gom",
  ["Max Mob Bring"] = "Số Quái Gom Tối Đa",
  ["Sea 1 Quests & Items"] = "Nhiệm Vụ & Vật Phẩm Sea 1",
  ["Sea 2 Quests & Items"] = "Nhiệm Vụ & Vật Phẩm Sea 2",
  ["Sea 3 Quests & Items"] = "Nhiệm Vụ & Vật Phẩm Sea 3",
  ["Common Items"] = "Dùng Chung Mọi Sea",
  ["Other Items"] = "Khác",
  ["Accept Allies"] = "Nhận Đồng Minh",
  ["Accept Quests"] = "Nhận Nhiệm Vụ",
  ["Accept Rainbow Quest Faster"] = "Nhận Nhiệm Vụ Rainbow Nhanh Hơn",
  ["Accessory"] = "Phụ Kiện",
  ["Active Functions"] = "Chức Năng Đang Bật",
  ["Aimbot Camera Closet Players"] = "Aimbot Camera Người Chơi Gần Nhất",
  ["Aimbot Method Skills"] = "Phương Thức Aimbot Kỹ Năng",
  ["Aimbot Status"] = "Trạng Thái Aimbot",
  ["All Players On Server"] = "Tất Cả Người Chơi Trên Máy Chủ",
  ["Anti AFK"] = "Chống AFK",
  ["Attack Count"] = "Đánh Mấy Con",
  ["Auto Anti - Admin Join Server"] = "Tự Động Chống Admin Vào Server",
  ["Auto Attack"] = "Tự Động Tấn Công",
  ["Auto Attack Fish Boat"] = "Tự Động Tấn Công Thuyền Cá",
  ["Auto Attack Leviathan"] = "Tự Động Tấn Công Leviathan",
  ["Auto Attack PirateGrandBrigade"] = "Tự Động Tấn Công PirateGrandBrigade",
  ["Auto Attack Rip Indra"] = "Tự Động Tấn Công Rip Indra",
  ["Auto Attack Sea Beast"] = "Tự Động Tấn Công Thủy Quái",
  ["Auto Awakening"] = "Tự Động Thức Tỉnh",
  ["Auto Bigmom"] = "Tự Động Bigmom",
  ["Auto Bisento V2"] = "Tự Động Bisento V2",
  ["Auto Black Spikey"] = "Tự Động Black Spikey",
  ["Auto Blox Fruit"] = "Tự Động Trái Blox",
  ["Auto Buso"] = "Tự Động Buso",
  ["Auto Buy Bait"] = "Tự Động Mua Mồi Câu",
  ["Auto Buy Fruit Shop"] = "Tự Động Mua Trái Cửa Hàng",
  ["Auto Buy Melee"] = "Tự Động Mua Cận Chiến",
  ["Auto Canvendish Sword"] = "Tự Động Kiếm Canvendish",
  ["Auto Collect Azure Ember"] = "Tự Động Thu Thập Azure Ember",
  ["Auto Collect Dino Bones"] = "Tự Động Thu Thập Xương Khủng Long",
  ["Auto Collect Dragon Eggs"] = "Tự Động Thu Thập Trứng Rồng",
  ["Auto Collect Fruit"] = "Tự Động Thu Thập Trái",
  ["Auto Collect Gear"] = "Tự Động Thu Thập Bánh Răng",
  ["Auto Collect Mirage Chest"] = "Tự Động Thu Thập Rương Ảo Ảnh",
  ["Auto Complete Quest"] = "Tự Động Nhiệm Vụ Hoàn Thành",
  ["Auto Complete Trial Race"] = "Tự Động Tộc Hoàn Thành Thử Thách",
  ["Auto Cybrog"] = "Tự Động Cybrog",
  ["Auto Dark Blade V3"] = "Tự Động Dark Blade V3",
  ["Auto Darkbeard"] = "Tự Động Darkbeard",
  ["Auto DeathStep"] = "Tự Động DeathStep",
  ["Auto Defense"] = "Tự Động Phòng Thủ",
  ["Auto Dodge Skill Cake Prince"] = "Tự Động Né Kỹ Năng Cake Prince",
  ["Auto Dodge Skill Mobs (ưu tiên cao nhất)"] = "Tự Động Né Kỹ Năng Quái (ưu tiên cao nhất)",
  ["Auto Dodge Skill Sea Beast"] = "Tự Động Né Kỹ Năng Thủy Quái",
  ["Auto Dodge Skill Terrorshark"] = "Tự Động Né Kỹ Năng Terrorshark",
  ["Auto Dojo Trainer"] = "Tự Động Huấn Luyện Võ Đường",
  ["Auto Done Bartilo Quest"] = "Tự Động Xong Nhiệm Vụ Bartilo",
  ["Auto Done Citizen Quest"] = "Tự Động Xong Nhiệm Vụ Citizen",
  ["Auto Dough King [Fully]"] = "Tự Động Dough King [Đầy Đủ]",
  ["Auto Drago (V1)"] = "Tự Động Drago (V1)",
  ["Auto Drago (V2)"] = "Tự Động Drago (V2)",
  ["Auto Drago (V3)"] = "Tự Động Drago (V3)",
  ["Auto Dragon Hunter"] = "Tự Động Dragon Hunter",
  ["Auto Dragon Trident"] = "Tự Động Dragon Trident",
  ["Auto DragonTalon"] = "Tự Động DragonTalon",
  ["Auto Drive To Hydra Island"] = "Tự Động Đảo Lái Tới Hydra",
  ["Auto Drop Fruit"] = "Tự Động Trái Thả",
  ["Auto ElectricClaw"] = "Tự Động ElectricClaw",
  ["Auto Enable PvP"] = "Tự Động Bật PvP",
  ["Auto Execute"] = "Tự Động Chạy",
  ["Auto Factory Raid"] = "Tự Động Factory Raid",
  ["Auto Farm"] = "Tự Động Cày",
  ["Auto Farm All Boss"] = "Tự Động Cày Tất Cả Boss",
  ["Auto Farm All Island"] = "Tự Động Cày Đảo Tất Cả",
  ["Auto Farm Berry"] = "Tự Động Cày Berry",
  ["Auto Farm Berry + Hop"] = "Tự Động Cày Berry + Đổi Server",
  ["Auto Farm Boss"] = "Tự Động Cày Boss",
  ["Auto Farm Chest"] = "Tự Động Cày Rương",
  ["Auto Farm Dough King"] = "Tự Động Cày Dough King",
  ["Auto Farm Dough King + Hop"] = "Tự Động Cày Dough King + Đổi Server",
  ["Auto Farm Dungeon"] = "Tự Động Cày Dungeon",
  ["Auto Farm Ectoplasm"] = "Tự Động Cày Ectoplasm",
  ["Auto Farm Elite"] = "Tự Động Cày Elite",
  ["Auto Farm Elite + Hop"] = "Tự Động Cày Elite + Đổi Server",
  ["Auto Farm Level"] = "Tự Động Cày Cấp",
  ["Auto Farm Material Skull Guitar"] = "Tự Động Cày Nguyên Liệu Skull Guitar",
  ["Auto Farm Materials"] = "Tự Động Cày Nguyên Liệu",
  ["Auto Farm Nearest"] = "Tự Động Cày Quái Gần Nhất",
  ["Auto Farm Observation"] = "Tự Động Cày Quan Sát",
  ["Auto Find Kitsune Island"] = "Tự Động Tìm Đảo Kitsune",
  ["Auto Find Mirage Island"] = "Tự Động Tìm Đảo Mirage",
  ["Auto Find Prehistoric Island"] = "Tự Động Tìm Đảo Prehistoric",
  ["Auto Fish Crew Member"] = "Tự Động Thủy Thủ Cá",
  ["Auto Fish Slap"] = "Tự Động Đập Cá",
  ["Auto Fishing"] = "Tự Động Câu Cá",
  ["Auto Fix Boat Jitter"] = "Tự Động Sửa Thuyền Giật",
  ["Auto Get CDK [ Last Quest ]"] = "Tự Động Lấy CDK [ Nhiệm Vụ Cuối ]",
  ["Auto Get Flail"] = "Tự Động Lấy Flail",
  ["Auto Get Gravity Blade"] = "Tự Động Lấy Gravity Blade",
  ["Auto Get PlayerQuest"] = "Tự Động Lấy Nhiệm Vụ Người Chơi",
  ["Auto Godhuman"] = "Tự Động Godhuman",
  ["Auto Gun"] = "Tự Động Súng",
  ["Auto Haki Observation"] = "Tự Động Haki Quan Sát",
  ["Auto Haunted Crew Member"] = "Tự Động Thủy Thủ Ma",
  ["Auto Hop Find Pumpkin Patch"] = "Tự Động Đổi Server Tìm Vườn Bí Ngô",
  ["Auto Hop Server with time"] = "Tự Động Đổi Server Theo Giờ",
  ["Auto Jack o' Lantern"] = "Tự Động Jack o' Lantern",
  ["Auto Key Rengoku"] = "Tự Động Chìa Khóa Rengoku",
  ["Auto Kill Cursed Captain"] = "Tự Động Giết Cursed Captain",
  ["Auto Kill Mob"] = "Tự Động Giết Quái",
  ["Auto Kill Player After Trial"] = "Tự Động Giết Người Chơi Sau Thử Thách",
  ["Auto Kill Player Quest"] = "Tự Động Giết Người Chơi Làm Nhiệm Vụ",
  ["Auto Lei Accessory"] = "Tự Động Lei Phụ Kiện",
  ["Auto Long Sword"] = "Tự Động Kiếm Long",
  ["Auto Look At Moon"] = "Tự Động Nhìn Vào Trăng",
  ["Auto Marine Coat"] = "Tự Động Áo Choàng Hải Quân",
  ["Auto Mastery All Sword"] = "Tự Động Thông Thạo Mọi Kiếm",
  ["Auto Mastery Fruits"] = "Tự Động Trái Thông Thạo",
  ["Auto Mastery Gun"] = "Tự Động Thông Thạo Súng",
  ["Auto Melee"] = "Tự Động Cận Chiến",
  ["Auto Midnight Blade"] = "Tự Động Midnight Blade",
  ["Auto Observation V2"] = "Tự Động Quan Sát V2",
  ["Auto Patch Prehistoric Event"] = "Tự Động Sự Kiện Patch Prehistoric",
  ["Auto Piranha"] = "Tự Động Piranha",
  ["Auto Pirate Raid"] = "Tự Động Hải Tặc Raid",
  ["Auto Pole V1"] = "Tự Động Pole V1",
  ["Auto Pole V2 [Beta]"] = "Tự Động Pole V2 [Beta]",
  ["Auto Pray Gravestone"] = "Tự Động Cầu Nguyện Bia Mộ",
  ["Auto Press W"] = "Tự Động Nhấn W",
  ["Auto Pull Lever"] = "Tự Động Kéo Cần Gạt",
  ["Auto Pumpkin Hunt"] = "Tự Động Săn Bí Ngô",
  ["Auto Pumpkin Snowman"] = "Tự Động Người Tuyết Bí Ngô",
  ["Auto Quest Fishing"] = "Tự Động Nhiệm Vụ Câu Cá",
  ["Auto Quest Sea 2"] = "Tự Động Nhiệm Vụ Biển 2",
  ["Auto Quest Sea 3"] = "Tự Động Nhiệm Vụ Biển 3",
  ["Auto Raid (State Machine)"] = "Tự Động Raid (State Machine)",
  ["Auto Raid + Next Island"] = "Tự Động Raid + Kế Tiếp Đảo",
  ["Auto Rainbow Colors"] = "Tự Động Màu Rainbow",
  ["Auto Random Bones"] = "Tự Động Quay Xương Ngẫu Nhiên",
  ["Auto Random Fruit"] = "Tự Động Mua Trái Ngẫu Nhiên",
  ["Auto Relic Drago Trial [Beta]"] = "Tự Động Relic Drago Thử Thách [Beta]",
  ["Auto Rengoku Sword"] = "Tự Động Kiếm Rengoku",
  ["Auto Reset When Complete Volcano"] = "Tự Động Đặt Lại Khi Hoàn Thành Núi Lửa",
  ["Auto Saber Sword"] = "Tự Động Kiếm Saber",
  ["Auto Safe Mode"] = "Tự Động Chế Độ An Toàn",
  ["Auto Sail Boat"] = "Tự Động Thuyền Căng Buồm",
  ["Auto SanguineArt"] = "Tự Động SanguineArt",
  ["Auto Saw Sword"] = "Tự Động Kiếm Saw",
  ["Auto Secret Quest"] = "Tự Động Nhiệm Vụ Secret",
  ["Auto Select Card"] = "Tự Động Chọn Thẻ",
  ["Auto Select Dungeon Chip"] = "Tự Động Chọn Dungeon Chip",
  ["Auto Sell Fish"] = "Tự Động Bán Cá",
  ["Auto Serpent Bow"] = "Tự Động Serpent Bow",
  ["Auto Set Spawn Point"] = "Tự Động Đặt Điểm Hồi Sinh",
  ["Auto Shark"] = "Tự Động Shark",
  ["Auto Sharkman Karate"] = "Tự Động Sharkman Karate",
  ["Auto Shoot Frozen Heart (Harpoon)"] = "Tự Động Bắn Frozen Heart (Harpoon)",
  ["Auto Skull Guitar"] = "Tự Động Skull Guitar",
  ["Auto Soul Reaper"] = "Tự Động Soul Reaper",
  ["Auto Spam Skill Z"] = "Tự Động Spam Kỹ Năng Z",
  ["Auto Start Prehistoric Event"] = "Tự Động Sự Kiện Bắt Đầu Prehistoric",
  ["Auto Start Raid"] = "Tự Động Bắt Đầu Raid",
  ["Auto Store Fruit"] = "Tự Động Trái Cất",
  ["Auto Summon + Farm Boss (Dapper Jack)"] = "Tự Động Triệu Hồi + Cày Boss (Dapper Jack)",
  ["Auto Summon Boss"] = "Tự Động Triệu Hồi Boss",
  ["Auto Superhuman"] = "Tự Động Superhuman",
  ["Auto Swan Coat"] = "Tự Động Áo Choàng Swan",
  ["Auto Swan Glasses"] = "Tự Động Kính Swan",
  ["Auto Swords"] = "Tự Động Kiếm",
  ["Auto Teleport Barista Cousin"] = "Tự Động Dịch Chuyển Barista Cousin",
  ["Auto Teleport Frozen Dimension"] = "Tự Động Dịch Chuyển Chiều Không Gian Băng",
  ["Auto Teleport To Lab"] = "Tự Động Dịch Chuyển Tới Phòng Lab",
  ["Auto Teleport to Race Doors"] = "Tự Động Dịch Chuyển Tới Cửa Tộc",
  ["Auto Teleport to Shrine Actived"] = "Tự Động Dịch Chuyển Tới Shrine Actived",
  ["Auto Terror Shark"] = "Tự Động Terror Shark",
  ["Auto Trade Azure Ember"] = "Tự Động Đổi Azure Ember",
  ["Auto Train Drago v4"] = "Tự Động Luyện Drago v4",
  ["Auto Train V4"] = "Tự Động Luyện V4",
  ["Auto Training Dummy"] = "Tự Động Hình Nộm Luyện Tập",
  ["Auto Travel"] = "Tự Động Di Chuyển",
  ["Auto Trick Or Treat"] = "Tự Động Trick Or Treat",
  ["Auto Trinket Operation"] = "Tự Động Thao Tác Trinket",
  ["Auto Try Luck Gravestone"] = "Tự Động Thử May Mắn Bia Mộ",
  ["Auto Turn on Buso"] = "Tự Động Bật Buso",
  ["Auto Turn on Race V3"] = "Tự Động Bật Tộc V3",
  ["Auto Turn on Race V4"] = "Tự Động Bật Tộc V4",
  ["Auto Tushita CDK"] = "Tự Động Tushita CDK",
  ["Auto Tushita Sword"] = "Tự Động Kiếm Tushita",
  ["Auto Tween Advanced Fruit Dealer"] = "Tự Động Bay Người Bán Trái Nâng Cao",
  ["Auto Tween To Highest Point"] = "Tự Động Bay Tới Điểm Cao Nhất",
  ["Auto Tween To Mirage Island"] = "Tự Động Bay Tới Đảo Mirage",
  ["Auto Tween to Fruit"] = "Tự Động Bay Tới Trái",
  ["Auto Tween to NPC"] = "Tự Động Bay Tới NPC",
  ["Auto Twin Hooks"] = "Tự Động Twin Hooks",
  ["Auto Unlocked DonSwan"] = "Tự Động Mở Khóa DonSwan",
  ["Auto Unlocked Haki"] = "Tự Động Mở Khóa Haki",
  ["Auto Upgrade Angel"] = "Tự Động Nâng Cấp Angel",
  ["Auto Upgrade FishMan"] = "Tự Động Nâng Cấp FishMan",
  ["Auto Upgrade Human"] = "Tự Động Nâng Cấp Human",
  ["Auto Upgrade Mink"] = "Tự Động Nâng Cấp Mink",
  ["Auto Usoap's Hat"] = "Tự Động Mũ Usoap",
  ["Auto Warden Sword"] = "Tự Động Kiếm Warden",
  ["Auto Yama CDK"] = "Tự Động Yama CDK",
  ["Auto Yama Sword"] = "Tự Động Kiếm Yama",
  ["Bone"] = "Xương",
  ["Bone Count"] = "Số Xương",
  ["Boss Spawn"] = "Xuất Hiện Boss",
  ["Bring Mobs"] = "Gom Quái",
  ["Buso/Aura Colours"] = "Buso/Aura Màu",
  ["Buy Bisento"] = "Mua Bisento",
  ["Buy Bizarre Rifle"] = "Mua Bizarre Rifle",
  ["Buy Black Cape"] = "Mua Áo Choàng Đen",
  ["Buy Boats"] = "Mua Thuyền",
  ["Buy Buso"] = "Mua Buso",
  ["Buy Buso Colors"] = "Mua Màu Buso",
  ["Buy Cannon"] = "Mua Đại Bác",
  ["Buy Cutlass"] = "Mua Cutlass",
  ["Buy Cyborg Race (2.5k)"] = "Mua Tộc Cyborg (2.5k)",
  ["Buy Draco Race"] = "Mua Tộc Draco",
  ["Buy Dual Flintlock"] = "Mua Dual Flintlock",
  ["Buy Dual-Headed Blade"] = "Mua Dual-Headed Blade",
  ["Buy Duel Katana"] = "Mua Duel Katana",
  ["Buy Dungeon Chips [Beli]"] = "Mua Dungeon Chip [Beli]",
  ["Buy Dungeon Chips [Devil Fruit]"] = "Mua Dungeon Chip [Trái Ác Quỷ]",
  ["Buy Flintlock"] = "Mua Flintlock",
  ["Buy Geppo"] = "Mua Geppo",
  ["Buy Ghoul Mask"] = "Mua Mặt Nạ Ghoul",
  ["Buy Ghoul Race"] = "Mua Tộc Ghoul",
  ["Buy Iron Mace"] = "Mua Iron Mace",
  ["Buy Kabucha"] = "Mua Kabucha",
  ["Buy Katana"] = "Mua Katana",
  ["Buy Ken"] = "Mua Ken",
  ["Buy Legendary Sword"] = "Mua Kiếm Huyền Thoại",
  ["Buy Musket"] = "Mua Musket",
  ["Buy Pipe"] = "Mua Pipe",
  ["Buy Refined Flintlock"] = "Mua Refined Flintlock",
  ["Buy Refund Stats"] = "Mua Hoàn Điểm Chỉ Số",
  ["Buy Reroll Race"] = "Mua Đổi Tộc",
  ["Buy Slingshot"] = "Mua Slingshot",
  ["Buy Soru"] = "Mua Soru",
  ["Buy Soul Cane"] = "Mua Soul Cane",
  ["Buy Spy"] = "Mua Do Thám",
  ["Buy Swordsman Hat"] = "Mua Mũ Swordsman",
  ["Buy Tomoe Ring"] = "Mua Nhẫn Tomoe",
  ["Buy Triple Katana"] = "Mua Triple Katana",
  ["Buy True Triple Katana Sword"] = "Mua Kiếm True Triple Katana",
  ["Card Priority"] = "Ưu Tiên Thẻ",
  ["Change Transparency can see"] = "Đổi Độ Trong Suốt (nhìn thấy)",
  ["Check Stats"] = "Kiểm Tra Chỉ Số",
  ["Chest"] = "Rương",
  ["Choose Island"] = "Chọn Đảo",
  ["Choose Material"] = "Chọn Nguyên Liệu",
  ["Choose Sea Event"] = "Chọn Sự Kiện Biển",
  ["Collect Berry"] = "Thu Thập Berry",
  ["Combat / AimBot"] = "Chiến Đấu / AimBot",
  ["Configure - God"] = "Cấu Hình - God",
  ["Cooldown (giây)"] = "Thời Gian Hồi (giây)",
  ["Copy JobID"] = "Sao Chép JobID",
  ["Craft Dino Hood"] = "Chế Tạo Hood Dino",
  ["Craft Dragonheart"] = "Chế Tạo Dragonheart",
  ["Craft Dragonstorm"] = "Chế Tạo Dragonstorm",
  ["Craft LegendaryScroll"] = "Chế Tạo LegendaryScroll",
  ["Craft LeviathanBoat"] = "Chế Tạo LeviathanBoat",
  ["Craft LeviathanCrown"] = "Chế Tạo LeviathanCrown",
  ["Craft LeviathanShield"] = "Chế Tạo LeviathanShield",
  ["Craft MythicalScroll"] = "Chế Tạo MythicalScroll",
  ["Craft SharkAnchor"] = "Chế Tạo SharkAnchor",
  ["Craft SharkTooth"] = "Chế Tạo SharkTooth",
  ["Craft T-Rex Skull"] = "Chế Tạo T-Rex Skull",
  ["Craft TerrorJaw"] = "Chế Tạo TerrorJaw",
  ["Craft Volcanic Magnet"] = "Chế Tạo Magnet Volcanic",
  ["Crafting Items"] = "Chế Tạo Vật Phẩm",
  ["Dash No Cooldown"] = "Lướt Không Hồi Chiêu",
  ["Data Quest "] = "Nhiệm Vụ Dữ Liệu",
  ["Data Quest 5"] = "Dữ Liệu Nhiệm Vụ 5",
  ["Data Quest ?"] = "Dữ Liệu Nhiệm Vụ ?",
  ["Disable Chat GUI"] = "Tắt Giao Diện Chat",
  ["Disable Leader Board GUI"] = "Tắt Bảng Xếp Hạng",
  ["Disable Notify"] = "Tắt Thông Báo",
  ["Dojo Quest"] = "Nhiệm Vụ Võ Đường",
  ["Drago Trial"] = "Thử Thách Drago",
  ["Dungeon / Raiding"] = "Raid Và Dungeon",
  ["Dungeon Farm"] = "Cày Dungeon",
  ["Dungeon Settings"] = "Cài Đặt Dungeon",
  ["Dungeon Status"] = "Trạng Thái Dungeon",
  ["Element Error"] = "Lỗi Phần Tử",
  ["Elite Progress"] = "Tiến Độ Elite",
  ["Elite Spawn"] = "Elite Xuất Hiện",
  ["Elites Process"] = "Tiến Trình Elite",
  ["Enable Fly"] = "Bật Bay",
  ["Enable Webhook Notifier"] = "Bật Thông Báo Webhook",
  ["Enter job ID"] = "Nhập Job ID",
  ["Entity Sea Event"] = "Sự Kiện Thực Thể Biển",
  ["Esp Advanced Dealer"] = "Esp Người Bán Nâng Cao",
  ["Esp Chest"] = "Esp Rương",
  ["Esp Fruit"] = "Esp Trái",
  ["Esp Gear"] = "Esp Bánh Răng",
  ["Esp Haki Color"] = "Esp Màu Haki",
  ["Esp Island"] = "Esp Đảo",
  ["Esp Legendary Sword"] = "Esp Kiếm Huyền Thoại",
  ["Esp Mirage Island"] = "Esp Đảo Mirage",
  ["Esp Player"] = "Esp Người Chơi",
  ["Esp SeaEvent Island"] = "Esp Đảo Sự Kiện Biển",
  ["Execution Delay (seconds)"] = "Độ Trễ Thực Thi (giây)",
  ["Execution Height (PosY)"] = "Độ Cao Thực Thi (PosY)",
  ["Eye Status"] = "Trạng Thái Mắt",
  ["Farm All Island"] = "Cày Đảo Tất Cả",
  ["Farm Attack Buddha"] = "Cày Đánh Buddha",
  ["Farm Boss"] = "Cày Boss",
  ["Farm Elite Hunter"] = "Cày Elite Hunter",
  ["Farm Material"] = "Cày Nguyên Liệu",
  ["Farm Mob"] = "Cày Quái",
  ["Farm Mode"] = "Chế Độ Cày",
  ["Farm Position"] = "Vị Trí Cày",
  ["Farm Rip Indra"] = "Cày Rip Indra",
  ["Farm Smooth (Mượt)"] = "Cày Mượt",
  ["Farming"] = "Cày Cuốc",
  ["Farming "] = "Cày Cuốc",
  ["Farming Bone"] = "Cày Xương",
  ["Farming Cake"] = "Cày Cake",
  ["Farming Mastery"] = "Cày Thông Thạo",
  ["Fast Attack"] = "Đánh Nhanh",
  ["Fighting - Styler"] = "Phong Cách Chiến Đấu - Styler",
  ["Fighting Melee Styles"] = "Phong Cách Cận Chiến",
  ["Fishing"] = "Câu Cá",
  ["Fragments shop"] = "Cửa Hàng Mảnh",
  ["Frozen Dimension"] = "Chiều Không Gian Băng",
  ["Frozen Dimension Event"] = "Sự Kiện Chiều Không Gian Băng",
  ["FrozenDimension Status"] = "Trạng Thái Chiều Không Gian Băng",
  ["Fruit"] = "Trái Ác Quỷ",
  ["Fruits Options"] = "Tùy Chọn Trái",
  ["Full Moon"] = "Trăng Tròn",
  ["FullMoon Status"] = "Trạng Thái Trăng Tròn",
  ["Game Time"] = "Giờ Trong Game",
  ["Get Low Beli Fruit"] = "Lấy Trái Giá Beli Thấp",
  ["Get player quests"] = "Lấy Nhiệm Vụ Người Chơi",
  ["Going to "] = "Đang Đi Tới ",
  ["Graphics / Haki Stats"] = "Đồ Họa / Chỉ Số Haki",
  ["Halloween Event"] = "Sự Kiện Halloween",
  ["Hop Delay (Minutes)"] = "Thời Gian Chờ Đổi Server (Phút)",
  ["Hop server"] = "Đổi Server",
  ["Ignore Same Teams"] = "Bỏ Qua Cùng Phe",
  ["Info And Status"] = "Thông Tin Và Trạng Thái",
  ["Information"] = "Thông Tin",
  ["Instance Energy [ INF ]"] = "Năng Lượng Vô Hạn [ INF ]",
  ["Instance Mink V3 [ INF ]"] = "Mink V3 Vô Hạn [ INF ]",
  ["Instance Observation Range [ INF ]"] = "Tầm Quan Sát Vô Hạn [ INF ]",
  ["Instance Soru [ INF ]"] = "Soru Vô Hạn [ INF ]",
  ["Instinct / Observation"] = "Instinct / Quan Sát",
  ["Items Law/Order Sword"] = "Vật Phẩm Kiếm Law/Order",
  ["Ken Level"] = "Cấp Ken",
  ["Kill Aura"] = "Aura Tiêu Diệt",
  ["Kill Aura Jack o' Lantern (chưa kiểm chứng)"] = "Aura Tiêu Diệt Jack o' Lantern (chưa kiểm chứng)",
  ["Kitsune Island"] = "Đảo Hồ Ly",
  ["Kitsune Island / Event"] = "Đảo Hồ Ly / Sự Kiện",
  ["Kitsune Island Status"] = "Trạng Thái Đảo Hồ Ly",
  ["Lap "] = "Vòng ",
  ["Legendary Sword"] = "Kiếm Huyền Thoại",
  ["Level "] = "Cấp ",
  ["Local Player"] = "Người Chơi",
  ["LocalPlayer Settings"] = "Cài Đặt Người Chơi",
  ["Look Moon + Auto V3"] = "Nhìn Trăng + Tự Động V3",
  ["Low Graphics (Texture + VFX)"] = "Đồ Họa Thấp (Texture + VFX)",
  ["Master Webhook URL"] = "URL Webhook Chính",
  ["Material Target Amount"] = "Số Lượng Nguyên Liệu Mục Tiêu",
  ["Mirage And Race"] = "Đảo Ảo Ảnh",
  ["Mirage Island"] = "Đảo Ảo Ảnh",
  ["Mirage Island Status"] = "Trạng Thái Đảo Ảo Ảnh",
  ["Miscellaneous"] = "Tiện Ích Khác",
  ["Move to the player with the lowest score."] = "Đi tới người chơi có điểm thấp nhất.",
  ["Music Player"] = "Trình Phát Nhạc",
  ["Mystic Island / Full Moon"] = "Đảo Huyền Bí / Trăng Tròn",
  ["Mở Longxgen trên island"] = "Mở Longxgen trên Đảo",
  ["No Clip"] = "Xuyên Tường",
  ["No Clip Ship"] = "Xuyên Tường Tàu",
  ["Number Cursed dual katana quests"] = "Số Cursed Dual Katana Nhiệm Vụ",
  ["Open Awakenings Expert"] = "Mở Chuyên Gia Thức Tỉnh",
  ["Open Title Selection"] = "Mở Chọn Danh Hiệu",
  ["Performance"] = "Hiệu Năng",
  ["Player Gui / Others"] = "Giao Diện Người Chơi / Khác",
  ["Pole / God Enal's"] = "Cột / God Enal's",
  ["Prehistoric Island"] = "Đảo Tiền Sử",
  ["Prehistoric Island Status"] = "Trạng Thái Đảo Tiền Sử",
  ["Quest And Item"] = "Nhiệm Vụ Và Vật Phẩm",
  ["Quest complete"] = "Hoàn Thành Nhiệm Vụ",
  ["Quests Players"] = "Nhiệm Vụ Người Chơi",
  ["Raid Settings"] = "Cài Đặt Raid",
  ["Rain Fruits (Client)"] = "Mưa Trái (Client)",
  ["Random CFrame"] = "Di Chuyển Ngẫu Nhiên",
  ["Random Devil Fruit"] = "Mua Trái Ngẫu Nhiên",
  ["Random Fruit"] = "Trái Ngẫu Nhiên",
  ["Random Halloween Gacha"] = "Gacha Halloween Ngẫu Nhiên",
  ["Redeem All Codes"] = "Nhập Tất Cả Mã",
  ["Reduce Motion"] = "Giảm Chuyển Động",
  ["Rejoin the server"] = "Vào Lại Server",
  ["Remove Death & Respawned VFX"] = "Xóa Hiệu Ứng Chết & Hồi Sinh",
  ["Remove Hit VFX"] = "Xóa Hiệu Ứng Đánh",
  ["Remove Lighting Effect"] = "Xóa Hiệu Ứng Ánh Sáng",
  ["Remove Sky Fog"] = "Xóa Sương Mù Bầu Trời",
  ["Rengoku Sword"] = "Kiếm Rengoku",
  ["Route All Events To Master URL"] = "Gửi Mọi Sự Kiện Tới URL Chính",
  ["Safe Mode"] = "Chế Độ An Toàn",
  ["Sea Event"] = "Sự Kiện Biển",
  ["Sea Event / Setting Sail"] = "Sự Kiện Biển / Ra Khơi",
  ["Second Sea Boss Drop Weapons"] = "Vũ Khí Boss Biển 2 Rơi",
  ["Secret Quest"] = "Nhiệm Vụ Secret",
  ["Secret Quest [ 39 Island ]"] = "Nhiệm Vụ Secret [ 39 Đảo ]",
  ["Select Aim Method"] = "Chọn Phương Thức Ngắm",
  ["Select Bait"] = "Chọn Bait",
  ["Select Boats"] = "Chọn Thuyền",
  ["Select Boss"] = "Chọn Boss",
  ["Select Chip"] = "Chọn Chip",
  ["Select Farm"] = "Chọn Chế Độ Cày",
  ["Select Fishing Rod"] = "Chọn Cần Câu",
  ["Select Fruit Shop"] = "Chọn Trái Trong Cửa Hàng",
  ["Select Haki States"] = "Chọn Trạng Thái Haki",
  ["Select Island"] = "Chọn Đảo",
  ["Select Mob"] = "Chọn Quái",
  ["Select NPCs"] = "Chọn NPCs",
  ["Select Players"] = "Chọn Người Chơi",
  ["Select Portal"] = "Chọn Cổng",
  ["Select Sea Level"] = "Chọn Cấp Biển",
  ["Select Time"] = "Chọn Thời Gian",
  ["Select Travelling"] = "Chọn Cách Di Chuyển",
  ["Select Weapon"] = "Chọn Vũ Khí",
  ["Select the Melee you want to buy."] = "Chọn võ bạn muốn mua.",
  ["Server - Function"] = "Máy Chủ - Chức Năng",
  ["Server Time"] = "Thời Gian Máy Chủ",
  ["Set Marine Team"] = "Chọn Phe Hải Quân",
  ["Set Pirate Team"] = "Chọn Phe Hải Tặc",
  ["Setting"] = "Cài Đặt",
  ["Settings / Configure"] = "Cài Đặt / Cấu Hình",
  ["Ship Speed"] = "Tốc Độ Tàu",
  ["Ship Speed Modifier"] = "Hệ Số Tốc Độ Tàu",
  ["Shop Options"] = "Tùy Chọn Cửa Hàng",
  ["Shopping"] = "Cửa Hàng",
  ["Skull Guitar Quests"] = "Nhiệm Vụ Skull Guitar",
  ["Spectate Select Players"] = "Quan Sát Người Chơi Đã Chọn",
  ["Speed Fly Mode"] = "Tốc Độ Chế Độ Bay",
  ["Spy Status"] = "Trạng Thái Do Thám",
  ["Stats And Esp"] = "Chỉ Số Và ESP",
  ["Stats Upgrade"] = "Nâng Chỉ Số",
  ["Stats Value"] = "Giá Trị Chỉ Số",
  ["Status Server"] = "Trạng Thái Máy Chủ",
  ["Stock Fruit"] = "Kho Trái",
  ["Stop Items"] = "Dừng Vật Phẩm",
  ["Stopwatch"] = "Bấm Giờ",
  ["Swap Drago Race"] = "Đổi Tộc Drago",
  ["Switch to the server with the lowest latency."] = "Chuyển sang server có độ trễ thấp nhất.",
  ["Talk With Stone"] = "Nói Chuyện Với Đá",
  ["Talk with kitsune statue"] = "Nói Chuyện Với Tượng Kitsune",
  ["Target Concentration Radius"] = "Bán Kính Mục Tiêu Tập Trung",
  ["Tele [Job ID]"] = "Dịch Chuyển [Job ID]",
  ["Teleport"] = "Dịch Chuyển",
  ["Teleport Island"] = "Dịch Chuyển Đảo",
  ["Teleport To Dragon Dojo"] = "Dịch Chuyển Tới Võ Đường Rồng",
  ["Teleport To Select Players"] = "Dịch Chuyển Tới Người Chơi Đã Chọn",
  ["Teleport to Ancient Clock"] = "Dịch Chuyển Tới Đồng Hồ Cổ Đại",
  ["Teleport to Ancient One"] = "Dịch Chuyển Tới Ancient One",
  ["Teleport to Temple of Time"] = "Dịch Chuyển Tới Đền Của Thời Gian",
  ["Test Webhook"] = "Thử Webhook",
  ["Tiers V4 Status"] = "Trạng Thái Bậc V4",
  ["Time Zone"] = "Múi Giờ",
  ["Timer"] = "Hẹn Giờ",
  ["Trade Items Azure"] = "Đổi Vật Phẩm Azure",
  ["Travel - Island"] = "Di Chuyển - Đảo",
  ["Travel - NPCs"] = "Di Chuyển - NPCs",
  ["Travel - Portal"] = "Di Chuyển - Cổng",
  ["Travel - Worlds"] = "Di Chuyển - Thế Giới",
  ["Travel Dressrosa (World 2)"] = "Di Chuyển Dressrosa (Thế Giới 2)",
  ["Travel East Blue (World 1)"] = "Di Chuyển East Blue (Thế Giới 1)",
  ["Travel Zou (World 3)"] = "Di Chuyển Zou (Thế Giới 3)",
  ["Trials Quest V4"] = "Nhiệm Vụ Thử Thách V4",
  ["Trinket Operation"] = "Thao Tác Trinket",
  ["True Triple Katana Sword"] = "Kiếm True Triple Katana",
  ["Turn on Fast Mode"] = "Bật Chế Độ Nhanh",
  ["Turn on Full Bright"] = "Bật Sáng Toàn Màn",
  ["Turn on Ice Walk"] = "Bật Đi Trên Băng",
  ["Turn on Low CPU"] = "Bật Giảm CPU",
  ["Turn on RTX Mode"] = "Bật Chế Độ RTX",
  ["Turn on Time"] = "Bật Thời Gian",
  ["Turn on Walk on Water"] = "Bật Đi Trên Nước",
  ["Turn on increase Boats"] = "Bật Tăng Tốc Thuyền",
  ["Tween Speed"] = "Tốc Độ Bay",
  ["Tween To Upgrade Droco Trial"] = "Bay Tới Thử Thách Nâng Cấp Droco",
  ["Tween to Drago Trials"] = "Bay Tới Thử Thách Drago",
  ["Tween to Legendary Sword Dealer"] = "Bay Tới Người Bán Kiếm Huyền Thoại",
  ["UI Performance"] = "Hiệu Năng Giao Diện",
  ["Unlock All Portals"] = "Mở Khóa Tất Cả Cổng",
  ["Upgrade Dragon Talon With Uzoth"] = "Nâng Cấp Dragon Talon Với Uzoth",
  ["Upgrade Race"] = "Nâng Cấp Tộc",
  ["Upgrade Races V2 And V3"] = "Nâng Cấp Tộc V2 Và V3",
  ["Volcanic Crafting"] = "Chế Tạo Núi Lửa",
  ["Volcano Event"] = "Sự Kiện Núi Lửa",
  ["Weapon"] = "Vũ Khí",
  ["Weapon World1"] = "Vũ Khí Thế Giới 1",
  ["─── Status: Cake Prince ───"] = "─── Trạng Thái: Cake Prince ───",
  ["─── Status: Farm Bone ───"] = "─── Trạng Thái: Cày Xương ───",
  ["─── Status: Tyrant of the Skies ───"] = "─── Trạng Thái: Tyrant Của Skies ───",
  ["⚙️ Execution Tuning (Extended)"] = "⚙️ Thực Thi Tinh Chỉnh (Mở Rộng)",
  ["💍 Trinket Workflow (Extended)"] = "💍 Trinket Quy Trình (Mở Rộng)",
  ["📊 Character Stats"] = "📊 Nhân Vật Chỉ Số",
  ["📋 Copy Discord Link"] = "📋 Sao Chép Discord Liên Kết",
  ["🔔 Webhook Notifier"] = "🔔 Webhook Thông Báo",
}
local VIWORDS = {
  ["Accept"] = "Nhận",
  ["Accessory"] = "Phụ Kiện",
  ["Admin"] = "Admin",
  ["Advanced"] = "Nâng Cao",
  ["After"] = "Sau",
  ["Aim"] = "Ngắm",
  ["All"] = "Tất Cả",
  ["Allies"] = "Đồng Minh",
  ["Amount"] = "Số Lượng",
  ["Ancient"] = "Cổ Đại",
  ["And"] = "Và",
  ["Anti"] = "Chống",
  ["Attack"] = "Tấn Công",
  ["Auto"] = "Tự Động",
  ["Awakening"] = "Thức Tỉnh",
  ["Awakenings"] = "Thức Tỉnh",
  ["Barista"] = "Barista",
  ["Before"] = "Trước",
  ["Berry"] = "Berry",
  ["Beta"] = "Beta",
  ["Board"] = "Xếp Hạng",
  ["Boat"] = "Thuyền",
  ["Boats"] = "Thuyền",
  ["Bone"] = "Xương",
  ["Bones"] = "Xương",
  ["Buy"] = "Mua",
  ["Camera"] = "Camera",
  ["Cannon"] = "Đại Bác",
  ["Cape"] = "Áo Choàng",
  ["Card"] = "Thẻ",
  ["Character"] = "Nhân Vật",
  ["Chat"] = "Chat",
  ["Check"] = "Kiểm Tra",
  ["Chest"] = "Rương",
  ["Chip"] = "Chip",
  ["Chips"] = "Chip",
  ["Choose"] = "Chọn",
  ["Clock"] = "Đồng Hồ",
  ["Closet"] = "Gần Nhất",
  ["Coat"] = "Áo Choàng",
  ["Codes"] = "Mã",
  ["Collect"] = "Thu Thập",
  ["Color"] = "Màu",
  ["Colors"] = "Màu",
  ["Colours"] = "Màu",
  ["Combat"] = "Chiến Đấu",
  ["Complete"] = "Hoàn Thành",
  ["Concentration"] = "Tập Trung",
  ["Configure"] = "Cấu Hình",
  ["Cooldown"] = "Hồi Chiêu",
  ["Copy"] = "Sao Chép",
  ["Count"] = "Số Lượng",
  ["Cousin"] = "Cousin",
  ["Craft"] = "Chế Tạo",
  ["Crafting"] = "Chế Tạo",
  ["Crew"] = "Thủy Thủ",
  ["Cursed"] = "Nguyền",
  ["Dash"] = "Lướt",
  ["Data"] = "Dữ Liệu",
  ["Dealer"] = "Người Bán",
  ["Death"] = "Chết",
  ["Defense"] = "Phòng Thủ",
  ["Delay"] = "Độ Trễ",
  ["Disable"] = "Tắt",
  ["Discord"] = "Discord",
  ["Dodge"] = "Né",
  ["Dojo"] = "Võ Đường",
  ["Done"] = "Hoàn Thành",
  ["Down"] = "Xuống",
  ["Dragon"] = "Rồng",
  ["Drive"] = "Lái",
  ["Drop"] = "Thả",
  ["Effect"] = "Hiệu Ứng",
  ["Element"] = "Phần Tử",
  ["Enable"] = "Bật",
  ["Energy"] = "Năng Lượng",
  ["Enter"] = "Nhập",
  ["Entity"] = "Thực Thể",
  ["Error"] = "Lỗi",
  ["Event"] = "Sự Kiện",
  ["Events"] = "Sự Kiện",
  ["Execute"] = "Chạy",
  ["Execution"] = "Thực Thi",
  ["Expert"] = "Chuyên Gia",
  ["Express"] = "Nhanh",
  ["Extended"] = "Mở Rộng",
  ["Eye"] = "Mắt",
  ["Farm"] = "Cày",
  ["Farming"] = "Cày Cuốc",
  ["Fighting"] = "Chiến Đấu",
  ["Find"] = "Tìm",
  ["Fish"] = "Cá",
  ["Fishing"] = "Câu Cá",
  ["Fix"] = "Sửa",
  ["Fly"] = "Bay",
  ["Fog"] = "Sương Mù",
  ["For"] = "Cho",
  ["Fragments"] = "Mảnh",
  ["From"] = "Từ",
  ["Fruit"] = "Trái",
  ["Fruits"] = "Trái",
  ["Fully"] = "Đầy Đủ",
  ["GUI"] = "Giao Diện",
  ["Game"] = "Game",
  ["Gear"] = "Bánh Răng",
  ["Get"] = "Lấy",
  ["Give"] = "Đưa",
  ["Glasses"] = "Kính",
  ["Graphics"] = "Đồ Họa",
  ["Gravestone"] = "Bia Mộ",
  ["Gui"] = "Giao Diện",
  ["Gun"] = "Súng",
  ["Haki"] = "Haki",
  ["Hat"] = "Mũ",
  ["Height"] = "Độ Cao",
  ["Hide"] = "Ẩn",
  ["Highest"] = "Cao Nhất",
  ["Hit"] = "Đánh",
  ["Hook"] = "Móc",
  ["Hooks"] = "Móc",
  ["Hop"] = "Đổi Server",
  ["Hunt"] = "Săn",
  ["Hydra"] = "Hydra",
  ["Ignore"] = "Bỏ Qua",
  ["In"] = "Trong",
  ["Increase"] = "Tăng",
  ["Information"] = "Thông Tin",
  ["Instance"] = "Tức Thì",
  ["Island"] = "Đảo",
  ["Item"] = "Vật Phẩm",
  ["Items"] = "Vật Phẩm",
  ["Jitter"] = "Giật",
  ["Join"] = "Vào",
  ["Ken"] = "Ken",
  ["Key"] = "Chìa Khóa",
  ["Kill"] = "Giết",
  ["Lab"] = "Phòng Lab",
  ["Last"] = "Cuối",
  ["Latency"] = "Độ Trễ",
  ["Leader"] = "Bảng",
  ["Legendary"] = "Huyền Thoại",
  ["Level"] = "Cấp",
  ["Lever"] = "Cần Gạt",
  ["Lighting"] = "Ánh Sáng",
  ["Link"] = "Liên Kết",
  ["Low"] = "Thấp",
  ["Lowest"] = "Thấp Nhất",
  ["Luck"] = "May Mắn",
  ["Marine"] = "Hải Quân",
  ["Mask"] = "Mặt Nạ",
  ["Master"] = "Chính",
  ["Mastery"] = "Thông Thạo",
  ["Material"] = "Nguyên Liệu",
  ["Materials"] = "Nguyên Liệu",
  ["Melee"] = "Cận Chiến",
  ["Member"] = "Thành Viên",
  ["Method"] = "Phương Thức",
  ["Mob"] = "Quái",
  ["Mobs"] = "Quái",
  ["Mode"] = "Chế Độ",
  ["Moon"] = "Trăng",
  ["Motion"] = "Chuyển Động",
  ["Move"] = "Đi Tới",
  ["Name"] = "Tên",
  ["Nearest"] = "Gần Nhất",
  ["Next"] = "Kế Tiếp",
  ["Notification"] = "Thông Báo",
  ["Notifier"] = "Thông Báo",
  ["Notify"] = "Thông Báo",
  ["Number"] = "Số",
  ["Observation"] = "Quan Sát",
  ["Of"] = "Của",
  ["On"] = "Trên",
  ["Open"] = "Mở",
  ["Operation"] = "Thao Tác",
  ["Others"] = "Khác",
  ["Pipe"] = "Ống",
  ["Pirate"] = "Hải Tặc",
  ["Pirates"] = "Hải Tặc",
  ["Player"] = "Người Chơi",
  ["Players"] = "Người Chơi",
  ["Point"] = "Điểm",
  ["Pole"] = "Cột",
  ["Poles"] = "Cột",
  ["Portal"] = "Cổng",
  ["Portals"] = "Cổng",
  ["Position"] = "Vị Trí",
  ["Pray"] = "Cầu Nguyện",
  ["Press"] = "Nhấn",
  ["Priority"] = "Ưu Tiên",
  ["Process"] = "Tiến Trình",
  ["Progress"] = "Tiến Độ",
  ["Pumpkin"] = "Bí Ngô",
  ["Quest"] = "Nhiệm Vụ",
  ["Quests"] = "Nhiệm Vụ",
  ["Race"] = "Tộc",
  ["Races"] = "Tộc",
  ["Radius"] = "Bán Kính",
  ["Rain"] = "Mưa",
  ["Random"] = "Ngẫu Nhiên",
  ["Range"] = "Tầm",
  ["Redeem"] = "Nhập",
  ["Reduce"] = "Giảm",
  ["Refund"] = "Hoàn",
  ["Remove"] = "Xóa",
  ["Reroll"] = "Đổi",
  ["Reset"] = "Đặt Lại",
  ["Respawned"] = "Hồi Sinh",
  ["Ring"] = "Nhẫn",
  ["Route"] = "Chuyển",
  ["Sail"] = "Căng Buồm",
  ["Same"] = "Cùng",
  ["Score"] = "Điểm",
  ["Sea"] = "Biển",
  ["Second"] = "Thứ Hai",
  ["Select"] = "Chọn",
  ["Selection"] = "Lựa Chọn",
  ["Sell"] = "Bán",
  ["Server"] = "Máy Chủ",
  ["Setting"] = "Cài Đặt",
  ["Settings"] = "Cài Đặt",
  ["Ship"] = "Tàu",
  ["Shoot"] = "Bắn",
  ["Shop"] = "Cửa Hàng",
  ["Shopping"] = "Cửa Hàng",
  ["Show"] = "Hiện",
  ["Skill"] = "Kỹ Năng",
  ["Skills"] = "Kỹ Năng",
  ["Sky"] = "Bầu Trời",
  ["Smooth"] = "Mượt",
  ["Spawn"] = "Xuất Hiện",
  ["Spectate"] = "Quan Sát",
  ["Speed"] = "Tốc Độ",
  ["Spy"] = "Do Thám",
  ["Start"] = "Bắt Đầu",
  ["Stats"] = "Chỉ Số",
  ["Statue"] = "Tượng",
  ["Status"] = "Trạng Thái",
  ["Stock"] = "Kho",
  ["Stone"] = "Đá",
  ["Stop"] = "Dừng",
  ["Stopwatch"] = "Bấm Giờ",
  ["Store"] = "Cất",
  ["Style"] = "Phong Cách",
  ["Styles"] = "Phong Cách",
  ["Summon"] = "Triệu Hồi",
  ["Superhuman"] = "Superhuman",
  ["Swap"] = "Đổi",
  ["Switch"] = "Chuyển",
  ["Sword"] = "Kiếm",
  ["Swords"] = "Kiếm",
  ["Target"] = "Mục Tiêu",
  ["Team"] = "Phe",
  ["Teams"] = "Phe",
  ["Tele"] = "Dịch Chuyển",
  ["Teleport"] = "Dịch Chuyển",
  ["Temple"] = "Đền",
  ["Test"] = "Thử",
  ["Third"] = "Thứ Ba",
  ["Tier"] = "Bậc",
  ["Tiers"] = "Bậc",
  ["Time"] = "Thời Gian",
  ["Timer"] = "Hẹn Giờ",
  ["Title"] = "Danh Hiệu",
  ["To"] = "Tới",
  ["Trade"] = "Đổi",
  ["Train"] = "Luyện",
  ["Training"] = "Luyện Tập",
  ["Transparency"] = "Độ Trong Suốt",
  ["Travel"] = "Di Chuyển",
  ["Travelling"] = "Di Chuyển",
  ["Treat"] = "Kẹo",
  ["Trial"] = "Thử Thách",
  ["Trials"] = "Thử Thách",
  ["Trick"] = "Trick",
  ["Try"] = "Thử",
  ["Tuning"] = "Tinh Chỉnh",
  ["Tween"] = "Bay",
  ["Unlock"] = "Mở Khóa",
  ["Unlocked"] = "Mở Khóa",
  ["Up"] = "Lên",
  ["Upgrade"] = "Nâng Cấp",
  ["Volcano"] = "Núi Lửa",
  ["Wait"] = "Chờ",
  ["Walk"] = "Đi Bộ",
  ["Weapon"] = "Vũ Khí",
  ["Weapons"] = "Vũ Khí",
  ["Webhook"] = "Webhook",
  ["When"] = "Khi",
  ["Window"] = "Cửa Sổ",
  ["With"] = "Với",
  ["Workflow"] = "Quy Trình",
  ["World"] = "Thế Giới",
  ["Worlds"] = "Thế Giới",
  ["Zone"] = "Múi Giờ",
}

local VICACHE = {}

local function Vi(text)
  if type(text) ~= "string" or text == "" or Shin.NoVi then
    return text
  end
  local hit = VIDICT[text]
  if hit then
    return hit
  end
  local cached = VICACHE[text]
  if cached then
    return cached
  end
  if text:find("[\128-\255]") then
    VICACHE[text] = text
    return text
  end
  local changed = false
  local out = text:gsub("%a+", function(word)
    local r = VIWORDS[word] or VIWORDS[word:sub(1, 1):upper() .. word:sub(2):lower()]
    if r then
      changed = true
      return r
    end
    return word
  end)
  if changed then
    out = out:gsub("%s%s+", " ")
  else
    out = text
  end
  VICACHE[text] = out
  return out
end


return Vi
end)()
Shin.Vi = Vi

function Shin.SetPerf(mode)
    local P = Shin.Perf
    if P.Mode == mode and P.Applied then return end
    P.Applied, P.Mode = true, mode
    P.Light = mode == "Light"
    P.NoSheen = mode ~= "High"
    P.NoLoops = mode ~= "High"
    motionOn = mode ~= "Light" -- máy yếu: tắt hiệu ứng thiên hà của Aether
end

local Core = {}
Shin.Core = Core

do
    local tabsByKey, tabList = {}, {}
    local active = {} -- công tắc đang bật, tự tắt khi gỡ UI
    gui.Destroying:Connect(function()
        if Shin.KeepOnDestroy then return end -- chế độ Kasumi: gỡ UI không tự gọi callback tắt công tắc
        for callback in pairs(active) do safe(callback, false) end
    end)

    local function normKey(s)
        return (tostring(s == nil and "" or s):lower():gsub("[^%w]", ""))
    end

    local ICONS = {
        {"info", "📊"}, {"farm", "🌾"}, {"setting", "⚙️"}, {"fish", "🎣"}, {"quest", "📜"},
        {"mirage", "🗿"}, {"upgrade", "🧬"}, {"race", "🧬"}, {"seaevent", "🌊"}, {"sea", "🌊"},
        {"volcano", "🌋"}, {"stat", "👁"}, {"esp", "👁"}, {"fruit", "🍎"}, {"raid", "⚔️"},
        {"dungeon", "⚔️"}, {"local", "🧍"}, {"player", "🧍"}, {"teleport", "🧭"}, {"travel", "🧭"},
        {"shop", "🛒"}, {"misc", "🧰"}, {"music", "🎵"}, {"halloween", "🎃"}, {"combat", "🗡️"},
    }
    local function iconFor(key)
        for _, p in ipairs(ICONS) do
            if key:find(p[1], 1, true) then return p[2] end
        end
        return "📌"
    end

    -- hai nhãn đầu tiên của một hàng Aether: tiêu đề và mô tả
    local function rowTexts(box)
        local list = {}
        for _, ch in ipairs(box:GetChildren()) do
            if ch:IsA("TextLabel") then list[#list + 1] = ch end
        end
        return list[1], list[2]
    end
    -- tiêu đề tiếng Việt; nếu không có mô tả thì hiện bản gốc tiếng Anh ở dòng nhỏ
    local function viPair(title, desc)
        title = tostring(title == nil and "" or title)
        local vn = Vi(title)
        local d = desc ~= nil and tostring(desc) or ""
        if d == "" and vn ~= title then d = title end
        return vn, d
    end
    local function register(T, box, kind, raw, obj)
        box.LayoutOrder = T.Order
        T.Order = T.Order + 1
        T.Items[#T.Items + 1] = box
        T.Meta[box] = {kind = kind, raw = raw, obj = obj}
    end
    local function forget(T, box)
        for i, f in ipairs(T.Items) do
            if f == box then table.remove(T.Items, i) break end
        end
        T.Meta[box] = nil
        box:Destroy()
    end

    -- ---------------- Hàng đơn giản của từng loại điều khiển ----------------
    local function makeToggleRow(page, title, desc, state, onChange)
        local box = row(page, title, desc, 70)
        local t = button({AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
            Size = UDim2.fromOffset(42, 24), Text = "", BackgroundColor3 = C.off}, box, 12)
        local lit = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE,
            BackgroundTransparency = state and 0 or 1, BorderSizePixel = 0}, t)
        corner(lit, 12)
        gradient(lit, {C.violet, C.pink})
        local knob = circle(t, 18, C.text, 0, UDim2.fromOffset(state and 30 or 12, 12), 2)
        local function set(v, silent, byUser)
            v = v == true
            if v == state then return end
            state = v
            tw(lit, 0.2, {BackgroundTransparency = state and 0 or 1})
            tw(knob, 0.25, {Position = UDim2.fromOffset(state and 30 or 12, 12)}, Enum.EasingStyle.Back)
            if not silent then onChange(state) end
            if byUser then toast(title .. (state and ": bật" or ": tắt")) end
        end
        t.Activated:Connect(function() set(not state, false, true) end)
        return box, set
    end

    -- ---------------- Core (giống API cũ) ----------------
    function Core.Toggle(T, title, desc, default, cb)
        local vn, d = viPair(title, desc)
        local o = {Value = default == true}
        local box, set
        box, set = makeToggleRow(T.Page, vn, d, o.Value, function(v)
            o.Value = v
            if cb then active[cb] = v or nil end
            if cb then safe(cb, v) end
        end)
        if o.Value and cb then active[cb] = true end
        local tl, dl = rowTexts(box)
        register(T, box, "item", title)
        Shin.Toggles[#Shin.Toggles + 1] = {Tab = T, Text = title, Obj = o}
        local w = {}
        function w:Set(v, fire)
            v = v and true or false
            if v == o.Value then return end
            o.Value = v
            if cb then active[cb] = v or nil end
            set(v, true, false)
            if fire ~= false and cb then safe(cb, v) end
        end
        w.Select = w.Set
        function w:SetDesc(x) if dl then dl.Text = x == nil and "" or tostring(x) end end
        w.SetContent = w.SetDesc
        function w:SetTitle(x) if tl then tl.Text = Vi(tostring(x or "")) end end
        function w:Destroy() forget(T, box) end
        return setmetatable(w, {__index = function(_, k) if k == "Value" then return o.Value end end})
    end

    function Core.Slider(T, title, min, max, default, step, cb)
        min, max = tonumber(min) or 0, tonumber(max) or 100
        step = tonumber(step) or 1
        if step <= 0 then step = 1 end
        local box = row(T.Page, Vi(tostring(title)), "", 60, 58)
        local tl = rowTexts(box)
        local number = label(box, "", 12, C.cyan, Enum.Font.GothamBold, {AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(48, 16),
            TextXAlignment = Enum.TextXAlignment.Right})
        local hitbox = new("TextButton", {Position = UDim2.new(0, 12, 0, 31), Size = UDim2.new(1, -24, 0, 22),
            BackgroundTransparency = 1, Text = "", AutoButtonColor = false}, box)
        local track = new("Frame", {Position = UDim2.new(0, 0, 0.5, -3), Size = UDim2.new(1, 0, 0, 6),
            BackgroundColor3 = C.off, BorderSizePixel = 0}, hitbox)
        corner(track, 3)
        local fill = new("Frame", {BackgroundColor3 = WHITE, BorderSizePixel = 0}, track)
        corner(fill, 3)
        gradient(fill, {C.violet, C.pink})
        local o = {Value = nil}
        local function set(v, silent)
            v = tonumber(v) or min
            v = math.clamp(min + math.floor((v - min) / step + 0.5) * step, min, max)
            v = math.floor(v * 1e6 + 0.5) / 1e6
            if v == o.Value then return end
            o.Value = v
            number.Text = tostring(math.floor(v * 1000 + 0.5) / 1000)
            fill.Size = UDim2.fromScale((v - min) / math.max(max - min, 1e-6), 1)
            if not silent and cb then safe(cb, v) end
        end
        local startX
        local function fromX(x)
            set(min + (max - min) * math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1))
        end
        draggable(hitbox, function(i)
            T.Page.ScrollingEnabled = false -- kéo thanh trượt thì trang không cuộn theo
            startX = i.Position.X
            fromX(startX)
        end, function(d) fromX(startX + d.X) end, function() T.Page.ScrollingEnabled = true end)
        set(default or min, true)
        register(T, box, "item", title)
        local w = {}
        function w:Set(v, fire) set(v, fire == false) end
        function w:SetTitle(x) if tl then tl.Text = Vi(tostring(x or "")) end end
        function w:SetDesc() end
        function w:Destroy() forget(T, box) end
        return setmetatable(w, {__index = function(_, k) if k == "Value" then return o.Value end end})
    end

    function Core.Button(T, title, desc, cb)
        local vn, d = viPair(title, desc)
        local box = row(T.Page, vn, d, 90)
        local tl, dl = rowTexts(box)
        local b = button({AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
            Size = UDim2.fromOffset(68, 30), BackgroundColor3 = WHITE, Text = ""}, box, 9)
        gradient(b, {C.violet, C.pink}, 15)
        label(b, "Chạy", 11, C.text, Enum.Font.GothamBold,
            {Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 2})
        b.Activated:Connect(function()
            ripple(b)
            if cb then safe(cb) end
        end)
        register(T, box, "item", title)
        local w = {}
        function w:SetTitle(x) if tl then tl.Text = Vi(tostring(x or "")) end end
        function w:SetDesc(x) if dl then dl.Text = x == nil and "" or tostring(x) end end
        function w:Destroy() forget(T, box) end
        return w
    end

    function Core.Dropdown(T, title, desc, values, default, multi, cb)
        local vn, d = viPair(title, desc)
        local box = row(T.Page, vn, d, 110)
        box.ClipsDescendants = true
        local tl, dl = rowTexts(box)
        local obj = {Options = values or {}, Multi = multi == true, Value = nil}
        local sel, buttons, isOpen = {}, {}, false
        local list = new("ScrollingFrame", {Position = UDim2.fromOffset(10, 58), Size = UDim2.new(1, -20, 0, 0),
            BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageColor3 = C.violet,
            CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false}, box)
        new("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, list)
        local toggleBtn = button({AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 12),
            Size = UDim2.fromOffset(68, 30), BackgroundColor3 = C.off, Text = "Chọn ▾", TextSize = 11,
            TextColor3 = C.text, Font = Enum.Font.GothamBold}, box, 9)

        local function current()
            if obj.Multi then
                local out = {}
                for _, opt in ipairs(obj.Options) do
                    if sel[opt] then out[#out + 1] = opt end
                end
                return out
            end
            return obj.Value
        end
        local function paint()
            local text
            if obj.Multi then
                local n = 0
                for _, opt in ipairs(obj.Options) do if sel[opt] then n = n + 1 end end
                text = n == 0 and "Chưa chọn" or ("Đã chọn " .. n)
                obj.Value = current()
            else
                text = obj.Value ~= nil and tostring(obj.Value) or "Chưa chọn"
            end
            if dl then dl.Text = text end
            for _, it in ipairs(buttons) do
                local on = obj.Multi and sel[it.Opt] or (not obj.Multi and obj.Value == it.Opt)
                it.Btn.BackgroundColor3 = on and C.violet or C.side
            end
        end
        local function resize()
            local h = math.min(#obj.Options, 6) * 30
            list.Size = UDim2.new(1, -20, 0, h)
            list.Visible = isOpen
            toggleBtn.Text = isOpen and "Đóng ▴" or "Chọn ▾"
            box.Size = UDim2.new(1, 0, 0, isOpen and 64 + h or 54)
        end
        local function fire()
            if cb then safe(cb, current()) end
        end
        local function build()
            for _, it in ipairs(buttons) do it.Btn:Destroy() end
            buttons = {}
            for i, opt in ipairs(obj.Options) do
                local b = button({Size = UDim2.new(1, -6, 0, 26), BackgroundColor3 = C.side, Text = tostring(opt),
                    TextSize = 11, TextColor3 = C.text, Font = Enum.Font.Gotham, LayoutOrder = i}, list, 7)
                b.Activated:Connect(function()
                    if obj.Multi then
                        sel[opt] = not sel[opt] or nil
                    else
                        obj.Value = opt
                        isOpen = false
                        resize()
                    end
                    paint()
                    fire()
                end)
                buttons[#buttons + 1] = {Btn = b, Opt = opt}
            end
            paint()
            resize()
        end
        toggleBtn.Activated:Connect(function() isOpen = not isOpen resize() end)

        function obj:Set(v, fireCb)
            if obj.Multi then
                sel = {}
                if type(v) == "table" then
                    for k, x in pairs(v) do
                        if type(k) == "number" then sel[x] = true elseif x == true then sel[k] = true end
                    end
                elseif v ~= nil then
                    sel[v] = true
                end
            else
                obj.Value = v
            end
            paint()
            if fireCb ~= false then fire() end
        end
        obj.Select = obj.Set
        function obj:Refresh(newList)
            obj.Options = newList or {}
            if obj.Multi then
                local ns = {}
                for _, o in ipairs(obj.Options) do if sel[o] then ns[o] = true end end
                sel = ns
            else
                local found = false
                for _, o in ipairs(obj.Options) do
                    if o == obj.Value then found = true break end
                end
                if not found then obj.Value = nil end
            end
            build()
        end
        function obj:SetTitle(x) if tl then tl.Text = Vi(tostring(x or "")) end end
        function obj:SetDesc() end
        function obj:Destroy() forget(T, box) end

        if default ~= nil then
            if obj.Multi then
                obj:Set(default, false)
            else
                obj.Value = default
            end
        end
        build()
        register(T, box, "item", title)
        return obj
    end

    function Core.Input(T, title, placeholder, default, cb, clear)
        local vn, d = viPair(title, nil)
        local box = row(T.Page, vn, d ~= "" and d or "Nhập rồi nhấn Enter.", 140)
        local tl = rowTexts(box)
        local field = new("TextBox", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
            Size = UDim2.fromOffset(118, 30), BackgroundColor3 = C.side, BorderSizePixel = 0,
            Text = tostring(default or ""), PlaceholderText = tostring(placeholder or ""), PlaceholderColor3 = C.muted,
            TextColor3 = C.text, TextSize = 11, Font = Enum.Font.Gotham, ClearTextOnFocus = clear == true,
            ClipsDescendants = true}, box)
        corner(field, 9)
        stroke(field, C.violet, 0.5)
        local obj = {Value = field.Text}
        field.FocusLost:Connect(function()
            obj.Value = field.Text
            if cb then safe(cb, field.Text) end
        end)
        function obj:Set(v, fireCb)
            field.Text = tostring(v or "")
            obj.Value = field.Text
            if fireCb ~= false and cb then safe(cb, field.Text) end
        end
        function obj:SetTitle(x) if tl then tl.Text = Vi(tostring(x or "")) end end
        function obj:SetDesc() end
        function obj:Destroy() forget(T, box) end
        register(T, box, "item", title)
        return obj
    end

    function Core.Paragraph(T, title, desc)
        local t = tostring(title == nil and "" or title)
        local dtext = desc == nil and "" or tostring(desc)
        local box = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = C.card, BackgroundTransparency = 0.4, BorderSizePixel = 0}, T.Page)
        corner(box, 12)
        glass(box)
        new("UIPadding", {PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10),
            PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12)}, box)
        new("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, box)
        local tl = label(box, Vi(t), 12, C.text, Enum.Font.GothamMedium,
            {Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 1})
        local dl = label(box, dtext, 10, C.muted, nil, {Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextTruncate = Enum.TextTruncate.None,
            TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = 2, Visible = dtext ~= ""})
        local obj = {Touched = false, IsHeader = false}
        function obj:GetDesc() return dl.Text end
        function obj:SetDesc(x)
            x = x == nil and "" or tostring(x)
            obj.Touched = true
            if x == dl.Text then return end
            dl.Text = x
            dl.Visible = x ~= ""
        end
        obj.SetContent, obj.Set = obj.SetDesc, obj.SetDesc
        function obj:SetTitle(x) tl.Text = Vi(tostring(x or "")) end
        function obj:Destroy() forget(T, box) end
        register(T, box, "para", t, obj)
        return obj
    end

    function Core.Section(T, text)
        T:AddSection(tostring(text or ""))
    end

    -- ---------------- Tab ----------------
    local function newTab(name)
        local key = normKey(name)
        if tabsByKey[key] then return tabsByKey[key] end
        local page = addTab(Vi(tostring(name)), iconFor(key))
        local index = count
        local T = {Name = name, Key = key, Page = page, Btn = tabs[index], Index = index,
            Items = {}, Meta = {}, Collapsed = {}, Order = 1}
        tabsByKey[key] = T
        tabList[#tabList + 1] = T
        function T:Select()
            current = index
            select(index)
        end
        function T:AddSection(text)
            text = tostring(text or "")
            local box = new("Frame", {Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1}, page)
            label(box, "•  " .. Vi(text), 11, C.cyan, Enum.Font.GothamBold,
                {Position = UDim2.fromOffset(4, 6), Size = UDim2.new(1, -8, 0, 16)})
            register(T, box, "header", text)
            return box
        end
        function T:AddParagraph(title, desc) return Core.Paragraph(T, title, desc) end
        function T:AddToggle(text, default, cb) return Core.Toggle(T, text, nil, default, cb) end
        function T:AddButton(text, cb) return Core.Button(T, text, nil, cb) end
        function T:AddSlider(text, min, max, default, cb, step) return Core.Slider(T, text, min, max, default, step, cb) end
        function T:AddDropdown(text, options, default, cb, multi) return Core.Dropdown(T, text, nil, options, default, multi, cb) end
        function T:AddInput(text, placeholder, default, cb, clear) return Core.Input(T, text, placeholder, default, cb, clear) end
        function T:BuildGroups() end
        function T:RefreshGroups() end
        fitRail()
        return T
    end

    -- ---------------- Cửa sổ ----------------
    function Shin.new(opts)
        opts = opts or {}
        local S = {Gui = gui, Tabs = tabList}
        function S:AddTab(name) return newTab(name) end
        function S:Notify(title, text)
            title, text = tostring(title or ""), tostring(text or "")
            local msg = title
            if text ~= "" then msg = title ~= "" and (title .. " · " .. text) or text end
            if msg ~= "" then toast(msg, true) end
        end
        function S:Minimize()
            if main.Visible then closeUI(hide, function() orb.Visible = true end) end
        end
        function S:Restore()
            if not main.Visible then open() end
        end
        function S:Toggle()
            if main.Visible then S:Minimize() else S:Restore() end
        end
        function S:Destroy() gui:Destroy() end
        function S:Finalize(order, first)
            local pos = {}
            for i, key in ipairs(order or {}) do
                if pos[key] == nil then pos[key] = i end
            end
            for _, T in ipairs(tabList) do
                orders[T.Index] = pos[T.Key] or (1000 + T.Index)
            end
            arrange()
            if first then
                local best
                for _, T in ipairs(tabList) do
                    if T.Btn.Visible and (not best or orders[T.Index] < orders[best.Index]) then best = T end
                end
                if best then best:Select() end
            end
        end
        S.SortTabs = S.Finalize
        if opts.Key then
            connect(UIS.InputBegan, function(input, processed)
                if not processed and input.KeyCode == opts.Key then S:Toggle() end
            end)
        end
        Shin.ActiveWindow = S
        return S
    end
end


-- ===================== ADAPTER BLOXKID (WindUI / Redz / UIX) =====================

local ShinReg = {}
local ShinTabs = {}
local TabAlias = {fruitandraid = "dungeonraiding"}
local ShinWin

local function norm(s)
  s = tostring(s == nil and "" or s):lower()
  s = s:gsub("[^%w]", "")
  return s
end

local function noop() end

local function reg(name)
  ShinReg[norm(name)] = true
end

local Core = Shin.Core

local function wrapTab(t)
  local tab = {Shin = t}
  function tab:Toggle(c)
    c = c or {}
    reg(c.Title)
    return Core.Toggle(t, tostring(c.Title or ""), c.Desc, c.Value, c.Callback)
  end
  function tab:Slider(c)
    c = c or {}
    reg(c.Title)
    local v = c.Value or {}
    local min = v.Min or 0
    return Core.Slider(t, tostring(c.Title or ""), min, v.Max or 100, v.Default or min, c.Step or 1, c.Callback)
  end
  function tab:Dropdown(c)
    c = c or {}
    reg(c.Title)
    return Core.Dropdown(t, tostring(c.Title or ""), c.Desc, c.Values or {}, c.Value, c.Multi, c.Callback)
  end
  function tab:Button(c)
    c = c or {}
    reg(c.Title)
    return Core.Button(t, tostring(c.Title or ""), c.Desc, c.Callback)
  end
  function tab:Paragraph(c)
    c = c or {}
    reg(c.Title)
    return Core.Paragraph(t, c.Title, c.Desc)
  end
  function tab:Input(c)
    c = c or {}
    reg(c.Title)
    return Core.Input(t, tostring(c.Title or ""), c.Placeholder, c.Value, c.Callback)
  end
  function tab:Section(c)
    Core.Section(t, type(c) == "table" and c.Title or c)
    return {}
  end
  function tab:Divider() end
  function tab:Select()
    t:Select()
  end
  return tab
end

local WindUI = {}

function WindUI:CreateWindow(o)
  o = o or {}
  local S = Shin.new({Key = o.ToggleKey})
  ShinWin = S
  local W = {Shin = S, Destroyed = false, Closed = false, Title = o.Title}
  function W:Tab(c)
    c = c or {}
    local name = tostring(c.Title or c.Name or "Tab")
    local real = S:AddTab(name)
    ShinTabs[norm(name)] = real
    return wrapTab(real)
  end
  function W:Destroy()
    W.Destroyed = true
    S:Destroy()
  end
  function W:Close()
    S:Minimize()
  end
  function W:Open()
    S:Restore()
  end
  function W:Toggle()
    S:Toggle()
  end
  function W:Dialog(d)
    d = d or {}
    S:Notify(tostring(d.Title or ""), tostring(d.Content or ""), 4)
  end
  function W:GetUIScale()
    return 1
  end
  W.SetUIScale = noop
  W.ToggleFullscreen = noop
  W.EditOpenButton = noop
  W.SetTitle = noop
  W.SetAuthor = noop
  W.SetIcon = noop
  W.SetToggleKey = noop
  W.SetBackgroundImage = noop
  W.SelectTab = noop
  W.Lock = noop
  W.Unlock = noop
  W.OnClose = noop
  W.OnDestroy = noop
  W.OnOpen = noop
  W.Divider = noop
  W.Section = noop
  W.Tag = noop
  return W
end

function WindUI:Notify(d)
  d = d or {}
  if ShinWin then
    ShinWin:Notify(tostring(d.Title or ""), tostring(d.Content or ""), d.Duration or 4)
  end
end

function WindUI:SetTheme() end

function WindUI:GetThemes()
  return {}
end

local function makeRedzLib()
  local base = {}
  for k in pairs(ShinReg) do
    base[k] = true
  end
  local lib = {}
  function lib:MakeWindow()
    local win = {}
    local function stub()
      return setmetatable({Value = false}, {
        __index = function()
          return noop
        end,
      })
    end
    function win:NewMinimizer()
      return {CreateMobileMinimizer = function()
        return {}
      end}
    end
    function win:Notify(c)
      WindUI:Notify(c)
    end
    function win:MakeTab(c)
      c = c or {}
      local title = tostring(c.Title or c.Name or "Tab")
      title = title:gsub("^Tab ", "")
      local real
      local pending
      local function tabFor()
        if not real then
          local key = norm(title)
          real = ShinTabs[TabAlias[key] or key] or ShinWin:AddTab(title)
        end
        if pending then
          real:AddSection(pending)
          pending = nil
        end
        return real
      end
      local function dup(name)
        local k = norm(name)
        return k ~= "" and base[k] == true
      end
      local tab = {}
      function tab:AddSection(text)
        pending = tostring(text or "")
      end
      function tab:AddToggle(o)
        o = o or {}
        local name = o.Name or o.Title or ""
        if dup(name) then
          return stub()
        end
        local w = Core.Toggle(tabFor(), tostring(name), o.Description or o.Desc, o.Default == true, o.Callback)
        if o.Default == true and o.Callback then
          task.defer(o.Callback, true)
        end
        return w
      end
      function tab:AddButton(o)
        o = o or {}
        local name = o.Name or o.Title or ""
        if dup(name) then
          return stub()
        end
        return Core.Button(tabFor(), tostring(name), o.Description or o.Desc, o.Callback)
      end
      function tab:AddDropdown(o)
        o = o or {}
        local name = o.Name or o.Title or ""
        if o.Default ~= nil and o.Callback then
          task.defer(o.Callback, o.Default)
        end
        if dup(name) then
          return stub()
        end
        return Core.Dropdown(
          tabFor(),
          tostring(name),
          o.Description or o.Desc,
          o.Options or o.Values or {},
          o.Default,
          o.MultiSelect == true or o.Multi == true,
          o.Callback
        )
      end
      function tab:AddSlider(o)
        o = o or {}
        local name = o.Name or o.Title or ""
        local min = o.Min or 0
        local def = o.Default or min
        if o.Callback then
          task.defer(o.Callback, def)
        end
        if dup(name) then
          return stub()
        end
        return Core.Slider(tabFor(), tostring(name), min, o.Max or 100, def, o.Increment or o.Step or 1, o.Callback)
      end
      function tab:AddTextBox(o)
        o = o or {}
        local name = o.Name or o.Title or ""
        if dup(name) then
          return stub()
        end
        return Core.Input(tabFor(), tostring(name), o.Placeholder, o.Default, o.Callback, o.ClearOnFocus)
      end
      function tab:AddParagraph(title2, desc)
        if dup(title2) then
          return stub()
        end
        return Core.Paragraph(tabFor(), title2, desc)
      end
      return tab
    end
    return setmetatable(win, {
      __index = function()
        return noop
      end,
    })
  end
  return lib
end

local __ShinWindUI = WindUI
local __ShinRedz = makeRedzLib

local function BuildLibrary()
    local WindUI = __ShinWindUI
    local Lib = { WindUI = WindUI, Options = {} }
    local Options = Lib.Options
    local ICON = "rbxassetid://106345650859474"
    local Win = WindUI:CreateWindow({
        Title = "Shin Roblox",
        Author = "Blox Fruits",
        Icon = ICON,
        Folder = "ShinRoblox",
        Size = UDim2.fromOffset(580,420),
        Theme = "Dark",
        Transparent = false,
        Resizable = true,
        SideBarWidth = 170,
        HideSearchBar = false,
        ScrollBarEnabled = true,
        ToggleKey = Enum.KeyCode.LeftControl,
        Island = {
            Top = 10,
            Scale = 1,
            IdleText = "fps",
            CollapseAfter = 1.5,
            LiveIntro = 3.2,
        },
    })
    Lib.Window = Win
    local Rec = {}
    Rec.__index = Rec
    function Rec:SetDesc(t)
        t = (t == nil) and "" or tostring(t)
        if self._desc == t then
            return
        end
        self._desc = t
        local e = self.Element
        if e and e.SetDesc then
            pcall(e.SetDesc, e, t)
        end
    end
    Rec.SetContent = Rec.SetDesc
    function Rec:SetTitle(t)
        t = tostring(t or "")
        if self._title == t then
            return
        end
        self._title = t
        local e = self.Element
        if e and e.SetTitle then
            pcall(e.SetTitle, e, t)
        end
    end
    function Rec:SetValue(v)
        self.Value = v
        local e = self.Element
        if not e then
            return
        end
        pcall(function()
            if self.Type == "Toggle" then
                e:Set(v, true)
            elseif self.Type == "Dropdown" then
                e:Select(v)
            else
                e:Set(v)
            end
        end)
    end
    function Rec:SetValues(list)
        local e = self.Element
        if self.Type == "Dropdown" and e and e.Refresh then
            pcall(e.Refresh, e, list)
        end
    end
    function Rec:OnChanged(fn)
        self._onChanged = fn
    end
    function Rec:Destroy()
        local e = self.Element
        if e and e.Destroy then
            pcall(e.Destroy, e)
        end
    end
    local function newRec(id, kind, value)
        local rec = setmetatable({ Id = id, Type = kind, Value = value, _fired = false }, Rec)
        if id then
            Options[id] = rec
        end
        return rec
    end
    local function initFire(rec, cb, v)
        if not cb or v == nil then
            return
        end
        task.delay(0.15, function()
            if not rec._fired then
                task.spawn(pcall, cb, v)
            end
        end)
    end
    local function mkCallback(rec, cb)
        return function(v)
            rec._fired = true
            rec.Value = v
            rec._fires = (rec._fires or 0) + 1
            if rec._onChanged then
                task.spawn(pcall, rec._onChanged, v)
            end
            if cb then
                return cb(v)
            end
        end
    end
    local UIX = {}
    Lib.UIX = UIX
    local function tabTitle(t)
        if type(t) == "table" then
            local ok, v = pcall(function() return t.Title or t.Name end)
            if ok and v then return tostring(v) end
        end
        return nil
    end
    local function descOf(c)
        local d = c.Desc or c.Description or c.Content
        if d == nil or d == "" then
            return nil
        end
        return tostring(d)
    end
    function UIX.Toggle(tab, id, c)
        c = c or {}
    do local _fxg = _G.FARMX
      if not (_fxg and _fxg.Enable and _fxg.Enable.UIXGuard == false) then
        if tab == UIX or type(id) == "table" then
          warn("[UIXGuard] blocked recursive call")
          return nil
        end
      end
    end
        local rec = newRec(id, "Toggle", c.Default == true or c.Value == true)
        rec.TabTitle = tabTitle(tab)
        rec.Title, rec._cb = tostring(c.Title or id or "Toggle"), c.Callback
        local cb = c.Callback
        rec.Element = tab:Toggle({
            Title = tostring(c.Title or id or "Toggle"),
            Desc = descOf(c),
            Value = rec.Value,
            Callback = mkCallback(rec, cb),
        })
        if rec.Value == true then
            initFire(rec, cb, true)
        end
        return rec
    end
    function UIX.Slider(tab, id, c)
        c = c or {}
    do local _fxg = _G.FARMX
      if not (_fxg and _fxg.Enable and _fxg.Enable.UIXGuard == false) then
        if tab == UIX or type(id) == "table" then
          warn("[UIXGuard] blocked recursive call")
          return nil
        end
      end
    end
        local min, max = c.Min or 0, c.Max or 100
        local def = c.Default or c.Value or min
        local step = 1
        if type(c.Rounding) == "number" and c.Rounding > 0 then
            step = 10 ^ (-c.Rounding)
        end
        local rec = newRec(id, "Slider", def)
        rec.TabTitle = tabTitle(tab)
        rec.Title, rec.Min, rec.Max, rec._cb = tostring(c.Title or id or "Slider"), min, max, c.Callback
        local cb = c.Callback
        rec.Element = tab:Slider({
            Title = tostring(c.Title or id or "Slider"),
            Desc = descOf(c),
            Step = step,
            Value = { Min = min, Max = max, Default = def },
            Callback = mkCallback(rec, function(v)
                v = tonumber(v) or v
                rec.Value = v
                if cb then
                    return cb(v)
                end
            end),
        })
        initFire(rec, function(v)
            if cb then
                return cb(v)
            end
        end, def)
        return rec
    end
    function UIX.Dropdown(tab, id, c)
        c = c or {}
    do local _fxg = _G.FARMX
      if not (_fxg and _fxg.Enable and _fxg.Enable.UIXGuard == false) then
        if tab == UIX or type(id) == "table" then
          warn("[UIXGuard] blocked recursive call")
          return nil
        end
      end
    end
        local values = c.Values or {}
        local def = c.Default
        if type(def) == "number" then
            def = values[def]
        end
        local rec = newRec(id, "Dropdown", def)
        rec.TabTitle = tabTitle(tab)
        rec.Title, rec.Values, rec._cb = tostring(c.Title or id or "Dropdown"), values, c.Callback
        local cb = c.Callback
        rec.Element = tab:Dropdown({
            Title = tostring(c.Title or id or "Dropdown"),
            Desc = descOf(c),
            Values = values,
            Value = def,
            Multi = c.Multi == true,
            AllowNone = true,
            Callback = mkCallback(rec, cb),
        })
        if def ~= nil then
            initFire(rec, cb, def)
        end
        return rec
    end
    function UIX.Button(tab, id, c)
        c = c or {}
    do local _fxg = _G.FARMX
      if not (_fxg and _fxg.Enable and _fxg.Enable.UIXGuard == false) then
        if tab == UIX or type(id) == "table" then
          warn("[UIXGuard] blocked recursive call")
          return nil
        end
      end
    end
        local rec = newRec(id, "Button", nil)
        rec.TabTitle = tabTitle(tab)
        local cb = c.Callback
        rec._cb = cb
        rec.Element = tab:Button({
            Title = tostring(c.Title or id or "Button"),
            Desc = descOf(c),
            Callback = function()
                if cb then
                    return cb()
                end
            end,
        })
        return rec
    end
    function UIX.Paragraph(tab, id, c)
        c = c or {}
    do local _fxg = _G.FARMX
      if not (_fxg and _fxg.Enable and _fxg.Enable.UIXGuard == false) then
        if tab == UIX or type(id) == "table" then
          warn("[UIXGuard] blocked recursive call")
          return nil
        end
      end
    end
        local rec = newRec(id, "Paragraph", nil)
        rec.TabTitle = tabTitle(tab)
        rec._desc = descOf(c) or ""
        rec._title = tostring(c.Title or "")
        rec.Element = tab:Paragraph({
            Title = rec._title ~= "" and rec._title or " ",
            Desc = rec._desc ~= "" and rec._desc or " ",
        })
        return rec
    end
    function UIX.Input(tab, id, c)
        c = c or {}
    do local _fxg = _G.FARMX
      if not (_fxg and _fxg.Enable and _fxg.Enable.UIXGuard == false) then
        if tab == UIX or type(id) == "table" then
          warn("[UIXGuard] blocked recursive call")
          return nil
        end
      end
    end
        local rec = newRec(id, "Input", c.Default or c.Value or "")
        rec.TabTitle = tabTitle(tab)
        local cb = c.Callback
        rec.Element = tab:Input({
            Title = tostring(c.Title or id or "Input"),
            Desc = descOf(c),
            Value = rec.Value,
            Placeholder = c.Placeholder,
            Callback = mkCallback(rec, cb),
        })
        return rec
    end
    function Lib:Notify(d)
        d = d or {}
        local isl = WindUI.Island
        if isl then
            local ok = pcall(function()
                isl:Notify({
                    Title = d.Title, Content = d.Content, Duration = d.Duration,
                    Icon = d.Icon, Value = d.Value, Unit = d.Unit,
                })
            end)
            if ok then
                return
            end
        end
        pcall(function()
            WindUI:Notify({ Title = d.Title or "", Content = d.Content or "", Duration = d.Duration or 4 })
        end)
    end
    function Lib:NotifyRed(d)
        d = d or {}
        local f = WindUI.NotifyRed
        if f and pcall(f, WindUI, d) then return end
        return Lib:Notify({ Title = d.Text or d.Title, Content = d.Description, Duration = d.Duration })
    end
    function Lib:NotifyYellow(d)
        d = d or {}
        local f = WindUI.NotifyYellow
        if f and pcall(f, WindUI, d) then return end
        return Lib:Notify({ Title = d.Text or d.Title, Content = d.Description, Duration = d.Duration })
    end
    function Lib:NotifyGreen(d)
        d = d or {}
        local f = WindUI.NotifyGreen
        if f and pcall(f, WindUI, d) then return end
        return Lib:Notify({ Title = d.Text or d.Title, Content = d.Description, Duration = d.Duration })
    end
    Lib.NotifyRedDot, Lib.NotifyYellowDot, Lib.NotifyGreenDot = Lib.NotifyRed, Lib.NotifyYellow, Lib.NotifyGreen
    function Lib:NotifyDot(color, content, duration)
        local f = WindUI.NotifyDot
        if f and pcall(f, WindUI, color, content, duration) then return end
        return Lib:Notify({ Title = tostring(content or ""), Duration = duration })
    end
    return Lib
end

-- ===================================================================
--  LỚP TỰ THÍCH ỨNG (AUTO-ADAPT)
--  1) Giả lập Rayfield / Orion / Kavo / Fluent (+ WindUI, Redz có sẵn):
--     script khác gọi các thư viện đó sẽ tự sinh tab + chức năng trong Aether.
--  2) Hook game:HttpGet: loadstring(game:HttpGet("...Rayfield...")) tự nhận Aether.
--  3) API.Build / getgenv().AetherSpec: thêm tab & chức năng từ bảng dữ liệu, kể cả khi thêm muộn.
--  4) Tự co giãn cửa sổ theo kích thước màn hình.
--  Tắt hook: getgenv().AETHER_NO_HOOK = true (đặt trước khi chạy file này).
-- ===================================================================
local AetherAPI = (function()
    local env = (getgenv and getgenv()) or _G
    local API = {Hooked = false}
    local function noop() end
    local function str(x, d) if x == nil then return d or "" end return tostring(x) end
    local function fire(cb, ...) if cb then task.spawn(pcall, cb, ...) end end
    local function stub()
        return setmetatable({}, {__index = function() return noop end, __call = noop})
    end
    local function window() return Shin.ActiveWindow or Shin.new({}) end
    API.Window = window

    ---------------------------------------------------------------- Rayfield
    local function Rayfield()
        local R = {Flags = {}}
        function R:Notify(d) d = d or {} window():Notify(str(d.Title), str(d.Content)) end
        function R:LoadConfiguration() end
        function R:Destroy() window():Destroy() end
        function R:SetVisibility(v) if v then window():Restore() else window():Minimize() end end
        function R:CreateWindow()
            local S = window()
            local W = {}
            function W:CreateTab(name)
                local T = S:AddTab(str(name, "Tab"))
                local tab = {}
                function tab:CreateSection(n) T:AddSection(str(n)) return stub() end
                function tab:CreateDivider() return stub() end
                function tab:CreateLabel(t) return Core.Paragraph(T, str(t), "") end
                function tab:CreateParagraph(p) p = p or {} return Core.Paragraph(T, str(p.Title), str(p.Content)) end
                function tab:CreateButton(p) p = p or {} return Core.Button(T, str(p.Name, "Button"), nil, p.Callback) end
                function tab:CreateToggle(p)
                    p = p or {}
                    local function cb(v)
                        if p.Flag then R.Flags[p.Flag] = {CurrentValue = v} end
                        fire(p.Callback, v)
                    end
                    if p.Flag then R.Flags[p.Flag] = {CurrentValue = p.CurrentValue == true} end
                    local w = Core.Toggle(T, str(p.Name, "Toggle"), nil, p.CurrentValue == true, cb)
                    if p.CurrentValue == true then task.defer(cb, true) end
                    return w
                end
                function tab:CreateSlider(p)
                    p = p or {}
                    local r = p.Range or {0, 100}
                    local def = p.CurrentValue or r[1]
                    if p.Flag then R.Flags[p.Flag] = {CurrentValue = def} end
                    return Core.Slider(T, str(p.Name, "Slider"), r[1], r[2], def, p.Increment or 1, function(v)
                        if p.Flag then R.Flags[p.Flag] = {CurrentValue = v} end
                        fire(p.Callback, v)
                    end)
                end
                function tab:CreateDropdown(p)
                    p = p or {}
                    local multi, cur = p.MultipleOptions == true, p.CurrentOption
                    local def
                    if multi then
                        def = type(cur) == "table" and cur or (cur and {cur}) or {}
                    else
                        def = type(cur) == "table" and cur[1] or cur
                    end
                    return Core.Dropdown(T, str(p.Name, "Dropdown"), nil, p.Options or {}, def, multi, function(v)
                        local out = v
                        if not multi then out = v ~= nil and {v} or {} end
                        if p.Flag then R.Flags[p.Flag] = {CurrentOption = out} end
                        fire(p.Callback, out)
                    end)
                end
                function tab:CreateInput(p)
                    p = p or {}
                    return Core.Input(T, str(p.Name, "Input"), p.PlaceholderText, p.CurrentValue, p.Callback,
                        p.RemoveTextAfterFocusLost)
                end
                function tab:CreateKeybind() return stub() end
                function tab:CreateColorPicker() return stub() end
                return tab
            end
            return setmetatable(W, {__index = function() return noop end})
        end
        return R
    end

    ---------------------------------------------------------------- Orion
    local function Orion()
        local O = {Flags = {}}
        function O:MakeNotification(d) d = d or {} window():Notify(str(d.Name), str(d.Content)) end
        function O:Init() end
        function O:Destroy() window():Destroy() end
        function O:MakeWindow()
            local S = window()
            local W = {}
            function W:MakeTab(c)
                c = c or {}
                local T = S:AddTab(str(c.Name, "Tab"))
                local controls
                controls = function(obj)
                    function obj:AddSection(s)
                        T:AddSection(str(type(s) == "table" and s.Name or s))
                        local sec = {}
                        controls(sec)
                        return sec
                    end
                    function obj:AddLabel(t) return Core.Paragraph(T, str(t), "") end
                    function obj:AddParagraph(t, d) return Core.Paragraph(T, str(t), str(d)) end
                    function obj:AddButton(p) p = p or {} return Core.Button(T, str(p.Name, "Button"), nil, p.Callback) end
                    function obj:AddToggle(p)
                        p = p or {}
                        local function cb(v)
                            if p.Flag then O.Flags[p.Flag] = {Value = v} end
                            fire(p.Callback, v)
                        end
                        local w = Core.Toggle(T, str(p.Name, "Toggle"), nil, p.Default == true, cb)
                        if p.Default == true then task.defer(cb, true) end
                        return w
                    end
                    function obj:AddSlider(p)
                        p = p or {}
                        local min = p.Min or 0
                        local def = p.Default or min
                        local function cb(v) fire(p.Callback, v) end
                        local w = Core.Slider(T, str(p.Name, "Slider"), min, p.Max or 100, def, p.Increment or 1, cb)
                        task.defer(cb, def)
                        return w
                    end
                    function obj:AddDropdown(p)
                        p = p or {}
                        local function cb(v) fire(p.Callback, v) end
                        local w = Core.Dropdown(T, str(p.Name, "Dropdown"), nil, p.Options or {}, p.Default, false, cb)
                        if p.Default ~= nil then task.defer(cb, p.Default) end
                        return w
                    end
                    function obj:AddTextbox(p)
                        p = p or {}
                        return Core.Input(T, str(p.Name, "Textbox"), nil, p.Default, p.Callback, p.TextDisappear)
                    end
                    function obj:AddBind() return stub() end
                    function obj:AddColorpicker() return stub() end
                end
                local tab = {}
                controls(tab)
                return tab
            end
            return setmetatable(W, {__index = function() return noop end})
        end
        return O
    end

    ---------------------------------------------------------------- Kavo
    local function Kavo()
        local K = {}
        function K.CreateLib()
            local S = window()
            local W = {}
            function W:NewTab(name)
                local T = S:AddTab(str(name, "Tab"))
                local tab = {}
                function tab:NewSection(sname)
                    T:AddSection(str(sname))
                    local sec = {}
                    function sec:NewButton(n, tip, cb) return Core.Button(T, str(n), tip, cb) end
                    function sec:NewToggle(n, tip, cb) return Core.Toggle(T, str(n), tip, false, cb) end
                    function sec:NewSlider(n, tip, max, min, cb)
                        return Core.Slider(T, str(n), min or 0, max or 100, min or 0, 1, cb)
                    end
                    function sec:NewDropdown(n, tip, list, cb)
                        return Core.Dropdown(T, str(n), tip, list or {}, nil, false, cb)
                    end
                    function sec:NewTextBox(n, tip, cb) return Core.Input(T, str(n), tip, "", cb) end
                    function sec:NewLabel(t) return Core.Paragraph(T, str(t), "") end
                    function sec:NewKeybind() return stub() end
                    function sec:NewColorPicker() return stub() end
                    return setmetatable(sec, {__index = function() return noop end})
                end
                return setmetatable(tab, {__index = function() return noop end})
            end
            function W:ToggleUI() S:Toggle() end
            return setmetatable(W, {__index = function() return noop end})
        end
        return K
    end

    ---------------------------------------------------------------- Fluent
    local function Fluent()
        local F = {Options = {}}
        function F:Notify(d) d = d or {} window():Notify(str(d.Title), str(d.Content)) end
        function F:Destroy() window():Destroy() end
        function F:CreateWindow()
            local S = window()
            local W = {Minimized = false}
            function W:AddTab(c)
                c = c or {}
                local T = S:AddTab(str(c.Title, "Tab"))
                local tab = {}
                local function rec(id, kind, value)
                    local r = {Type = kind, Value = value, _ch = {}}
                    function r:OnChanged(fn) table.insert(self._ch, fn) end
                    function r:SetValue(v)
                        self.Value = v
                        if self.El and self.El.Set then pcall(self.El.Set, self.El, v) end
                    end
                    function r:Destroy() if self.El and self.El.Destroy then self.El:Destroy() end end
                    if id then F.Options[id] = r end
                    return r
                end
                local function cbFor(r, cb)
                    return function(v)
                        r.Value = v
                        for _, f in ipairs(r._ch) do fire(f, v) end
                        fire(cb, v)
                    end
                end
                function tab:AddSection(t) T:AddSection(str(t)) return tab end
                function tab:AddParagraph(p) p = p or {} return Core.Paragraph(T, str(p.Title), str(p.Content)) end
                function tab:AddButton(p) p = p or {} return Core.Button(T, str(p.Title, "Button"), p.Description, p.Callback) end
                function tab:AddToggle(id, p)
                    p = p or {}
                    local r = rec(id, "Toggle", p.Default == true)
                    local cb = cbFor(r, p.Callback)
                    r.El = Core.Toggle(T, str(p.Title, "Toggle"), p.Description, r.Value, cb)
                    if r.Value then task.defer(cb, true) end
                    return r
                end
                function tab:AddSlider(id, p)
                    p = p or {}
                    local min = p.Min or 0
                    local def = p.Default or min
                    local r = rec(id, "Slider", def)
                    local step = 1
                    if type(p.Rounding) == "number" and p.Rounding > 0 then step = 10 ^ (-p.Rounding) end
                    local cb = cbFor(r, p.Callback)
                    r.El = Core.Slider(T, str(p.Title, "Slider"), min, p.Max or 100, def, step, cb)
                    task.defer(cb, def)
                    return r
                end
                function tab:AddDropdown(id, p)
                    p = p or {}
                    local values = p.Values or {}
                    local def = p.Default
                    if type(def) == "number" then def = values[def] end
                    local r = rec(id, "Dropdown", def)
                    local cb = cbFor(r, p.Callback)
                    r.El = Core.Dropdown(T, str(p.Title, "Dropdown"), p.Description, values, def, p.Multi == true, cb)
                    if def ~= nil then task.defer(cb, def) end
                    return r
                end
                function tab:AddInput(id, p)
                    p = p or {}
                    local r = rec(id, "Input", p.Default or "")
                    local cb = cbFor(r, p.Callback or p.Finished)
                    r.El = Core.Input(T, str(p.Title, "Input"), p.Placeholder, p.Default, cb)
                    return r
                end
                function tab:AddKeybind(id) return rec(id, "Keybind", nil) end
                function tab:AddColorpicker(id) return rec(id, "Colorpicker", nil) end
                return setmetatable(tab, {__index = function() return noop end})
            end
            function W:SelectTab() end
            function W:Destroy() S:Destroy() end
            return setmetatable(W, {__index = function() return noop end})
        end
        return F
    end

    ---------------------------------------------------------------- Danh sách thư viện (tạo khi cần)
    local builders = {
        Rayfield = Rayfield, Orion = Orion, Kavo = Kavo, Fluent = Fluent,
        WindUI = function() return WindUI end,
        Redz = function() return makeRedzLib() end,
        Addon = stub,
    }
    local libs = setmetatable({}, {__index = function(t, k)
        local f = builders[k]
        if not f then return nil end
        local v = f()
        rawset(t, k, v)
        return v
    end})
    API.Libs = libs
    env.__AetherLibs = libs

    local function route(url)
        local u = tostring(url):lower()
        if u:find("aether", 1, true) or u:find("bloxkid", 1, true) then return nil end
        if u:find("savemanager", 1, true) or u:find("interfacemanager", 1, true) then return "Addon" end
        if u:find("rayfield", 1, true) or u:find("sirius.menu", 1, true) then return "Rayfield" end
        if u:find("orion", 1, true) then return "Orion" end
        if u:find("kavo", 1, true) then return "Kavo" end
        if u:find("fluent", 1, true) then return "Fluent" end
        if u:find("windui", 1, true) or u:find("footagesus", 1, true) then return "WindUI" end
        if u:find("redz", 1, true) then return "Redz" end
    end
    -- Dùng thủ công khi executor không hook được: local lib = Aether.Load("https://.../Rayfield")
    function API.Load(urlOrName)
        local key = builders[urlOrName] and urlOrName or route(urlOrName)
        return key and libs[key] or nil
    end

    local function hookHttp()
        if env.AETHER_NO_HOOK or env.__AetherHooked then return end
        local ok = pcall(function()
            assert(hookmetamethod and getnamecallmethod)
            local wrap = newcclosure or function(f) return f end
            local old
            old = hookmetamethod(game, "__namecall", wrap(function(self, ...)
                local m = getnamecallmethod()
                if (m == "HttpGet" or m == "HttpGetAsync") and self == game then
                    local key = route((...))
                    if key then
                        return "return (getgenv and getgenv() or _G).__AetherLibs." .. key
                    end
                end
                return old(self, ...)
            end))
        end)
        API.Hooked = ok
        env.__AetherHooked = ok or nil
        if not ok then warn("[Aether UI] Executor không hỗ trợ hookmetamethod: dùng Aether.Load(url) thay cho HttpGet.") end
    end
    hookHttp()

    ---------------------------------------------------------------- Thêm tab/chức năng từ bảng dữ liệu
    -- spec = {{Name="Cày", Items={{Type="Toggle", Title="Auto Farm", Callback=function(v) end}, ...}}, ...}
    function API.Build(spec)
        local S = window()
        local made = {}
        for _, t in ipairs(spec or {}) do
            local T = S:AddTab(str(t.Name or t.Title or t.Tab, "Tab"))
            for i, it in ipairs(t.Items or {}) do
                local k = str(it.Type, "Toggle"):lower()
                local title = str(it.Title or it.Name)
                local w
                if k == "toggle" then w = Core.Toggle(T, title, it.Desc, it.Default == true, it.Callback)
                elseif k == "button" then w = Core.Button(T, title, it.Desc, it.Callback)
                elseif k == "slider" then
                    w = Core.Slider(T, title, it.Min, it.Max, it.Default, it.Step, it.Callback)
                elseif k == "dropdown" then
                    w = Core.Dropdown(T, title, it.Desc, it.Values or it.Options or {}, it.Default, it.Multi, it.Callback)
                elseif k == "input" then w = Core.Input(T, title, it.Placeholder, it.Default, it.Callback)
                elseif k == "paragraph" or k == "label" then w = Core.Paragraph(T, title, it.Desc)
                elseif k == "section" then T:AddSection(title) end
                if w then made[it.Id or (str(t.Name) .. "." .. i)] = w end
            end
        end
        return made
    end
    -- Script khác chỉ cần: getgenv().AetherSpec = {...} hoặc table.insert(getgenv().AetherSpec, {...})
    -- UI sẽ tự phát hiện mục mới (kể cả thêm sau) và dựng tab/chức năng.
    task.spawn(function()
        while gui.Parent do
            local spec = env.AetherSpec
            if type(spec) == "table" then
                for _, t in ipairs(spec) do
                    if type(t) == "table" and not t._built then
                        t._built = true
                        local ok, err = pcall(API.Build, {t})
                        if not ok then warn("[Aether UI] " .. tostring(err)) end
                    end
                end
            end
            task.wait(1)
        end
    end)

    env.Aether, env.AetherUI = API, API
    return API
end)()

-- ===================================================================
--  LỚP TƯƠNG THÍCH NEBUSHARDZ (bloxsea.lua / Nebushard)
--  Cung cấp đúng API mà script Nebushard gọi:
--    CreateWindow({Title,...}) -> Window
--    Window:AddTab({Name,Desc,Icon}) -> tab:AddSubTab(name) / tab:AddSection({Name,Desc,Icon})
--    section:AddToggle/AddButton/AddSlider/AddDropdown/AddInput(cfg) / AddLabel(text)
--    Window.Flags[flag].Value/.Set, Window.Save/Load, Window.Notify, Window.Connections ...
--  Dùng: đổi LibraryUrl trong script sang link file này.
-- ===================================================================
local NebushardZ = (function()
    local HttpService = game:GetService("HttpService")
    local EMOJI = {
        ["swords"] = "⚔️", ["sword"] = "🗡️", ["sliders-horizontal"] = "🎚️", ["zap"] = "⚡", ["globe"] = "🌐",
        ["eye"] = "👁", ["tag"] = "🏷️", ["user"] = "🧍", ["crown"] = "👑", ["settings"] = "⚙️", ["map"] = "🗺️",
        ["fish"] = "🎣", ["star"] = "⭐", ["home"] = "🏠", ["shield"] = "🛡️", ["skull"] = "💀", ["gift"] = "🎁",
        ["shopping-cart"] = "🛒", ["cart"] = "🛒", ["activity"] = "📊", ["compass"] = "🧭",
    }
    local Win

    local function toMap(list)
        local m = {}
        if type(list) == "table" then
            for k, v in pairs(list) do
                if type(k) == "number" then m[v] = true elseif v == true then m[k] = true end
            end
        end
        return m
    end

    local function CreateWindow(opts)
        if Win then return Win end
        opts = type(opts) == "table" and opts or {}
        Shin.NoVi = true -- script tự lo ngôn ngữ, không dịch tự động nữa
        local S = Shin.ActiveWindow or Shin.new({})
        local W = {
            Gui = gui, Frame = main, Title = opts.Title, Connections = {}, Flags = {}, Index = {},
            Dictionary = {}, Language = opts.Language or "English", Lite = false,
            Navigation = {Frame = header},
        }
        Win = W
        pcall(function() hide.Name = "CloseButton" end)
        pcall(function()
            for _, l in ipairs(header:GetChildren()) do
                if l:IsA("TextLabel") and l.Text == "Dai123ezz" then
                    l.Text = "Dai123ezz · " .. tostring(opts.Title or "") ..
                        (opts.SubTitle and (" · " .. tostring(opts.SubTitle)) or "")
                end
            end
        end)

        gui.Destroying:Connect(function()
            for _, c in ipairs(W.Connections) do
                pcall(function()
                    if typeof(c) == "RBXScriptConnection" then c:Disconnect()
                    elseif type(c) == "function" then c()
                    elseif typeof(c) == "Instance" then c:Destroy() end
                end)
            end
        end)

        local function tr(text)
            text = tostring(text == nil and "" or text)
            if W.Language == "Tiếng Việt" and type(W.Dictionary) == "table" then
                return W.Dictionary[text] or W.Dictionary[text:upper()] or text
            end
            return text
        end
        local tabsList, headers = {}, {}
        local function headerText(h)
            if h.sub then return tr(h.sub) .. " › " .. tr(h.name) end
            return tr(h.name)
        end

        -- ---- hàm dùng cho script (gọi bằng dấu chấm, không có self) ----
        W.Notify = function(d)
            d = type(d) == "table" and d or {Title = d}
            S:Notify(tostring(d.Title or d.Name or ""), tostring(d.Content or d.Text or ""))
        end
        W.Destroy = function() gui:Destroy() end
        W.Restart = function() return true end
        W.SetDevice = function(v) Shin.SetPerf(v == "Weak" and "Light" or "High") end
        W.SetLanguage = function(lang)
            W.Language = lang
            for _, e in ipairs(tabsList) do
                names[e.T.Index] = tr(e.name)
                e.T.Btn.Text = icons[e.T.Index] .. "  " .. names[e.T.Index]
            end
            fitRail()
            for _, h in ipairs(headers) do
                local l = h.box:FindFirstChildWhichIsA("TextLabel")
                if l then l.Text = "•  " .. headerText(h) end
            end
        end
        W.Save = function(name)
            return (pcall(function()
                if not isfolder("NebushardZ") then makefolder("NebushardZ") end
                local data = {}
                for k, c in pairs(W.Flags) do
                    if c.Value ~= nil then data[k] = c.Value end
                end
                writefile("NebushardZ/" .. tostring(name) .. ".json", HttpService:JSONEncode(data))
            end))
        end
        W.Load = function(name)
            local ok, data = pcall(function()
                return HttpService:JSONDecode(readfile("NebushardZ/" .. tostring(name) .. ".json"))
            end)
            if not ok or type(data) ~= "table" then return false end
            for k, v in pairs(data) do
                local c = W.Flags[k]
                if c and c.Set then pcall(c.Set, v) end
            end
            return true
        end

        -- ---- điều khiển ----
        local function newControl(cfg, value)
            local c = {Value = value, Default = cfg.Default, Name = cfg.Name}
            if cfg.Flag then W.Flags[cfg.Flag] = c end
            return c
        end
        local function hook(cfg, c)
            return function(v)
                if cfg.Flag == "Language" then W.Language = v end
                c.Value = v
                if cfg.Callback then cfg.Callback(v) end
            end
        end

        local function makeSection(T, sub, scfg)
            scfg = type(scfg) == "table" and scfg or {Name = scfg}
            local h = {sub = sub, name = tostring(scfg.Name or "")}
            -- mỗi section giữ một khoảng LayoutOrder riêng: nút thêm sau vẫn nằm đúng dưới tiêu đề của nó
            T.__sec = (T.__sec or 0) + 1
            local saved = T.Order
            T.Order = T.__sec * 1000
            h.box = T:AddSection(headerText(h))
            local nextOrder = T.Order
            T.Order = saved
            headers[#headers + 1] = h
            local sec = {Container = T.Page, Window = W}
            local function at(fn)
                local keep = T.Order
                T.Order = nextOrder
                local r = fn()
                nextOrder = T.Order
                T.Order = keep
                return r
            end

            function sec:AddToggle(cfg)
                cfg = cfg or {}
                local c = newControl(cfg, cfg.Default == true)
                local fn = hook(cfg, c)
                local w = at(function() return Core.Toggle(T, tostring(cfg.Name or ""), cfg.Desc, c.Value, fn) end)
                -- thư viện gốc báo giá trị mặc định cho script ngay khi tạo; thiếu bước này
                -- thì công tắc mặc định BẬT sẽ bị script bỏ qua lần tắt đầu tiên
                if c.Value then task.defer(fn, true) end
                c.Set = function(v) v = v == true c.Value = v w:Set(v) end
                return c
            end
            function sec:AddButton(cfg)
                cfg = cfg or {}
                local c = newControl(cfg, nil)
                at(function() return Core.Button(T, tostring(cfg.Name or ""), cfg.Desc, cfg.Callback) end)
                c.Set = function() end
                return c
            end
            function sec:AddSlider(cfg)
                cfg = cfg or {}
                local min, max = tonumber(cfg.Min) or 0, tonumber(cfg.Max) or 100
                local def = tonumber(cfg.Default) or min
                local c = newControl(cfg, def)
                local w = at(function() return Core.Slider(T, tostring(cfg.Name or ""), min, max, def, cfg.Step, hook(cfg, c)) end)
                c.Set = function(v)
                    v = tonumber(v)
                    if v then c.Value = v w:Set(v) end
                end
                return c
            end
            function sec:AddDropdown(cfg)
                cfg = cfg or {}
                local multi = cfg.Multi == true
                local c = newControl(cfg, multi and toMap(cfg.Default) or cfg.Default)
                local inner = hook(cfg, c)
                local w = at(function()
                    return Core.Dropdown(T, tostring(cfg.Name or ""), cfg.Desc, cfg.Values or cfg.Options or {},
                        cfg.Default, multi, function(v)
                            inner(multi and toMap(v) or v)
                        end)
                end)
                c.Set = function(v)
                    if multi then v = toMap(v) end
                    c.Value = v
                    w:Set(v)
                end
                c.Refresh = function(list) w:Refresh(list) end
                c.SetValues = c.Refresh
                return c
            end
            function sec:AddInput(cfg)
                cfg = cfg or {}
                local c = newControl(cfg, tostring(cfg.Default or ""))
                local w = at(function() return Core.Input(T, tostring(cfg.Name or ""), cfg.Placeholder, cfg.Default, hook(cfg, c)) end)
                c.Set = function(v) v = tostring(v) c.Value = v w:Set(v) end
                return c
            end
            function sec:AddLabel(text)
                local box = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundColor3 = C.card, BackgroundTransparency = 0.4, BorderSizePixel = 0,
                    LayoutOrder = nextOrder}, T.Page)
                nextOrder = nextOrder + 1
                corner(box, 12)
                glass(box)
                new("UIPadding", {PaddingTop = UDim.new(0, 9), PaddingBottom = UDim.new(0, 9),
                    PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12)}, box)
                return new("TextLabel", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, RichText = true,
                    Text = tostring(text == nil and "" or text), TextSize = 11, TextColor3 = C.muted,
                    Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left,
                    TextYAlignment = Enum.TextYAlignment.Top}, box)
            end
            sec.AddToggleRow, sec.AddTextBox = sec.AddToggle, sec.AddInput
            return sec
        end

        function W:AddTab(cfg)
            cfg = type(cfg) == "table" and cfg or {Name = cfg}
            local name = tostring(cfg.Name or "Tab")
            local T = S:AddTab(name)
            if not T.__nz then
                T.__nz = true
                icons[T.Index] = EMOJI[tostring(cfg.Icon or ""):lower()] or icons[T.Index]
                names[T.Index] = tr(name)
                T.Btn.Text = icons[T.Index] .. "  " .. names[T.Index]
                tabsList[#tabsList + 1] = {T = T, name = name}
                fitRail()
            end
            local tab = {Name = name, Page = T.Page}
            function tab:AddSubTab(sname)
                local sub = {Name = sname}
                function sub:AddSection(scfg) return makeSection(T, tostring(sname), scfg) end
                return sub
            end
            function tab:AddSection(scfg) return makeSection(T, nil, scfg) end
            return tab
        end

        return W
    end

    return {CreateWindow = CreateWindow}
end)()

-- Tự co giãn khi kích thước màn hình / xoay máy đổi
do
    local function refit()
        local s = viewport()
        local w = math.clamp(main.Size.X.Offset, 300, math.max(300, s.X - 16))
        local h = math.clamp(main.Size.Y.Offset, 230, math.max(230, s.Y - 16))
        if w ~= main.Size.X.Offset or h ~= main.Size.Y.Offset then
            main.Size = UDim2.fromOffset(w, h)
            setRail(railWidth)
            placeGalaxy(turn)
        end
    end
    local cam = workspace.CurrentCamera
    if cam then connect(cam:GetPropertyChangedSignal("ViewportSize"), refit) end
end

-- ===================================================================
--  LỚP TƯƠNG THÍCH KASUMI HUB
--  Script Kasumi gọi:
--      local lua = <nạp file này>
--      local Window = lua:CreateWindow({Name, Subtitle, Theme, ToggleKey, Effects})
--      local tab = Window:AddTab({Name, Icon})
--      tab:Section / Button / AddParagraph / Label / Toggle / Slider / Dropdown / Textbox / Keybind / ColorPicker
--      Window:Notify({Title, Text, Duration, Type})   Window:AddSettingsTab({Name, Icon})
--      lua.Controls[flag]:Set(giá_trị, im_lặng)
--  Lớp này chỉ gọi vào Core / Shin có sẵn của Aether, không tạo giao diện mới.
--  Cố ý bỏ qua: Theme, Effects, Icon (Aether tự chọn icon theo tên tab), Duration/Type của thông báo, Suffix của thanh trượt.
-- ===================================================================
local KasumiCompat = (function()
    local KC = {Controls = {}, Flags = {}, Windows = {}, Themes = {}, ThemeNames = {}, EffectNames = {}}
    KC.IsMobile = UIS.TouchEnabled and not UIS.KeyboardEnabled
    local Win

    local function str(x, d)
        if x == nil then return d or "" end
        return tostring(x)
    end
    -- hàm có thể được gọi bằng ':' (đối số đầu là self) hoặc bằng '.' (không có self)
    local function argOf(owner, a, b)
        if a == owner then return b end
        return a
    end
    local function textOf(v)
        if type(v) == "table" then return str(v.Name or v.Title or v.Text) end
        return str(v)
    end
    local function descOf(cfg)
        local d = cfg.Desc or cfg.Description
        if d == nil then return nil end
        return str(d)
    end

    -- Icon của tab: ký hiệu (⚔, ◎, ...) -> ảnh, dùng chung bảng mã với RealKid/Kasumi.
    -- Ký hiệu lạ thì giữ icon emoji Aether tự chọn theo tên tab. Ảnh không tải được sau 5 giây thì quay lại emoji.
    local TAB_ICONS = {
        ["ⓘ"] = "rbxassetid://117194610053749",
        ["▤"] = "rbxassetid://72203285684743",
        ["◆"] = "rbxassetid://74658309187754",
        ["◎"] = "rbxassetid://114929017287945",
        ["⇄"] = "rbxassetid://119271040819486",
        ["▧"] = "rbxassetid://125776467998184",
        ["⚔"] = "rbxassetid://89815227241465",
        ["✎"] = "rbxassetid://138696307419367",
        ["☠"] = "rbxassetid://89401908547230",
        ["⚓"] = "rbxassetid://117368273793473",
        ["◉"] = "rbxassetid://139722329189430",
        ["♣"] = "rbxassetid://130832753420629",
        ["⌖"] = "rbxassetid://76100135911825",
        ["▥"] = "rbxassetid://86317434523846",
        ["↟"] = "rbxassetid://89745363802733",
        ["✦"] = "rbxassetid://94036333231756",
        ["◇"] = "rbxassetid://93032826374472",
        ["⚙"] = "rbxassetid://101463883805422",
        ["♢"] = "rbxassetid://111725241873349",
        ["≡"] = "rbxassetid://88105946054940",
    }

    local function resolveIcon(icon)
        if type(icon) ~= "string" or icon == "" then return nil end
        if TAB_ICONS[icon] then return TAB_ICONS[icon] end
        if icon:sub(1, 13) == "rbxassetid://" then return icon end
        return nil
    end

    local function applyTabImage(T, icon)
        local asset = resolveIcon(icon)
        if not asset or T.KasumiIcon then return end
        local btn, idx = T.Btn, T.Index
        local spaceW = TextService:GetTextSize(" ", 11, Enum.Font.GothamMedium, Vector2.new(1000, 36)).X
        if spaceW <= 0 then return end
        local oldIcon = icons[idx]
        local img = new("ImageLabel", {
            Position = UDim2.new(0, 0, 0.5, -8),
            Size = UDim2.fromOffset(16, 16),
            BackgroundTransparency = 1,
            Image = asset,
            ImageColor3 = btn.TextColor3,
            ScaleType = Enum.ScaleType.Fit,
            ZIndex = 3,
        }, btn)
        T.KasumiIcon = img
        connect(btn:GetPropertyChangedSignal("TextColor3"), function()
            img.ImageColor3 = btn.TextColor3
        end)
        -- chừa chỗ cho ảnh bằng khoảng trắng để cách tính độ rộng thanh tab vẫn đúng
        icons[idx] = string.rep(" ", math.ceil(16 / spaceW))
        btn.Text = icons[idx] .. "  " .. names[idx]
        fitRail()
        task.delay(5, function()
            if img.Parent and not img.IsLoaded then
                img:Destroy()
                T.KasumiIcon = nil
                icons[idx] = oldIcon
                btn.Text = oldIcon .. "  " .. names[idx]
                fitRail()
            end
        end)
    end

    local function makeTab(T, name)
        local tab = {Name = name, Page = T.Page, Shin = T}

        function tab.Select() T:Select() end

        function tab.Section(self, a)
            Core.Section(T, textOf(argOf(tab, self, a)))
            return {}
        end

        function tab.Button(self, a)
            local cfg = argOf(tab, self, a)
            if type(cfg) ~= "table" then cfg = {Name = cfg} end
            return Core.Button(T, str(cfg.Name or cfg.Text or cfg.Title), descOf(cfg), cfg.Callback)
        end

        -- đoạn văn: script đọc .Instance và gọi :Set(text)
        local function paragraph(title, text)
            local p = Core.Paragraph(T, str(title), str(text))
            local inst
            for box, meta in pairs(T.Meta) do
                if meta.obj == p then inst = box break end
            end
            local w = {Instance = inst}
            function w.Set(_, v) p:SetDesc(v) end
            w.SetDesc, w.SetContent, w.SetText = w.Set, w.Set, w.Set
            function w.SetTitle(_, v) p:SetTitle(v) end
            function w.GetDesc() return p:GetDesc() end
            function w.Destroy() p:Destroy() end
            return w
        end

        function tab.AddParagraph(self, a, b)
            local x, y
            if self == tab then x, y = a, b else x, y = self, a end
            if type(x) == "table" then
                return paragraph(x.Title or x.Name, x.Text or x.Content or x.Desc or x.Description)
            end
            return paragraph(x, y)
        end
        tab.Paragraph = tab.AddParagraph

        function tab.Label(self, a)
            local w = paragraph(textOf(argOf(tab, self, a)), "")
            local setTitle = w.SetTitle
            function w.Set(_, v) setTitle(w, v) end
            w.SetText = w.Set
            return w
        end

        function tab.Toggle(self, a)
            local cfg = argOf(tab, self, a)
            if type(cfg) ~= "table" then cfg = {Name = cfg} end
            local cb = cfg.Callback
            local c = {Flag = cfg.Flag, Value = cfg.Default == true}
            local w = Core.Toggle(T, str(cfg.Name or cfg.Text or cfg.Title), descOf(cfg), c.Value, function(v)
                c.Value = v
                if cfg.Flag then KC.Flags[cfg.Flag] = v end
                if cb then cb(v) end
            end)
            if cfg.Flag then
                KC.Flags[cfg.Flag] = c.Value
                KC.Controls[cfg.Flag] = c
            end
            -- Set(giá_trị, im_lặng): im_lặng = true thì không gọi callback
            function c.Set(_, v, silent)
                v = v == true
                c.Value = v
                if cfg.Flag then KC.Flags[cfg.Flag] = v end
                w:Set(v, not silent)
            end
            function c.Get() return c.Value end
            return c
        end

        function tab.Slider(self, a)
            local cfg = argOf(tab, self, a)
            if type(cfg) ~= "table" then cfg = {Name = cfg} end
            local cb = cfg.Callback
            local min = tonumber(cfg.Min) or 0
            local max = tonumber(cfg.Max) or 100
            local def = tonumber(cfg.Default) or min
            local c = {Flag = cfg.Flag, Value = def}
            local ticket = 0
            local w = Core.Slider(T, str(cfg.Name or cfg.Text or cfg.Title), min, max, def,
                tonumber(cfg.Increment or cfg.Step) or 1, function(v)
                    c.Value = v
                    if cfg.Flag then KC.Flags[cfg.Flag] = v end
                    if not cb then return end
                    -- Aether gọi callback liên tục khi kéo; gộp lại, chỉ gọi sau khi dừng kéo (callback Kasumi ghi file cấu hình)
                    ticket = ticket + 1
                    local mine = ticket
                    task.delay(0.25, function()
                        if mine == ticket then safe(cb, v) end
                    end)
                end)
            if cfg.Flag then
                KC.Flags[cfg.Flag] = c.Value
                KC.Controls[cfg.Flag] = c
            end
            function c.Set(_, v, silent)
                v = tonumber(v)
                if not v then return end
                c.Value = v
                if cfg.Flag then KC.Flags[cfg.Flag] = v end
                w:Set(v, not silent)
            end
            function c.Get() return c.Value end
            return c
        end

        function tab.Dropdown(self, a)
            local cfg = argOf(tab, self, a)
            if type(cfg) ~= "table" then cfg = {Name = cfg} end
            local cb = cfg.Callback
            local multi = cfg.MultiSelect == true or cfg.Multi == true
            local c = {Flag = cfg.Flag, Value = cfg.Default}
            local w = Core.Dropdown(T, str(cfg.Name or cfg.Text or cfg.Title), descOf(cfg),
                cfg.Options or cfg.Values or {}, cfg.Default, multi, function(v)
                    c.Value = v
                    if cfg.Flag then KC.Flags[cfg.Flag] = v end
                    if cb then cb(v) end
                end)
            if cfg.Flag then KC.Flags[cfg.Flag] = c.Value end
            function c.Set(_, v, silent)
                c.Value = v
                if cfg.Flag then KC.Flags[cfg.Flag] = v end
                w:Set(v, not silent)
            end
            function c.Get() return c.Value end
            function c.Refresh(_, list) w:Refresh(list) end
            c.SetOptions, c.SetValues = c.Refresh, c.Refresh
            return c
        end

        function tab.Textbox(self, a)
            local cfg = argOf(tab, self, a)
            if type(cfg) ~= "table" then cfg = {Name = cfg} end
            local cb = cfg.Callback
            local c = {Flag = cfg.Flag, Value = str(cfg.Default)}
            local w = Core.Input(T, str(cfg.Name or cfg.Text or cfg.Title), cfg.Placeholder, cfg.Default, function(v)
                c.Value = v
                if cfg.Flag then KC.Flags[cfg.Flag] = v end
                if cb then cb(v) end
            end, cfg.ClearOnFocus == true)
            if cfg.Flag then KC.Flags[cfg.Flag] = c.Value end
            -- Set chỉ đổi nội dung ô, không gọi callback (callback chỉ chạy khi người dùng nhập xong)
            function c.Set(_, v)
                v = str(v)
                c.Value = v
                if cfg.Flag then KC.Flags[cfg.Flag] = v end
                w:Set(v, false)
            end
            function c.Get() return c.Value end
            return c
        end
        tab.TextBox, tab.Input = tab.Textbox, tab.Textbox

        -- Keybind: bấm nút rồi nhấn một phím (Esc để huỷ). Callback(key) chạy khi nhấn phím đã gán.
        function tab.Keybind(self, a)
            local cfg = argOf(tab, self, a)
            if type(cfg) ~= "table" then cfg = {Name = cfg} end
            local key = typeof(cfg.Default) == "EnumItem" and cfg.Default or Enum.KeyCode.E
            local listening = false
            local c = {Value = key}
            local function caption()
                return "Phím: " .. (key and key.Name or "chưa gán") .. " (bấm nút để đổi)"
            end
            local w
            w = Core.Button(T, str(cfg.Name or cfg.Text or cfg.Title, "Keybind"), caption(), function()
                if listening then return end
                listening = true
                w:SetDesc("Nhấn một phím... (Esc để huỷ)")
                local conn
                conn = UIS.InputBegan:Connect(function(input)
                    if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
                    conn:Disconnect()
                    listening = false
                    if input.KeyCode ~= Enum.KeyCode.Escape then
                        key = input.KeyCode
                        c.Value = key
                        if cfg.Changed then safe(cfg.Changed, key) end
                    end
                    w:SetDesc(caption())
                end)
            end)
            connect(UIS.InputBegan, function(input, processed)
                if processed or listening or not key then return end
                if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == key and cfg.Callback then
                    safe(cfg.Callback, key)
                end
            end)
            function c.Set(_, v)
                if typeof(v) == "EnumItem" then
                    key = v
                    c.Value = v
                    w:SetDesc(caption())
                end
            end
            function c.Get() return key end
            return c
        end

        -- ColorPicker rút gọn: ô nhập mã #RRGGBB hoặc "r,g,b"
        function tab.ColorPicker(self, a)
            local cfg = argOf(tab, self, a)
            if type(cfg) ~= "table" then cfg = {Name = cfg} end
            local cb = cfg.Callback
            local color = typeof(cfg.Default) == "Color3" and cfg.Default or Color3.new(1, 1, 1)
            local c = {Value = color}
            local function toHex(col)
                return string.format("#%02X%02X%02X", math.floor(col.R * 255 + 0.5),
                    math.floor(col.G * 255 + 0.5), math.floor(col.B * 255 + 0.5))
            end
            local function parse(s)
                s = tostring(s or ""):gsub("%s", "")
                local hex = s:match("^#?(%x%x%x%x%x%x)$")
                if hex then
                    return Color3.fromRGB(tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16),
                        tonumber(hex:sub(5, 6), 16))
                end
                local r, g, b = s:match("^(%d+),(%d+),(%d+)$")
                if r then
                    return Color3.fromRGB(math.clamp(tonumber(r), 0, 255), math.clamp(tonumber(g), 0, 255),
                        math.clamp(tonumber(b), 0, 255))
                end
                return nil
            end
            local w = Core.Input(T, str(cfg.Name or cfg.Text or cfg.Title, "Color"), "#RRGGBB hoặc r,g,b",
                toHex(color), function(text)
                    local col = parse(text)
                    if not col then return end
                    color = col
                    c.Value = col
                    if cb then cb(col) end
                end)
            function c.Set(_, v, silent)
                if typeof(v) ~= "Color3" then return end
                color = v
                c.Value = v
                w:Set(toHex(v), false)
                if not silent and cb then safe(cb, v) end
            end
            function c.Get() return color end
            return c
        end

        return tab
    end

    function KC.CreateWindow(cfg)
        if Win then return Win end
        cfg = type(cfg) == "table" and cfg or {}
        Shin.NoVi = true          -- script tự lo ngôn ngữ, không dịch tự động nữa
        Shin.KeepOnDestroy = true -- gỡ UI không được gọi callback tắt công tắc (tránh ghi đè cấu hình đã lưu)
        local S = Shin.new({})
        local toggleKey = typeof(cfg.ToggleKey) == "EnumItem" and cfg.ToggleKey or nil
        connect(UIS.InputBegan, function(input, processed)
            if not processed and toggleKey and input.KeyCode == toggleKey then S:Toggle() end
        end)
        local W = {Gui = gui, Frame = main, Shin = S, Tabs = {}, Alive = true, Flags = KC.Flags, Controls = KC.Controls}
        Win = W
        KC.Windows[#KC.Windows + 1] = W

        pcall(function()
            local title = "Dai123ezz · " .. str(cfg.Name, "Kasumi Hub")
            if cfg.Subtitle then title = title .. " · " .. str(cfg.Subtitle) end
            for _, l in ipairs(header:GetChildren()) do
                if l:IsA("TextLabel") and l.Text == "Dai123ezz" then l.Text = title end
            end
        end)
        gui.Destroying:Connect(function() W.Alive = false end)

        function W.AddTab(self, a)
            local tcfg = argOf(W, self, a)
            if type(tcfg) ~= "table" then tcfg = {Name = tcfg} end
            local name = str(tcfg.Name or tcfg.Title, "Tab")
            local T = S:AddTab(name)
            applyTabImage(T, tcfg.Icon)
            local tab = makeTab(T, name)
            W.Tabs[#W.Tabs + 1] = tab
            return tab
        end

        local lastMsg, lastAt = nil, 0
        function W.Notify(self, a)
            local n = argOf(W, self, a)
            if type(n) == "string" then n = {Title = n} end
            if type(n) ~= "table" then return end
            local title = str(n.Title or n.Name)
            local text = str(n.Text or n.Content or n.Description)
            local key = title .. "\n" .. text
            local now = os.clock()
            if key == lastMsg and now - lastAt < 1.5 then return end -- bỏ thông báo lặp liên tục
            lastMsg, lastAt = key, now
            S:Notify(title, text)
        end

        function W.SelectTab(self, a)
            local t = argOf(W, self, a)
            if type(t) == "number" then t = W.Tabs[t] end
            if type(t) == "table" and t.Shin then t.Shin:Select() end
        end

        function W.Open() S:Restore() end
        function W.Close() S:Minimize() end
        function W.Toggle() S:Toggle() end
        function W.SetVisible(self, a)
            if argOf(W, self, a) then S:Restore() else S:Minimize() end
        end
        function W.SetToggleKey(self, a)
            local k = argOf(W, self, a)
            if typeof(k) == "EnumItem" then toggleKey = k end
        end
        function W.Destroy()
            W.Alive = false
            S:Destroy()
        end
        for _, k in ipairs({"SetTheme", "SetAccent", "SetOpacity", "SetBorderAnimation",
            "SetEffect", "SetEffectColor", "SetEffectOption", "SetEffectsEnabled", "SetStatus", "ClearStatus"}) do
            W[k] = function() end
        end

        local settingsTab
        function W.AddSettingsTab(self, a)
            if settingsTab then return settingsTab end
            local scfg = argOf(W, self, a)
            if type(scfg) ~= "table" then scfg = {Name = scfg} end
            local tab = W:AddTab({Name = str(scfg.Name, "UI Settings"), Icon = scfg.Icon or "⚙"})
            settingsTab = tab
            tab:Section("Giao diện")
            toggleKey = toggleKey or Enum.KeyCode.LeftControl
            tab:Keybind({
                Name = "Phím ẩn/hiện UI",
                Default = toggleKey,
                Changed = function(k) toggleKey = k end,
                Callback = function() end,
            })
            tab:Dropdown({
                Name = "Chế độ hiệu năng",
                Desc = "Nhẹ: tắt hiệu ứng thiên hà, dùng cho máy yếu",
                Options = {"Cao", "Nhẹ"},
                Default = Shin.Perf.Mode == "Light" and "Nhẹ" or "Cao",
                Callback = function(v) Shin.SetPerf(v == "Nhẹ" and "Light" or "High") end,
            })
            tab:Button({
                Name = "Ẩn UI",
                Desc = "Thu nhỏ về nút tròn",
                Callback = function() S:Minimize() end,
            })
            return tab
        end

        return W
    end

    return KC
end)()

open()
print("[Aether UI] Da tai (ban tuong thich BloxKid + Kasumi).")

local Module = {
  Shin = Shin,
  ShinReg = ShinReg,
  ShinTabs = ShinTabs,
  TabAlias = TabAlias,
  norm = norm,
  noop = noop,
  reg = reg,
  Core = Core,
  WindUI = WindUI,
  makeRedzLib = makeRedzLib,
  __ShinWindUI = __ShinWindUI,
  __ShinRedz = __ShinRedz,
  BuildLibrary = BuildLibrary,
  GetWin = function() return ShinWin end,
  Aether = {Gui = gui},
  API = AetherAPI,
  NebushardZ = NebushardZ,
  CreateWindow = NebushardZ.CreateWindow,
  KasumiCompat = KasumiCompat,
  Controls = KasumiCompat.Controls,
  Flags = KasumiCompat.Flags,
  Windows = KasumiCompat.Windows,
  Themes = KasumiCompat.Themes,
  ThemeNames = KasumiCompat.ThemeNames,
  EffectNames = KasumiCompat.EffectNames,
  IsMobile = KasumiCompat.IsMobile,
}

-- lua:CreateWindow({Name = ...}) (kiểu Kasumi, gọi bằng ':') -> lớp Kasumi
-- CreateWindow({Title = ...}) (kiểu cũ)                      -> NebushardZ như trước
Module.CreateWindow = function(a, b)
  if a == Module then
    return KasumiCompat.CreateWindow(b)
  end
  if type(a) == "table" and a.Name ~= nil and a.Title == nil then
    return KasumiCompat.CreateWindow(a)
  end
  return NebushardZ.CreateWindow(a)
end

return Module
