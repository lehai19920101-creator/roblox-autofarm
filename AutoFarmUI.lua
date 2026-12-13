--[[ ============================================================
     AUTO FARM + UI  (Mining game)  v3
     - Bảng UI chi tiết: slider/toggle/search chỉnh mọi tác vụ
     - Gom quặng hiếm: chọn theo BẬC (tier) hoặc theo TÊN -> thấy là đào ngay
     - Dò tìm kiểu "người thật": xoay hướng quét vùng tìm quặng hiếm
     - Tối ưu: GetPartBoundsInRadius + throttle quét + memo tier
     Giao thức: Remotes.SetPlayerMineRay:FireServer(mining,origin,dir,hitPos)
     Hook để chặn lệnh dừng(false) của PickaxeClientScript gốc -> hết chọi nhau.
   ============================================================ ]]

------------------------------------------------------------------ CONFIG
local CONFIG = {
    Enabled = false,
    ToggleKey = Enum.KeyCode.RightShift,

    MoveMode = "DigForward",        -- DigForward | Fly | Walk | Off
    ClearRadius = 40,
    AdvanceSpeed = 20,
    DownWeight = 0,                 -- 0 = đào THẲNG TỚI TRƯỚC (không chúi xuống)
    ForwardWeight = 1.0,
    LockHeading = true,
    FlySpeed = 130,
    TweenSpeed = 160,               -- tốc độ tween tới ore (studs/giây)
    HoverDistance = 6,              -- tween tới cách ore bao nhiêu studs (nhỏ = tới sát)
    Noclip = true,
    Platform = true,               -- tạo platform đỡ chân để không rơi ra ngoài map

    -- an toàn / lọc
    RespectMineableBy = true,
    SkipOwnedByOthers = true,
    TargetTimeout = 2.5,
    BlacklistCooldown = 6,

    -- QUẶNG HIẾM
    RareEnabled = true,
    StrictTier = false,             -- CHỈ nhắm đúng bậc đã bật (bỏ qua variant/quặng hang/tracker/craft). Bật nếu "tắt bậc mà vẫn bị nhắm"
    GrabByMinTier = true,
    MinRareTier = 7,                -- gom quặng có tierNum >= giá trị này (7 = Mythic). Game coi hiếm từ Surreal(6)
    RareScanRadius = 5000,          -- tầm quét quặng hiếm (stud)
    TierOn = {},                    -- [tierNum]=true : bật gom riêng từng bậc
    CustomWanted = {},              -- [oreKey]=true : chọn theo tên
    AlwaysGrabVariants = true,      -- LUÔN ưu tiên bản ionized/spectral (jackpot) dù tier thấp
    UseTrackerFeed = true,          -- nghe MarkGeotracker: nếu dùng gear tracker (radar...) thì bám theo part game đánh dấu
    PickBestNotNearest = true,      -- chọn quặng GIÁ TRỊ CAO NHẤT trong tầm, không chỉ gần nhất
    RareBreakLayer = false,         -- CHO PHÉP rời tầng đã khoá để hốt ore hiếm GIÁ TRỊ CAO ở tầng khác, xong TỰ QUAY LẠI tầng (mặc định TẮT = khoá chặt, không trôi)
    RareBreakMinTier = 11,          -- nếu bật RareBreakLayer: chỉ rời tầng với ore tier >= ngưỡng này (hoặc variant/quặng hang) -> rời tầng rất hiếm khi

    -- HƯỚNG ĐÀO THỦ CÔNG (thay cho dò ngẫu nhiên)
    ManualDir = true,               -- true = tự điều khiển hướng (tắt dò ngẫu nhiên)
    DigVertical = 0,                -- -1 = xuống, 0 = ngang, 1 = lên
    VerticalStrength = 1.5,         -- độ dốc khi lên/xuống (cao = dốc hơn)
    TurnStep = 20,                  -- góc rẽ trái/phải mỗi lần bấm (độ)

    -- DÒ TÌM ngẫu nhiên (chỉ dùng khi ManualDir = false)
    Explore = false,
    ExploreTurnTime = 4,            -- mỗi bao nhiêu giây đổi hướng để quét vùng
    ExploreTurnDeg = 35,            -- biên độ xoay hướng mỗi lần (độ)

    -- LAYER FARM + RESET
    LayerFarm = false,             -- giữ ở 1 tầng (depth) rồi farm ngang
    TargetDepth = 1000,            -- tầng mục tiêu (mét). dùng nút "đặt = depth hiện tại"
    LayerThickness = 10,           -- độ dày tầng cho phép (mét)
    LayerLock = true,              -- KHOÁ TẦNG: chỉ đào/ăn ore trong tầng đã chọn, tự kéo về nếu lệch (áp cho cả Layer farm lẫn Craft)
    LockWholeRegion = false,       -- Layer farm: khoá theo REGION THẬT của game (tầng dày bao nhiêu cũng được) thay vì dải mỏng LayerThickness
    ReturnAfterReset = true,       -- mine reset xong tự quay lại chỗ cũ
    InstantReturn = true,          -- true = teleport tức thì về chỗ cũ; false = bay về
    UseBoard = true,               -- dùng Teleport Board của game: "Back to pre-reset" khi reset + TP theo tầng
    TPLayer = "",                  -- region key tầng muốn TP (vd region_basalt). "" = không
    TPToLayerOnStart = true,       -- khi bật bot, nếu có chọn tầng thì TP tới đó trước

    -- SĂN HANG (cave)
    CaveHunt = false,              -- lái bot đào tới vùng hang gần nhất
    GrabCaveExclusive = true,      -- luôn ưu tiên hốt quặng caveExclusive (chỉ có trong hang)
    CaveSearchRadius = 70,         -- bán kính tìm hang (đơn vị block)

    -- CRAFT TARGET
    CraftTarget = "",              -- key item mục tiêu (pickaxe/gear)
    CraftCategory = "",            -- "Pickaxe" | "Gear"
    CraftStage = 1,                -- stage cho pickaxe nhiều cấp
    AutoCraft = false,             -- tự craft khi đủ nguyên liệu
    CraftQueue = {},               -- HÀNG ĐỢI: {{key,cat,stage,name}} - tự farm+craft tuần tự
    QueueActive = false,           -- đang chạy hàng đợi (kaitun mode)
    AutoChangeWorld = true,        -- khi chạy queue mà quặng ở world khác -> tự đổi world (TeleportToSubPlace). Teleport sẽ reload script!
    PrivateServer = true,          -- đổi world vào PRIVATE server (ToReservedSelf) thay vì public (ToPublic)
    CraftAutoRoute = true,         -- tự teleport tới đúng layer của từng quặng cần (và bật cave hunt cho ore hang)

    -- tối ưu
    ScanInterval = 0.08,            -- giãn cách quét quặng gần (giây)
    RareScanInterval = 0.4,         -- giãn cách quét quặng hiếm (giây) - radius lớn nên giãn hơn
    CaveScanInterval = 0.6,         -- giãn cách tìm hang (giây)
    MaxParts = 4000,
    MaxGap = 140,                   -- chỉ tiến nếu có đá trong khoảng này phía trước (chống lao ra ngoài map)

    AntiAFK = true,

    -- AUTO DÙNG SKILL (ability)
    AutoPickaxeSkill = true,   -- tự dùng skill của CÚP (pickaxe) ngay khi nạp đủ / hết cooldown
    AutoRadarSkill = false,    -- (KHÔNG DÙNG) radar là passive, tự đào khi trang bị - giữ key để tương thích config cũ
    SkillInterval = 1.5,       -- giãn cách thử kích hoạt skill (giây)

    -- AUTO TRANG BỊ (tự equip & giữ đồ)
    AutoEquip = false,         -- bật: tự trang bị + giữ đúng đồ đã chọn (re-equip nếu bị tháo)
    EquipRightHand = "",       -- gear key cho TAY PHẢI
    EquipLeftHand = "",        -- gear key cho TAY TRÁI
    EquipUtility = "",         -- gear key cho TIỆN ÍCH (vd cybernetium_radar)
    EquipPickaxeKey = "",      -- pickaxe key muốn trang bị
    EquipPickaxeStage = 1,     -- cấp của pickaxe (nếu nhiều cấp)
}

------------------------------------------------------------------ SERVICES
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local VirtualUser = game:GetService("VirtualUser")
local HttpService = game:GetService("HttpService")
local LP = Players.LocalPlayer

-- FORWARD-DECLARE nhân vật: phải khai báo TRƯỚC oreInLayer() và các hàm phía dưới,
-- nếu không oreInLayer sẽ bắt nhầm biến global 'hrp' (luôn nil) -> khoá tầng làm hỏng gom quặng hiếm.
local char, hrp, head, humanoid

local SetPlayerMineRay = RS:WaitForChild("Remotes"):WaitForChild("SetPlayerMineRay")
local GenerateTP = RS.Remotes:FindFirstChild("GenerateTP")
local function boardTP(name)
    if GenerateTP then pcall(function() GenerateTP:FireServer(name) end) end
end

-- ===== AUTO (skill + equip) gom vào 1 BẢNG để tiết kiệm local register =====
-- Luau giới hạn 200 local/hàm; chunk chính đã sát ngưỡng nên gom mọi helper vào AF (1 local).
-- Game dùng: Remotes.ManualAbilities.ActivateAbility:InvokeServer(itemKey, abilityKey) -> trả truthy nếu fire thật
local AF = {}
function AF.fireAbility(itemKey, abilityKey, extra)
    if not AF.ActivateAbility then
        local ma = RS.Remotes:FindFirstChild("ManualAbilities")
        AF.ActivateAbility = ma and ma:FindFirstChild("ActivateAbility")
    end
    if not (AF.ActivateAbility and itemKey and abilityKey) then return false end
    local ok, res = pcall(function() return AF.ActivateAbility:InvokeServer(itemKey, abilityKey, extra) end)
    return (ok and res) and true or false
end

------------------------------------------------------------------ SAVE / LOAD CONFIG
local CONFIG_FILE = "AutoFarm_Mining_config.json"
local function fileApiOK() return type(writefile)=="function" and type(readfile)=="function" and type(isfile)=="function" end
local function saveConfig()
    if not fileApiOK() then return false, "Executor không hỗ trợ lưu file" end
    local data = {}
    for k,v in pairs(CONFIG) do
        local t = type(v)
        if k=="Enabled" then -- bỏ qua, không auto-bật
        elseif k=="_savedCaveHunt" then -- biến tạm lúc chạy, không lưu
        elseif k=="ToggleKey" then data[k] = v.Name
        elseif k=="CraftQueue" then data[k]=v   -- giữ dạng mảng (JSON array) để không mất thứ tự
        elseif t=="number" or t=="boolean" or t=="string" then data[k]=v
        elseif t=="table" then
            local copy={}; for kk,vv in pairs(v) do copy[tostring(kk)]=vv end; data[k]=copy
        end
    end
    local ok, json = pcall(function() return HttpService:JSONEncode(data) end)
    if not ok then return false, "Encode lỗi" end
    local ok2, err = pcall(function() writefile(CONFIG_FILE, json) end)
    if not ok2 then return false, tostring(err) end
    return true
end
local function loadConfig()
    if not fileApiOK() or not isfile(CONFIG_FILE) then return false end
    local ok, json = pcall(function() return readfile(CONFIG_FILE) end)
    if not ok then return false end
    local ok2, data = pcall(function() return HttpService:JSONDecode(json) end)
    if not ok2 or type(data)~="table" then return false end
    for k,v in pairs(data) do
        if k=="ToggleKey" and type(v)=="string" and Enum.KeyCode[v] then
            CONFIG.ToggleKey = Enum.KeyCode[v]
        elseif k=="TierOn" and type(v)=="table" then
            local t={}; for kk,vv in pairs(v) do t[tonumber(kk) or kk]=vv end; CONFIG.TierOn=t
        elseif k=="CustomWanted" and type(v)=="table" then
            CONFIG.CustomWanted=v
        elseif k=="CraftQueue" and type(v)=="table" then
            local arr={}; for i=1,#v do arr[i]=v[i] end; CONFIG.CraftQueue=arr
        elseif CONFIG[k]~=nil and type(CONFIG[k])==type(v) then
            CONFIG[k]=v
        end
    end
    return true
end
local CONFIG_LOADED = loadConfig()   -- tự nạp config đã lưu (nếu có) trước khi dựng UI

local GameInformation, ClientUtils, GameConstants, GenU, PurchaseUtils
pcall(function() GameInformation = require(RS.Modules.GameInformation) end)
pcall(function() ClientUtils = require(RS.Modules.Utils.ClientUtils) end)
-- GameConstants THỰC nằm trong GameInformation (RS.Modules.GameInformation.GameConstants),
-- không phải RS.Modules.GameConstants. Thử đúng đường dẫn; nếu lỗi vẫn có fallback = GameInformation.constants bên dưới.
pcall(function() GameConstants = require(RS.Modules.GameInformation:FindFirstChild("GameConstants")) end)
pcall(function() GenU = require(RS.Modules.Utils.GenerationUtils) end)
pcall(function() PurchaseUtils = require(RS.Modules.Utils.PurchaseUtils) end)
local PurchaseItem = RS.Remotes:FindFirstChild("PurchaseItem")
local TeleportToSubPlace = RS.Remotes:FindFirstChild("TeleportToSubPlace")  -- đổi world
if not GameConstants and GameInformation then GameConstants = GameInformation.constants end
local BLOCK = (GameConstants and GameConstants.blockSize) or 6
local DEF_RANGE = (GameConstants and GameConstants.miningRangeBlocks) or 90
local ZERO_Y = (GameConstants and GameConstants.zeroDepth_worldHeight) or 20000
local ores; pcall(function() ores = GameInformation and GameInformation.ores end)

-- depth(m) = (ZERO_Y - Y)//BLOCK ;  Y của tầng depth = ZERO_Y - depth*BLOCK
local function depthOfY(y)
    if GenU and GenU.toMapDepth then local ok,v=pcall(GenU.toMapDepth,y); if ok then return v end end
    return math.floor((ZERO_Y - y)/BLOCK)
end
local craftLockDepth = nil   -- tầng (m) mà craft đang nhắm (ore thường cùng world) -> để khoá tầng
local craftLockRegion = nil  -- region key tương ứng (vd region_marble)
local function yOfDepth(d)
    if GenU and GenU.toWorldHeight then local ok,v=pcall(GenU.toWorldHeight,d); if ok then return v end end
    return ZERO_Y - d*BLOCK
end
-- region (layer thật của game) tại 1 vị trí
local function regionKeyOf(pos)
    if GenU and GenU.getRegionGivenPosition then
        local ok, rk = pcall(GenU.getRegionGivenPosition, pos)
        if ok and type(rk)=="string" then return rk end
    end
    return nil
end
local function regionCentroidDepth(rk)
    local c = GameInformation and GameInformation.regions and GameInformation.regions.centroids
    if c and rk and c[rk] then return depthOfY(c[rk].Y) end
    return nil
end
-- ===== KHOÁ TẦNG =====
-- Trả về: tầng cần giữ (m), độ rộng cho phép (số block), region khoá (hoặc nil). nil = không khoá.
--  - Layer farm + "Khoá cả region": khoá theo REGION THẬT của game (dày bao nhiêu cũng được)
--  - Layer farm thường: band mỏng = LayerThickness (giữ đúng 1 lát độ sâu)
--  - Craft: khoá theo region của quặng đang farm
--  - Đang săn hang: KHÔNG khoá
local _lfRegCache = {depth=nil, rk=nil}  -- cache region của Layer farm theo TargetDepth (tránh tra region liên tục)
local function layerLockInfo()
    if not CONFIG.LayerLock then return nil end
    if CONFIG.CaveHunt then return nil end
    if CONFIG.LayerFarm then
        if CONFIG.LockWholeRegion then
            if _lfRegCache.depth ~= CONFIG.TargetDepth then
                _lfRegCache.depth = CONFIG.TargetDepth
                _lfRegCache.rk = regionKeyOf(Vector3.new(0, yOfDepth(CONFIG.TargetDepth), 0))
            end
            local rk = _lfRegCache.rk
            local d = (rk and regionCentroidDepth(rk)) or CONFIG.TargetDepth
            return d, 500, rk   -- cả region: band rộng + so khớp region thật (dùng khi kéo về)
        else
            return CONFIG.TargetDepth, math.max(2, CONFIG.LayerThickness), nil
        end
    end
    if CONFIG.CraftTarget~="" and craftLockDepth then return craftLockDepth, 500, craftLockRegion end
    return nil
end
-- ore hiếm có được NHẮM không khi đang khoá tầng:
-- chỉ nhắm ore quanh ĐỘ CAO HIỆN TẠI 1 dải mỏng -> ưu tiên quặng hiếm KHÔNG kéo bot lên/xuống tầng khác
-- (tránh xung đột giữa "giữ tầng" và "đuổi ore hiếm ở trên")
local function oreInLayer(pt)
    local d = layerLockInfo(); if not d then return true end   -- không khoá -> nhắm thoải mái
    if not (pt and hrp) then return false end
    local tight = math.max(2, CONFIG.LayerThickness) * BLOCK
    local lockY = yOfDepth(d)
    -- TRẦN CỨNG: không bao giờ nhắm ore cao hơn tầng khoá + 1 dải -> không leo lên tầng trên
    if pt.Position.Y > lockY + tight then return false end
    -- còn lại: chỉ nhắm ore quanh độ cao hiện tại (ngang hoặc thấp hơn) trong dải mỏng
    return math.abs(pt.Position.Y - hrp.Position.Y) <= tight
end
local function mineState()
    return (GameInformation and GameInformation.mineState) or "Active"
end

------------------------------------------------------------------ CAVE helpers
local caveOK = GenU and GenU.isInsideCaveRegion and GenU.toMapCoordinates and GenU.toWorldCoordinates
local function insideCaveWorld(worldPos)
    if not caveOK then return false end
    local ok,res = pcall(function() return GenU.isInsideCaveRegion(GenU.toMapCoordinates(worldPos)) end)
    return ok and res == true
end
-- tìm vùng hang gần nhất quanh người -> trả vị trí world (hoặc nil)
local function findNearestCave(fromWorld)
    if not caveOK then return nil end
    local okMc, mc = pcall(function() return GenU.toMapCoordinates(fromWorld) end)
    if not okMc or not mc then return nil end
    local okHere, here = pcall(function() return GenU.isInsideCaveRegion(mc) end)
    if okHere and here then return nil end   -- đang trong hang rồi
    local R = CONFIG.CaveSearchRadius
    for radius = 4, R, 4 do
        local best, bd = nil, math.huge
        for a = 0, 6.2, 0.52 do                       -- ~12 hướng ngang
            local cx, cz = math.cos(a)*radius, math.sin(a)*radius
            for _, dy in ipairs({0, -radius*0.6, radius*0.6}) do
                local p = mc + Vector3.new(cx, dy, cz)
                local ok2, v = pcall(function() return GenU.isInsideCaveRegion(p) end)
                if ok2 and v then
                    local wp = GenU.toWorldCoordinates(p)
                    local d = (wp - fromWorld).Magnitude
                    if d < bd then best, bd = wp, d end
                end
            end
        end
        if best then return best end                  -- shell nhỏ nhất có hang = gần nhất
    end
    return nil
end

-- danh sách tầng của world hiện tại (từ Teleport Board / regions) để UI chọn + TP
local layerList = {}
pcall(function()
    local regs = GameInformation and GameInformation.regions
    local world = GameInformation and GameInformation.world
    local wtab = regs and world and regs[world]
    local centro = regs and regs.centroids
    if wtab then
        for key,val in pairs(wtab) do
            if type(key)=="string" and key:sub(1,7)=="region_"
               and not key:find("barrier") and not key:find("surface") then
                local disp = (type(val)=="table" and val.name) or (key:gsub("region_",""):gsub("_"," "))
                local depth = (centro and centro[key]) and depthOfY(centro[key].Y) or nil
                layerList[#layerList+1] = {key=key, disp=disp, depth=depth}
            end
        end
        table.sort(layerList, function(a,b) return (a.depth or 0) < (b.depth or 0) end)
    end
end)

-- danh sách bậc (để UI). tierNum càng cao càng hiếm
local TIERS = {
    {1,"Layer"},{2,"Common"},{3,"Uncommon"},{4,"Rare"},{5,"Master"},{6,"Surreal"},
    {7,"Mythic"},{8,"Exotic"},{9,"Exquisite"},{10,"Transcendent"},{11,"Enigmatic"},
    {12,"Unfathomable"},{13,"Otherworldly"},{14,"Imaginary"},{15,"Zenith"},{16,"Exclusive"},
}
local TIERNAME = {}; for _,t in ipairs(TIERS) do TIERNAME[t[1]] = t[2] end

------------------------------------------------------------------ CHAR
-- (char/hrp/head/humanoid đã forward-declare ở phần SERVICES phía trên)
local function refreshChar()
    char = LP.Character or LP.CharacterAdded:Wait()
    hrp = char:WaitForChild("HumanoidRootPart",10)
    head = char:FindFirstChild("Head") or hrp
    humanoid = char:FindFirstChildOfClass("Humanoid")
end
refreshChar()
LP.CharacterAdded:Connect(function() task.wait(0.4); refreshChar() end)

------------------------------------------------------------------ PICKAXE / TIER
local function getPickaxeId()
    local id; pcall(function()
        local r = ClientUtils and ClientUtils.getReplica()
        id = r and r.Data and r.Data.equippedPickaxe
    end); return id
end
local function getReach()
    local rb = DEF_RANGE
    pcall(function()
        local pid = getPickaxeId()
        if pid and GameInformation and GameInformation.pickaxes[pid] then
            rb = GameInformation.pickaxes[pid].range or rb
        end
    end)
    return rb * BLOCK
end
local curPick = getPickaxeId()
local cachedReach = getReach()
local lastRefresh = 0
local blacklist = {}

local tierMemo = {}
local function tierNumOf(name)
    local v = tierMemo[name]
    if v ~= nil then return v end
    local info = ores and ores[name]
    v = (info and info.tier and info.tier.tierNum) or 0
    tierMemo[name] = v
    return v
end

------------------------------------------------------------------ FILTERS
local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Include
overlap.MaxParts = CONFIG.MaxParts
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
local mineFolder, placedFolder
local function buildFilters()
    mineFolder = workspace:FindFirstChild("Mine")
    placedFolder = workspace:FindFirstChild("PlacedOres")
    local t={}
    if mineFolder then t[#t+1]=mineFolder end
    if placedFolder then t[#t+1]=placedFolder end
    overlap.FilterDescendantsInstances=t; rp.FilterDescendantsInstances=t
    overlap.MaxParts = math.floor(CONFIG.MaxParts)
end
buildFilters()

local function isValidOre(part)
    if not part or not part:IsA("BasePart") then return false end
    if blacklist[part] and blacklist[part] > os.clock() then return false end
    local p = part.Parent
    if p ~= mineFolder and p ~= placedFolder then return false end
    local info = ores and ores[part.Name]
    if ores and info == nil then return false end
    if CONFIG.RespectMineableBy and info and info.mineableBy and curPick then
        if not table.find(info.mineableBy, curPick) then return false end
    end
    if part:GetAttribute("DisplayOnly") or part:GetAttribute("cave_source") then return false end
    if part:HasTag("cached") or part:GetAttribute("protected") then return false end
    local owner = part:GetAttribute("owner")
    if owner and owner ~= LP.UserId and CONFIG.SkipOwnedByOthers then return false end
    return true
end

-- variant: "ionized"/"spectral"/nil  (2 tên attribute khả dĩ của game)
local function variantOf(part)
    local v = part:GetAttribute("variantType") or part:GetAttribute("variant_type")
    if v=="ionized" or v=="spectral" then return v end
    return nil
end

-- parts được game tracker (radar/geotracker) đánh dấu -> coi là rare ưu tiên
local trackedParts = {}

local function isCaveExclusive(nm)
    return ores and ores[nm] and ores[nm].caveExclusive == true
end

local function isWanted(part)
    local nm = part.Name
    local tn = tierNumOf(nm)
    if CONFIG.StrictTier then
        -- CHỈ theo bậc đã bật (+ gom theo bậc tối thiểu nếu bật). Bỏ qua mọi quy tắc "luôn muốn".
        if CONFIG.TierOn[tn] then return true end
        if CONFIG.GrabByMinTier and tn >= CONFIG.MinRareTier then return true end
        return false
    end
    if CONFIG.AlwaysGrabVariants and variantOf(part) then return true end   -- variant luôn muốn
    if CONFIG.GrabCaveExclusive and isCaveExclusive(nm) then return true end -- quặng hang luôn muốn
    if CONFIG.UseTrackerFeed and trackedParts[part] then return true end    -- game đã đánh dấu
    if CONFIG.CustomWanted[nm] then return true end
    if CONFIG.TierOn[tn] then return true end
    if CONFIG.GrabByMinTier and tn >= CONFIG.MinRareTier then return true end
    return false
end

-- điểm giá trị: variant & caveExclusive cộng nhiều để luôn vượt tier thường
local function oreValue(part)
    local val = tierNumOf(part.Name)
    local v = variantOf(part)
    if v=="spectral" then val = val + 1000
    elseif v=="ionized" then val = val + 500 end
    if isCaveExclusive(part.Name) then val = val + 300 end
    if trackedParts[part] then val = val + 50 end
    return val
end

------------------------------------------------------------------ CRAFT helpers
-- danh sách item craftable (pickaxe + gear có recipe)
local craftList = {}
pcall(function()
    if not GameInformation then return end
    for key, def in pairs(GameInformation.pickaxes or {}) do
        if type(def)=="table" and (def.recipe or def.stages) then
            craftList[#craftList+1] = {key=key, name=def.name or key, cat="Pickaxe", def=def}
        end
    end
    for key, def in pairs(GameInformation.gears or {}) do
        if type(def)=="table" and def.recipe then
            craftList[#craftList+1] = {key=key, name=def.name or key, cat="Gear", def=def}
        end
    end
    table.sort(craftList, function(a,b) return (a.name or "") < (b.name or "") end)
end)
local function craftDef(key, cat)
    if not GameInformation then return nil end
    if cat=="Pickaxe" then return GameInformation.pickaxes and GameInformation.pickaxes[key]
    else return GameInformation.gears and GameInformation.gears[key] end
end
local function recipeOf(def, stage)
    if not def then return nil end
    if def.stages and stage and def.stages[stage] and def.stages[stage].recipe then return def.stages[stage].recipe end
    return def.recipe
end
-- {oreKey = qty} gộp các variant
local function recipeOreList(def, stage)
    local r = recipeOf(def, stage); local out={}
    if type(r)=="table" then
        for _, oresTbl in pairs(r) do
            if type(oresTbl)=="table" then for oreKey, qty in pairs(oresTbl) do out[oreKey] = (out[oreKey] or 0) + qty end end
        end
    end
    return out
end
-- ===== STAGE helpers (pickaxe nhiều cấp) =====
local function replicaData()
    local r = ClientUtils and ClientUtils.getReplica and ClientUtils.getReplica()
    return r and r.Data or nil
end
local function targetStages(key, cat)
    local def = craftDef(key or CONFIG.CraftTarget, cat or CONFIG.CraftCategory)
    if def and type(def.stages)=="table" and #def.stages>0 then return def.stages end
    return nil
end
-- stage truyền cho server/craftState: chỉ khi item CÓ stages, còn lại nil
local function stageArg()
    return (CONFIG.CraftCategory=="Pickaxe" and targetStages()) and CONFIG.CraftStage or nil
end
-- cấp kế tiếp chưa craft của pickaxe nhiều cấp
local function nextStage(key)
    local data = replicaData()
    local owned = (data and data.ownedPickaxeStages and data.ownedPickaxeStages[key]) or 0
    return owned + 1
end

-- set quặng theo recipe làm wanted (xóa recipe cũ trước)
local craftWanted = {}
local function applyCraftTarget(key, cat, stage)
    for k,_ in pairs(craftWanted) do CONFIG.CustomWanted[k]=nil end
    craftWanted = {}
    CONFIG.CraftTarget, CONFIG.CraftCategory = key, cat
    -- pickaxe nhiều cấp: tự chọn cấp kế tiếp chưa craft; còn lại = 1
    local stages = targetStages(key, cat)
    if stages then CONFIG.CraftStage = math.clamp(stage or nextStage(key), 1, #stages)
    else CONFIG.CraftStage = 1 end
    local def = craftDef(key, cat)
    for oreKey,_ in pairs(recipeOreList(def, stageArg())) do
        CONFIG.CustomWanted[oreKey] = true; craftWanted[oreKey] = true
    end
end
-- đổi cấp thủ công cho pickaxe nhiều cấp
local function setCraftStage(s)
    local stages = targetStages(); if not stages then return end
    CONFIG.CraftStage = math.clamp(s, 1, #stages)
    for k,_ in pairs(craftWanted) do CONFIG.CustomWanted[k]=nil end
    craftWanted = {}
    local def = craftDef(CONFIG.CraftTarget, CONFIG.CraftCategory)
    for oreKey,_ in pairs(recipeOreList(def, stageArg())) do
        CONFIG.CustomWanted[oreKey]=true; craftWanted[oreKey]=true
    end
end
local function clearCraftTarget()
    for k,_ in pairs(craftWanted) do CONFIG.CustomWanted[k]=nil end
    craftWanted = {}
    CONFIG.CraftTarget, CONFIG.CraftCategory, CONFIG.CraftStage = "", "", 1
end

-- ===== HÀNG ĐỢI (queue) =====
local function queueAdd(key, cat, stage)
    local def = craftDef(key, cat)
    CONFIG.CraftQueue[#CONFIG.CraftQueue+1] = {key=key, cat=cat, stage=stage, name=(def and def.name) or key}
end

-- ĐỔI WORLD (teleport sub-place). Lưu ý: teleport sẽ reload -> cần auto-execute để chạy tiếp.
local function changeWorld(world)
    if not (TeleportToSubPlace and GameInformation and GameInformation.worldsToPlaceIds) then return false end
    local placeId = GameInformation.worldsToPlaceIds[world]
    if not placeId then return false end
    pcall(saveConfig)   -- lưu hàng đợi để sang world mới chạy tiếp
    local mode = CONFIG.PrivateServer and "ToReservedSelf" or "ToPublic"
    local ok = pcall(function() TeleportToSubPlace:InvokeServer(placeId, mode) end)
    return ok
end
local function craftState()
    if not (PurchaseUtils and ClientUtils and CONFIG.CraftTarget~="") then return "?" end
    local replica = ClientUtils.getReplica(); if not (replica and replica.Data) then return "?" end
    local ok, st = pcall(function()
        if CONFIG.CraftCategory=="Pickaxe" then return PurchaseUtils.getPickaxeCraftState(replica.Data, CONFIG.CraftTarget, stageArg())
        else return PurchaseUtils.getGearCraftState(replica.Data, CONFIG.CraftTarget) end
    end)
    return ok and st or "?"
end
local function doCraft()
    if not (PurchaseItem and CONFIG.CraftTarget~="") then return false end
    local ok = pcall(function()
        if CONFIG.CraftCategory=="Pickaxe" then PurchaseItem:InvokeServer("Pickaxe", CONFIG.CraftTarget, stageArg())
        else PurchaseItem:InvokeServer("Gear", CONFIG.CraftTarget) end
    end)
    return ok
end

-- MAP ore -> region (layer) của world hiện tại: để tự TP tới đúng layer
local oreToRegion = {}
pcall(function()
    local regs = GameInformation and GameInformation.regions
    local world = GameInformation and GameInformation.world
    local wtab = regs and world and regs[world]
    local centro = regs and regs.centroids
    local caveTab = GameInformation and GameInformation.caveTypes
    local worldCaves = caveTab and world and caveTab[world]
    if wtab then
        -- 1) QUẶNG THƯỜNG: trong .ores của từng region (ưu tiên nếu ore nằm ở cả 2)
        for rkey, rdef in pairs(wtab) do
            if type(rkey)=="string" and rkey:sub(1,7)=="region_" and type(rdef)=="table" and rdef.ores then
                for oreKey, w in pairs(rdef.ores) do
                    local cur = oreToRegion[oreKey]
                    if not cur or (type(w)=="number" and w < cur.weight) then
                        local depth = (centro and centro[rkey]) and depthOfY(centro[rkey].Y) or nil
                        oreToRegion[oreKey] = {region=rkey, weight=(type(w)=="number" and w or 1e18), depth=depth, cave=false}
                    end
                end
            end
        end
        -- 2) QUẶNG HANG trùng baseOres của region (vài hang nằm đúng 1 region) -> gán layer luôn
        if worldCaves then
            for rkey, rdef in pairs(wtab) do
                if type(rkey)=="string" and rkey:sub(1,7)=="region_" and type(rdef)=="table" and type(rdef.baseOres)=="string" then
                    local cave = worldCaves[rdef.baseOres]
                    if type(cave)=="table" then
                        local depth = (centro and centro[rkey]) and depthOfY(centro[rkey].Y) or nil
                        local function addCaveOre(oreKey)
                            if type(oreKey)=="string" and not oreToRegion[oreKey] then
                                oreToRegion[oreKey] = {region=rkey, weight=1e17, depth=depth, cave=true}
                            end
                        end
                        if type(cave.ores)=="table" then for ok,_ in pairs(cave.ores) do addCaveOre(ok) end end
                        if type(cave.caveFloorOres)=="table" then for ok,_ in pairs(cave.caveFloorOres) do addCaveOre(ok) end end
                        addCaveOre(cave.mainOre)
                    end
                end
            end
        end
    end
end)

-- MAP quặng hang -> WORLD + tên hang (caves rải khắp 1 world, không cố định layer)
-- Dùng để: biết quặng hang trong recipe thuộc world nào; nếu đúng world -> CaveHunt, khác world -> báo đổi world
local caveOreInfo = {}   -- oreKey -> {world=, cave=caveDisplayName}
local curWorld = GameInformation and GameInformation.world
pcall(function()
    local caveTab = GameInformation and GameInformation.caveTypes
    if type(caveTab)~="table" then return end
    for world, cavesInWorld in pairs(caveTab) do
        if type(cavesInWorld)=="table" then
            for caveKey, cave in pairs(cavesInWorld) do
                if type(cave)=="table" then
                    local disp = cave.name or caveKey
                    local function mark(oreKey)
                        if type(oreKey)=="string" and not caveOreInfo[oreKey] then
                            caveOreInfo[oreKey] = {world=world, cave=disp}
                        end
                    end
                    if type(cave.ores)=="table" then for ok,_ in pairs(cave.ores) do mark(ok) end end
                    if type(cave.caveFloorOres)=="table" then for ok,_ in pairs(cave.caveFloorOres) do mark(ok) end end
                    mark(cave.mainOre)
                end
            end
        end
    end
end)

-- MAP ore -> các WORLD nó spawn (từ spawnInfo.locations) -> biết quặng thường có ở world hiện tại không
local oreWorlds = {}
pcall(function()
    if not ores then return end
    for k, def in pairs(ores) do
        local loc = def and def.spawnInfo and def.spawnInfo.locations
        if type(loc)=="table" then
            local s={}; local any=false
            for w,_ in pairs(loc) do s[w]=true; any=true end
            if any then oreWorlds[k]=s end
        end
    end
end)

local function invCount(oreKey, variant)
    local n=0
    pcall(function()
        local r = ClientUtils and ClientUtils.getReplica()
        local inv = r and r.Data and r.Data.inventory
        n = (inv and inv[variant] and inv[variant][oreKey]) or 0
    end)
    return n
end

-- danh sách quặng CÒN THIẾU cho recipe, kèm region/layer + là ore hang hay không
local function craftNeeds()
    local out = {}
    if CONFIG.CraftTarget=="" then return out end
    local def = craftDef(CONFIG.CraftTarget, CONFIG.CraftCategory)
    local r = recipeOf(def, stageArg())
    if type(r)~="table" then return out end
    for variant, oresTbl in pairs(r) do
        if type(oresTbl)=="table" then
            for oreKey, qty in pairs(oresTbl) do
                local have = invCount(oreKey, variant)
                if have < qty then
                    local reg = oreToRegion[oreKey]
                    local ci = caveOreInfo[oreKey]
                    local isCave = (isCaveExclusive(oreKey) or (reg and reg.cave) or (ci~=nil)) and true or false
                    -- lấy được ở world hiện tại không? (có region, hoặc hang world này, hoặc spawn ở world này)
                    local hereOK = (reg~=nil) or (ci and ci.world==curWorld) or (oreWorlds[oreKey] and oreWorlds[oreKey][curWorld])
                    local otherWorld = nil
                    if not hereOK then
                        if ci and ci.world then otherWorld = ci.world
                        elseif oreWorlds[oreKey] then for w,_ in pairs(oreWorlds[oreKey]) do otherWorld = w; break end end
                    end
                    out[#out+1] = {ore=oreKey, variant=variant, need=qty-have, have=have, qty=qty,
                        region=reg and reg.region or nil, depth=reg and reg.depth or nil,
                        cave=isCave, caveName=ci and ci.cave or nil, otherWorld=otherWorld}
                end
            end
        end
    end
    -- sắp xếp: quặng world hiện tại trước (khác world farm ở đây không được) ->
    --          variant "normal" trước -> ore thường trước ore hang -> theo depth
    table.sort(out, function(a,b)
        local ao = a.otherWorld and 1 or 0
        local bo = b.otherWorld and 1 or 0
        if ao ~= bo then return ao < bo end
        local an = a.variant=="normal" and 0 or 1
        local bn = b.variant=="normal" and 0 or 1
        if an ~= bn then return an < bn end
        if a.cave ~= b.cave then return (not a.cave) end
        return (a.depth or 1e9) < (b.depth or 1e9)
    end)
    return out
end

------------------------------------------------------------------ SCAN (throttled)
local nearList, nearCount = {}, 0
local lastScan = 0
local function scanNearby()
    if not hrp then nearList={}; nearCount=0; return end
    local parts = workspace:GetPartBoundsInRadius(hrp.Position, CONFIG.ClearRadius, overlap)
    local out={}
    for _,pt in ipairs(parts) do if isValidOre(pt) then out[#out+1]=pt end end
    nearList=out; nearCount=#out
end

-- ore "đáng" rời tầng để hốt: có variant (ionized/spectral), là quặng hang, hoặc tier >= ngưỡng
local function isHighValueOre(pt)
    if not pt then return false end
    if variantOf(pt) then return true end
    if isCaveExclusive(pt.Name) then return true end
    return (tierNumOf(pt.Name) or 0) >= CONFIG.RareBreakMinTier
end
-- được phép nhắm ore hiếm này không: trong tầng thì luôn được; ngoài tầng chỉ khi bật RareBreakLayer và đủ giá trị
local function rareAllowed(pt)
    if oreInLayer(pt) then return true end
    return CONFIG.RareBreakLayer and isHighValueOre(pt)
end
local rareTarget = nil
local lastRareScan = 0
-- chọn quặng hiếm: ưu tiên GIÁ TRỊ cao nhất (variant > tier), hòa thì gần nhất
local function consider(pt, o, best, bestVal, bestDist)
    if not (isValidOre(pt) and isWanted(pt)) then return best,bestVal,bestDist end
    if not rareAllowed(pt) then return best,bestVal,bestDist end   -- khoá tầng (trừ ore hiếm giá trị cao nếu bật RareBreakLayer)
    local val = oreValue(pt)
    local d = (pt.Position - o).Magnitude
    if val > bestVal or (val == bestVal and d < bestDist) then return pt,val,d end
    return best,bestVal,bestDist
end
local function scanRare()
    if not hrp or not CONFIG.RareEnabled then rareTarget=nil; return end
    local o=hrp.Position
    local best,bestVal,bestDist = nil,-1,math.huge
    -- 1) part game tracker đánh dấu (vượt streaming, ưu tiên)
    if CONFIG.UseTrackerFeed then
        local tnow = os.clock()
        for pt,ts in pairs(trackedParts) do
            -- giữ part tracker còn tồn tại VÀ mới được đánh dấu trong 30s gần đây;
            -- cũ quá thì bỏ để không bám mãi 1 quặng đã xa/không với tới.
            if pt and pt.Parent and (type(ts)~="number" or tnow-ts < 30) then
                best,bestVal,bestDist = consider(pt,o,best,bestVal,bestDist)
            else trackedParts[pt]=nil end
        end
    end
    -- 2) quét quanh người trong tầm
    local parts = workspace:GetPartBoundsInRadius(o, CONFIG.RareScanRadius, overlap)
    for _,pt in ipairs(parts) do
        if CONFIG.PickBestNotNearest then
            best,bestVal,bestDist = consider(pt,o,best,bestVal,bestDist)
        elseif isValidOre(pt) and isWanted(pt) and rareAllowed(pt) then
            local d=(pt.Position-o).Magnitude
            if d<bestDist then best,bestDist,bestVal=pt,d,oreValue(pt) end
        end
    end
    -- STICKY: giữ mục tiêu cũ nếu còn hợp lệ & không có cái GIÁ TRỊ cao hơn hẳn
    -- -> tránh nhảy qua lại giữa các ore ngang giá trị khiến bot đổi hướng liên tục
    if rareTarget and rareTarget.Parent and isValidOre(rareTarget) and isWanted(rareTarget) and rareAllowed(rareTarget) then
        if not best or bestVal <= oreValue(rareTarget) then return end  -- không có gì tốt hơn -> giữ nguyên
    end
    rareTarget=best
end

local function nearestFrom(list)
    if not hrp then return nil end
    local best,bd=nil,math.huge; local o=hrp.Position
    for _,pt in ipairs(list) do local d=(pt.Position-o).Magnitude; if d<bd then best,bd=pt,d end end
    return best
end

-- Nghe MarkGeotracker: server gửi danh sách Part quặng khi dùng gear tracker (radar/geotracker...)
pcall(function()
    local mg = RS.Remotes:FindFirstChild("MarkGeotracker")
    if mg then
        mg.OnClientEvent:Connect(function(parts)
            if type(parts)=="table" then
                for _,pt in pairs(parts) do
                    if typeof(pt)=="Instance" and pt:IsA("BasePart") then trackedParts[pt]=os.clock() end
                end
            end
        end)
    end
    local cb = RS:FindFirstChild("ClientBindables")
    local mg2 = cb and cb:FindFirstChild("MarkGeotracker")
    if mg2 then
        mg2.Event:Connect(function(parts)
            if type(parts)=="table" then
                for _,pt in pairs(parts) do
                    if typeof(pt)=="Instance" and pt:IsA("BasePart") then trackedParts[pt]=os.clock() end
                end
            end
        end)
    end
end)

------------------------------------------------------------------ RAY + HOOK
local RAY_ON=false
local RAY_O,RAY_D,RAY_P=Vector3.zero,Vector3.new(0,-1,0),Vector3.zero
local function setRay(o,d,p) RAY_ON,RAY_O,RAY_D,RAY_P=true,o,d,p end
local function clearRay() RAY_ON=false end

local hookInstalled=false
local oldNamecall
pcall(function()
    if type(getnamecallmethod)~="function" then return end
    local function handler(self,...)
        if CONFIG.Enabled and self==SetPlayerMineRay then
            if getnamecallmethod()=="FireServer" then
                local a1=(select("#",...)>=1) and (select(1,...)) or nil
                if not a1 then return end   -- chặn lệnh dừng của game
            end
        end
        return oldNamecall(self,...)
    end
    if type(hookmetamethod)=="function" and type(newcclosure)=="function" then
        oldNamecall=hookmetamethod(game,"__namecall",newcclosure(handler)); hookInstalled=true
    elseif type(getrawmetatable)=="function" and type(setreadonly)=="function" then
        local mt=getrawmetatable(game); oldNamecall=mt.__namecall
        setreadonly(mt,false); mt.__namecall=(type(newcclosure)=="function" and newcclosure(handler)) or handler; setreadonly(mt,true)
        hookInstalled=true
    end
end)
local function directFire()
    if RAY_ON then pcall(function() SetPlayerMineRay:FireServer(true,RAY_O,RAY_D,RAY_P) end)
    else pcall(function() SetPlayerMineRay:FireServer(false) end) end
end

------------------------------------------------------------------ MOVE
local function setNoclip(on)
    if not char then return end
    for _,part in ipairs(char:GetDescendants()) do if part:IsA("BasePart") then part.CanCollide=not on end end
end
local lockedHeading
local function flatForward()
    if not hrp then return Vector3.new(0,0,-1) end   -- chống lỗi khi nhân vật đang respawn
    local lv=hrp.CFrame.LookVector*Vector3.new(1,0,1)
    if lv.Magnitude<0.1 then lv=Vector3.new(0,0,-1) end
    return lv.Unit
end
local function digDirFrom(flat)
    local vy
    if CONFIG.ManualDir then
        vy = CONFIG.DigVertical * CONFIG.VerticalStrength   -- -1..1 * độ dốc
    else
        vy = -CONFIG.DownWeight
    end
    local dir = flat*CONFIG.ForwardWeight + Vector3.new(0, vy, 0)
    if dir.Magnitude<0.05 then dir = (math.abs(vy)>0.01) and Vector3.new(0,vy,0) or flat end
    return dir.Unit
end
-- rẽ hướng ngang (độ): + = phải, - = trái
local function steerHeading(deg)
    local h = lockedHeading or flatForward()
    local a = math.rad(deg); local c,s = math.cos(a), math.sin(a)
    lockedHeading = Vector3.new(h.X*c - h.Z*s, 0, h.X*s + h.Z*c).Unit
end
-- hướng đào khi LAYER FARM: xa tầng thì chúi/ngoi tới tầng, tới nơi thì đào ngang giữ tầng
local function layerDigDir(flat)
    -- bám đúng tầng của KHOÁ hiện hành (Layer farm hoặc Craft); không có khoá -> TargetDepth
    local ld, lbandB = layerLockInfo()
    local d = ld or CONFIG.TargetDepth
    local band = math.max(2, lbandB or CONFIG.LayerThickness) * BLOCK
    local ty = yOfDepth(d)
    local dy = ty - hrp.Position.Y                 -- >0: cần ngoi lên, <0: cần xuống
    if math.abs(dy) > band then
        -- ngoài tầng: đi theo trục dọc về tầng (kèm chút ngang để không cắm 1 chỗ)
        local vy = dy > 0 and 1 or -1
        local dir = flat*0.3 + Vector3.new(0, vy, 0)*1.0
        return dir.Unit
    end
    -- trong tầng: ĐÀO NGANG tuyệt đối (không dig lên/xuống) -> không bao giờ "đào lên"
    return flat
end
local heldCF = nil
local function advance(dir, faceFlat, dt)
    if not hrp then return end
    heldCF = nil
    local newPos=hrp.Position + dir*(CONFIG.AdvanceSpeed*dt)
    local f=faceFlat or flatForward()
    hrp.CFrame=CFrame.lookAt(newPos,newPos+f)
    hrp.AssemblyLinearVelocity=Vector3.zero
end
local function flyTo(goal,dt)
    if not hrp then return end
    heldCF = nil
    local off=hrp.Position-goal; local dist=off.Magnitude
    if dist<0.5 then return end
    local step=math.min(dist,CONFIG.FlySpeed*dt)
    hrp.CFrame=CFrame.new(hrp.Position-off.Unit*step,goal); hrp.AssemblyLinearVelocity=Vector3.zero
end
-- giữ nguyên vị trí (noclip không rơi, không lao ra ngoài map)
local function holdPosition()
    if not hrp then return end
    if not heldCF then heldCF = hrp.CFrame end
    hrp.CFrame = heldCF
    hrp.AssemblyLinearVelocity = Vector3.zero
end
-- TWEEN mượt tới ngay cục ore đang đào (đích luôn là ore thật -> không bao giờ rơi ra map)
local function tweenStep(ore, dt)
    if not hrp or not ore then return end
    heldCF = nil
    local from = hrp.Position
    local toOre = from - ore.Position
    local goalPos
    if toOre.Magnitude > 0.1 then goalPos = ore.Position + toOre.Unit * CONFIG.HoverDistance
    else goalPos = ore.Position + Vector3.new(0, CONFIG.HoverDistance, 0) end
    local off = goalPos - from
    local dist = off.Magnitude
    local step = math.min(dist, math.max(CONFIG.TweenSpeed,1) * dt)
    local newPos = (dist < 0.5) and goalPos or (from + off.Unit * step)
    hrp.CFrame = CFrame.lookAt(newPos, ore.Position)   -- luôn quay mặt về ore
    hrp.AssemblyLinearVelocity = Vector3.zero
end

-- PLATFORM đỡ chân: part theo chân nhân vật để không rơi ra ngoài map
local platform = nil
local function removePlatform() if platform then platform:Destroy(); platform=nil end end
local function updatePlatform()
    if not CONFIG.Platform then removePlatform(); return end
    if not hrp then return end
    if not platform or not platform.Parent then
        platform = Instance.new("Part")
        platform.Name = "AF_SafetyPlatform"
        platform.Size = Vector3.new(22,1,22)
        platform.Anchored = true
        platform.CanCollide = true
        platform.CanQuery = false     -- không cản tia mine
        platform.CanTouch = false
        platform.Transparency = 0.55
        platform.Material = Enum.Material.Neon
        platform.Color = Color3.fromRGB(120,90,230)
        platform.Parent = workspace
    end
    platform.CFrame = CFrame.new(hrp.Position - Vector3.new(0, 3.2, 0))
end

local function equipPickaxe()
    pcall(function()
        if not humanoid or char:FindFirstChild("Pickaxe") then return end
        local bp=LP:FindFirstChild("Backpack")
        local tool=bp and (bp:FindFirstChild("Pickaxe") or bp:FindFirstChildOfClass("Tool"))
        if tool then humanoid:EquipTool(tool) end
    end)
end
local function disableGameLoop()
    pcall(function()
        for _,w in ipairs({LP:FindFirstChild("Backpack"),char}) do
            if w then for _,d in ipairs(w:GetDescendants()) do
                if d:IsA("LocalScript") and d.Name=="PickaxeClientScript" then d.Disabled=true end
            end end
        end
    end)
end

------------------------------------------------------------------ MINE helper (khóa block tới khi vỡ)
local curTarget, tSince = nil, 0
local function targetValid(t) return t and t.Parent~=nil and isValidOre(t) end
local function mineToward(targetPos, origin, reach)
    local toT = targetPos - origin
    local dir = (toT.Magnitude>0.05) and toT.Unit or Vector3.new(0,-1,0)
    local res = workspace:Raycast(origin, dir*reach, rp)
    if res and res.Instance and isValidOre(res.Instance) then
        setRay(origin,dir,res.Position); return res.Instance
    elseif toT.Magnitude<=reach then
        setRay(origin,dir,targetPos); return nil
    else
        clearRay(); return nil
    end
end

------------------------------------------------------------------ EXPLORE heading
local exploreT = 0
local function tickExplore(dt)
    if not CONFIG.Explore then return end
    exploreT = exploreT + dt
    if exploreT >= CONFIG.ExploreTurnTime then
        exploreT = 0
        local ang = math.rad((math.random()*2-1)*CONFIG.ExploreTurnDeg)
        local h = lockedHeading or flatForward()
        local cos,sin=math.cos(ang),math.sin(ang)
        lockedHeading = Vector3.new(h.X*cos - h.Z*sin, 0, h.X*sin + h.Z*cos).Unit
    end
end

------------------------------------------------------------------ AUTO SKILL + EQUIP (dùng bảng AF)
-- Tất cả lưu trong AF (1 local) để KHÔNG ngốn thêm local register của chunk chính.
-- MAP CHUẨN item -> abilityKey (lấy từ ManualAbilityClient của game). Đây là các skill "nạp đủ rồi bắn"
-- mà bình thường người chơi bấm X (cúp) hoặc F (gear tay trái). Server tự chặn nếu chưa CHARGED (trả false).
-- LƯU Ý: cybernetium_radar là Utility PASSIVE (abilities = {}) -> nó TỰ đào/đánh dấu khi trang bị, KHÔNG có skill để kích hoạt.
AF.MANUAL_ABILITIES = {
    trinity_claymore     = "trinity_lightbeam",
    plasmatic_railcannon = "big_shot",
    prism_of_chaos       = "chaotize",
    murd_error           = "limit",
    wishing_star         = "seeker",
    erodimium_bomb       = "corrosion_smoke",
    blazuine_molotov     = "molotov_toss",
    accretium_fireball   = "fireball",
    t1_terraformer       = "terraform",
    shattering_heart     = "heart_fragment",
}
AF.lastSkill = 0
-- Trạng thái sạc đến từ sự kiện ManualAbilities.UpdateAbilityInformation (server đẩy về {item = info}).
-- info thường có mined/required; trinity_claymore có freon/flaeon/poiseon; murd_error có potential/limit.
AF.abilityInfo = {}
AF.TRINITY_CAP = 12  -- GameConstants.trinityClaymoreAbilityTriggerCap
pcall(function()
    local gc = RS.Modules and RS.Modules.GameInformation and RS.Modules.GameInformation:FindFirstChild("GameConstants")
    if gc then local ok,c = pcall(require, gc); if ok and type(c)=="table" and c.trinityClaymoreAbilityTriggerCap then AF.TRINITY_CAP = c.trinityClaymoreAbilityTriggerCap end end
end)
pcall(function()
    local ma = RS.Remotes:FindFirstChild("ManualAbilities")
    local upd = ma and ma:FindFirstChild("UpdateAbilityInformation")
    if upd then
        upd.OnClientEvent:Connect(function(tbl)
            if type(tbl)=="table" then for item,info in pairs(tbl) do AF.abilityInfo[item]=info end end
        end)
    end
end)
-- true khi skill ĐÃ SẠC ĐẦY (dựa trên info mới nhất). Chưa có info -> coi như chưa đầy (đợi, không bắn).
function AF.isCharged(item, info)
    if type(info) ~= "table" then return false end
    if item == "trinity_claymore" then
        local cap = AF.TRINITY_CAP
        return (info.freon or 0) >= cap and (info.flaeon or 0) >= cap and (info.poiseon or 0) >= cap
    elseif item == "murd_error" then
        return info.limit and info.potential and (info.potential / info.limit) >= 1
    elseif item == "prism_of_chaos" then
        if info.chaotize_active then return false end          -- đang kích hoạt -> chưa cần bắn lại
        return info.required ~= nil and (info.mined or 0) >= info.required
    else
        return info.required ~= nil and (info.mined or 0) >= info.required  -- mined/required (wishing_star, plasmatic_railcannon, bomb...)
    end
end
function AF.fireManual(itemKey)
    if not itemKey then return end
    local ab = AF.MANUAL_ABILITIES[itemKey]
    if not ab then return end                                   -- guiding_light/vortaxe/crystallized: bỏ qua (không có tín hiệu sạc đầy)
    if not AF.isCharged(itemKey, AF.abilityInfo[itemKey]) then return end  -- CHƯA đầy -> đợi, KHÔNG spam
    if AF.fireAbility(itemKey, ab) then
        AF.abilityInfo[itemKey] = nil                           -- đã bắn xong -> xoá, đợi lần sạc mới
    end
end
function AF.autoSkillTick()
    if not CONFIG.AutoPickaxeSkill then return end
    AF.fireManual(getPickaxeId())   -- skill của CÚP đang cầm (vd prism_of_chaos -> chaotize)
    local lh; pcall(function()
        lh = GameInformation and GameInformation.equippedGears and GameInformation.equippedGears.left_hand
    end)
    AF.fireManual(lh)               -- skill GEAR TAY TRÁI đang đeo (vd wishing_star -> seeker)
end
-- Equip qua Remotes.EquipItem:InvokeServer("Gear"/"Pickaxe", key, [stage]).
function AF.getEquipItem()
    if not AF.EquipItem then AF.EquipItem = RS.Remotes:FindFirstChild("EquipItem") end
    return AF.EquipItem
end
-- danh sách gear (kèm tay) + pickaxe để UI chọn
AF.gearList, AF.pickaxeListAll = {}, {}
pcall(function()
    for key,def in pairs((GameInformation and GameInformation.gears) or {}) do
        if type(def)=="table" then
            local hand
            if type(def.gearDescriptors)=="table" then
                for _,d in ipairs(def.gearDescriptors) do
                    if d=="Right Hand" or d=="Left Hand" or d=="Utility" then hand=d; break end
                end
            end
            AF.gearList[#AF.gearList+1] = {key=key, name=def.name or key, hand=hand or "?"}
        end
    end
    table.sort(AF.gearList, function(a,b) return (a.name or "")<(b.name or "") end)
    for key,def in pairs((GameInformation and GameInformation.pickaxes) or {}) do
        if type(def)=="table" then AF.pickaxeListAll[#AF.pickaxeListAll+1] = {key=key, name=def.name or key} end
    end
    table.sort(AF.pickaxeListAll, function(a,b) return (a.name or "")<(b.name or "") end)
end)
function AF.gearEquippedNow(key)
    local v; pcall(function()
        local r = ClientUtils and ClientUtils.getReplica and ClientUtils.getReplica()
        v = r and r.Data and r.Data.equippedGears and r.Data.equippedGears[key]
    end); return v==true
end
function AF.equippedPickaxeNow()
    local v; pcall(function()
        local r = ClientUtils and ClientUtils.getReplica and ClientUtils.getReplica()
        v = r and r.Data and r.Data.equippedPickaxe
    end); return v
end
function AF.doEquipGear(key)
    if not key or key=="" then return end
    if AF.gearEquippedNow(key) then return end        -- đã đeo rồi -> bỏ qua (không spam)
    local er = AF.getEquipItem(); if not er then return end
    pcall(function() er:InvokeServer("Gear", key) end)
end
function AF.doEquipPickaxe(key, stage)
    if not key or key=="" then return end
    if AF.equippedPickaxeNow()==key then return end
    local er = AF.getEquipItem(); if not er then return end
    pcall(function() er:InvokeServer("Pickaxe", key, stage) end)
end
function AF.autoEquipTick()
    if not CONFIG.AutoEquip then return end
    AF.doEquipGear(CONFIG.EquipRightHand)
    AF.doEquipGear(CONFIG.EquipLeftHand)
    AF.doEquipGear(CONFIG.EquipUtility)
    AF.doEquipPickaxe(CONFIG.EquipPickaxeKey, CONFIG.EquipPickaxeStage)
end

------------------------------------------------------------------ MAIN LOOP
local statusLabel
local running, conn = false, nil
local STATS = {blocks=0, rares=0, start=os.clock(), log={}}
local minedWatch, lastRareWatch = nil, nil
local function setStatus(s) if statusLabel then statusLabel.Text=s end end

-- anchor (chỗ đang farm) + trạng thái reset
local anchorPos = nil
local anchorT = 0
local pendingReturn = false
local tpCooldown = 0   -- chờ server TP xong sau khi bấm board
local caveTarget = nil
local lastCaveScan = 0

local function loopBody(dt)
    if not CONFIG.Enabled then clearRay(); return end
    if not char or not hrp or not hrp.Parent then refreshChar(); clearRay(); return end
    local now=os.clock()
    -- đếm (ước tính): block/ore hiếm "đã phá" = part mục tiêu biến mất
    if minedWatch and not minedWatch.Parent then STATS.blocks=STATS.blocks+1; minedWatch=nil end
    if lastRareWatch and not lastRareWatch.Parent then STATS.rares=STATS.rares+1; lastRareWatch=nil end
    minedWatch = curTarget
    if CONFIG.RareEnabled and targetValid(rareTarget) then
        if lastRareWatch ~= rareTarget then
            local nm = (ores and ores[rareTarget.Name] and ores[rareTarget.Name].name) or rareTarget.Name
            local v = variantOf(rareTarget); if v then nm = v:upper().." "..nm end
            table.insert(STATS.log, 1, nm)
            for i=#STATS.log,9,-1 do STATS.log[i]=nil end   -- giữ 8 dòng gần nhất
        end
        lastRareWatch = rareTarget
    end
    updatePlatform()   -- platform đỡ chân theo nhân vật (chống rơi)
    if now-lastRefresh>1 then lastRefresh=now; curPick=getPickaxeId() or curPick; cachedReach=getReach(); buildFilters() end

    local reach=cachedReach
    local origin=(head or hrp).Position

    -- đang chờ server teleport (sau khi bấm board): tạm dừng đào, bật lại va chạm để không rơi
    if now < tpCooldown then clearRay(); setNoclip(false); setStatus("🧭 Đang teleport..."); return end

    ---------------------------------------------------- MINE RESET
    local st = mineState()
    if st == "Regenerating" then
        -- mine đang reset: tắt noclip để game TP & đứng bình thường (không rơi)
        clearRay(); setNoclip(false)
        if CONFIG.ReturnAfterReset then pendingReturn = true end
        setStatus("♻ Mine đang reset... chờ regenerate")
        return
    end
    -- đã Active lại mà đang chờ quay lại chỗ cũ
    if pendingReturn and CONFIG.ReturnAfterReset then
        -- ưu tiên dùng Teleport Board của game: "Back to pre-reset location"
        if CONFIG.UseBoard and GenerateTP then
            boardTP("Prev")
            pendingReturn = false; tpCooldown = now + 1.5
            setStatus("↩ Board: Back to pre-reset location")
            return
        end
        if not anchorPos then pendingReturn = false else
        local dest = CONFIG.LayerFarm and Vector3.new(anchorPos.X, yOfDepth(CONFIG.TargetDepth), anchorPos.Z) or anchorPos
        if CONFIG.InstantReturn then
            if CONFIG.Noclip then setNoclip(true) end
            hrp.CFrame = CFrame.new(dest); hrp.AssemblyLinearVelocity = Vector3.zero
            pendingReturn = false
            setStatus("↩ Đã quay lại chỗ cũ, tiếp tục farm")
            directFire(); return
        else
            local toA = dest - hrp.Position
            if toA.Magnitude > 10 then
                if CONFIG.Noclip then setNoclip(true) end
                local flat = Vector3.new(toA.X,0,toA.Z); flat=(flat.Magnitude>0.1) and flat.Unit or flatForward()
                advance(toA.Unit, flat, dt)
                mineToward(dest, origin, reach)
                setStatus(("↩ Đang quay lại chỗ cũ... (%dm)"):format(math.floor(toA.Magnitude)))
                directFire(); return
            else
                pendingReturn = false
            end
        end
        end
    end
    -- lưu anchor định kỳ khi đang farm bình thường
    if now - anchorT > 1 then anchorT = now; anchorPos = hrp.Position end

    -- quét quặng hiếm (giãn cách)
    if CONFIG.RareEnabled and (now-lastRareScan>CONFIG.RareScanInterval) then lastRareScan=now; scanRare() end

    -- tìm hang (giãn cách) khi bật săn hang
    if CONFIG.CaveHunt and (now-lastCaveScan>CONFIG.CaveScanInterval) then
        lastCaveScan=now
        if insideCaveWorld(hrp.Position) then caveTarget=nil else caveTarget=findNearestCave(hrp.Position) end
    end

    -- đuổi ore hiếm khi còn mục tiêu hợp lệ. (Việc lọc theo tầng đã làm ở scanRare + sticky,
    --  KHÔNG kiểm tra lại mỗi frame để tránh bật/tắt liên tục gây đổi hướng qua lại.)
    local chasingRare = CONFIG.RareEnabled and targetValid(rareTarget)
    if CONFIG.Noclip and (chasingRare or CONFIG.MoveMode=="DigForward" or CONFIG.MoveMode=="Fly") then setNoclip(true) end

    ---------------------------------------------------- KHOÁ TẦNG: vượt quá -> SNAP về ngay
    -- (đang đuổi ore hiếm HỢP LỆ trong dải thì tạm bỏ qua snap)
    local lockD, lockBandB = layerLockInfo()
    if lockD and not chasingRare then
        local lockY = yOfDepth(lockD)
        local band = math.max(2, lockBandB) * BLOCK
        local off = hrp.Position.Y - lockY
        if math.abs(off) > band then
            -- VƯỢT TẦNG -> kéo Y vào SÂU trong tầng (nửa băng) để không bị snap lại liên tục
            local newY = (off > 0) and (lockY + band*0.5) or (lockY - band*0.5)
            local cf = hrp.CFrame
            hrp.CFrame = cf - Vector3.new(0, cf.Position.Y - newY, 0)
            hrp.AssemblyLinearVelocity = Vector3.zero
            origin = (head or hrp).Position   -- QUAN TRỌNG: cập nhật lại điểm bắn tia sau khi dời người
            setStatus(("⚠ Vượt tầng -> kéo về %dm"):format(depthOfY(newY)))
        end
    end

    ---------------------------------------------------- ƯU TIÊN QUẶNG HIẾM
    if chasingRare then
        local dist = (rareTarget.Position - hrp.Position).Magnitude
        if CONFIG.MoveMode=="Walk" then
            if humanoid then humanoid:MoveTo(rareTarget.Position) end
        else
            tweenStep(rareTarget, dt)   -- tween mượt tới đúng quặng hiếm
        end
        local hit = mineToward(rareTarget.Position, origin, reach)
        if hit and hit~=rareTarget then curTarget=hit end
        local vr = variantOf(rareTarget)
        setStatus(("%s %s (%s%dm)"):format(
            vr and ("✨"..vr:upper()) or "💎",
            (ores and ores[rareTarget.Name] and ores[rareTarget.Name].name) or rareTarget.Name,
            (TIERNAME[tierNumOf(rareTarget.Name)] or "?")..", ", math.floor(dist)))
        directFire(); return
    end

    ---------------------------------------------------- CÁC CHẾ ĐỘ
    if CONFIG.MoveMode=="DigForward" then
        -- hướng đào = heading (rẽ trái/phải) + dọc (lên/ngang/xuống) hoặc giữ tầng
        if CONFIG.Explore and not CONFIG.ManualDir then tickExplore(dt) end
        if not lockedHeading then lockedHeading = flatForward() end
        local flat = (CONFIG.ManualDir or CONFIG.LockHeading) and lockedHeading or flatForward()
        -- có KHOÁ tầng (Layer farm hoặc Craft) -> đào giữ tầng liên tục; không thì đào theo hướng chỉnh tay
        local dd = (CONFIG.LayerFarm or layerLockInfo()) and layerDigDir(flat) or digDirFrom(flat)
        local caving = false
        local blockedVoid = false
        -- SĂN HANG: nếu chưa ở trong hang và có vùng hang gần -> lái hướng đào tới đó
        if CONFIG.CaveHunt and caveTarget then
            local toCave = caveTarget - hrp.Position
            if toCave.Magnitude > 3 then
                dd = toCave.Unit
                flat = Vector3.new(toCave.X,0,toCave.Z); flat=(flat.Magnitude>0.1) and flat.Unit or flatForward()
                caving = true
            end
        end

        local hit = workspace:Raycast(origin, dd*reach, rp)
        local hdeg = math.floor(math.deg(math.atan2(flat.X, -flat.Z)))
        local vtxt = caving and " 🕳đi hang" or (CONFIG.DigVertical>0 and " ⬆lên" or (CONFIG.DigVertical<0 and " ⬇xuống" or ""))
        if hit and hit.Instance and isValidOre(hit.Instance) then
            tweenStep(hit.Instance, dt)                 -- tween mượt tới block đang đào theo hướng
            if hit.Instance ~= curTarget then curTarget = hit.Instance; tSince = now end
            setRay(origin, dd, hit.Position)
            if now - tSince > CONFIG.TargetTimeout then
                blacklist[hit.Instance] = now + CONFIG.BlacklistCooldown; curTarget = nil
            end
        else
            -- không có block hợp lệ ngay trước. Chống lao ra ngoài map/void (CONFIG.MaxGap):
            --  - Đang đi hang: cứ tiến tới hang (bay qua khoảng trống là bình thường).
            --  - Bình thường: chỉ tiến nếu CÒN đá trong tầm phía trước; trống rỗng thì GIỮ CHỖ.
            curTarget = nil; clearRay()
            if caving then
                advance(dd, flat, dt)
            else
                local gap = workspace:Raycast(origin, dd*math.max(reach, CONFIG.MaxGap), rp)
                if gap and gap.Instance then advance(dd, flat, dt)
                else holdPosition(); blockedVoid = true end
            end
        end
        local voidtxt = blockedVoid and " ⛔trống-giữ chỗ" or ""
        if CONFIG.LayerFarm then setStatus(("🧱 Layer %dm/%dm  hướng %d°%s"):format(depthOfY(hrp.Position.Y), CONFIG.TargetDepth, hdeg, voidtxt))
        else setStatus(("➡ Đào hướng %d°%s%s  (depth %dm)"):format(hdeg, vtxt, voidtxt, depthOfY(hrp.Position.Y))) end

    elseif CONFIG.MoveMode=="Fly" or CONFIG.MoveMode=="Walk" then
        if now-lastScan>CONFIG.ScanInterval then lastScan=now; scanNearby() end
        if not targetValid(curTarget) then curTarget=nearestFrom(nearList); tSince=now end
        if curTarget then
            if CONFIG.MoveMode=="Fly" then tweenStep(curTarget, dt)
            elseif humanoid then local toC=hrp.Position-curTarget.Position; if toC.Magnitude<0.1 then toC=Vector3.new(0,1,0) end; local hover=curTarget.Position+toC.Unit*CONFIG.HoverDistance; humanoid:MoveTo(Vector3.new(hover.X,hrp.Position.Y,hover.Z)) end
            local hit=mineToward(curTarget.Position,origin,reach)
            if hit and hit~=curTarget then curTarget=hit; tSince=now end
            if now-tSince>CONFIG.TargetTimeout then blacklist[curTarget]=now+CONFIG.BlacklistCooldown; curTarget=nil end
            setStatus(("⛏ Đào: %s"):format(curTarget and ((ores and ores[curTarget.Name] and ores[curTarget.Name].name) or curTarget.Name) or "?"))
        else
            clearRay()
            if CONFIG.MoveMode=="Fly" then holdPosition() end   -- Fly + noclip mà hết mục tiêu -> giữ chỗ, không rơi
            setStatus("🔎 Không thấy quặng gần...")
        end

    else -- Off
        if now-lastScan>CONFIG.ScanInterval then lastScan=now; scanNearby() end
        if not targetValid(curTarget) then curTarget=nearestFrom(nearList); tSince=now end
        if curTarget then
            local hit=mineToward(curTarget.Position,origin,reach)
            if hit and hit~=curTarget then curTarget=hit; tSince=now end
            if now-tSince>CONFIG.TargetTimeout then blacklist[curTarget]=now+CONFIG.BlacklistCooldown; curTarget=nil end
            setStatus(("⛏ Đào tại chỗ: %d viên quanh"):format(nearCount))
        else clearRay(); setStatus("🔎 Hết quặng trong tầm (Off)") end
    end

    directFire()
end
-- bọc loop trong pcall: 1 frame lỗi không làm crash cả bot, và HIỆN lỗi lên UI để dễ báo
local function loop(dt)
    local ok, err = pcall(loopBody, dt)
    if not ok then
        clearRay()
        if setStatus then setStatus("⚠ Lỗi: "..tostring(err)) end
    end
end

------------------------------------------------------------------ START/STOP
local updateToggleBtn
local refreshQueue   -- forward: cập nhật hiển thị hàng đợi (dùng chung giữa phần tìm item & phần hàng đợi)
local function start()
    if running then return end
    running=true; curTarget=nil; rareTarget=nil; blacklist={}
    STATS.blocks=0; STATS.rares=0; STATS.start=os.clock(); minedWatch=nil; lastRareWatch=nil
    curPick=getPickaxeId() or curPick; cachedReach=getReach(); lastRefresh=os.clock()
    buildFilters(); if hrp then lockedHeading=flatForward() end; exploreT=0
    equipPickaxe()
    if not hookInstalled then task.delay(0.3,disableGameLoop) end
    -- TP tới tầng đã chọn trước khi farm (nếu bật)
    if CONFIG.TPToLayerOnStart and CONFIG.UseBoard and GenerateTP and CONFIG.TPLayer~="" then
        boardTP(CONFIG.TPLayer); tpCooldown=os.clock()+1.5
    end
    conn=RunService.RenderStepped:Connect(loop)
    -- vòng AUTO SKILL (InvokeServer yield -> chạy thread riêng, không để trong render loop)
    task.spawn(function()
        while running do
            local now = os.clock()
            if now - AF.lastSkill >= math.max(0.3, CONFIG.SkillInterval or 1.5) then
                AF.lastSkill = now
                if CONFIG.AutoPickaxeSkill then pcall(AF.autoSkillTick) end
                if CONFIG.AutoEquip then pcall(AF.autoEquipTick) end
            end
            task.wait(0.25)
        end
    end)
    -- vòng craft + ĐỊNH TUYẾN LAYER chạy riêng (InvokeServer/TP yield -> không để trong render loop)
    local routedOre = nil
    local worldTpCooldown = 0
    CONFIG._savedCaveHunt = CONFIG.CaveHunt   -- nhớ cài đặt CaveHunt thủ công để trả lại sau
    local function restoreCaveHunt()
        if CONFIG._savedCaveHunt ~= nil then CONFIG.CaveHunt = CONFIG._savedCaveHunt end
    end
    task.spawn(function()
        while running do
            craftLockDepth = nil; craftLockRegion = nil
            -- ===== HÀNG ĐỢI (kaitun): tự đặt mục tiêu = món đầu hàng đợi, xong thì sang món kế =====
            if CONFIG.QueueActive then
                CONFIG.AutoCraft = true; CONFIG.CraftAutoRoute = true   -- queue cần 2 cái này
                local q = CONFIG.CraftQueue
                if #q == 0 then
                    CONFIG.QueueActive = false; pcall(clearCraftTarget)
                    setStatus("🎉 Hàng đợi craft XONG!")
                else
                    local cur = q[1]
                    if CONFIG.CraftTarget ~= cur.key or CONFIG.CraftCategory ~= cur.cat then
                        applyCraftTarget(cur.key, cur.cat, cur.stage)
                    end
                    if craftState() == "Already Crafted" then
                        table.remove(q, 1); routedOre = nil   -- craft xong -> bỏ, sang món kế
                    end
                end
            end
            if CONFIG.CraftTarget~="" and CONFIG.CraftAutoRoute then
                local needs = craftNeeds()
                if #needs == 0 then
                    -- đủ hết nguyên liệu -> craft nếu bật, trả lại CaveHunt thủ công
                    if CONFIG.AutoCraft and craftState()=="Can Craft" then doCraft() end
                    routedOre = nil
                    restoreCaveHunt()
                else
                    -- chọn quặng cần đầu tiên CÙNG WORLD (quặng khác world farm ở đây không ra)
                    local t = nil
                    for _,nd in ipairs(needs) do if not nd.otherWorld then t = nd; break end end
                    if not t then
                        -- chỉ còn quặng ở WORLD khác
                        restoreCaveHunt(); routedOre = nil
                        local w = needs[1] and needs[1].otherWorld
                        if w and CONFIG.QueueActive and CONFIG.AutoChangeWorld and os.clock() > (worldTpCooldown or 0) then
                            worldTpCooldown = os.clock() + 20   -- tránh spam nếu không vào được world (thiếu điều kiện)
                            setStatus("🌍 Đổi sang world '"..tostring(w).."' để farm tiếp...")
                            task.wait(1)
                            if not changeWorld(w) then setStatus("⚠ Không đổi được world '"..tostring(w).."' (thiếu điều kiện?) - bỏ qua") end
                        elseif w and CONFIG.QueueActive and not CONFIG.AutoChangeWorld then
                            setStatus("⚠ Cần quặng ở world '"..tostring(w).."' - bật 'Tự đổi world' hoặc tự qua đó")
                        end
                    else
                        -- quặng hang cùng world -> bật CaveHunt để chui hang; quặng thường -> TP tới layer + KHOÁ tầng
                        CONFIG.CaveHunt = t.cave and true or (CONFIG._savedCaveHunt == true)
                        if (not t.cave) and t.depth then craftLockDepth = t.depth; craftLockRegion = t.region end  -- khoá đúng tầng/region quặng này
                        if routedOre ~= t.ore then
                            routedOre = t.ore
                            if t.region and CONFIG.UseBoard and GenerateTP then
                                boardTP(t.region); tpCooldown = os.clock() + 1.6
                            end
                        end
                    end
                end
            elseif CONFIG.CraftTarget~="" and not CONFIG.CraftAutoRoute then
                -- không auto-route: vẫn craft khi đủ, nhưng không tự đổi layer / không ép CaveHunt
                local nd = craftNeeds()
                if #nd==0 and CONFIG.AutoCraft and craftState()=="Can Craft" then doCraft() end
            end
            task.wait(3)
        end
        restoreCaveHunt()
    end)
end
local function stopRun()
    if conn then conn:Disconnect(); conn=nil end
    running=false; clearRay(); setNoclip(false); removePlatform()
    craftLockDepth = nil; craftLockRegion = nil
    if CONFIG._savedCaveHunt ~= nil then CONFIG.CaveHunt = CONFIG._savedCaveHunt; CONFIG._savedCaveHunt = nil end
    if not hookInstalled then pcall(function() SetPlayerMineRay:FireServer(false) end) end
end
local function setEnabled(on)
    CONFIG.Enabled=on
    if on then start() else stopRun(); setStatus("⏸ OFF") end
    if updateToggleBtn then updateToggleBtn() end
end
local refreshDirUI
UIS.InputBegan:Connect(function(i,g)
    if g then return end
    local k = i.KeyCode
    if k==CONFIG.ToggleKey then setEnabled(not CONFIG.Enabled); return end
    if not CONFIG.ManualDir then return end
    if k==Enum.KeyCode.J then steerHeading(-CONFIG.TurnStep)
    elseif k==Enum.KeyCode.L then steerHeading(CONFIG.TurnStep)
    elseif k==Enum.KeyCode.I then CONFIG.DigVertical=1
    elseif k==Enum.KeyCode.K then CONFIG.DigVertical=-1
    elseif k==Enum.KeyCode.U then CONFIG.DigVertical=0
    else return end
    if refreshDirUI then refreshDirUI() end
end)
if CONFIG.AntiAFK then pcall(function() LP.Idled:Connect(function() VirtualUser:CaptureController(); VirtualUser:ClickButton2(Vector2.new()) end) end) end

------------------------------------------------------------------ ============ UI ============
local COL = {
    bg=Color3.fromRGB(16,16,22), panel=Color3.fromRGB(26,26,34), panel2=Color3.fromRGB(38,38,50),
    acc=Color3.fromRGB(138,110,255), acc2=Color3.fromRGB(96,200,255),
    on=Color3.fromRGB(64,200,130), off=Color3.fromRGB(150,64,74),
    txt=Color3.fromRGB(238,238,245), sub=Color3.fromRGB(150,150,170),
    track=Color3.fromRGB(52,52,66),
}
local function gradient(o,c1,c2,rot)
    local g=Instance.new("UIGradient"); g.Color=ColorSequence.new(c1,c2); g.Rotation=rot or 0; g.Parent=o; return g
end
local function fmt(n) n=tonumber(n) or 0; local s=tostring(math.floor(n)); local out=s:reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,",""); return out end
local function corner(o,r) local c=Instance.new("UICorner"); c.CornerRadius=UDim.new(0,r or 8); c.Parent=o; return c end
local function pad(o,n) local p=Instance.new("UIPadding"); p.PaddingLeft=UDim.new(0,n); p.PaddingRight=UDim.new(0,n); p.PaddingTop=UDim.new(0,n); p.PaddingBottom=UDim.new(0,n); p.Parent=o; return p end

local gui=Instance.new("ScreenGui")
gui.Name="AutoFarmUI"; gui.ResetOnSpawn=false; gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
gui.Parent=(gethui and gethui()) or (function() local ok,c=pcall(function() return game:GetService("CoreGui") end); return ok and c end)() or LP:WaitForChild("PlayerGui")

local bubble
local win=Instance.new("Frame")
win.Size=UDim2.fromOffset(378,524); win.Position=UDim2.fromScale(0.78,0.12)
win.BackgroundColor3=COL.bg; win.BorderSizePixel=0; win.Active=true; win.Draggable=true; win.Parent=gui
corner(win,12)
local stroke=Instance.new("UIStroke"); stroke.Color=COL.acc; stroke.Thickness=1.4; stroke.Transparency=0.4; stroke.Parent=win

local minBtn, hudL   -- forward: dùng ở minimize & HUD updater
do  -- ====== header + status + HUD (gói lại để tiết kiệm register) ======
-- header (gradient)
local header=Instance.new("Frame"); header.Size=UDim2.new(1,0,0,44); header.BackgroundColor3=COL.panel; header.BorderSizePixel=0; header.Parent=win
corner(header,12); gradient(header, COL.acc, COL.acc2, 20)
local htitle=Instance.new("TextLabel"); htitle.BackgroundTransparency=1; htitle.Size=UDim2.new(1,-96,1,0); htitle.Position=UDim2.fromOffset(14,0)
htitle.Font=Enum.Font.GothamBlack; htitle.TextSize=16; htitle.TextColor3=Color3.fromRGB(255,255,255); htitle.TextXAlignment=Enum.TextXAlignment.Left
htitle.Text="AUTO FARM ⛏"; htitle.ZIndex=3; htitle.Parent=header
minBtn=Instance.new("TextButton"); minBtn.Size=UDim2.fromOffset(28,28); minBtn.Position=UDim2.new(1,-68,0,8)
minBtn.BackgroundColor3=Color3.fromRGB(255,255,255); minBtn.BackgroundTransparency=0.75; minBtn.Text="—"; minBtn.TextColor3=COL.txt; minBtn.Font=Enum.Font.GothamBold; minBtn.TextSize=16; minBtn.ZIndex=3; minBtn.Parent=header; corner(minBtn,8)
local closeBtn=Instance.new("TextButton"); closeBtn.Size=UDim2.fromOffset(28,28); closeBtn.Position=UDim2.new(1,-36,0,8)
closeBtn.BackgroundColor3=Color3.fromRGB(255,255,255); closeBtn.BackgroundTransparency=0.75; closeBtn.Text="✕"; closeBtn.TextColor3=COL.txt; closeBtn.Font=Enum.Font.GothamBold; closeBtn.TextSize=13; closeBtn.ZIndex=3; closeBtn.Parent=header; corner(closeBtn,8)
closeBtn.MouseButton1Click:Connect(function() pcall(stopRun); gui:Destroy() end)

-- master toggle button
local master=Instance.new("TextButton"); master.Size=UDim2.new(1,-24,0,36); master.Position=UDim2.fromOffset(12,52)
master.BackgroundColor3=COL.off; master.Text="BẬT  ["..CONFIG.ToggleKey.Name.."]"; master.TextColor3=COL.txt; master.Font=Enum.Font.GothamBold; master.TextSize=14; master.Parent=win; corner(master,9)
local mstroke=Instance.new("UIStroke"); mstroke.Thickness=1.2; mstroke.Transparency=0.5; mstroke.Color=COL.on; mstroke.Parent=master
updateToggleBtn=function()
    master.Text=(CONFIG.Enabled and "⏹ TẮT  [" or "▶ BẬT  [")..CONFIG.ToggleKey.Name.."]"
    master.BackgroundColor3=CONFIG.Enabled and COL.on or COL.off
    mstroke.Color=CONFIG.Enabled and COL.on or COL.off
end
master.MouseButton1Click:Connect(function() setEnabled(not CONFIG.Enabled) end)

-- status
statusLabel=Instance.new("TextLabel"); statusLabel.Size=UDim2.new(1,-24,0,18); statusLabel.Position=UDim2.fromOffset(12,92)
statusLabel.BackgroundTransparency=1; statusLabel.Font=Enum.Font.GothamMedium; statusLabel.TextSize=12; statusLabel.TextColor3=COL.sub
statusLabel.TextXAlignment=Enum.TextXAlignment.Left; statusLabel.TextTruncate=Enum.TextTruncate.AtEnd; statusLabel.Text=(hookInstalled and "⏸ OFF (hook ✓)" or "⏸ OFF (no hook)"); statusLabel.Parent=win

-- HUD strip (thống kê nhanh)
local hud=Instance.new("Frame"); hud.Size=UDim2.new(1,-24,0,34); hud.Position=UDim2.fromOffset(12,112); hud.BackgroundColor3=COL.panel; hud.BorderSizePixel=0; hud.Parent=win; corner(hud,8)
hudL=Instance.new("TextLabel"); hudL.BackgroundTransparency=1; hudL.Size=UDim2.new(1,-16,1,0); hudL.Position=UDim2.fromOffset(10,0); hudL.Font=Enum.Font.Gotham; hudL.TextSize=11; hudL.TextColor3=COL.sub; hudL.TextXAlignment=Enum.TextXAlignment.Left; hudL.RichText=true; hudL.Text="⏱ 0s   ⛏ ~0   💎 ~0"; hudL.Parent=hud

end  -- ====== hết header block ======

-- tab bar
local tabbar=Instance.new("Frame"); tabbar.Size=UDim2.new(1,-24,0,30); tabbar.Position=UDim2.fromOffset(12,154); tabbar.BackgroundTransparency=1; tabbar.Parent=win
local tl=Instance.new("UIListLayout"); tl.FillDirection=Enum.FillDirection.Horizontal; tl.Padding=UDim.new(0,4); tl.Parent=tabbar

-- content holder
local body=Instance.new("Frame"); body.Size=UDim2.new(1,-24,1,-196); body.Position=UDim2.fromOffset(12,190); body.BackgroundTransparency=1; body.Parent=win

local pages={}; local tabBtns={}
local function makeTab(name)
    local b=Instance.new("TextButton"); b.Size=UDim2.fromOffset(55,30); b.BackgroundColor3=COL.panel; b.Text=name
    b.TextColor3=COL.sub; b.Font=Enum.Font.GothamBold; b.TextSize=10; b.BorderSizePixel=0; b.Parent=tabbar; corner(b,8)
    local page=Instance.new("ScrollingFrame"); page.Size=UDim2.new(1,0,1,0); page.BackgroundTransparency=1; page.BorderSizePixel=0
    page.ScrollBarThickness=4; page.ScrollBarImageColor3=COL.acc; page.Visible=false; page.Parent=body
    page.CanvasSize=UDim2.new(0,0,0,0); page.AutomaticCanvasSize=Enum.AutomaticSize.Y
    local ll=Instance.new("UIListLayout"); ll.Padding=UDim.new(0,8); ll.Parent=page
    pages[name]=page; tabBtns[name]=b
    b.MouseButton1Click:Connect(function()
        for nm,pg in pairs(pages) do pg.Visible=(nm==name) end
        for nm,bt in pairs(tabBtns) do bt.TextColor3=(nm==name) and Color3.fromRGB(255,255,255) or COL.sub; bt.BackgroundColor3=(nm==name) and COL.acc or COL.panel end
    end)
    return page
end

-- UI widgets
local function row(parent,h) local f=Instance.new("Frame"); f.Size=UDim2.new(1,0,0,h or 30); f.BackgroundColor3=COL.panel; f.BorderSizePixel=0; f.Parent=parent; corner(f,7); return f end
local function label(parent,txt,sz,col) local l=Instance.new("TextLabel"); l.BackgroundTransparency=1; l.Size=UDim2.new(1,-16,1,0); l.Position=UDim2.fromOffset(10,0); l.Font=Enum.Font.GothamMedium; l.TextSize=sz or 13; l.TextColor3=col or COL.txt; l.TextXAlignment=Enum.TextXAlignment.Left; l.Text=txt; l.Parent=parent; return l end

local function addToggle(parent,txt,key,cb)
    local f=row(parent,34); local lb=label(f,txt); lb.Size=UDim2.new(1,-70,1,0)
    local sw=Instance.new("TextButton"); sw.Size=UDim2.fromOffset(44,22); sw.Position=UDim2.new(1,-52,0.5,-11); sw.AutoButtonColor=false; sw.Text=""; sw.BorderSizePixel=0; sw.Parent=f; corner(sw,11)
    local knob=Instance.new("Frame"); knob.Size=UDim2.fromOffset(16,16); knob.BackgroundColor3=Color3.fromRGB(255,255,255); knob.BorderSizePixel=0; knob.Parent=sw; corner(knob,8)
    local function render()
        local v=CONFIG[key]
        sw.BackgroundColor3=v and COL.on or COL.track
        knob.Position=v and UDim2.new(1,-19,0.5,-8) or UDim2.new(0,3,0.5,-8)
    end
    render()
    sw.MouseButton1Click:Connect(function() CONFIG[key]=not CONFIG[key]; render(); if cb then cb(CONFIG[key]) end end)
    return f
end

local function addSlider(parent,txt,key,mn,mx,step,fmt)
    local f=row(parent,46)
    local lab=label(f,txt); lab.Size=UDim2.new(1,-16,0,22)
    local val=Instance.new("TextLabel"); val.BackgroundTransparency=1; val.Size=UDim2.new(0,120,0,22); val.Position=UDim2.new(1,-128,0,0); val.Font=Enum.Font.GothamBold; val.TextSize=12; val.TextColor3=COL.acc; val.TextXAlignment=Enum.TextXAlignment.Right; val.Parent=f
    local bar=Instance.new("Frame"); bar.Size=UDim2.new(1,-20,0,6); bar.Position=UDim2.fromOffset(10,30); bar.BackgroundColor3=COL.panel2; bar.BorderSizePixel=0; bar.Parent=f; corner(bar,3)
    local fill=Instance.new("Frame"); fill.BackgroundColor3=COL.acc; fill.BorderSizePixel=0; fill.Parent=bar; corner(fill,3)
    local function setFrac(fr) fr=math.clamp(fr,0,1); local v=mn+(mx-mn)*fr; if step then v=math.floor(v/step+0.5)*step end; CONFIG[key]=v; fill.Size=UDim2.new((v-mn)/(mx-mn),0,1,0); val.Text=(fmt and fmt(v)) or tostring(v) end
    setFrac((CONFIG[key]-mn)/(mx-mn))
    local dragging=false
    local function upd(x) local fr=(x-bar.AbsolutePosition.X)/bar.AbsoluteSize.X; setFrac(fr) end
    bar.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then dragging=true; upd(i.Position.X) end end)
    UIS.InputChanged:Connect(function(i) if dragging and (i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch) then upd(i.Position.X) end end)
    UIS.InputEnded:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then dragging=false end end)
    return f
end

local function addDropdownMode(parent)
    local f=row(parent,32); label(f,"Chế độ di chuyển")
    local modes={"DigForward","Fly","Walk","Off"}
    local b=Instance.new("TextButton"); b.Size=UDim2.fromOffset(110,22); b.Position=UDim2.new(1,-118,0.5,-11); b.BackgroundColor3=COL.panel2; b.Font=Enum.Font.GothamBold; b.TextSize=11; b.TextColor3=COL.txt; b.BorderSizePixel=0; b.Parent=f; corner(b,7)
    b.Text=CONFIG.MoveMode
    b.MouseButton1Click:Connect(function()
        local i=table.find(modes,CONFIG.MoveMode) or 1; i=i%#modes+1; CONFIG.MoveMode=modes[i]; b.Text=CONFIG.MoveMode
    end)
end

local function sectionLabel(parent,txt)
    local l=Instance.new("TextLabel"); l.Size=UDim2.new(1,0,0,18); l.BackgroundTransparency=1; l.Font=Enum.Font.GothamBold; l.TextSize=12; l.TextColor3=COL.sub; l.TextXAlignment=Enum.TextXAlignment.Left; l.Text=txt; l.Parent=parent
end

---------------- TAB: MINING
do  -- ====== TAB Mining ======
local pMine=makeTab("Mining")
-- Lưu / Tải config
local cfgRow=row(pMine,32)
local saveBtn=Instance.new("TextButton"); saveBtn.Size=UDim2.new(0.5,-6,1,-8); saveBtn.Position=UDim2.fromOffset(6,4); saveBtn.BackgroundColor3=COL.on; saveBtn.Text="💾 Lưu config"; saveBtn.TextColor3=COL.txt; saveBtn.Font=Enum.Font.GothamBold; saveBtn.TextSize=12; saveBtn.BorderSizePixel=0; saveBtn.Parent=cfgRow; corner(saveBtn,7)
local loadBtn=Instance.new("TextButton"); loadBtn.Size=UDim2.new(0.5,-6,1,-8); loadBtn.Position=UDim2.new(0.5,0,0,4); loadBtn.BackgroundColor3=COL.panel2; loadBtn.Text="📂 Tải lại config"; loadBtn.TextColor3=COL.txt; loadBtn.Font=Enum.Font.GothamBold; loadBtn.TextSize=12; loadBtn.BorderSizePixel=0; loadBtn.Parent=cfgRow; corner(loadBtn,7)
saveBtn.MouseButton1Click:Connect(function()
    local ok,err=saveConfig()
    saveBtn.Text = ok and "✓ Đã lưu config" or ("✗ "..tostring(err))
    task.delay(1.4,function() saveBtn.Text="💾 Lưu config" end)
end)
loadBtn.MouseButton1Click:Connect(function()
    local ok=loadConfig()
    loadBtn.Text = ok and "✓ Đã tải (mở lại UI để cập nhật)" or "✗ Chưa có file"
    task.delay(1.6,function() loadBtn.Text="📂 Tải lại config" end)
end)
label(row(pMine,22), CONFIG_LOADED and "✓ Đã nạp config đã lưu" or (fileApiOK() and "Chưa có config lưu — chỉnh rồi bấm Lưu" or "Executor không hỗ trợ lưu file"),11,COL.sub)
addDropdownMode(pMine)
addSlider(pMine,"Bán kính dọn quanh người","ClearRadius",10,120,1,function(v) return v.."studs" end)
addSlider(pMine,"Tốc độ tween tới ore","TweenSpeed",20,400,10,function(v) return math.floor(v).." s/s" end)
addSlider(pMine,"Tween tới cách ore (stud)","HoverDistance",0,20,1,function(v) return math.floor(v).."studs" end)
addSlider(pMine,"Độ chúi xuống (dốc hầm)","DownWeight",0,2,0.1,function(v) return string.format("%.1f",v) end)
addSlider(pMine,"Tốc độ bay (Fly)","FlySpeed",30,300,5,function(v) return v.." s/s" end)
addSlider(pMine,"Tốc độ tiến khi đào (DigForward)","AdvanceSpeed",5,120,1,function(v) return math.floor(v).." s/s" end)
addToggle(pMine,"🛡 Platform đỡ chân (chống rơi)","Platform")
addToggle(pMine,"Noclip (xuyên block)","Noclip")
addToggle(pMine,"Khóa hướng khi bật","LockHeading")
addToggle(pMine,"Bỏ quặng cúp yếu ko phá được","RespectMineableBy")
addToggle(pMine,"Bỏ quặng người khác sở hữu","SkipOwnedByOthers")
addToggle(pMine,"Anti-AFK","AntiAFK")

---------------- TAB: RARE
end
do  -- ====== TAB Hiếm ======
local pRare=makeTab("Hiếm")
addToggle(pRare,"Ưu tiên gom quặng hiếm","RareEnabled")
addToggle(pRare,"✨ Luôn ưu tiên ionized/spectral","AlwaysGrabVariants")
addToggle(pRare,"Chọn quặng GIÁ TRỊ cao nhất (ko chỉ gần)","PickBestNotNearest")
addToggle(pRare,"Bám tracker gear (MarkGeotracker)","UseTrackerFeed")
addToggle(pRare,"🚪 Rời tầng để hốt ore hiếm (xong tự về tầng)","RareBreakLayer")
addSlider(pRare,"Rời tầng khi ore tier ≥","RareBreakMinTier",1,16,1,function(v) return (TIERNAME[v] or v).." ("..v..")" end)
addToggle(pRare,"Gom theo bậc ≥ (dưới đây)","GrabByMinTier")
addSlider(pRare,"Bậc tối thiểu","MinRareTier",1,16,1,function(v) return (TIERNAME[v] or v).." ("..v..")" end)
addSlider(pRare,"Tầm quét quặng hiếm","RareScanRadius",200,10000,100,function(v) return math.floor(v).."studs" end)

sectionLabel(pRare,"🕳 Săn hang (cave)")
addToggle(pRare,"Săn hang (đào tới hang gần nhất)","CaveHunt")
addToggle(pRare,"Hốt quặng hang caveExclusive (227 loại)","GrabCaveExclusive")
addSlider(pRare,"Bán kính tìm hang (block)","CaveSearchRadius",20,150,5,function(v) return math.floor(v).." block" end)
if not caveOK then label(row(pRare,22),"(bản game này không đọc được vùng hang)",11,COL.sub) end

sectionLabel(pRare,"⚡ Tự dùng skill (ability)")
addToggle(pRare,"⛏ Tự dùng skill cúp + gear tay (tự bắn khi CHARGED)","AutoPickaxeSkill")
addSlider(pRare,"Giãn cách dùng skill (s)","SkillInterval",0.5,10,0.5,function(v) return string.format("%.1fs",v) end)
label(row(pRare,46),"CHỈ bắn khi skill đã SẠC ĐẦY (không spam): prism_of_chaos, trinity_\nclaymore, plasmatic_railcannon, murd_error... + gear tay trái (wishing_\nstar...). Radar TỰ đào khi trang bị — không có skill để bấm.",11,COL.sub).TextWrapped=true

addToggle(pRare,"⛔ CHỈ theo bậc đã bật (bỏ qua variant/hang/tracker/craft)","StrictTier")
sectionLabel(pRare,"Chọn riêng theo bậc")
for i=#TIERS,1,-1 do
    local tn=TIERS[i][1]; local nm=TIERS[i][2]
    local f=row(pRare,28); label(f,("[%d] %s"):format(tn,nm),12)
    local sw=Instance.new("TextButton"); sw.Size=UDim2.fromOffset(40,20); sw.Position=UDim2.new(1,-48,0.5,-10); sw.Font=Enum.Font.GothamBold; sw.TextSize=10; sw.TextColor3=COL.txt; sw.BorderSizePixel=0; sw.Parent=f; corner(sw,10)
    local function render() sw.BackgroundColor3=CONFIG.TierOn[tn] and COL.on or COL.off; sw.Text=CONFIG.TierOn[tn] and "ON" or "OFF" end
    render(); sw.MouseButton1Click:Connect(function() CONFIG.TierOn[tn]=not CONFIG.TierOn[tn]; render() end)
end

sectionLabel(pRare,"Chọn theo TÊN (gõ để tìm)")
local searchRow=row(pRare,32)
local box=Instance.new("TextBox"); box.Size=UDim2.new(1,-20,1,-8); box.Position=UDim2.fromOffset(10,4); box.BackgroundColor3=COL.panel2; box.BorderSizePixel=0; box.Font=Enum.Font.Gotham; box.TextSize=12; box.TextColor3=COL.txt; box.PlaceholderText="Tên quặng... (vd: diamond, sun, vantablack)"; box.Text=""; box.ClearTextOnFocus=false; box.Parent=searchRow; corner(box,6)
local resHolder=Instance.new("Frame"); resHolder.Size=UDim2.new(1,0,0,0); resHolder.AutomaticSize=Enum.AutomaticSize.Y; resHolder.BackgroundTransparency=1; resHolder.Parent=pRare
local rll=Instance.new("UIListLayout"); rll.Padding=UDim.new(0,4); rll.Parent=resHolder

-- build ore index (runtime) for search: {key, display, tn}
local oreIndex={}
if ores then
    for key,info in pairs(ores) do
        local tn=(info.tier and info.tier.tierNum) or 0
        if tn>=4 then oreIndex[#oreIndex+1]={key=key, disp=(info.name or key), tn=tn} end
    end
    table.sort(oreIndex,function(a,b) return a.tn>b.tn end)
end
local function refreshResults(q)
    for _,c in ipairs(resHolder:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
    q=string.lower(q or "")
    local shown=0
    local function addRow(it)
        local f=row(resHolder,26); label(f,("%s  [%s]"):format(it.disp,TIERNAME[it.tn] or it.tn),11)
        local sw=Instance.new("TextButton"); sw.Size=UDim2.fromOffset(60,18); sw.Position=UDim2.new(1,-68,0.5,-9); sw.Font=Enum.Font.GothamBold; sw.TextSize=10; sw.TextColor3=COL.txt; sw.BorderSizePixel=0; sw.Parent=f; corner(sw,9)
        local function render() sw.BackgroundColor3=CONFIG.CustomWanted[it.key] and COL.on or COL.panel2; sw.Text=CONFIG.CustomWanted[it.key] and "✓ CHỌN" or "+ chọn" end
        render(); sw.MouseButton1Click:Connect(function() CONFIG.CustomWanted[it.key]=(not CONFIG.CustomWanted[it.key]) or nil; render() end)
    end
    if q=="" then
        -- khi trống: hiện các quặng đã chọn
        for k,_ in pairs(CONFIG.CustomWanted) do
            local info=ores and ores[k]; addRow({key=k,disp=(info and info.name) or k,tn=tierNumOf(k)}); shown=shown+1
        end
        if shown==0 then label(row(resHolder,24),"(gõ tên để tìm, hoặc dùng chọn theo bậc ở trên)",11,COL.sub) end
        return
    end
    for _,it in ipairs(oreIndex) do
        if shown>=40 then break end
        if string.find(string.lower(it.disp),q,1,true) or string.find(string.lower(it.key),q,1,true) then addRow(it); shown=shown+1 end
    end
    if shown==0 then label(row(resHolder,24),"Không tìm thấy quặng khớp",11,COL.sub) end
end
box:GetPropertyChangedSignal("Text"):Connect(function() refreshResults(box.Text) end)
refreshResults("")

---------------- TAB: DÒ TÌM
end
do  -- ====== TAB Dò tìm ======
local pExp=makeTab("Dò tìm")
sectionLabel(pExp,"Hướng đào (thủ công)")
addToggle(pExp,"Hướng thủ công (tắt dò ngẫu nhiên)","ManualDir")
local dirRow=row(pExp,26); local dirLbl=label(dirRow,"Hướng: forward  |  Dọc: ngang",12,COL.acc)
refreshDirUI = function()
    local hd="forward"
    if lockedHeading then hd=string.format("%d°", math.floor(math.deg(math.atan2(lockedHeading.X, -lockedHeading.Z)))) end
    local vt = CONFIG.DigVertical>0 and "LÊN ⬆" or (CONFIG.DigVertical<0 and "XUỐNG ⬇" or "ngang")
    if dirLbl then dirLbl.Text=("Hướng: %s  |  Dọc: %s"):format(hd, vt) end
end
local function mkbtn(parent,sx,ox,text,color,cb)
    local b=Instance.new("TextButton"); b.Size=UDim2.new(sx,-6,1,-8); b.Position=UDim2.new(ox,(ox==0 and 6 or 3),0,4)
    b.BackgroundColor3=color or COL.panel2; b.Text=text; b.TextColor3=COL.txt; b.Font=Enum.Font.GothamBold; b.TextSize=11; b.BorderSizePixel=0; b.Parent=parent; corner(b,7); b.MouseButton1Click:Connect(cb); return b
end
local rowTurn=row(pExp,34)
mkbtn(rowTurn,0.5,0,"⬅ Rẽ trái (J)",COL.panel2,function() if not lockedHeading then lockedHeading=flatForward() end; steerHeading(-CONFIG.TurnStep); refreshDirUI() end)
mkbtn(rowTurn,0.5,0.5,"Rẽ phải (L) ➡",COL.panel2,function() if not lockedHeading then lockedHeading=flatForward() end; steerHeading(CONFIG.TurnStep); refreshDirUI() end)
local rowVert=row(pExp,34)
mkbtn(rowVert,1/3,0,"⬆ Lên (I)",COL.panel2,function() CONFIG.DigVertical=1; refreshDirUI() end)
mkbtn(rowVert,1/3,1/3,"⏺ Ngang (U)",COL.acc,function() CONFIG.DigVertical=0; refreshDirUI() end)
mkbtn(rowVert,1/3,2/3,"⬇ Xuống (K)",COL.panel2,function() CONFIG.DigVertical=-1; refreshDirUI() end)
addSlider(pExp,"Góc rẽ mỗi lần (độ)","TurnStep",5,90,5,function(v) return math.floor(v).."°" end)
addSlider(pExp,"Độ dốc lên/xuống","VerticalStrength",0.3,4,0.1,function(v) return string.format("%.1f",v) end)
refreshDirUI()

sectionLabel(pExp,"Dò tự động ngẫu nhiên (khi tắt thủ công)")
addToggle(pExp,"Dò ngẫu nhiên (xoay hướng quét vùng)","Explore")
addSlider(pExp,"Đổi hướng mỗi (giây)","ExploreTurnTime",1,15,0.5,function(v) return string.format("%.1fs",v) end)
addSlider(pExp,"Biên độ xoay hướng (độ)","ExploreTurnDeg",0,90,5,function(v) return v.."°" end)
sectionLabel(pExp,"Tối ưu tốc độ")
addSlider(pExp,"Giãn cách quét gần (s)","ScanInterval",0.03,0.5,0.01,function(v) return string.format("%.2fs",v) end)
addSlider(pExp,"Giãn cách quét hiếm (s)","RareScanInterval",0.1,1,0.05,function(v) return string.format("%.2fs",v) end)
addSlider(pExp,"Giới hạn part mỗi lần quét","MaxParts",500,10000,100,function(v) return tostring(math.floor(v)) end)
addSlider(pExp,"Lookahead chống ra ngoài map (stud)","MaxGap",40,600,10,function(v) return math.floor(v).."studs" end)
label(row(pExp,40),"Mẹo: tốc độ nhanh nhất = Noclip ON + AdvanceSpeed cao +\nScanInterval thấp. Explore giúp lia qua nhiều vùng tìm quặng hiếm.",11,COL.sub).TextWrapped=true

---------------- TAB: LAYER / RESET
end
do  -- ====== TAB Layer ======
local pLay=makeTab("Layer")
addToggle(pLay,"Layer farm (giữ 1 tầng, đào ngang)","LayerFarm")
addToggle(pLay,"🔒 Khoá tầng (chỉ đào tầng đã chọn, lệch là kéo về)","LayerLock")
addToggle(pLay,"🗺 Khoá cả REGION (tầng dày bao nhiêu cũng được, bỏ qua số block)","LockWholeRegion")
addSlider(pLay,"Tầng mục tiêu (m)","TargetDepth",0,10000,25,function(v) return math.floor(v).."m" end)
addSlider(pLay,"Độ dày tầng cho phép (m)","LayerThickness",2,60,1,function(v) return math.floor(v).."m" end)
local setRow=row(pLay,32)
local setBtn=Instance.new("TextButton"); setBtn.Size=UDim2.new(1,-20,1,-8); setBtn.Position=UDim2.fromOffset(10,4); setBtn.BackgroundColor3=COL.acc; setBtn.Text="⤓ Đặt tầng mục tiêu = depth hiện tại"; setBtn.TextColor3=COL.txt; setBtn.Font=Enum.Font.GothamBold; setBtn.TextSize=12; setBtn.BorderSizePixel=0; setBtn.Parent=setRow; corner(setBtn,7)
local depthRow=row(pLay,28); local depthLbl=label(depthRow,"Depth hiện tại: --",12,COL.sub)
sectionLabel(pLay,"Teleport Board (của game)")
addToggle(pLay,"Dùng Teleport Board (Prev/đi tầng)","UseBoard")
addToggle(pLay,"TP tới tầng đã chọn khi bật bot","TPToLayerOnStart")
-- chọn tầng (cycle qua danh sách tầng của world)
local layRow=row(pLay,32); label(layRow,"Tầng:")
local layBtn=Instance.new("TextButton"); layBtn.Size=UDim2.fromOffset(180,22); layBtn.Position=UDim2.new(1,-188,0.5,-11); layBtn.BackgroundColor3=COL.panel2; layBtn.Font=Enum.Font.GothamBold; layBtn.TextSize=11; layBtn.TextColor3=COL.txt; layBtn.BorderSizePixel=0; layBtn.Parent=layRow; corner(layBtn,7)
local layIdx=0
local function layText()
    if #layerList==0 then return "(không có danh sách)" end
    if layIdx==0 or not layerList[layIdx] then return "— chọn tầng —" end
    local it=layerList[layIdx]; return ("%s (%sm)"):format(it.disp, it.depth or "?")
end
layBtn.Text=layText()
layBtn.MouseButton1Click:Connect(function()
    if #layerList==0 then return end
    layIdx = layIdx % #layerList + 1
    local it=layerList[layIdx]
    CONFIG.TPLayer = it.key
    if it.depth then CONFIG.TargetDepth = it.depth end
    layBtn.Text = layText()
end)
local tpRow=row(pLay,32)
local tpBtn=Instance.new("TextButton"); tpBtn.Size=UDim2.new(0.5,-6,1,-8); tpBtn.Position=UDim2.fromOffset(6,4); tpBtn.BackgroundColor3=COL.acc; tpBtn.Text="🧭 TP tới tầng"; tpBtn.TextColor3=COL.txt; tpBtn.Font=Enum.Font.GothamBold; tpBtn.TextSize=12; tpBtn.BorderSizePixel=0; tpBtn.Parent=tpRow; corner(tpBtn,7)
local prevBtn=Instance.new("TextButton"); prevBtn.Size=UDim2.new(0.5,-6,1,-8); prevBtn.Position=UDim2.new(0.5,0,0,4); prevBtn.BackgroundColor3=COL.panel2; prevBtn.Text="↩ Back to pre-reset"; prevBtn.TextColor3=COL.txt; prevBtn.Font=Enum.Font.GothamBold; prevBtn.TextSize=11; prevBtn.BorderSizePixel=0; prevBtn.Parent=tpRow; corner(prevBtn,7)
tpBtn.MouseButton1Click:Connect(function() if CONFIG.TPLayer~="" then boardTP(CONFIG.TPLayer) else tpBtn.Text="chọn tầng trước!"; task.delay(1,function() tpBtn.Text="🧭 TP tới tầng" end) end end)
prevBtn.MouseButton1Click:Connect(function() boardTP("Prev") end)

sectionLabel(pLay,"Khi mine reset")
addToggle(pLay,"Tự quay lại chỗ cũ sau reset","ReturnAfterReset")
addToggle(pLay,"Quay lại tức thì (teleport tay)","InstantReturn")
label(row(pLay,64),"• Layer farm: chúi tới tầng mục tiêu rồi đào ngang giữ tầng.\n• Bật \"Dùng Teleport Board\": reset xong bot bấm \"Back to\n  pre-reset\" của game để về đúng chỗ, rồi farm tiếp.\n• Chọn tầng rồi bấm \"TP tới tầng\" để nhảy thẳng tới layer.",11,COL.sub).TextWrapped=true
setBtn.MouseButton1Click:Connect(function()
    if hrp then CONFIG.TargetDepth = depthOfY(hrp.Position.Y); setBtn.Text=("✓ Đã đặt = %dm"):format(CONFIG.TargetDepth); task.delay(1.2,function() setBtn.Text="⤓ Đặt tầng mục tiêu = depth hiện tại" end) end
end)
task.spawn(function()
    while depthLbl and depthLbl.Parent do
        if hrp then depthLbl.Text=("Depth hiện tại: %dm   |   mineState: %s"):format(depthOfY(hrp.Position.Y), mineState()) end
        task.wait(0.3)
    end
end)

---------------- TAB: CRAFT
end
do  -- ====== TAB Craft ======
local pCraft=makeTab("Craft")

-- THẺ MỤC TIÊU
local card=Instance.new("Frame"); card.Size=UDim2.new(1,0,0,70); card.BackgroundColor3=COL.panel; card.BorderSizePixel=0; card.Parent=pCraft; corner(card,10)
do local s=Instance.new("UIStroke"); s.Color=COL.acc; s.Thickness=1.2; s.Transparency=0.4; s.Parent=card end
local selLbl=Instance.new("TextLabel"); selLbl.BackgroundTransparency=1; selLbl.Size=UDim2.new(1,-20,0,22); selLbl.Position=UDim2.fromOffset(12,8); selLbl.Font=Enum.Font.GothamBold; selLbl.TextSize=14; selLbl.TextColor3=COL.txt; selLbl.TextXAlignment=Enum.TextXAlignment.Left; selLbl.TextTruncate=Enum.TextTruncate.AtEnd; selLbl.Text="Mục tiêu: (chưa chọn)"; selLbl.Parent=card
local pill=Instance.new("TextLabel"); pill.Size=UDim2.fromOffset(110,20); pill.Position=UDim2.new(1,-120,0,10); pill.BackgroundColor3=COL.panel2; pill.Font=Enum.Font.GothamBold; pill.TextSize=11; pill.TextColor3=COL.txt; pill.BorderSizePixel=0; pill.Text="-"; pill.Parent=card; corner(pill,10)
-- dòng chọn cấp (chỉ hiện với pickaxe nhiều cấp)
local stageRow=Instance.new("Frame"); stageRow.Size=UDim2.new(1,-20,0,24); stageRow.Position=UDim2.fromOffset(12,36); stageRow.BackgroundTransparency=1; stageRow.Visible=false; stageRow.Parent=card
local stPrev=Instance.new("TextButton"); stPrev.Size=UDim2.fromOffset(26,22); stPrev.BackgroundColor3=COL.panel2; stPrev.Text="◀"; stPrev.TextColor3=COL.txt; stPrev.Font=Enum.Font.GothamBold; stPrev.TextSize=12; stPrev.BorderSizePixel=0; stPrev.Parent=stageRow; corner(stPrev,6)
local stLbl=Instance.new("TextLabel"); stLbl.BackgroundTransparency=1; stLbl.Size=UDim2.fromOffset(150,22); stLbl.Position=UDim2.fromOffset(32,0); stLbl.Font=Enum.Font.GothamBold; stLbl.TextSize=12; stLbl.TextColor3=COL.acc; stLbl.TextXAlignment=Enum.TextXAlignment.Left; stLbl.Text="Cấp 1/1"; stLbl.Parent=stageRow
local stNext=Instance.new("TextButton"); stNext.Size=UDim2.fromOffset(26,22); stNext.Position=UDim2.fromOffset(186,0); stNext.BackgroundColor3=COL.panel2; stNext.Text="▶"; stNext.TextColor3=COL.txt; stNext.Font=Enum.Font.GothamBold; stNext.TextSize=12; stNext.BorderSizePixel=0; stNext.Parent=stageRow; corner(stNext,6)

-- NÚT craft + bỏ chọn
local btnRow=row(pCraft,38)
local craftBtn=Instance.new("TextButton"); craftBtn.Size=UDim2.new(0.68,-6,1,-8); craftBtn.Position=UDim2.fromOffset(8,4); craftBtn.BackgroundColor3=COL.acc; craftBtn.Text="🔨 Craft ngay"; craftBtn.TextColor3=COL.txt; craftBtn.Font=Enum.Font.GothamBold; craftBtn.TextSize=13; craftBtn.BorderSizePixel=0; craftBtn.Parent=btnRow; corner(craftBtn,7)
local clrBtn=Instance.new("TextButton"); clrBtn.Size=UDim2.new(0.32,-10,1,-8); clrBtn.Position=UDim2.new(0.68,4,0,4); clrBtn.BackgroundColor3=COL.off; clrBtn.Text="✖ Bỏ chọn"; clrBtn.TextColor3=COL.txt; clrBtn.Font=Enum.Font.GothamBold; clrBtn.TextSize=12; clrBtn.BorderSizePixel=0; clrBtn.Parent=btnRow; corner(clrBtn,7)

addToggle(pCraft,"Auto craft khi đủ nguyên liệu","AutoCraft")
addToggle(pCraft,"Auto đi tới layer của quặng cần","CraftAutoRoute")
local routeRow=row(pCraft,26); local routeLbl=label(routeRow,"Đang farm: -",11,COL.sub); routeLbl.TextTruncate=Enum.TextTruncate.AtEnd

-- RECIPE + TIẾN ĐỘ
sectionLabel(pCraft,"Nguyên liệu (có / cần)")
local recipeHolder=Instance.new("Frame"); recipeHolder.Size=UDim2.new(1,0,0,0); recipeHolder.AutomaticSize=Enum.AutomaticSize.Y; recipeHolder.BackgroundTransparency=1; recipeHolder.Parent=pCraft
do local ll=Instance.new("UIListLayout"); ll.Padding=UDim.new(0,3); ll.Parent=recipeHolder end
local function showRecipe()
    for _,c in ipairs(recipeHolder:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
    if CONFIG.CraftTarget=="" then return end
    local def=craftDef(CONFIG.CraftTarget, CONFIG.CraftCategory)
    local r=recipeOf(def, stageArg())
    if type(r)~="table" then label(row(recipeHolder,22),"(không có recipe)",11,COL.sub); return end
    -- gộp (ore,variant) -> {have,qty}
    local rows={}
    for variant,oresTbl in pairs(r) do
        if type(oresTbl)=="table" then for oreKey,qty in pairs(oresTbl) do
            local have=invCount(oreKey,variant)
            rows[#rows+1]={ore=oreKey,variant=variant,have=have,qty=qty,ok=have>=qty}
        end end
    end
    table.sort(rows,function(a,b) if a.ok~=b.ok then return b.ok end return a.qty>b.qty end)
    if #rows==0 then label(row(recipeHolder,22),"(đủ / không cần ore)",11,COL.sub); return end
    for _,it in ipairs(rows) do
        local dn=(ores and ores[it.ore] and ores[it.ore].name) or it.ore
        local vtag=(it.variant~="normal") and (" ✨"..it.variant) or ""
        local f=row(recipeHolder,24)
        local nameL=label(f,("%s%s"):format(dn,vtag),11,it.ok and COL.on or COL.txt); nameL.Size=UDim2.new(1,-96,1,0)
        local vl=Instance.new("TextLabel"); vl.BackgroundTransparency=1; vl.Size=UDim2.fromOffset(88,24); vl.Position=UDim2.new(1,-92,0,0); vl.Font=Enum.Font.GothamBold; vl.TextSize=11; vl.TextColor3=it.ok and COL.on or COL.sub; vl.TextXAlignment=Enum.TextXAlignment.Right; vl.Text=("%s/%d"):format(fmt(it.have),it.qty); vl.Parent=f
    end
end

-- cập nhật thẻ mục tiêu + pill + stage row
local function refreshCard()
    if CONFIG.CraftTarget=="" then
        selLbl.Text="Mục tiêu: (chưa chọn)"; pill.Text="-"; pill.BackgroundColor3=COL.panel2; stageRow.Visible=false; return
    end
    local def=craftDef(CONFIG.CraftTarget,CONFIG.CraftCategory)
    local nm=(def and def.name) or CONFIG.CraftTarget
    selLbl.Text=("%s  [%s]"):format(nm, CONFIG.CraftCategory)
    local st=craftState()
    pill.Text=st
    pill.BackgroundColor3 = (st=="Can Craft" and COL.on) or (st=="Already Crafted" and COL.acc) or ((st=="Cannot Craft") and COL.off) or COL.panel2
    local stages=targetStages()
    if stages then stageRow.Visible=true; stLbl.Text=("Cấp %d/%d"):format(CONFIG.CraftStage,#stages)
    else stageRow.Visible=false end
end

craftBtn.MouseButton1Click:Connect(function() if doCraft() then craftBtn.Text="✓ Đã gửi" else craftBtn.Text="✗ Không craft được" end; task.delay(1.3,function() craftBtn.Text="🔨 Craft ngay" end) end)
clrBtn.MouseButton1Click:Connect(function() clearCraftTarget(); refreshCard(); showRecipe() end)
stPrev.MouseButton1Click:Connect(function() setCraftStage(CONFIG.CraftStage-1); refreshCard(); showRecipe() end)
stNext.MouseButton1Click:Connect(function() setCraftStage(CONFIG.CraftStage+1); refreshCard(); showRecipe() end)

-- CHỌN ITEM (bọc do-end để tiết kiệm register)
do
sectionLabel(pCraft,"Chọn item (gõ tìm)")
local cbr=row(pCraft,32); local cbox=Instance.new("TextBox"); cbox.Size=UDim2.new(1,-20,1,-8); cbox.Position=UDim2.fromOffset(10,4); cbox.BackgroundColor3=COL.panel2; cbox.BorderSizePixel=0; cbox.Font=Enum.Font.Gotham; cbox.TextSize=12; cbox.TextColor3=COL.txt; cbox.PlaceholderText="Tên pickaxe/gear..."; cbox.Text=""; cbox.ClearTextOnFocus=false; cbox.Parent=cbr; corner(cbox,6)
local cresHolder=Instance.new("Frame"); cresHolder.Size=UDim2.new(1,0,0,0); cresHolder.AutomaticSize=Enum.AutomaticSize.Y; cresHolder.BackgroundTransparency=1; cresHolder.Parent=pCraft
do local ll=Instance.new("UIListLayout"); ll.Padding=UDim.new(0,4); ll.Parent=cresHolder end
local function pickItem(it) applyCraftTarget(it.key, it.cat, nil); refreshCard(); showRecipe() end
local function refreshCraftResults(q)
    for _,c in ipairs(cresHolder:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
    q=string.lower(q or ""); local shown=0
    for _,it in ipairs(craftList) do
        if shown>=40 then break end
        if q=="" or string.find(string.lower(it.name),q,1,true) or string.find(string.lower(it.key),q,1,true) then
            local f=row(cresHolder,26); local nmL=label(f,("%s [%s]"):format(it.name,it.cat),11); nmL.Size=UDim2.new(1,-96,1,0)
            -- ➕ : thêm thẳng vào hàng đợi (1 chạm)
            local addb=Instance.new("TextButton"); addb.Size=UDim2.fromOffset(28,18); addb.Position=UDim2.new(1,-92,0.5,-9); addb.BackgroundColor3=COL.on; addb.Text="➕"; addb.TextColor3=COL.txt; addb.Font=Enum.Font.GothamBold; addb.TextSize=11; addb.BorderSizePixel=0; addb.Parent=f; corner(addb,9)
            addb.MouseButton1Click:Connect(function() queueAdd(it.key, it.cat, targetStages(it.key,it.cat) and 1 or nil); if refreshQueue then refreshQueue() end end)
            -- chọn : đặt làm mục tiêu để xem recipe / chọn cấp
            local b=Instance.new("TextButton"); b.Size=UDim2.fromOffset(52,18); b.Position=UDim2.new(1,-58,0.5,-9); b.BackgroundColor3=COL.acc; b.Text="chọn"; b.TextColor3=COL.txt; b.Font=Enum.Font.GothamBold; b.TextSize=10; b.BorderSizePixel=0; b.Parent=f; corner(b,9)
            b.MouseButton1Click:Connect(function() pickItem(it) end)
            shown=shown+1
        end
    end
    if shown==0 then label(row(cresHolder,24),"Không thấy item",11,COL.sub) end
end
cbox:GetPropertyChangedSignal("Text"):Connect(function() refreshCraftResults(cbox.Text) end)
refreshCraftResults("")
end  -- hết CHỌN ITEM

-- ===== KAITUN: TỰ ĐỘNG FARM + CRAFT CẢ HÀNG ĐỢI =====
do
sectionLabel(pCraft,"🤖 KAITUN — tự farm & craft")
-- hướng dẫn ngắn
local hintL=Instance.new("TextLabel"); hintL.Size=UDim2.new(1,0,0,34); hintL.BackgroundTransparency=1; hintL.Font=Enum.Font.Gotham; hintL.TextSize=11; hintL.TextColor3=COL.sub; hintL.TextWrapped=true; hintL.TextXAlignment=Enum.TextXAlignment.Left; hintL.TextYAlignment=Enum.TextYAlignment.Top; hintL.Text="① Gõ tìm item ở trên → bấm ➕ để thêm vào danh sách.  ② Bấm BẮT ĐẦU.  Bot tự farm + craft từng món tới hết."; hintL.Parent=pCraft

-- NÚT BẮT ĐẦU / DỪNG (to, rõ)
local goRow=row(pCraft,44)
local goBtn=Instance.new("TextButton"); goBtn.Size=UDim2.new(1,-16,1,-8); goBtn.Position=UDim2.fromOffset(8,4); goBtn.Text="▶ BẮT ĐẦU KAITUN"; goBtn.TextColor3=COL.txt; goBtn.Font=Enum.Font.GothamBold; goBtn.TextSize=15; goBtn.BorderSizePixel=0; goBtn.Parent=goRow; corner(goBtn,9)
local function renderGo() goBtn.BackgroundColor3=CONFIG.QueueActive and COL.off or COL.on; goBtn.Text=CONFIG.QueueActive and "⏹ DỪNG KAITUN" or "▶ BẮT ĐẦU KAITUN" end
renderGo()
goBtn.MouseButton1Click:Connect(function()
    if CONFIG.QueueActive then CONFIG.QueueActive=false
    else
        if #CONFIG.CraftQueue==0 then goBtn.Text="✗ Danh sách trống - thêm item (➕) đã"; task.delay(1.4,renderGo); return end
        CONFIG.QueueActive=true; if not CONFIG.Enabled then setEnabled(true) end
    end
    renderGo()
end)

-- danh sách hàng đợi + nút xoá hết
local clrRow=row(pCraft,28); label(clrRow,"Danh sách cần craft:",11,COL.sub)
local clrQ=Instance.new("TextButton"); clrQ.Size=UDim2.fromOffset(80,20); clrQ.Position=UDim2.new(1,-88,0.5,-10); clrQ.BackgroundColor3=COL.off; clrQ.Text="🗑 Xoá hết"; clrQ.TextColor3=COL.txt; clrQ.Font=Enum.Font.GothamBold; clrQ.TextSize=11; clrQ.BorderSizePixel=0; clrQ.Parent=clrRow; corner(clrQ,8)
local qHolder=Instance.new("Frame"); qHolder.Size=UDim2.new(1,0,0,0); qHolder.AutomaticSize=Enum.AutomaticSize.Y; qHolder.BackgroundTransparency=1; qHolder.Parent=pCraft
do local ll=Instance.new("UIListLayout"); ll.Padding=UDim.new(0,3); ll.Parent=qHolder end
refreshQueue = function()
    if not (qHolder and qHolder.Parent) then return end
    for _,c in ipairs(qHolder:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
    local q=CONFIG.CraftQueue
    if #q==0 then label(row(qHolder,22),"(trống — tìm item ở trên rồi bấm ➕)",11,COL.sub); return end
    for i,item in ipairs(q) do
        local f=row(qHolder,26)
        local stg=item.stage and (" c"..item.stage) or ""
        local mark=(i==1 and CONFIG.QueueActive) and "▶ " or (i..". ")
        local nmL=label(f,("%s%s [%s]%s"):format(mark,item.name or item.key,item.cat or "?",stg),11,(i==1 and CONFIG.QueueActive) and COL.on or COL.txt); nmL.Size=UDim2.new(1,-40,1,0)
        local x=Instance.new("TextButton"); x.Size=UDim2.fromOffset(26,18); x.Position=UDim2.new(1,-34,0.5,-9); x.BackgroundColor3=COL.off; x.Text="✖"; x.TextColor3=COL.txt; x.Font=Enum.Font.GothamBold; x.TextSize=10; x.BorderSizePixel=0; x.Parent=f; corner(x,8)
        x.MouseButton1Click:Connect(function() table.remove(CONFIG.CraftQueue,i); refreshQueue() end)
    end
end
clrQ.MouseButton1Click:Connect(function() CONFIG.CraftQueue={}; refreshQueue() end)
refreshQueue()
task.spawn(function() while qHolder and qHolder.Parent do renderGo(); refreshQueue(); task.wait(1.2) end end)

-- tuỳ chọn nâng cao (gọn lại)
sectionLabel(pCraft,"Tuỳ chọn")
addToggle(pCraft,"Tự đổi world nếu cần (teleport)","AutoChangeWorld")
addToggle(pCraft,"Vào PRIVATE server (tắt = public)","PrivateServer")
end

refreshCard(); showRecipe()

-- vòng cập nhật trạng thái + route + recipe tiến độ
task.spawn(function()
    while pill and pill.Parent do
        if CONFIG.CraftTarget~="" then
            refreshCard(); showRecipe()
            local needs = craftNeeds()
            if #needs==0 then routeLbl.Text="Đang farm: ✓ đủ nguyên liệu"
            else
                local t=nil
                for _,nd in ipairs(needs) do if not nd.otherWorld then t=nd; break end end
                if not t then
                    local w=needs[1]; local dn=(ores and ores[w.ore] and ores[w.ore].name) or w.ore
                    routeLbl.Text=("⚠ Cần %s ở WORLD '%s' - đổi world đó | còn %d loại"):format(dn, tostring(w.otherWorld), #needs)
                else
                    local dn=(ores and ores[t.ore] and ores[t.ore].name) or t.ore
                    local lyr=t.depth and (t.depth.."m") or "?"
                    local where = t.cave and (t.region and ("🕳 hang @ "..lyr) or "🕳 hang (CaveHunt)") or (t.region and ("layer "..lyr) or "?")
                    routeLbl.Text=("Farm: %s (%s/%d) @ %s | còn %d"):format(dn, fmt(t.have), t.qty, where, #needs)
                end
            end
        else routeLbl.Text="Đang farm: (chưa chọn item)" end
        task.wait(0.7)
    end
end)
end  -- đóng TAB Craft
do  -- ====== TAB Khác ======
local pMisc=makeTab("Khác")

-- ===== TỰ ĐỘNG TRANG BỊ ===== (bọc do...end để các local UI được giải phóng -> tránh tràn 200 register)
do
local gearList, pickaxeListAll = AF.gearList, AF.pickaxeListAll
local doEquipGear, doEquipPickaxe = AF.doEquipGear, AF.doEquipPickaxe
sectionLabel(pMisc,"⚙ TỰ ĐỘNG TRANG BỊ (tay phải/trái + cúp)")
addToggle(pMisc,"Bật tự động trang bị & giữ đồ","AutoEquip")
local function nameOfGear(k) for _,g in ipairs(gearList) do if g.key==k then return g.name end end return k end
local function nameOfPick(k) for _,p in ipairs(pickaxeListAll) do if p.key==k then return p.name end end return k end
local eqSum=label(row(pMisc,64),"",11,COL.sub); eqSum.TextWrapped=true; eqSum.TextYAlignment=Enum.TextYAlignment.Top
local function refreshEqSum()
    local function s(v,f) return (v~="" and v) and f(v) or "—" end
    eqSum.Text=("✋ Phải: %s\n✋ Trái: %s\n🧰 Tiện ích: %s\n⛏ Cúp: %s"):format(
        s(CONFIG.EquipRightHand,nameOfGear), s(CONFIG.EquipLeftHand,nameOfGear),
        s(CONFIG.EquipUtility,nameOfGear), s(CONFIG.EquipPickaxeKey,nameOfPick))
end
refreshEqSum()
local clrRow=row(pMisc,30)
local function slotClr(frac,off,txt,setter)
    local b=Instance.new("TextButton"); b.Size=UDim2.new(frac,-4,1,-8); b.Position=UDim2.new(off,2,0,4); b.BackgroundColor3=COL.off; b.Text=txt; b.TextColor3=COL.txt; b.Font=Enum.Font.GothamBold; b.TextSize=10; b.BorderSizePixel=0; b.Parent=clrRow; corner(b,6)
    b.MouseButton1Click:Connect(function() setter(); refreshEqSum() end)
end
slotClr(0.25,0,"✖ Phải",function() CONFIG.EquipRightHand="" end)
slotClr(0.25,0.25,"✖ Trái",function() CONFIG.EquipLeftHand="" end)
slotClr(0.25,0.5,"✖ T.ích",function() CONFIG.EquipUtility="" end)
slotClr(0.25,0.75,"✖ Cúp",function() CONFIG.EquipPickaxeKey="" end)
-- chọn gear (tự xếp theo tay)
sectionLabel(pMisc,"Chọn gear (gõ tìm — tự xếp theo tay)")
local gboxRow=row(pMisc,32); local gbox=Instance.new("TextBox"); gbox.Size=UDim2.new(1,-20,1,-8); gbox.Position=UDim2.fromOffset(10,4); gbox.BackgroundColor3=COL.panel2; gbox.BorderSizePixel=0; gbox.Font=Enum.Font.Gotham; gbox.TextSize=12; gbox.TextColor3=COL.txt; gbox.PlaceholderText="Tên gear... (vd: cybernetium, radar)"; gbox.Text=""; gbox.ClearTextOnFocus=false; gbox.Parent=gboxRow; corner(gbox,6)
local gres=Instance.new("Frame"); gres.Size=UDim2.new(1,0,0,0); gres.AutomaticSize=Enum.AutomaticSize.Y; gres.BackgroundTransparency=1; gres.Parent=pMisc
do local ll=Instance.new("UIListLayout"); ll.Padding=UDim.new(0,4); ll.Parent=gres end
local function refreshGear(q)
    for _,c in ipairs(gres:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
    q=string.lower(q or ""); local shown=0
    for _,g in ipairs(gearList) do
        if shown>=40 then break end
        if q~="" and (string.find(string.lower(g.name),q,1,true) or string.find(string.lower(g.key),q,1,true)) then
            local f=row(gres,26); local nmL=label(f,("%s  [%s]"):format(g.name,g.hand),11); nmL.Size=UDim2.new(1,-66,1,0)
            local b=Instance.new("TextButton"); b.Size=UDim2.fromOffset(58,18); b.Position=UDim2.new(1,-64,0.5,-9); b.BackgroundColor3=COL.acc; b.Text="chọn"; b.TextColor3=COL.txt; b.Font=Enum.Font.GothamBold; b.TextSize=10; b.BorderSizePixel=0; b.Parent=f; corner(b,9)
            b.MouseButton1Click:Connect(function()
                if g.hand=="Right Hand" then CONFIG.EquipRightHand=g.key
                elseif g.hand=="Left Hand" then CONFIG.EquipLeftHand=g.key
                else CONFIG.EquipUtility=g.key end
                doEquipGear(g.key); refreshEqSum()
            end)
            shown=shown+1
        end
    end
    if shown==0 then label(row(gres,24),q=="" and "(gõ tên gear để tìm)" or "Không thấy gear",11,COL.sub) end
end
gbox:GetPropertyChangedSignal("Text"):Connect(function() refreshGear(gbox.Text) end)
refreshGear("")
-- chọn cúp
sectionLabel(pMisc,"Chọn cúp (pickaxe)")
local pboxRow=row(pMisc,32); local pbox=Instance.new("TextBox"); pbox.Size=UDim2.new(1,-20,1,-8); pbox.Position=UDim2.fromOffset(10,4); pbox.BackgroundColor3=COL.panel2; pbox.BorderSizePixel=0; pbox.Font=Enum.Font.Gotham; pbox.TextSize=12; pbox.TextColor3=COL.txt; pbox.PlaceholderText="Tên cúp..."; pbox.Text=""; pbox.ClearTextOnFocus=false; pbox.Parent=pboxRow; corner(pbox,6)
local pres=Instance.new("Frame"); pres.Size=UDim2.new(1,0,0,0); pres.AutomaticSize=Enum.AutomaticSize.Y; pres.BackgroundTransparency=1; pres.Parent=pMisc
do local ll=Instance.new("UIListLayout"); ll.Padding=UDim.new(0,4); ll.Parent=pres end
local function refreshPick(q)
    for _,c in ipairs(pres:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
    q=string.lower(q or ""); local shown=0
    for _,p in ipairs(pickaxeListAll) do
        if shown>=40 then break end
        if q~="" and (string.find(string.lower(p.name),q,1,true) or string.find(string.lower(p.key),q,1,true)) then
            local f=row(pres,26); local nmL=label(f,p.name,11); nmL.Size=UDim2.new(1,-66,1,0)
            local b=Instance.new("TextButton"); b.Size=UDim2.fromOffset(58,18); b.Position=UDim2.new(1,-64,0.5,-9); b.BackgroundColor3=COL.acc; b.Text="chọn"; b.TextColor3=COL.txt; b.Font=Enum.Font.GothamBold; b.TextSize=10; b.BorderSizePixel=0; b.Parent=f; corner(b,9)
            b.MouseButton1Click:Connect(function() CONFIG.EquipPickaxeKey=p.key; CONFIG.EquipPickaxeStage=1; doEquipPickaxe(p.key,1); refreshEqSum() end)
            shown=shown+1
        end
    end
    if shown==0 then label(row(pres,24),q=="" and "(gõ tên cúp để tìm)" or "Không thấy cúp",11,COL.sub) end
end
pbox:GetPropertyChangedSignal("Text"):Connect(function() refreshPick(pbox.Text) end)
refreshPick("")
end  -- đóng do...end UI tự-trang-bị

sectionLabel(pMisc,"TIỆN ÍCH")
addToggle(pMisc,"Anti-AFK (không bị kick khi treo)","AntiAFK")

-- TP lên mặt đất (panic) — thoát kẹt/void nhanh
local tpUpRow=row(pMisc,34); label(tpUpRow,"Kẹt / rơi void? về mặt đất")
local tpUpBtn=Instance.new("TextButton"); tpUpBtn.Size=UDim2.fromOffset(96,24); tpUpBtn.Position=UDim2.new(1,-104,0.5,-12); tpUpBtn.BackgroundColor3=COL.acc; tpUpBtn.Text="⬆ Mặt đất"; tpUpBtn.TextColor3=COL.txt; tpUpBtn.Font=Enum.Font.GothamBold; tpUpBtn.TextSize=11; tpUpBtn.BorderSizePixel=0; tpUpBtn.Parent=tpUpRow; corner(tpUpBtn,7)
tpUpBtn.MouseButton1Click:Connect(function()
    setEnabled(false)
    pcall(function()
        setNoclip(false)
        if hrp then hrp.CFrame=CFrame.new(hrp.Position.X, yOfDepth(0)+8, hrp.Position.Z); hrp.AssemblyLinearVelocity=Vector3.zero end
    end)
    if CONFIG.UseBoard and GenerateTP then pcall(function() boardTP("region_surface") end) end
end)

-- reset thống kê
local rsRow=row(pMisc,34); label(rsRow,"Thống kê phiên")
local rsBtn=Instance.new("TextButton"); rsBtn.Size=UDim2.fromOffset(96,24); rsBtn.Position=UDim2.new(1,-104,0.5,-12); rsBtn.BackgroundColor3=COL.panel2; rsBtn.Text="🔄 Reset"; rsBtn.TextColor3=COL.txt; rsBtn.Font=Enum.Font.GothamBold; rsBtn.TextSize=11; rsBtn.BorderSizePixel=0; rsBtn.Parent=rsRow; corner(rsBtn,7)
rsBtn.MouseButton1Click:Connect(function() STATS.blocks=0; STATS.rares=0; STATS.start=os.clock(); STATS.log={} end)

sectionLabel(pMisc,"GIAO DIỆN")
label(row(pMisc,30),"Bấm nút — ở góc header để thu nhỏ thành bong bóng",11,COL.sub)
local hideRow=row(pMisc,34); label(hideRow,"Ẩn/hiện bảng (phím RightControl)")
local hideBtn=Instance.new("TextButton"); hideBtn.Size=UDim2.fromOffset(96,24); hideBtn.Position=UDim2.new(1,-104,0.5,-12); hideBtn.BackgroundColor3=COL.panel2; hideBtn.Text="Ẩn ngay"; hideBtn.TextColor3=COL.txt; hideBtn.Font=Enum.Font.GothamBold; hideBtn.TextSize=11; hideBtn.BorderSizePixel=0; hideBtn.Parent=hideRow; corner(hideBtn,7)
hideBtn.MouseButton1Click:Connect(function() win.Visible=false; bubble.Position=win.Position; bubble.Visible=true end)

sectionLabel(pMisc,"NHẬT KÝ ORE HIẾM GẦN ĐÂY")
local logBox=Instance.new("Frame"); logBox.Size=UDim2.new(1,0,0,150); logBox.BackgroundColor3=COL.panel; logBox.BorderSizePixel=0; logBox.Parent=pMisc; corner(logBox,8)
local logLbl=Instance.new("TextLabel"); logLbl.BackgroundTransparency=1; logLbl.Size=UDim2.new(1,-16,1,-10); logLbl.Position=UDim2.fromOffset(10,5); logLbl.Font=Enum.Font.Gotham; logLbl.TextSize=12; logLbl.TextColor3=COL.txt; logLbl.TextXAlignment=Enum.TextXAlignment.Left; logLbl.TextYAlignment=Enum.TextYAlignment.Top; logLbl.TextWrapped=true; logLbl.Text="(chưa có)"; logLbl.Parent=logBox
task.spawn(function()
    while logLbl and logLbl.Parent do
        if #STATS.log==0 then logLbl.Text="(chưa có ore hiếm nào)"
        else local t={}; for i,nm in ipairs(STATS.log) do t[i]=("✨ %s"):format(nm) end; logLbl.Text=table.concat(t,"\n") end
        task.wait(0.8)
    end
end)
end  -- ====== hết các TAB ======

-- minimize -> thu nhỏ thành bong bóng tròn kéo thả được
bubble=Instance.new("TextButton"); bubble.Size=UDim2.fromOffset(56,56); bubble.Position=win.Position
bubble.AnchorPoint=Vector2.new(0,0); bubble.BackgroundColor3=COL.panel; bubble.Text="⛏"; bubble.TextSize=26; bubble.Font=Enum.Font.GothamBold; bubble.TextColor3=Color3.fromRGB(255,255,255)
bubble.Visible=false; bubble.Active=true; bubble.Draggable=true; bubble.Parent=gui; corner(bubble,28)
gradient(bubble, COL.acc, COL.acc2, 45)
local bst=Instance.new("UIStroke"); bst.Color=COL.acc; bst.Thickness=1.5; bst.Transparency=0.3; bst.Parent=bubble
minBtn.MouseButton1Click:Connect(function()
    win.Visible=false; bubble.Position=win.Position; bubble.Visible=true
end)
bubble.MouseButton1Click:Connect(function()
    win.Position=bubble.Position; bubble.Visible=false; win.Visible=true
end)

-- HUD updater
task.spawn(function()
    while hudL and hudL.Parent do
        local el = math.max(0, os.clock()-STATS.start)
        local tstr = el>=3600 and ("%dh%02dm"):format(el//3600,(el%3600)//60) or (el>=60 and ("%dm%02ds"):format(el//60,el%60) or ("%ds"):format(math.floor(el)))
        local opm = el>1 and (STATS.blocks/(el/60)) or 0
        local reg = "-"
        if hrp then local rk = regionKeyOf(hrp.Position); if rk then reg = rk:gsub("^region_","") end end
        hudL.Text = ("⏱ <b>%s</b>   ⛏ ~<b>%d</b> (%.0f/phút)   💎 ~<b>%d</b>   🗺 %s"):format(tstr, STATS.blocks, opm, STATS.rares, reg)
        task.wait(0.5)
    end
end)

-- phím ẩn/hiện bảng (RightControl)
UIS.InputBegan:Connect(function(i,g)
    if g then return end
    if i.KeyCode==Enum.KeyCode.RightControl then
        if win.Visible then win.Visible=false; bubble.Position=win.Position; bubble.Visible=true
        else bubble.Visible=false; win.Visible=true end
    end
end)

-- default tab
tabBtns["Mining"].BackgroundColor3=COL.acc; tabBtns["Mining"].TextColor3=COL.txt; pages["Mining"].Visible=true
updateToggleBtn()

if CONFIG.Enabled then start() end
-- tự chạy tiếp hàng đợi sau khi teleport đổi world (cần auto-execute của executor)
if CONFIG.QueueActive and #CONFIG.CraftQueue>0 and not CONFIG.Enabled then
    task.delay(2, function() setEnabled(true) end)
end
print(("[AutoFarm] UI đã nạp. hook=%s. Quặng trong DB: %d. Bấm %s để bật/tắt."):format(tostring(hookInstalled), ores and (function() local n=0 for _ in pairs(ores) do n=n+1 end return n end)() or 0, CONFIG.ToggleKey.Name))
