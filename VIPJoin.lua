--[[
  VIP Server Joiner - dành cho Delta (Mobile)
  Dán link server VIP vào ô -> bấm "Tham gia" -> vào thẳng server VIP.
  Hỗ trợ 2 kiểu link:
    1) https://www.roblox.com/games/PLACEID/TEN?privateServerLinkCode=XXXX
    2) https://www.roblox.com/share?code=XXXX&type=Server
]]

local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local LocalPlayer = Players.LocalPlayer

local req = (syn and syn.request) or (http and http.request) or http_request or request

-- ===== Gỡ GUI cũ nếu chạy lại =====
local parentGui = (gethui and gethui()) or game:GetService("CoreGui")
local old = parentGui:FindFirstChild("VIPJoinerGui")
if old then old:Destroy() end

-- ===== GUI =====
local gui = Instance.new("ScreenGui")
gui.Name = "VIPJoinerGui"
gui.ResetOnSpawn = false
gui.Parent = parentGui

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 290, 0, 150)
frame.Position = UDim2.new(0.5, -145, 0.3, 0)
frame.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -40, 0, 28)
title.Position = UDim2.new(0, 10, 0, 4)
title.BackgroundTransparency = 1
title.Text = "Vào Server VIP"
title.TextColor3 = Color3.new(1, 1, 1)
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = frame

local close = Instance.new("TextButton")
close.Size = UDim2.new(0, 28, 0, 28)
close.Position = UDim2.new(1, -32, 0, 4)
close.BackgroundTransparency = 1
close.Text = "X"
close.TextColor3 = Color3.fromRGB(255, 90, 90)
close.Font = Enum.Font.GothamBold
close.TextSize = 16
close.Parent = frame
close.MouseButton1Click:Connect(function() gui:Destroy() end)

local box = Instance.new("TextBox")
box.Size = UDim2.new(1, -20, 0, 36)
box.Position = UDim2.new(0, 10, 0, 38)
box.BackgroundColor3 = Color3.fromRGB(45, 45, 56)
box.TextColor3 = Color3.new(1, 1, 1)
box.PlaceholderText = "Dán link server VIP vào đây"
box.PlaceholderColor3 = Color3.fromRGB(150, 150, 160)
box.Text = ""
box.ClearTextOnFocus = false
box.Font = Enum.Font.Gotham
box.TextSize = 13
box.TextTruncate = Enum.TextTruncate.AtEnd
box.Parent = frame
Instance.new("UICorner", box).CornerRadius = UDim.new(0, 6)

local btn = Instance.new("TextButton")
btn.Size = UDim2.new(1, -20, 0, 36)
btn.Position = UDim2.new(0, 10, 0, 82)
btn.BackgroundColor3 = Color3.fromRGB(60, 140, 255)
btn.Text = "Tham gia"
btn.TextColor3 = Color3.new(1, 1, 1)
btn.Font = Enum.Font.GothamBold
btn.TextSize = 15
btn.Parent = frame
Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -20, 0, 22)
status.Position = UDim2.new(0, 10, 0, 122)
status.BackgroundTransparency = 1
status.Text = ""
status.TextColor3 = Color3.fromRGB(200, 200, 210)
status.Font = Enum.Font.Gotham
status.TextSize = 12
status.TextXAlignment = Enum.TextXAlignment.Left
status.Parent = frame

local function setStatus(text, ok)
    status.Text = text
    status.TextColor3 = ok == false and Color3.fromRGB(255, 110, 110)
        or ok == true and Color3.fromRGB(110, 230, 140)
        or Color3.fromRGB(200, 200, 210)
end

-- ===== HTTP + CSRF =====
local csrf

local function getHeader(headers, name)
    if not headers then return nil end
    for k, v in pairs(headers) do
        if tostring(k):lower() == name:lower() then return v end
    end
end

local function postJson(url, body)
    local function send()
        local headers = { ["Content-Type"] = "application/json" }
        if csrf then headers["X-CSRF-TOKEN"] = csrf end
        return req({
            Url = url,
            Method = "POST",
            Headers = headers,
            Body = HttpService:JSONEncode(body),
        })
    end
    local res = send()
    if res and res.StatusCode == 403 then
        local token = getHeader(res.Headers, "x-csrf-token")
        if token then
            csrf = token
            res = send()
        end
    end
    return res
end

local function decode(res)
    if not res or not res.Body then return nil end
    local ok, data = pcall(HttpService.JSONDecode, HttpService, res.Body)
    return ok and data or nil
end

-- tìm khóa bất kỳ trong bảng lồng nhau
local function deepFind(tbl, keyName, depth)
    depth = depth or 0
    if type(tbl) ~= "table" or depth > 6 then return nil end
    for k, v in pairs(tbl) do
        if tostring(k):lower() == keyName:lower() and type(v) == "string" and v ~= "" then
            return v
        end
    end
    for _, v in pairs(tbl) do
        if type(v) == "table" then
            local found = deepFind(v, keyName, depth + 1)
            if found then return found end
        elseif type(v) == "string" and v:sub(1, 1) == "{" then
            local ok, inner = pcall(HttpService.JSONDecode, HttpService, v)
            if ok then
                local found = deepFind(inner, keyName, depth + 1)
                if found then return found end
            end
        end
    end
end

-- ===== Xử lý link =====
local function parseLink(link)
    link = link:gsub("%s+", "")
    local placeId = link:match("/games/(%d+)")
    local linkCode = link:match("privateServerLinkCode=([%w%-_]+)")
    local shareCode = link:match("[?&]code=([%w%-_]+)")
    local isShareServer = link:find("share", 1, true) and shareCode
    return placeId, linkCode, isShareServer and shareCode or nil
end

local joining = false

local function joinVip(link)
    if joining then return end
    if not req then
        return setStatus("Executor không hỗ trợ request()", false)
    end
    joining = true

    local ok, err = pcall(function()
        local placeId, linkCode, shareCode = parseLink(link)

        -- Link dạng share?code=...&type=Server -> đổi sang placeId + linkCode
        if shareCode and not (placeId and linkCode) then
            setStatus("Đang giải mã link chia sẻ...")
            local res = postJson("https://apis.roblox.com/sharelinks/v1/resolve-link", {
                linkId = shareCode,
                linkType = "Server",
            })
            local data = decode(res)
            local info = data and data.privateServerInviteData
            if not info then
                error("Link chia sẻ không hợp lệ hoặc đã hết hạn")
            end
            placeId = tostring(info.placeId)
            linkCode = info.linkCode
        end

        if not (placeId and linkCode) then
            error("Link không đúng định dạng")
        end

        -- Lấy access code của server VIP
        setStatus("Đang lấy thông tin server VIP...")
        local res = postJson("https://gamejoin.roblox.com/v1/join-private-game", {
            placeId = tonumber(placeId),
            linkCode = linkCode,
            gameJoinAttemptId = HttpService:GenerateGUID(false),
        })
        local data = decode(res)
        if not data then
            error("Không nhận được phản hồi (HTTP " .. tostring(res and res.StatusCode) .. ")")
        end

        local accessCode = deepFind(data, "accessCode")
        if not accessCode then
            local msg = data.message or data.statusMessage or "Không lấy được access code"
            error(msg)
        end

        setStatus("Đang dịch chuyển...", true)
        TeleportService:TeleportToPrivateServer(tonumber(placeId), accessCode, { LocalPlayer })
    end)

    if not ok then
        setStatus(tostring(err), false)
    end
    joining = false
end

btn.MouseButton1Click:Connect(function()
    local link = box.Text
    if link == "" then
        return setStatus("Hãy dán link server VIP trước", false)
    end
    joinVip(link)
end)
