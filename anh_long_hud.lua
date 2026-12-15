-- ============================================================================
-- ASIA EPEX HUB — BLOX FRUIT (RAYFIELD UI) — BẢN ĐÃ SỬA LỖI
-- Tác giả gốc: anh long hud
-- ============================================================================

-- [1] MÔI TRƯỜNG & DỌN BẢN CŨ
local genv = (typeof(getgenv) == "function" and getgenv()) or _G
if genv.AsiaEpex_Cleanup then
    pcall(genv.AsiaEpex_Cleanup)
end

-- [2] DỊCH VỤ
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VirtualUser = game:GetService("VirtualUser")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
    Players.PlayerAdded:Wait()
    LocalPlayer = Players.LocalPlayer
end

-- [3] TRẠNG THÁI & VÒNG LẶP
local State = {
    TuDongFarm = false,
    TuDongNhatRuong = false,
    TuDongThongThaoKiem = false,
    TuDongThongThaoVo = false,
    TuDongThongThaoSung = false,
    TuDongRaid = false,
    TuDongAimChieu = false,
    TamNhinNguoiChoi = false,
    TuDongNhatTrai = false,
    DiTrenNuoc = false,
    TocDoChayVal = 16,
    DoCaoNhayVal = 50,
}

local LoopId = {
    Farm = 0,
    Ruong = 0,
    ThongThaoKiem = 0,
    ThongThaoVo = 0,
    ThongThaoSung = 0,
    Raid = 0,
    Aim = 0,
    Trai = 0,
}

local connections = {}
local function track(conn)
    table.insert(connections, conn)
    return conn
end

local OriginalWalkSpeed = 16
local OriginalJumpPower = 50
do
    local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    if hum then
        OriginalWalkSpeed = hum.WalkSpeed
        OriginalJumpPower = hum.JumpPower
    end
end

-- [4] HÀM TIỆN ÍCH
local function LayRoot(char)
    char = char or LocalPlayer.Character
    return char and char:FindFirstChild("HumanoidRootPart") or nil
end

local function LayHumanoid(char)
    char = char or LocalPlayer.Character
    return char and char:FindFirstChildOfClass("Humanoid") or nil
end

local function LayRemote()
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    return remotes and remotes:FindFirstChild("CommF_") or nil
end

-- loopKey: khóa trong LoopId | stateKey: khóa trong State
local function BatDauVongLap(loopKey, stateKey, interval, stepFn)
    LoopId[loopKey] += 1
    local currentId = LoopId[loopKey]
    task.spawn(function()
        while LoopId[loopKey] == currentId and State[stateKey] do
            local ok, err = pcall(stepFn)
            if not ok then
                warn("[ASIA EPEX Hub] Lỗi tại " .. loopKey .. ":", err)
            end
            task.wait(interval)
        end
    end)
end

-- Trang bị vũ khí: loaiVuKhi = "Melee" | "Sword" | "Gun"; nil = giữ vũ khí đang cầm
local function TrangBiVuKhi(loaiVuKhi)
    local char = LocalPlayer.Character
    local hum = LayHumanoid()
    if not char or not hum then return end

    if loaiVuKhi == nil then
        if char:FindFirstChildOfClass("Tool") then return end
        loaiVuKhi = "Melee"
    end

    for _, tool in ipairs(char:GetChildren()) do
        if tool:IsA("Tool") and tool.ToolTip == loaiVuKhi then return end
    end
    for _, tool in ipairs(LocalPlayer.Backpack:GetChildren()) do
        if tool:IsA("Tool") and tool.ToolTip == loaiVuKhi then
            hum:EquipTool(tool)
            return
        end
    end
end

local function DanhThuong()
    VirtualUser:CaptureController()
    VirtualUser:Button1Down(Vector2.new(1280, 672))
    VirtualUser:Button1Up(Vector2.new(1280, 672))
end

local function LayQuaiGanNhat()
    local root = LayRoot()
    local folder = Workspace:FindFirstChild("Enemies")
    if not root or not folder then return nil end
    local best, bestDist = nil, math.huge
    for _, enemy in ipairs(folder:GetChildren()) do
        local eRoot = enemy:FindFirstChild("HumanoidRootPart")
        local eHum = enemy:FindFirstChildOfClass("Humanoid")
        if eRoot and eHum and eHum.Health > 0 then
            local d = (eRoot.Position - root.Position).Magnitude
            if d < bestDist then
                best, bestDist = enemy, d
            end
        end
    end
    return best
end

local function DanhQuai(loaiVuKhi)
    local root = LayRoot()
    if not root then return end
    local enemy = LayQuaiGanNhat()
    if not enemy then return end
    TrangBiVuKhi(loaiVuKhi)
    root.CFrame = enemy.HumanoidRootPart.CFrame * CFrame.new(0, 8, 0)
    DanhThuong()
end

-- Chống AFK
track(LocalPlayer.Idled:Connect(function()
    VirtualUser:CaptureController()
    VirtualUser:ClickButton2(Vector2.new())
end))

-- ESP người chơi
local espData = {}   -- [player] = {gui, conn}
local espConns = {}

local function XoaESP(player)
    local e = espData[player]
    if e then
        if e.conn then e.conn:Disconnect() end
        if e.gui then e.gui:Destroy() end
        espData[player] = nil
    end
end

local function TatESP()
    for _, c in ipairs(espConns) do c:Disconnect() end
    table.clear(espConns)
    for player in pairs(espData) do XoaESP(player) end
end

local function TaoESP(player)
    if player == LocalPlayer then return end
    local char = player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    XoaESP(player)

    local bb = Instance.new("BillboardGui")
    bb.Name = "AsiaEpexESP"
    bb.Size = UDim2.new(0, 200, 0, 50)
    bb.AlwaysOnTop = true
    bb.Adornee = hrp

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, 0, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.TextColor3 = Color3.fromRGB(0, 255, 255)
    lbl.TextScaled = true
    lbl.Font = Enum.Font.SourceSansBold
    lbl.Parent = bb
    bb.Parent = hrp

    local conn = RunService.Heartbeat:Connect(function()
        local myRoot = LayRoot()
        if not State.TamNhinNguoiChoi or not myRoot or not hrp.Parent then
            XoaESP(player)
            return
        end
        local dist = math.floor((myRoot.Position - hrp.Position).Magnitude)
        local hum = char:FindFirstChildOfClass("Humanoid")
        local hp = hum and math.floor(hum.Health) or 0
        lbl.Text = player.Name .. "\nMáu: " .. hp .. " | Cách: " .. dist .. "m"
    end)
    espData[player] = {gui = bb, conn = conn}
end

local function BatESPChoNguoiChoi(player)
    if player == LocalPlayer then return end
    table.insert(espConns, player.CharacterAdded:Connect(function(char)
        char:WaitForChild("HumanoidRootPart", 5)
        if State.TamNhinNguoiChoi then TaoESP(player) end
    end))
    TaoESP(player)
end

-- Đi trên nước
local nuocGoc = nil
local function KhoiPhucNuoc()
    if nuocGoc and nuocGoc.part and nuocGoc.part.Parent then
        nuocGoc.part.Size = nuocGoc.size
    end
    nuocGoc = nil
end

-- [5] HÀM DỌN DẸP
local Rayfield
local NutMenuGui

local function Cleanup()
    genv.AsiaEpex_Cleanup = nil
    for k, v in pairs(State) do
        if type(v) == "boolean" then State[k] = false end
    end
    for k in pairs(LoopId) do
        LoopId[k] += 1
    end
    for _, conn in ipairs(connections) do
        if typeof(conn) == "RBXScriptConnection" then conn:Disconnect() end
    end
    table.clear(connections)

    TatESP()
    KhoiPhucNuoc()

    local hum = LayHumanoid()
    if hum then
        hum.WalkSpeed = OriginalWalkSpeed
        hum.JumpPower = OriginalJumpPower
    end

    if NutMenuGui then
        pcall(function() NutMenuGui:Destroy() end)
        NutMenuGui = nil
    end
    if Rayfield then
        pcall(function() Rayfield:Destroy() end)
    end
end
genv.AsiaEpex_Cleanup = Cleanup

-- Giữ tốc độ/nhảy sau khi hồi sinh
track(LocalPlayer.CharacterAdded:Connect(function(char)
    local hum = char:WaitForChild("Humanoid", 10)
    if not hum then return end
    hum.UseJumpPower = true
    if State.TocDoChayVal ~= OriginalWalkSpeed then hum.WalkSpeed = State.TocDoChayVal end
    if State.DoCaoNhayVal ~= OriginalJumpPower then hum.JumpPower = State.DoCaoNhayVal end
end))

-- [6] TẢI GIAO DIỆN RAYFIELD
local ok, lib = pcall(function()
    return loadstring(game:HttpGet("https://sirius.menu/rayfield"))()
end)

if not ok or typeof(lib) ~= "table" then
    warn("[ASIA EPEX Hub] Không thể tải giao diện Rayfield! Đang hủy script.")
    Cleanup()
    return
end
Rayfield = lib

local CuaSo = Rayfield:CreateWindow({
    Name = "ASIA EPEX Hub | Blox Fruit — Tác giả: anh long hud",
    LoadingTitle = "Đang khởi động ASIA EPEX Hub...",
    LoadingSubtitle = "Phiên bản tiếng Việt",
    ConfigurationSaving = {
        Enabled = true,
        FolderName = "anh_long_hud",
        FileName = "BloxFruitConfigVN",
    },
    Discord = { Enabled = false },
    KeySystem = false,
})

-- [7] CÁC MỤC (TAB)
local MucFarm = CuaSo:CreateTab("Đánh Quái & Cày Cấp", "sword")
local MucRaid = CuaSo:CreateTab("Đi Raid", "shield")
local MucPvP = CuaSo:CreateTab("Chiến Đấu Người Chơi", "crosshair")
local MucTamNhin = CuaSo:CreateTab("Tầm Nhìn Hỗ Trợ", "eye")
local MucTrai = CuaSo:CreateTab("Quản Lý Trái Ác Quỷ", "gift")
local MucNguoiChoi = CuaSo:CreateTab("Nhân Vật & Di Chuyển", "user")

-- --- MỤC 1: ĐÁNH QUÁI & CÀY CẤP ---
MucFarm:CreateToggle({
    Name = "Tự Động Cày Quái",
    CurrentValue = State.TuDongFarm,
    Flag = "TuDongFarmFlag",
    Callback = function(GiaTri)
        State.TuDongFarm = GiaTri
        if GiaTri then
            BatDauVongLap("Farm", "TuDongFarm", 0.2, function()
                DanhQuai(nil)
            end)
        end
    end,
})

MucFarm:CreateToggle({
    Name = "Tự Động Nhặt Rương",
    CurrentValue = State.TuDongNhatRuong,
    Flag = "TuDongNhatRuongFlag",
    Callback = function(GiaTri)
        State.TuDongNhatRuong = GiaTri
        if GiaTri then
            BatDauVongLap("Ruong", "TuDongNhatRuong", 1, function()
                local root = LayRoot()
                if not root then return end
                local goc = Workspace:FindFirstChild("ChestModels") or Workspace
                for _, obj in ipairs(goc:GetDescendants()) do
                    if not State.TuDongNhatRuong then return end
                    if obj:IsA("BasePart") and obj.Name:lower():find("chest") then
                        root.CFrame = obj.CFrame
                        task.wait(0.2)
                    end
                end
            end)
        end
    end,
})

MucFarm:CreateToggle({
    Name = "Tự Động Cày Thông Thạo Kiếm",
    CurrentValue = State.TuDongThongThaoKiem,
    Flag = "TuDongThongThaoKiemFlag",
    Callback = function(GiaTri)
        State.TuDongThongThaoKiem = GiaTri
        if GiaTri then
            BatDauVongLap("ThongThaoKiem", "TuDongThongThaoKiem", 0.2, function()
                DanhQuai("Sword")
            end)
        end
    end,
})

MucFarm:CreateToggle({
    Name = "Tự Động Cày Thông Thạo Võ",
    CurrentValue = State.TuDongThongThaoVo,
    Flag = "TuDongThongThaoVoFlag",
    Callback = function(GiaTri)
        State.TuDongThongThaoVo = GiaTri
        if GiaTri then
            BatDauVongLap("ThongThaoVo", "TuDongThongThaoVo", 0.2, function()
                DanhQuai("Melee")
            end)
        end
    end,
})

MucFarm:CreateToggle({
    Name = "Tự Động Cày Thông Thạo Súng",
    CurrentValue = State.TuDongThongThaoSung,
    Flag = "TuDongThongThaoSungFlag",
    Callback = function(GiaTri)
        State.TuDongThongThaoSung = GiaTri
        if GiaTri then
            BatDauVongLap("ThongThaoSung", "TuDongThongThaoSung", 0.2, function()
                DanhQuai("Gun")
            end)
        end
    end,
})

-- --- MỤC 2: ĐI RAID ---
MucRaid:CreateToggle({
    Name = "Tự Động Đi Raid",
    CurrentValue = State.TuDongRaid,
    Flag = "TuDongRaidFlag",
    Callback = function(GiaTri)
        State.TuDongRaid = GiaTri
        if GiaTri then
            BatDauVongLap("Raid", "TuDongRaid", 1, function()
                local remote = LayRemote()
                if remote then
                    -- CHƯA XÁC MINH: tham số "Raids","Start" có thể không đúng với bản game hiện tại
                    remote:InvokeServer("Raids", "Start")
                end
            end)
        end
    end,
})

-- --- MỤC 3: CHIẾN ĐẤU NGƯỜI CHƠI (PvP) ---
MucPvP:CreateToggle({
    Name = "Tự Động Khóa Mục Tiêu Chiêu Thức",
    CurrentValue = State.TuDongAimChieu,
    Flag = "TuDongAimChieuFlag",
    Callback = function(GiaTri)
        State.TuDongAimChieu = GiaTri
        if GiaTri then
            BatDauVongLap("Aim", "TuDongAimChieu", 0.03, function()
                local cam = Workspace.CurrentCamera
                local root = LayRoot()
                if not cam or not root then return end
                local mucTieu, khoangCach = nil, math.huge
                for _, player in ipairs(Players:GetPlayers()) do
                    local char = player.Character
                    local hrp = char and char:FindFirstChild("HumanoidRootPart")
                    local hum = char and char:FindFirstChildOfClass("Humanoid")
                    if player ~= LocalPlayer and hrp and hum and hum.Health > 0 then
                        local d = (hrp.Position - root.Position).Magnitude
                        if d < khoangCach then
                            khoangCach, mucTieu = d, hrp
                        end
                    end
                end
                if mucTieu then
                    cam.CFrame = CFrame.new(cam.CFrame.Position, mucTieu.Position)
                end
            end)
        end
    end,
})

-- --- MỤC 4: TẦM NHÌN HỖ TRỢ ---
MucTamNhin:CreateToggle({
    Name = "Hiện Máu Và Khoảng Cách Người Chơi",
    CurrentValue = State.TamNhinNguoiChoi,
    Flag = "TamNhinNguoiChoiFlag",
    Callback = function(GiaTri)
        State.TamNhinNguoiChoi = GiaTri
        TatESP()
        if GiaTri then
            for _, p in ipairs(Players:GetPlayers()) do
                BatESPChoNguoiChoi(p)
            end
            table.insert(espConns, Players.PlayerAdded:Connect(BatESPChoNguoiChoi))
            table.insert(espConns, Players.PlayerRemoving:Connect(XoaESP))
        end
    end,
})

-- --- MỤC 5: QUẢN LÝ TRÁI ÁC QUỶ ---
MucTrai:CreateToggle({
    Name = "Tự Động Nhặt Trái Ác Quỷ",
    CurrentValue = State.TuDongNhatTrai,
    Flag = "TuDongNhatTraiFlag",
    Callback = function(GiaTri)
        State.TuDongNhatTrai = GiaTri
        if GiaTri then
            BatDauVongLap("Trai", "TuDongNhatTrai", 1, function()
                local root = LayRoot()
                if not root then return end
                for _, obj in ipairs(Workspace:GetChildren()) do
                    if obj:IsA("Tool") and obj.Name:find("Fruit") and obj:FindFirstChild("Handle") then
                        root.CFrame = obj.Handle.CFrame
                        break
                    end
                end
            end)
        end
    end,
})

MucTrai:CreateButton({
    Name = "Quay Trái Ngẫu Nhiên",
    Callback = function()
        local remote = LayRemote()
        if not remote then
            Rayfield:Notify({Title = "Lỗi", Content = "Không tìm thấy remote của game.", Duration = 3})
            return
        end
        local thanhCong = pcall(function()
            remote:InvokeServer("Cousin", "Buy")
        end)
        Rayfield:Notify({
            Title = thanhCong and "Đã gửi yêu cầu" or "Lỗi",
            Content = thanhCong and "Đã gửi yêu cầu quay trái ngẫu nhiên." or "Gửi yêu cầu thất bại.",
            Duration = 3,
        })
    end,
})

MucTrai:CreateButton({
    Name = "Cất Trái Vào Kho",
    Callback = function()
        local remote = LayRemote()
        if not remote then
            Rayfield:Notify({Title = "Lỗi", Content = "Không tìm thấy remote của game.", Duration = 3})
            return
        end
        local soTrai = 0
        for _, item in ipairs(LocalPlayer.Backpack:GetChildren()) do
            if item:IsA("Tool") and item.Name:find("Fruit") then
                -- CHƯA XÁC MINH: tham số "StoreFruit" có thể thay đổi theo bản cập nhật
                local ok2 = pcall(function()
                    remote:InvokeServer("StoreFruit", item:GetAttribute("FruitName") or item.Name, item)
                end)
                if ok2 then soTrai += 1 end
            end
        end
        Rayfield:Notify({Title = "Hoàn tất", Content = "Đã gửi yêu cầu cất " .. soTrai .. " trái vào kho.", Duration = 3})
    end,
})

-- --- MỤC 6: NHÂN VẬT & DI CHUYỂN ---
MucNguoiChoi:CreateSlider({
    Name = "Tốc Độ Chạy",
    Range = {16, 250},
    Increment = 1,
    Suffix = " tốc độ",
    CurrentValue = 16,
    Flag = "TocDoChayFlag",
    Callback = function(GiaTri)
        State.TocDoChayVal = GiaTri
        local hum = LayHumanoid()
        if hum then hum.WalkSpeed = GiaTri end
    end,
})

MucNguoiChoi:CreateSlider({
    Name = "Độ Cao Bật Nhảy",
    Range = {50, 300},
    Increment = 1,
    Suffix = " lực nhảy",
    CurrentValue = 50,
    Flag = "DoCaoNhayFlag",
    Callback = function(GiaTri)
        State.DoCaoNhayVal = GiaTri
        local hum = LayHumanoid()
        if hum then
            hum.UseJumpPower = true
            hum.JumpPower = GiaTri
        end
    end,
})

MucNguoiChoi:CreateToggle({
    Name = "Đi Trên Mặt Nước",
    CurrentValue = State.DiTrenNuoc,
    Flag = "DiTrenNuocFlag",
    Callback = function(GiaTri)
        State.DiTrenNuoc = GiaTri
        if GiaTri then
            local map = Workspace:FindFirstChild("Map")
            local nuoc = map and map:FindFirstChild("WaterBase-Plane")
            if nuoc and not nuocGoc then
                nuocGoc = {part = nuoc, size = nuoc.Size}
                nuoc.Size = Vector3.new(nuoc.Size.X, 112, nuoc.Size.Z)
            end
        else
            KhoiPhucNuoc()
        end
    end,
})

-- [8] HOÀN TẤT
Rayfield:LoadConfiguration()
Rayfield:Notify({
    Title = "ASIA EPEX Hub",
    Content = "Đã tải xong! Bấm nút tròn nhỏ để mở menu. Tác giả: anh long hud",
    Duration = 5,
})

-- [9] NÚT MENU NHỎ (BẤM VÀO MỚI MỞ MENU CHÍNH, KÉO ĐỂ DI CHUYỂN)
local LOGO_BASE64 = [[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]]

local function GiaiMaBase64(data)
    local chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local tra = {}
    for i = 1, #chars do tra[chars:sub(i, i)] = i - 1 end
    local out, buf, bits = {}, 0, 0
    for c in data:gmatch("[^=%s]") do
        local v = tra[c]
        if v then
            buf = buf * 64 + v
            bits += 6
            if bits >= 8 then
                bits -= 8
                local byte = math.floor(buf / (2 ^ bits))
                buf = buf % (2 ^ bits)
                out[#out + 1] = string.char(byte)
            end
        end
    end
    return table.concat(out)
end

-- Ghi ảnh ra thư mục workspace của executor rồi lấy asset; lỗi thì trả nil (dùng chữ "L" thay thế)
local function LayAnhLogo()
    local layAsset = getcustomasset or getsynasset
    if not (writefile and layAsset) then return nil end
    local duongDan = "anh_long_hud/logo.jpg"
    local ok, kq = pcall(function()
        if makefolder and not (isfolder and isfolder("anh_long_hud")) then
            makefolder("anh_long_hud")
        end
        if not (isfile and isfile(duongDan)) then
            writefile(duongDan, GiaiMaBase64(LOGO_BASE64))
        end
        return layAsset(duongDan)
    end)
    if ok and type(kq) == "string" and kq ~= "" then return kq end
    return nil
end

local function TimGuiRayfield()
    local cho = {}
    if typeof(gethui) == "function" then
        local ok, h = pcall(gethui)
        if ok and h then table.insert(cho, h) end
    end
    table.insert(cho, game:GetService("CoreGui"))
    for _, noi in ipairs(cho) do
        local gui = noi:FindFirstChild("Rayfield")
        if gui then return gui end
    end
    return nil
end

local menuDangMo = true
local function DatHienThiMenu(hien)
    menuDangMo = hien
    local ok = pcall(function() Rayfield:SetVisibility(hien) end)
    if not ok then
        local gui = TimGuiRayfield()
        local main = gui and gui:FindFirstChild("Main")
        if main then main.Visible = hien end
    end
end

local function TaoNutMenu()
    local gui = Instance.new("ScreenGui")
    gui.Name = "AnhLongHudNut"
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 999
    gui.IgnoreGuiInset = true

    local parentOk = false
    if typeof(gethui) == "function" then
        parentOk = pcall(function() gui.Parent = gethui() end)
    end
    if not parentOk then
        parentOk = pcall(function() gui.Parent = game:GetService("CoreGui") end)
    end
    if not parentOk then
        gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
    end
    NutMenuGui = gui

    local nut = Instance.new("ImageButton")
    nut.Name = "NutMenu"
    nut.Size = UDim2.new(0, 52, 0, 52)
    nut.Position = UDim2.new(0, 20, 0.5, -26)
    nut.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    nut.AutoButtonColor = false
    nut.BorderSizePixel = 0
    nut.Parent = gui

    local bo = Instance.new("UICorner")
    bo.CornerRadius = UDim.new(1, 0)
    bo.Parent = nut

    local vien = Instance.new("UIStroke")
    vien.Color = Color3.fromRGB(200, 50, 0)
    vien.Thickness = 2
    vien.Parent = nut

    local anh = LayAnhLogo()
    if anh then
        nut.Image = anh
        nut.ScaleType = Enum.ScaleType.Fit
    else
        local chu = Instance.new("TextLabel")
        chu.Size = UDim2.new(1, 0, 1, 0)
        chu.BackgroundTransparency = 1
        chu.Text = "L"
        chu.TextColor3 = Color3.fromRGB(200, 50, 0)
        chu.TextScaled = true
        chu.Font = Enum.Font.SourceSansBold
        chu.Parent = nut
    end

    -- Kéo thả; nếu di chuyển ít hơn 8 px thì tính là bấm
    local dangKeo, daKeo, diemBatDau, viTriBatDau, inputKeo = false, false, nil, nil, nil

    track(nut.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dangKeo, daKeo = true, false
            diemBatDau = input.Position
            viTriBatDau = nut.Position
            track(input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dangKeo = false
                    if not daKeo then
                        DatHienThiMenu(not menuDangMo)
                    end
                end
            end))
        end
    end))

    track(nut.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch then
            inputKeo = input
        end
    end))

    track(UserInputService.InputChanged:Connect(function(input)
        if dangKeo and input == inputKeo then
            local delta = input.Position - diemBatDau
            if delta.Magnitude > 8 then daKeo = true end
            if daKeo then
                nut.Position = UDim2.new(
                    viTriBatDau.X.Scale, viTriBatDau.X.Offset + delta.X,
                    viTriBatDau.Y.Scale, viTriBatDau.Y.Offset + delta.Y
                )
            end
        end
    end))
end

TaoNutMenu()

-- Đợi Rayfield tải xong rồi ẩn menu chính; bấm nút nhỏ mới mở
task.spawn(function()
    local gioiHan = os.clock() + 20
    while os.clock() < gioiHan do
        local gui = TimGuiRayfield()
        local main = gui and gui:FindFirstChild("Main")
        if main and main.Visible then break end
        task.wait(0.25)
    end
    task.wait(0.5)
    DatHienThiMenu(false)
end)
