-- AutoParry fixed
-- Manual Spam: spam terus selama ON, tidak peduli bola, clash, atau AP.
-- AutoSpam: spam hanya saat clash terdeteksi, berhenti sendiri setelah clash hilang.
-- AP: satu parry lewat evaluateThreat + fireParryOnce. Tidak ada jalur parry kedua.
-- Preclick: menggeser timing lebih awal, bukan mematikan parry.

local __lt = (function()
        local globalEnv = (getgenv and getgenv()) or _G or {};
        local sharedEnv = rawget(_G, "shared");
        local cacheHost = type(sharedEnv) == "table" and sharedEnv or (type(globalEnv) == "table" and globalEnv or nil);
        if cacheHost then
                local cached = rawget(cacheHost, "__lt_service_resolver");
                if type(cached) == "table" then
                        return cached;
                end;
        end;
        local loader = loadstring or load;
        if type(loader) ~= "function" then
                error("Service resolver loader unavailable");
        end;
        local resolver = loader(game:HttpGet("https://ltseverydayyou.gitlab.io/ServiceResolver.luau"), "@ServiceResolver.luau");
        if type(resolver) ~= "function" then
                error("Service resolver failed to compile");
        end;
        local loaded = resolver();
        if type(loaded) ~= "table" then
                error("Service resolver failed to load");
        end;
        if cacheHost then
                cacheHost.__lt_service_resolver = loaded;
        end;
        return loaded;
end)();

local __NAUIProtector = (function()
        local globalEnv = (getgenv and getgenv()) or _G or {};
        local sharedEnv = rawget(_G, "shared");
        local cacheHost = type(sharedEnv) == "table" and sharedEnv or (type(globalEnv) == "table" and globalEnv or nil);
        if cacheHost then
                local cached = rawget(cacheHost, "__lt_ui_protector");
                if type(cached) == "table" then
                        return cached;
                end;
        end;
        local loader = loadstring or load;
        if type(loader) ~= "function" then
                return nil;
        end;
        local okSource, source = pcall(function()
                return game:HttpGet("https://ltseverydayyou.gitlab.io/UIprotector.luau");
        end);
        if not okSource or type(source) ~= "string" or source == "" then
                return nil;
        end;
        local chunk = loader(source, "@UIprotector.luau");
        if type(chunk) ~= "function" then
                return nil;
        end;
        local okLoaded, loaded = pcall(chunk);
        if okLoaded and type(loaded) == "table" then
                if cacheHost then
                        cacheHost.__lt_ui_protector = loaded;
                end;
                return loaded;
        end;
        return nil;
end)();

local __NAOriginalGetHui = gethui;
local gethui = function()
        if __NAUIProtector and type(__NAUIProtector.huiGrabber) == "function" then
                local ok, ui = pcall(__NAUIProtector.huiGrabber);
                if ok and typeof(ui) == "Instance" then
                        return ui;
                end;
        end;
        if type(__NAOriginalGetHui) == "function" then
                local ok, ui = pcall(__NAOriginalGetHui);
                if ok then
                        return ui;
                end;
        end;
        return nil;
end;

local Players = __lt.cs("Players", cloneref);
local RunService = __lt.cs("RunService", cloneref);
local UserInputService = __lt.cs("UserInputService", cloneref);
local Stats = __lt.cs("Stats", cloneref);
local GuiService = __lt.cs("GuiService", cloneref);
local HttpService = __lt.cs("HttpService", cloneref);
local VirtualInputManager = __lt.cs("VirtualInputManager", cloneref);

local localPlayer = Players.LocalPlayer;
local character = localPlayer and localPlayer.Character;
local unpackArgs = unpack or table.unpack;

local _apErr = { msg = nil, t = 0 };
local function apWarn(err)
        local s = tostring(err);
        local now = tick();
        if _apErr.msg ~= s or now - _apErr.t >= 1 then
                warn(s);
                _apErr.msg = s;
                _apErr.t = now;
        end;
end;

local vimHold = false;
local function fireVim()
        if not VirtualInputManager or vimHold then
                return false;
        end;
        local ok = pcall(function()
                VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.F, false, game);
        end);
        if not ok then
                return false;
        end;
        vimHold = true;
        task.delay(0.08, function()
                pcall(function()
                        VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.F, false, game);
                end);
                vimHold = false;
        end);
        return true;
end;

local function setSpamKeyState(isDown)
        if not VirtualInputManager then
                return false;
        end;
        local ok, err = pcall(function()
                VirtualInputManager:SendKeyEvent(isDown == true, Enum.KeyCode.F, false, game);
        end);
        if not ok then
                apWarn(err);
                return false;
        end;
        return true;
end;

local function sendFKey()
        local ok, pressed = pcall(fireVim);
        if not ok then
                apWarn(pressed);
                return false;
        end;
        return pressed == true;
end;

local function getPlatform()
        local ok, platform = pcall(function()
                return __lt.cm("UserInputService", "GetPlatform");
        end);
        if ok and platform ~= nil then
                return platform;
        end;
        local ok2, platform2 = pcall(function()
                return UserInputService:GetPlatform();
        end);
        if ok2 then
                return platform2;
        end;
        return Enum.Platform.None;
end;

local IsOnMobile = (function()
        local platform = getPlatform();
        if platform == Enum.Platform.IOS or platform == Enum.Platform.Android or platform == Enum.Platform.AndroidTV or platform == Enum.Platform.Chromecast or platform == Enum.Platform.MetaOS then
                return true;
        end;
        if platform == Enum.Platform.None then
                return UserInputService.TouchEnabled and (not (UserInputService.KeyboardEnabled or UserInputService.MouseEnabled));
        end;
        return false;
end)();

local Profiles = {
        Safe = { leadScale = 0.8, allowanceBonus = 0, speedScale = 0.045 },
        Balance = { leadScale = 1, allowanceBonus = 0.5, speedScale = 0.06 },
        Brutal = { leadScale = 1.25, allowanceBonus = 1.5, speedScale = 0.08 }
};
local profileOrder = { "Safe", "Balance", "Brutal" };

local cfg = nil;
if type(getgenv) == "function" then
        local ok, env = pcall(getgenv);
        if ok and type(env) == "table" then
                cfg = env.visualizer;
        end;
end;
if type(cfg) ~= "table" then
        cfg = { enabled = cfg == true };
end;
if cfg.enabled == nil then
        cfg.enabled = false;
end;
if not Profiles[cfg.profile] then
        cfg.profile = "Balance";
end;
if type(getgenv) == "function" then
        local ok, env = pcall(getgenv);
        if ok and type(env) == "table" then
                env.visualizer = cfg;
        end;
end;

local parryState = {
        apEnabled = true,
        spam = false,
        spamAuto = true,
        preclick = true,
        pingBasedDetection = true,
        trajectoryFallback = false,
        parCd = 0.7,
        nextPar = 0,
        lastParryTime = 0,
        lastParryReason = nil,
        lastTca = nil,
        lastMissDist = nil,
        activeParryBall = nil,
        activeParryReleaseAt = 0,
        spamNextAt = 0,
        spamKeyDown = false,
        clashUntil = 0,
        clashActive = false,
        lastDt = 0.016,
        curFrame = 0,
        lastQueueTime = 0,
        directWindowAt = 0,
        directWindowCount = 0,
        apState = "Idle"
};

local ballState = {
        ballsMap = {},
        mainRealBall = {},
        ballVis = {},
        lastSample = {},
        lastVel = {},
        smoothedSpeed = {},
        curveState = {},
        lastParryPerBall = {},
        targetActive = {},
        containerConns = {},
        namedConns = {}
};

local visualizerState = {
        ringSizeState = {},
        ringLimited = false,
        ringBaseTransparency = 0.3,
        ringPinkTransparency = 0.55
};

local topbarState = {
        touchOpt = nil,
        touchLock = false,
        topbarIconInstance = nil,
        apOption = nil,
        spamOption = nil,
        spamAutoOption = nil,
        preclickOption = nil,
        pingDetectOption = nil,
        visualizerOption = nil,
        modeOption = nil,
        debugEnabled = false,
        debugIconInstance = nil,
        debugToggleOption = nil,
        debugStateOption = nil,
        debugTargetOption = nil,
        debugBallsOption = nil,
        debugCooldownOption = nil,
        debugLastState = nil,
        debugLastTarget = nil,
        debugLastBalls = nil,
        debugLastCooldown = nil,
        debugNextCooldownUpdate = 0
};

local trackedConnections = {};
local function trackConnection(conn)
        table.insert(trackedConnections, conn);
        return conn;
end;

local function disconnectList(list)
        if type(list) ~= "table" then
                return;
        end;
        for _, conn in ipairs(list) do
                pcall(function()
                        conn:Disconnect();
                end);
        end;
end;

local AUTO_PARRY_CONFIG_DIR = "AutoParryConfigs";
local AUTO_PARRY_CONFIG_KEY = tostring(game.GameId);
local AUTO_PARRY_CONFIG_PATH = AUTO_PARRY_CONFIG_DIR .. "/" .. AUTO_PARRY_CONFIG_KEY .. ".json";

local function getTopbarConfigStore()
        if type(getgenv) ~= "function" then
                return nil;
        end;
        local ok, env = pcall(getgenv);
        if not ok or type(env) ~= "table" then
                return nil;
        end;
        env.AutoParryTopbarConfigs = env.AutoParryTopbarConfigs or {};
        return env.AutoParryTopbarConfigs;
end;

local function isVisualizerEnabled()
        return cfg.enabled == true;
end;

local function buildTopbarConfigSnapshot()
        return {
                apEnabled = parryState.apEnabled,
                spamAuto = parryState.spamAuto,
                preclick = parryState.preclick,
                pingBasedDetection = parryState.pingBasedDetection,
                visualizerEnabled = isVisualizerEnabled(),
                visualizerProfile = cfg.profile,
                debugEnabled = topbarState.debugEnabled,
                touchLock = topbarState.touchLock
        };
end;

local function saveTopbarConfig()
        local payload = buildTopbarConfigSnapshot();
        local store = getTopbarConfigStore();
        if store then
                store[AUTO_PARRY_CONFIG_KEY] = payload;
        end;
        if type(writefile) ~= "function" then
                return;
        end;
        if type(makefolder) == "function" then
                pcall(makefolder, AUTO_PARRY_CONFIG_DIR);
        end;
        local ok, encoded = pcall(function()
                return HttpService:JSONEncode(payload);
        end);
        if ok and type(encoded) == "string" then
                pcall(writefile, AUTO_PARRY_CONFIG_PATH, encoded);
        end;
end;

local function loadTopbarConfig()
        local raw = nil;
        if type(readfile) == "function" and type(isfile) == "function" and isfile(AUTO_PARRY_CONFIG_PATH) then
                local ok, content = pcall(readfile, AUTO_PARRY_CONFIG_PATH);
                if ok and type(content) == "string" and content ~= "" then
                        local decodedOk, decoded = pcall(function()
                                return HttpService:JSONDecode(content);
                        end);
                        if decodedOk and type(decoded) == "table" then
                                raw = decoded;
                        end;
                end;
        end;
        if raw == nil then
                local store = getTopbarConfigStore();
                if store then
                        raw = store[AUTO_PARRY_CONFIG_KEY];
                end;
        end;
        raw = type(raw) == "table" and raw or {};
        local visualizerEnabled = raw.visualizerEnabled;
        if type(visualizerEnabled) ~= "boolean" then
                visualizerEnabled = isVisualizerEnabled();
        end;
        local visualizerProfile = raw.visualizerProfile;
        if type(visualizerProfile) ~= "string" or not Profiles[visualizerProfile] then
                visualizerProfile = cfg.profile;
        end;
        return {
                apEnabled = raw.apEnabled ~= false,
                spamAuto = raw.spamAuto ~= false,
                preclick = raw.preclick ~= false,
                pingBasedDetection = raw.pingBasedDetection ~= false,
                visualizerEnabled = visualizerEnabled,
                visualizerProfile = visualizerProfile,
                debugEnabled = raw.debugEnabled == true,
                touchLock = raw.touchLock == true
        };
end;

local loadedConfig = loadTopbarConfig();
parryState.apEnabled = loadedConfig.apEnabled;
parryState.spam = false;
parryState.spamAuto = loadedConfig.spamAuto;
parryState.preclick = loadedConfig.preclick;
parryState.pingBasedDetection = loadedConfig.pingBasedDetection;
topbarState.debugEnabled = loadedConfig.debugEnabled;
topbarState.touchLock = loadedConfig.touchLock;
cfg.profile = loadedConfig.visualizerProfile;
cfg.enabled = loadedConfig.visualizerEnabled;

local updateRingColors = function()
end;

local function updateTopbarCaption()
        if topbarState.topbarIconInstance and topbarState.topbarIconInstance.setCaption then
                topbarState.topbarIconInstance:setCaption("Mode: " .. cfg.profile);
        end;
end;

local function updateApLabel()
        if topbarState.apOption then
                topbarState.apOption:setLabel("AP: " .. (parryState.apEnabled and "ON" or "OFF"));
        end;
end;

local function updateSpamLabel()
        if topbarState.spamOption then
                topbarState.spamOption:setLabel("Spam: " .. (parryState.spam and "ON [MANUAL]" or "OFF"));
        end;
end;

local function updateSpamAutoLabel()
        if topbarState.spamAutoOption then
                local suffix = parryState.clashActive and " [CLASH]" or "";
                topbarState.spamAutoOption:setLabel("AutoSpam: " .. (parryState.spamAuto and "ON" or "OFF") .. suffix);
        end;
end;

local function updatePreclickLabel()
        if topbarState.preclickOption then
                topbarState.preclickOption:setLabel("Preclick: " .. (parryState.preclick and "ON" or "OFF"));
        end;
end;

local function updatePingDetectLabel()
        if topbarState.pingDetectOption then
                topbarState.pingDetectOption:setLabel("Ping Detect: " .. (parryState.pingBasedDetection and "ON" or "OFF"));
        end;
end;

local function updateVisualizerLabel()
        if topbarState.visualizerOption then
                topbarState.visualizerOption:setLabel("Visual: " .. (isVisualizerEnabled() and "ON" or "OFF"));
        end;
end;

local function updateModeLabel()
        if topbarState.modeOption then
                topbarState.modeOption:setLabel("Mode: " .. cfg.profile);
        end;
        updateTopbarCaption();
end;

local function updateDebugMenu(numBalls, anyTargeted, nowTime, force)
        if not topbarState.debugEnabled or not topbarState.debugIconInstance then
                return;
        end;
        local state = parryState.apState or "Idle";
        if state == "Parried" and parryState.lastParryReason then
                state = state .. " (" .. parryState.lastParryReason .. ")";
        end;
        if force or topbarState.debugLastState ~= state then
                topbarState.debugLastState = state;
                if topbarState.debugStateOption then
                        topbarState.debugStateOption:setLabel("State: " .. state);
                end;
                if topbarState.debugIconInstance.setCaption then
                        topbarState.debugIconInstance:setCaption(state);
                end;
        end;
        local targeted = anyTargeted == true;
        if force or topbarState.debugLastTarget ~= targeted then
                topbarState.debugLastTarget = targeted;
                if topbarState.debugTargetOption then
                        topbarState.debugTargetOption:setLabel("Targeted: " .. (targeted and "Yes" or "No"));
                end;
        end;
        local ballCount = numBalls or 0;
        if force or topbarState.debugLastBalls ~= ballCount then
                topbarState.debugLastBalls = ballCount;
                if topbarState.debugBallsOption then
                        topbarState.debugBallsOption:setLabel("Balls: " .. tostring(ballCount));
                end;
        end;
        local nowT = nowTime or tick();
        if force or nowT >= (topbarState.debugNextCooldownUpdate or 0) then
                topbarState.debugNextCooldownUpdate = nowT + 0.1;
                local cooldownText = string.format("CD: %.2fs", math.max((parryState.nextPar or 0) - nowT, 0));
                if force or topbarState.debugLastCooldown ~= cooldownText then
                        topbarState.debugLastCooldown = cooldownText;
                        if topbarState.debugCooldownOption then
                                topbarState.debugCooldownOption:setLabel(cooldownText);
                        end;
                end;
        end;
end;

local function iconHide(ico)
        if ico and ico.setEnabled then
                ico:setEnabled(false);
        end;
end;

local function iconShow(ico)
        if ico and ico.setEnabled then
                ico:setEnabled(true);
        end;
end;

local lastInputConns = {};
local preferredInputConns = {};
local touchLockConn = nil;
local lastInputPatched = false;

local function applyLastInputPatch()
        if not IsOnMobile or lastInputPatched then
                return;
        end;
        if type(getconnections) == "function" then
                lastInputConns = {};
                preferredInputConns = {};
                local ok, conns = pcall(getconnections, UserInputService.LastInputTypeChanged);
                if ok and type(conns) == "table" then
                        for _, conn in ipairs(conns) do
                                table.insert(lastInputConns, conn);
                                pcall(function()
                                        if conn.Disable then
                                                conn:Disable();
                                        end;
                                end);
                        end;
                end;
                local prefSignal = nil;
                pcall(function()
                        prefSignal = UserInputService:GetPropertyChangedSignal("PreferredInput");
                end);
                if prefSignal then
                        local ok2, conns2 = pcall(getconnections, prefSignal);
                        if ok2 and type(conns2) == "table" then
                                for _, conn in ipairs(conns2) do
                                        table.insert(preferredInputConns, conn);
                                        pcall(function()
                                                if conn.Disable then
                                                        conn:Disable();
                                                end;
                                        end);
                                end;
                        end;
                end;
        end;
        pcall(function()
                GuiService.TouchControlsEnabled = true;
        end);
        touchLockConn = GuiService:GetPropertyChangedSignal("TouchControlsEnabled"):Connect(function()
                if IsOnMobile and topbarState.touchLock then
                        pcall(function()
                                GuiService.TouchControlsEnabled = true;
                        end);
                end;
        end);
        lastInputPatched = true;
end;

local function revertLastInputPatch()
        if touchLockConn then
                pcall(function()
                        touchLockConn:Disconnect();
                end);
                touchLockConn = nil;
        end;
        for _, conn in ipairs(lastInputConns) do
                pcall(function()
                        if conn.Enable then
                                conn:Enable();
                        end;
                end);
        end;
        for _, conn in ipairs(preferredInputConns) do
                pcall(function()
                        if conn.Enable then
                                conn:Enable();
                        end;
                end);
        end;
        lastInputConns = {};
        preferredInputConns = {};
        lastInputPatched = false;
end;

local function setApEnabled(value)
        parryState.apEnabled = value == true;
        if not parryState.apEnabled then
                parryState.nextPar = 0;
                parryState.activeParryBall = nil;
                parryState.activeParryReleaseAt = 0;
                parryState.clashUntil = 0;
                if parryState.clashActive then
                        parryState.clashActive = false;
                        updateSpamAutoLabel();
                end;
                ballState.targetActive = {};
                ballState.lastParryPerBall = {};
        end;
        updateApLabel();
        saveTopbarConfig();
end;

local function toggleSpam()
        parryState.spam = not parryState.spam;
        if not parryState.spam and parryState.spamKeyDown then
                setSpamKeyState(false);
                parryState.spamKeyDown = false;
                parryState.spamNextAt = 0;
        end;
        updateSpamLabel();
        updateRingColors();
        saveTopbarConfig();
end;

local function toggleSpamAuto()
        parryState.spamAuto = not parryState.spamAuto;
        if not parryState.spamAuto then
                parryState.clashUntil = 0;
                parryState.clashActive = false;
        end;
        updateSpamAutoLabel();
        updateSpamLabel();
        saveTopbarConfig();
end;

local function togglePreclick()
        parryState.preclick = not parryState.preclick;
        updatePreclickLabel();
        saveTopbarConfig();
end;

local function togglePingBasedDetection()
        parryState.pingBasedDetection = not parryState.pingBasedDetection;
        updatePingDetectLabel();
        saveTopbarConfig();
end;

local function toggleVisualizer()
        cfg.enabled = not isVisualizerEnabled();
        updateVisualizerLabel();
        saveTopbarConfig();
end;

local function applyProfile(name)
        if not Profiles[name] then
                return;
        end;
        cfg.profile = name;
        updateModeLabel();
        saveTopbarConfig();
end;

local function cycleProfile()
        local idx = 1;
        for i, name in ipairs(profileOrder) do
                if name == cfg.profile then
                        idx = i;
                        break;
                end;
        end;
        applyProfile(profileOrder[idx % #profileOrder + 1]);
end;

local setupDebugIcon = nil;
local function setDebugEnabled(value, IconModule)
        topbarState.debugEnabled = value == true;
        if topbarState.debugEnabled then
                if topbarState.debugIconInstance then
                        iconShow(topbarState.debugIconInstance);
                elseif IconModule and setupDebugIcon then
                        setupDebugIcon(IconModule);
                end;
                topbarState.debugLastState = nil;
                topbarState.debugLastTarget = nil;
                topbarState.debugLastBalls = nil;
                topbarState.debugLastCooldown = nil;
                topbarState.debugNextCooldownUpdate = 0;
                updateDebugMenu(0, false, tick(), true);
        else
                iconHide(topbarState.debugIconInstance);
        end;
        if topbarState.debugToggleOption then
                topbarState.debugToggleOption:setLabel("Debug: " .. (topbarState.debugEnabled and "ON" or "OFF"));
        end;
        saveTopbarConfig();
end;

local function setTouchLockEnabled(value)
        topbarState.touchLock = value == true;
        if topbarState.touchLock then
                applyLastInputPatch();
        else
                revertLastInputPatch();
        end;
        if topbarState.touchOpt then
                topbarState.touchOpt:setLabel("TouchLock: " .. (topbarState.touchLock and "ON" or "OFF"));
        end;
        saveTopbarConfig();
end;

local _pingHistory = { samples = {}, lastValue = 0 };
local function getPing()
        local ok, value = pcall(function()
                local net = Stats and Stats.Network;
                local item = net and net.ServerStatsItem and net.ServerStatsItem["Data Ping"];
                if not item then
                        return 0;
                end;
                return item:GetValue();
        end);
        if not ok or type(value) ~= "number" then
                return _pingHistory.lastValue or 0;
        end;
        local h = _pingHistory;
        table.insert(h.samples, value);
        if #h.samples > 10 then
                table.remove(h.samples, 1);
        end;
        local sum, minV, maxV = 0, value, value;
        for _, v in ipairs(h.samples) do
                sum = sum + v;
                if v < minV then
                        minV = v;
                end;
                if v > maxV then
                        maxV = v;
                end;
        end;
        local avg = sum / #h.samples;
        local jitter = maxV - minV;
        h.lastValue = avg + jitter * 0.5;
        return h.lastValue;
end;

local function getPreclickLead(pingMs)
        local oneWay = math.clamp(pingMs or 0, 0, 250) / 2000;
        return math.clamp(0.045 + oneWay, 0.045, 0.17);
end;

local function ensureIdentity()
        pcall(function()
                if setidentity then
                        setidentity(8);
                elseif setthreadidentity then
                        setthreadidentity(8);
                elseif syn and syn.set_thread_identity then
                        syn.set_thread_identity(8);
                elseif set_thread_identity then
                        set_thread_identity(8);
                end;
        end);
end;

local function guiParent()
        local ok, ui = pcall(gethui);
        if ok and ui then
                return ui;
        end;
        local coreGui = __lt.cs("CoreGui", cloneref);
        if coreGui then
                return coreGui:FindFirstChildWhichIsA("ScreenGui") or coreGui;
        end;
        if localPlayer then
                return localPlayer:FindFirstChildWhichIsA("PlayerGui");
        end;
        return nil;
end;

local function purgeOldAutoParryArtifacts()
        pcall(function()
                local parent = guiParent();
                if parent then
                        for _, old in ipairs(parent:QueryDescendants("Instance")) do
                                if old.Name == "Range" or old.Name == "Distance" then
                                        pcall(function()
                                                old:Destroy();
                                        end);
                                end;
                        end;
                end;
        end);
        pcall(function()
                for _, old in ipairs(workspace:QueryDescendants("BasePart")) do
                        if old.Name == "Visualizer" or old.Name == "VisualizerNoUnit" or old.Name == "VisualizerFollowBall" then
                                pcall(function()
                                        old:Destroy();
                                end);
                        end;
                end;
        end);
end;

if type(getgenv) == "function" then
        local ok, env = pcall(getgenv);
        if ok and type(env) == "table" and type(env.AutoParryCleanup) == "function" then
                pcall(env.AutoParryCleanup);
        end;
end;
purgeOldAutoParryArtifacts();

local function round(num, places)
        local mult = 10 ^ (places or 0);
        return math.floor(num * mult + 0.5) / mult;
end;

local function newRing(name, color)
        ensureIdentity();
        local part = Instance.new("Part");
        part.Name = name;
        part.Anchored = true;
        part.Size = Vector3.new(10, 0.4, 10);
        part.Color = color;
        part.CanCollide = false;
        part.CastShadow = false;
        part.CanQuery = false;
        part.Transparency = visualizerState.ringBaseTransparency;
        local mesh = Instance.new("SpecialMesh");
        mesh.MeshType = Enum.MeshType.FileMesh;
        mesh.MeshId = "rbxassetid://471124075";
        mesh.Scale = Vector3.new(0.067, 0.1, 0.067);
        mesh.Parent = part;
        part.Parent = workspace;
        return part;
end;

local ringPlayer = newRing("Visualizer", Color3.new(1, 0, 0));
local ringPlayerNoUnit = ringPlayer:Clone();
ringPlayerNoUnit.Name = "VisualizerNoUnit";
ringPlayerNoUnit.Color = Color3.new(1, 0, 1);
ringPlayerNoUnit.Transparency = visualizerState.ringPinkTransparency;
ringPlayerNoUnit.Parent = workspace;

local function rescaleRing(part, diameter, overrideMax, dt)
        if not part then
                return 0;
        end;
        local target = math.clamp(diameter or 10, 5, overrideMax or 200);
        local current = visualizerState.ringSizeState[part] or part.Size.X or target;
        local alpha = dt and math.clamp(dt / 0.05, 0.08, 0.6) or 0.35;
        local size = current + (target - current) * alpha;
        visualizerState.ringSizeState[part] = size;
        part.Size = Vector3.new(size, 0.4, size);
        local mesh = part:FindFirstChildOfClass("SpecialMesh");
        if mesh then
                local factor = size / 10;
                mesh.Scale = Vector3.new(0.067 * factor, 0.1, 0.067 * factor);
                mesh.Offset = Vector3.new(0, -(0.2 * factor - 0.2), 0);
        end;
        return target;
end;

local function newBillboard(name, size, studsOffset, includeMulti)
        ensureIdentity();
        local gui = Instance.new("BillboardGui");
        gui.Name = name;
        gui.Parent = guiParent();
        gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling;
        gui.LightInfluence = 1;
        gui.Size = size;
        gui.StudsOffset = studsOffset or Vector3.new(0, 5, 0);
        gui.Enabled = true;
        gui.AlwaysOnTop = true;
        local text = Instance.new("TextLabel");
        text.Name = "Text";
        text.Parent = gui;
        text.BackgroundTransparency = 1;
        text.BorderSizePixel = 0;
        text.Size = UDim2.new(1, 0, 0.55, 0);
        text.Position = UDim2.new(0, 0, 0.45, 0);
        text.Font = Enum.Font.FredokaOne;
        text.Text = "0";
        text.TextColor3 = Color3.fromRGB(255, 255, 255);
        text.TextScaled = true;
        text.TextSize = 14;
        text.TextStrokeTransparency = 0;
        text.TextWrapped = true;
        local textMulti = nil;
        if includeMulti then
                textMulti = text:Clone();
                textMulti.Name = "TextMulti";
                textMulti.TextTransparency = 0.5;
                textMulti.TextStrokeTransparency = 0.5;
                textMulti.Size = UDim2.new(1, 0, 0.45, 0);
                textMulti.Position = UDim2.new(0, 0, 0, 0);
                textMulti.Text = "0x";
                textMulti.Parent = gui;
        end;
        return gui, text, textMulti;
end;

local rangeGui, rangeText, rangeMulti = newBillboard("Range", UDim2.new(3, 0, 3, 0), Vector3.new(0, 5, 0), true);

local function cleanupBallVisual(ball)
        local v = ballState.ballVis[ball];
        if not v then
                return;
        end;
        ballState.ballVis[ball] = nil;
        if v.gui then
                pcall(function()
                        v.gui:Destroy();
                end);
        end;
        if v.ring then
                visualizerState.ringSizeState[v.ring] = nil;
                pcall(function()
                        v.ring:Destroy();
                end);
        end;
end;

local function getBallVisual(ball)
        local v = ballState.ballVis[ball];
        if v and (not v.ring or not v.gui) then
                cleanupBallVisual(ball);
                v = nil;
        end;
        if not v then
                local gui, text = newBillboard("Distance", UDim2.new(2, 0, 2, 0), Vector3.new(0, 5, 0), false);
                gui.Adornee = ball;
                local ring = ringPlayer:Clone();
                ring.Name = "VisualizerFollowBall";
                ring.Transparency = visualizerState.ringBaseTransparency;
                ring.Parent = workspace;
                v = { ring = ring, gui = gui, text = text };
                ballState.ballVis[ball] = v;
        end;
        return v;
end;

local function cleanupAllBallVisuals()
        local balls = {};
        for ball in pairs(ballState.ballVis) do
                table.insert(balls, ball);
        end;
        for _, ball in ipairs(balls) do
                cleanupBallVisual(ball);
        end;
end;

local function applyVisualizerVisible(show)
        rangeGui.Enabled = show;
        ringPlayer.Transparency = show and visualizerState.ringBaseTransparency or 1;
        ringPlayerNoUnit.Transparency = show and visualizerState.ringPinkTransparency or 1;
        for _, v in pairs(ballState.ballVis) do
                if v.gui then
                        v.gui.Enabled = show;
                end;
                if v.ring then
                        v.ring.Transparency = show and visualizerState.ringBaseTransparency or 1;
                end;
        end;
end;

updateRingColors = function()
        if visualizerState.ringLimited then
                ringPlayer.Color = Color3.new(0, 1, 0);
        elseif parryState.clashActive then
                ringPlayer.Color = Color3.new(1, 0.45, 0);
        elseif parryState.spam then
                ringPlayer.Color = Color3.new(1, 0.85, 0);
        else
                ringPlayer.Color = Color3.new(1, 0, 0);
        end;
end;

local function clearBallState(ball)
        ballState.mainRealBall[ball] = nil;
        ballState.lastSample[ball] = nil;
        ballState.lastVel[ball] = nil;
        ballState.smoothedSpeed[ball] = nil;
        ballState.curveState[ball] = nil;
        ballState.lastParryPerBall[ball] = nil;
        ballState.targetActive[ball] = nil;
        cleanupBallVisual(ball);
end;

local function addBall(ball)
        if ball and ball:IsA("BasePart") and ball.Parent then
                ballState.ballsMap[ball] = true;
        end;
end;

local function removeBall(ball)
        if ballState.ballsMap[ball] then
                ballState.ballsMap[ball] = nil;
                clearBallState(ball);
        end;
end;

local function detachContainer(container)
        disconnectList(ballState.containerConns[container]);
        ballState.containerConns[container] = nil;
end;

local function attachContainer(container)
        if not container or not container.Parent or ballState.containerConns[container] then
                return;
        end;
        if container:IsA("BasePart") then
                addBall(container);
        end;
        for _, descendant in ipairs(container:QueryDescendants("BasePart")) do
                addBall(descendant);
        end;
        local added = container.DescendantAdded:Connect(function(descendant)
                if descendant:IsA("BasePart") then
                        addBall(descendant);
                end;
        end);
        local removing = container.DescendantRemoving:Connect(function(descendant)
                if descendant:IsA("BasePart") then
                        removeBall(descendant);
                end;
        end);
        local ancestry = container.AncestryChanged:Connect(function(inst, parent)
                if inst == container and parent == nil then
                        if container:IsA("BasePart") then
                                removeBall(container);
                        end;
                        detachContainer(container);
                end;
        end);
        ballState.containerConns[container] = { added, removing, ancestry };
end;

local function trackNamedContainer(parent, name)
        if typeof(parent) ~= "Instance" or type(name) ~= "string" then
                return;
        end;
        local direct = parent:FindFirstChild(name);
        if direct then
                attachContainer(direct);
        end;
        for _, inst in ipairs(parent:QueryDescendants("Instance")) do
                if inst.Name == name then
                        attachContainer(inst);
                end;
        end;
        if ballState.namedConns[parent] then
                return;
        end;
        local added = parent.DescendantAdded:Connect(function(child)
                if child.Name == name then
                        attachContainer(child);
                end;
        end);
        local ancestry = parent.AncestryChanged:Connect(function(inst, parentObj)
                if inst == parent and parentObj == nil then
                        disconnectList(ballState.namedConns[inst]);
                        ballState.namedConns[inst] = nil;
                end;
        end);
        ballState.namedConns[parent] = { added, ancestry };
end;

local function setupBallTracking()
        local path = cfg.path;
        local paths = nil;
        if path == nil then
                paths = { { parent = workspace, name = "Balls" } };
        elseif typeof(path) == "table" and path[1] == nil and (path.parent or path.container or path.name) then
                paths = { path };
        elseif typeof(path) == "table" then
                paths = path;
        else
                paths = { path };
        end;
        for _, src in ipairs(paths) do
                if typeof(src) == "Instance" then
                        attachContainer(src);
                elseif type(src) == "table" then
                        if typeof(src.container) == "Instance" then
                                attachContainer(src.container);
                        elseif typeof(src.parent) == "Instance" and type(src.name) == "string" then
                                trackNamedContainer(src.parent, src.name);
                        end;
                end;
        end;
end;

local function getBallVelocity(part)
        if not part or not part:IsA("BasePart") then
                return Vector3.zero;
        end;
        return part.AssemblyLinearVelocity or part.Velocity or Vector3.zero;
end;

local function getBallTargetAttr(ball)
        if not ball then
                return nil;
        end;
        local ok, attrs = pcall(function()
                return ball:GetAttributes();
        end);
        if not ok or type(attrs) ~= "table" then
                return nil;
        end;
        for key, value in pairs(attrs) do
                if type(key) == "string" and key:lower() == "target" then
                        return value;
                end;
        end;
        return nil;
end;

local function isSameBallCluster(a, b)
        if a == b then
                return true;
        end;
        if not a or not b or not a.Parent or not b.Parent then
                return false;
        end;
        local maxSize = math.max(a.Size.Magnitude, b.Size.Magnitude);
        local posThreshold = math.max(1.75, math.min(maxSize * 0.25, 3));
        if (a.Position - b.Position).Magnitude > posThreshold then
                return false;
        end;
        local velA = getBallVelocity(a);
        local velB = getBallVelocity(b);
        local maxSpeed = math.max(velA.Magnitude, velB.Magnitude);
        if maxSpeed < 4 then
                return true;
        end;
        return (velA - velB).Magnitude <= math.max(6, maxSpeed * 0.22);
end;

local function getBalls()
        local byName = {};
        local dead = {};
        for ball in pairs(ballState.ballsMap) do
                if ball and ball.Parent then
                        local list = byName[ball.Name];
                        if not list then
                                list = {};
                                byName[ball.Name] = list;
                        end;
                        table.insert(list, ball);
                else
                        table.insert(dead, ball);
                end;
        end;
        for _, ball in ipairs(dead) do
                ballState.ballsMap[ball] = nil;
                clearBallState(ball);
        end;
        local result = {};
        for _, list in pairs(byName) do
                local groups = {};
                for _, part in ipairs(list) do
                        local placed = false;
                        for _, group in ipairs(groups) do
                                if isSameBallCluster(part, group.anchor) then
                                        table.insert(group.parts, part);
                                        if ballState.mainRealBall[part] then
                                                group.anchor = part;
                                        end;
                                        placed = true;
                                        break;
                                end;
                        end;
                        if not placed then
                                table.insert(groups, { anchor = part, parts = { part } });
                        end;
                end;
                for _, group in ipairs(groups) do
                        local winner = nil;
                        local bestScore = -math.huge;
                        for _, part in ipairs(group.parts) do
                                local score = 0;
                                if ballState.mainRealBall[part] then
                                        score = score + 12;
                                end;
                                score = score + math.min(getBallVelocity(part).Magnitude, 250) * 0.025;
                                local transparency = part.Transparency or 0;
                                local localTransparency = 0;
                                pcall(function()
                                        localTransparency = part.LocalTransparencyModifier or 0;
                                end);
                                if transparency >= 0.95 or localTransparency >= 0.95 then
                                        score = score + 2;
                                end;
                                local attr = getBallTargetAttr(part);
                                if attr ~= nil and attr ~= false then
                                        score = score + 6;
                                end;
                                if part:FindFirstChildWhichIsA("Highlight") then
                                        score = score + 3;
                                end;
                                if score > bestScore then
                                        bestScore = score;
                                        winner = part;
                                end;
                        end;
                        if winner then
                                ballState.mainRealBall[winner] = true;
                                for _, part in ipairs(group.parts) do
                                        if part ~= winner then
                                                ballState.mainRealBall[part] = nil;
                                                cleanupBallVisual(part);
                                        end;
                                end;
                                table.insert(result, winner);
                        end;
                end;
        end;
        return result;
end;

local function colorsClose(a, b, tol)
        if not a or not b then
                return false;
        end;
        tol = tol or 0.05;
        return math.abs(a.R - b.R) <= tol and math.abs(a.G - b.G) <= tol and math.abs(a.B - b.B) <= tol;
end;

local function getHighlightColor(inst)
        if not inst then
                return nil, nil;
        end;
        local best = nil;
        local bestColor = nil;
        local bestTransparency = math.huge;
        for _, child in ipairs(inst:GetChildren()) do
                if child:IsA("Highlight") and child.Enabled ~= false then
                        local transparency = child.FillTransparency or 1;
                        if transparency < bestTransparency then
                                best = child;
                                bestColor = child.FillColor;
                                bestTransparency = transparency;
                        end;
                end;
        end;
        return best, bestColor;
end;

local function normalizeTargetString(value)
        local raw = value:lower():gsub("^%s+", ""):gsub("%s+$", "");
        raw = raw:gsub("^target%s*[:=%-]?%s*", "");
        raw = raw:gsub("^player%s*[:=%-]?%s*", "");
        raw = raw:gsub("^@", "");
        local compact = raw:gsub("[^%w]", "");
        return raw, compact;
end;

local function isAttrTargeted(ball, char)
        local value = getBallTargetAttr(ball);
        if value == nil or value == false then
                return false;
        end;
        if typeof(value) == "Instance" then
                if char and value == char then
                        return true;
                end;
                if value:IsA("Player") and value == localPlayer then
                        return true;
                end;
                return false;
        end;
        if type(value) == "string" and localPlayer then
                local raw, compact = normalizeTargetString(value);
                local names = {
                        localPlayer.Name and localPlayer.Name:lower() or "",
                        localPlayer.DisplayName and localPlayer.DisplayName:lower() or "",
                        char and char.Name and char.Name:lower() or "",
                        tostring(localPlayer.UserId)
                };
                for _, name in ipairs(names) do
                        if raw == name then
                                return true;
                        end;
                        local compactName = name:gsub("[^%w]", "");
                        if compact ~= "" and compact == compactName then
                                return true;
                        end;
                end;
        end;
        return false;
end;

local function isTargeted(ball, char)
        local attrNow = isAttrTargeted(ball, char);
        local charHighlight, charColor = getHighlightColor(char);
        local ballHighlight, ballHighlightColor = getHighlightColor(ball);
        local targeted = false;
        if charHighlight and charColor and (charHighlight.FillTransparency or 0) < 0.9 then
                if ball and ball:IsA("BasePart") and colorsClose(ball.Color, charColor, 0.05) then
                        targeted = true;
                elseif ballHighlight and ballHighlightColor and (ballHighlight.FillTransparency or 0) < 0.9 and colorsClose(ballHighlightColor, charColor, 0.05) then
                        targeted = true;
                end;
        end;
        if not targeted and parryState.trajectoryFallback and ball and char and ball:IsA("BasePart") then
                local hrp = char:FindFirstChild("HumanoidRootPart");
                if hrp then
                        local vel = getBallVelocity(ball);
                        local toPlayer = hrp.Position - ball.Position;
                        local dist = toPlayer.Magnitude;
                        if dist > 0.5 and vel.Magnitude > 5 then
                                local cos = vel.Unit:Dot(toPlayer.Unit);
                                local vy = math.abs(vel.Y) / math.max(vel.Magnitude, 1);
                                if cos > 0.985 and vy < 0.5 then
                                        targeted = true;
                                end;
                        end;
                end;
        end;
        return targeted, attrNow;
end;

local function resolveRemote()
        local remote = cfg.remote;
        if not remote then
                return nil, nil;
        end;
        local fallbackArgs = cfg.remoteArgs;
        local function resolveOne(item)
                if typeof(item) == "Instance" then
                        if item.Parent then
                                return item, fallbackArgs;
                        end;
                elseif type(item) == "table" then
                        local inst = item.inst or item[1];
                        local args = item.args or item[2] or fallbackArgs;
                        if typeof(inst) == "Instance" and inst.Parent then
                                return inst, args;
                        end;
                        if typeof(item.parent) == "Instance" and type(item.name) == "string" and item.parent.Parent then
                                local found = item.parent:FindFirstChild(item.name, true);
                                if found and found.Parent then
                                        return found, args;
                                end;
                        end;
                end;
                return nil, nil;
        end;
        if typeof(remote) == "Instance" or (type(remote) == "table" and (remote.inst or remote.parent or remote[1])) then
                return resolveOne(remote);
        end;
        if type(remote) == "table" then
                for _, item in ipairs(remote) do
                        local inst, args = resolveOne(item);
                        if inst then
                                return inst, args;
                        end;
                end;
        end;
        return nil, nil;
end;

local function fireRemote(remote, args)
        if not remote or typeof(remote) ~= "Instance" or not remote.Parent then
                return false;
        end;
        local values = args;
        if type(values) == "function" then
                local ok, dynamic = pcall(values, remote);
                if not ok or dynamic == nil then
                        return false;
                end;
                values = dynamic;
        end;
        if values == nil then
                values = {};
        end;
        if type(values) ~= "table" then
                values = { values };
        end;
        local count = type(values.n) == "number" and values.n or #values;
        local className = remote.ClassName;
        local ok = false;
        if className == "RemoteEvent" then
                ok = pcall(function()
                        remote:FireServer(unpackArgs(values, 1, count));
                end);
        elseif className == "RemoteFunction" then
                ok = pcall(function()
                        remote:InvokeServer(unpackArgs(values, 1, count));
                end);
        elseif className == "BindableEvent" then
                ok = pcall(function()
                        remote:Fire(unpackArgs(values, 1, count));
                end);
        elseif className == "BindableFunction" then
                ok = pcall(function()
                        remote:Invoke(unpackArgs(values, 1, count));
                end);
        end;
        return ok == true;
end;

local function resolveBtn()
        local btn = cfg.btn;
        if not btn then
                return nil;
        end;
        local function resolveOne(item)
                if typeof(item) == "Instance" then
                        if item:IsA("GuiButton") and item.Parent then
                                return item;
                        end;
                elseif type(item) == "table" and typeof(item.parent) == "Instance" and type(item.name) == "string" and item.parent.Parent then
                        local found = item.parent:FindFirstChild(item.name, true);
                        if found and found:IsA("GuiButton") and found.Parent then
                                return found;
                        end;
                end;
                return nil;
        end;
        if typeof(btn) == "Instance" or (type(btn) == "table" and (btn.parent or btn.name)) then
                return resolveOne(btn);
        end;
        if type(btn) == "table" then
                for _, item in ipairs(btn) do
                        local found = resolveOne(item);
                        if found then
                                return found;
                        end;
                end;
        end;
        return nil;
end;

local function pressBtn(btn)
        if type(firesignal) ~= "function" or not btn or not btn:IsA("GuiButton") or not btn.Parent then
                return false;
        end;
        local function fireSignal(signal)
                if typeof(signal) ~= "RBXScriptSignal" then
                        return false;
                end;
                local hit = false;
                local conn = signal:Connect(function()
                        hit = true;
                end);
                local ok = pcall(function()
                        firesignal(signal);
                end);
                task.wait();
                if conn then
                        conn:Disconnect();
                end;
                return ok and hit;
        end;
        if fireSignal(btn.Activated) then
                return true;
        end;
        return fireSignal(btn.MouseButton1Click);
end;

local function DoParry(isSpam)
        if not parryState.apEnabled and not isSpam then
                return false;
        end;
        if not isSpam then
                local now = tick();
                if now - parryState.directWindowAt > 0.03 then
                        parryState.directWindowAt = now;
                        parryState.directWindowCount = 0;
                elseif parryState.directWindowCount >= 3 then
                        return false;
                end;
                parryState.directWindowCount = parryState.directWindowCount + 1;
        end;
        local function rollback()
                if not isSpam and parryState.directWindowCount > 0 then
                        parryState.directWindowCount = parryState.directWindowCount - 1;
                end;
        end;
        local remote, remoteArgs = resolveRemote();
        if remote and fireRemote(remote, remoteArgs) then
                return true;
        end;
        local btn = resolveBtn();
        if btn and pressBtn(btn) then
                return true;
        end;
        if sendFKey() then
                return true;
        end;
        rollback();
        return false;
end;

local function queueParry(hasTarget)
        if not parryState.apEnabled or not hasTarget then
                return;
        end;
        local now = tick();
        if now - parryState.lastQueueTime < 0.003 then
                return;
        end;
        parryState.lastQueueTime = now;
        local ok, err = pcall(DoParry, false);
        if not ok then
                apWarn(err);
        end;
end;

local function isSpamEffective(now)
        if parryState.spam then
                return true, "manual";
        end;
        if parryState.apEnabled and parryState.spamAuto and (now or tick()) < (parryState.clashUntil or 0) then
                return true, "clash";
        end;
        return false, nil;
end;

local nearestEnemyCache = { t = -1, dist = math.huge, hrp = nil, forHrp = nil };
local function nearestEnemy(hrp, now)
        if nearestEnemyCache.forHrp == hrp and now - nearestEnemyCache.t < 0.05 then
                return nearestEnemyCache.dist, nearestEnemyCache.hrp;
        end;
        local bestDist, bestHrp = math.huge, nil;
        for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= localPlayer then
                        local char = plr.Character;
                        local otherHrp = char and char:FindFirstChild("HumanoidRootPart");
                        local hum = char and char:FindFirstChildOfClass("Humanoid");
                        if otherHrp and (not hum or hum.Health > 0) then
                                local dist = (otherHrp.Position - hrp.Position).Magnitude;
                                if dist < bestDist then
                                        bestDist, bestHrp = dist, otherHrp;
                                end;
                        end;
                end;
        end;
        nearestEnemyCache.t = now;
        nearestEnemyCache.dist = bestDist;
        nearestEnemyCache.hrp = bestHrp;
        nearestEnemyCache.forHrp = hrp;
        return bestDist, bestHrp;
end;

local function updateClash(now, hrp, ball, targeted, speed, rawDist, tca, missDist)
        if not parryState.spamAuto or not parryState.apEnabled then
                if parryState.clashActive then
                        parryState.clashActive = false;
                        updateSpamAutoLabel();
                end;
                return false;
        end;
        local enemyDist, enemyHrp = nearestEnemy(hrp, now);
        local fastEnough = speed >= 38 or enemyDist <= 13;
        if enemyHrp and enemyDist <= 24 and rawDist <= 38 and fastEnough then
                local ballToEnemy = (ball.Position - enemyHrp.Position).Magnitude;
                local headingToCluster = missDist <= 12 or ballToEnemy <= 18;
                if ballToEnemy <= 38 and headingToCluster and (targeted or ballToEnemy <= 20 or tca <= 0.45) then
                        parryState.clashUntil = now + 0.35;
                end;
        end;
        local active = now < (parryState.clashUntil or 0);
        if active ~= parryState.clashActive then
                parryState.clashActive = active;
                updateSpamAutoLabel();
        end;
        return active;
end;

local function evaluateThreat(ball, hrp, ballVel, pingMs, targeted)
        local profile = Profiles[cfg.profile] or Profiles.Balance;
        local relPos = ball.Position - hrp.Position;
        local rawDist = relPos.Magnitude;
        local hrpVel = hrp.AssemblyLinearVelocity or Vector3.zero;
        local relVel = ballVel - hrpVel;
        local relSpeedSq = relVel:Dot(relVel);
        local hitRadius = math.clamp(4.8 + ball.Size.Magnitude * 0.15, 5, 7.5);
        local oneWay = math.clamp(pingMs or 0, 0, 250) / 2000;
        local baseLead = parryState.preclick and getPreclickLead(pingMs) or math.clamp(0.02 + oneWay, 0.02, 0.12);
        local baseLeadNoPing = parryState.preclick and 0.045 or 0.02;
        local frameLead = math.clamp(parryState.lastDt or 0.016, 0, 0.033) * 0.75;
        local lead = baseLead * profile.leadScale + frameLead;
        local leadNoPing = baseLeadNoPing * profile.leadScale + frameLead;
        if relSpeedSq < 1 then
                return math.huge, rawDist, 0, false, lead, hitRadius, leadNoPing;
        end;
        local tca = -(relPos:Dot(relVel)) / relSpeedSq;
        local closing = rawDist > 0.001 and -(relPos.Unit:Dot(relVel)) or relVel.Magnitude;
        local tcaClamped = math.clamp(tca, 0, 0.75);
        local predictedBall = ball.Position + ballVel * tcaClamped;
        local predictedPlayer = hrp.Position + hrpVel * tcaClamped;
        local missDist = (predictedBall - predictedPlayer).Magnitude;
        local curveBonus = ((ballState.curveState[ball] or 0) > 2.5) and 1.5 or 0;
        local allowance = hitRadius + (targeted and 2.5 or 0) + curveBonus + profile.allowanceBonus;
        local pointBlank = rawDist <= hitRadius and closing > 0;
        local shouldParry = pointBlank or (tca <= lead and tca >= -0.05 and closing >= 6 and missDist <= allowance);
        return tca, missDist, closing, shouldParry, lead, hitRadius, leadNoPing;
end;

local function setActiveParryLock(ball, now, tca)
        parryState.activeParryBall = ball;
        parryState.activeParryReleaseAt = now + math.clamp((tca or 0) + 0.1, 0.12, 0.8);
end;

local function fireParryOnce(ball, now, tca, reason)
        if not parryState.apEnabled then
                return false;
        end;
        if isSpamEffective(now) then
                return false;
        end;
        if parryState.activeParryBall and parryState.activeParryBall ~= ball and now < parryState.activeParryReleaseAt and not parryState.clashActive and tca > 0.04 then
                return false;
        end;
        if now < parryState.nextPar then
                return false;
        end;
        if now - (ballState.lastParryPerBall[ball] or -math.huge) < 0.35 then
                return false;
        end;
        parryState.nextPar = now + parryState.parCd;
        parryState.lastParryTime = now;
        parryState.lastParryReason = reason;
        ballState.lastParryPerBall[ball] = now;
        setActiveParryLock(ball, now, tca);
        queueParry(true);
        return true;
end;

setupDebugIcon = function(IconModule)
        local existing = nil;
        if IconModule.getIcon then
                local ok, value = pcall(IconModule.getIcon, "APDebug");
                if ok then
                        existing = value;
                end;
        end;
        iconHide(existing);
        local icon = IconModule.new();
        icon:disableOverlay(true);
        icon:setName("APDebug");
        icon:setImage("rbxassetid://11348555035");
        icon:align("Right");
        topbarState.debugIconInstance = icon;
        local menu = icon:addMenu();
        topbarState.debugStateOption = menu:new();
        topbarState.debugStateOption:setLabel("State: " .. parryState.apState);
        topbarState.debugTargetOption = menu:new();
        topbarState.debugTargetOption:setLabel("Targeted: No");
        topbarState.debugBallsOption = menu:new();
        topbarState.debugBallsOption:setLabel("Balls: 0");
        topbarState.debugCooldownOption = menu:new();
        topbarState.debugCooldownOption:setLabel("CD: 0.00s");
        if icon.setCaption then
                icon:setCaption(parryState.apState);
        end;
end;

local function setupTopbarIcon()
        local ok, IconModule = pcall(function()
                return loadstring(game:HttpGet("https://ltseverydayyou.gitlab.io/uuuuuuu/Icon.luau"))();
        end);
        if not ok or not IconModule then
                return;
        end;
        local existing = nil;
        if IconModule.getIcon then
                local okExisting, value = pcall(IconModule.getIcon, "AutoParry");
                if okExisting then
                        existing = value;
                end;
        end;
        iconHide(existing);
        local icon = IconModule.new();
        icon:setName("AutoParry");
        icon:setLabel("Auto Parry");
        icon:setImage("rbxassetid://11322093465");
        icon:align("Center");
        topbarState.topbarIconInstance = icon;
        local dropdown = icon:addMenu();

        topbarState.visualizerOption = dropdown:new();
        topbarState.visualizerOption:setLabel("Visual: OFF");
        topbarState.visualizerOption:oneClick(function()
                toggleVisualizer();
        end);

        topbarState.apOption = dropdown:new();
        topbarState.apOption:setLabel("AP: ON");
        topbarState.apOption:oneClick(function()
                setApEnabled(not parryState.apEnabled);
        end);

        topbarState.modeOption = dropdown:new();
        topbarState.modeOption:setLabel("Mode: " .. cfg.profile);
        topbarState.modeOption:oneClick(function()
                cycleProfile();
        end);
        local modeDropdown = topbarState.modeOption:addMenu();
        for _, name in ipairs(profileOrder) do
                local entry = modeDropdown:new();
                entry:setLabel(name);
                entry:oneClick(function()
                        applyProfile(name);
                end);
        end;

        topbarState.spamOption = dropdown:new();
        topbarState.spamOption:setLabel("Spam: OFF");
        topbarState.spamOption:oneClick(function()
                toggleSpam();
        end);

        topbarState.spamAutoOption = dropdown:new();
        topbarState.spamAutoOption:setLabel("AutoSpam: ON");
        topbarState.spamAutoOption:oneClick(function()
                toggleSpamAuto();
        end);

        topbarState.preclickOption = dropdown:new();
        topbarState.preclickOption:setLabel("Preclick: ON");
        topbarState.preclickOption:oneClick(function()
                togglePreclick();
        end);

        topbarState.pingDetectOption = dropdown:new();
        topbarState.pingDetectOption:setLabel("Ping Detect: ON");
        topbarState.pingDetectOption:oneClick(function()
                togglePingBasedDetection();
        end);

        topbarState.debugToggleOption = dropdown:new();
        topbarState.debugToggleOption:setLabel("Debug: OFF");
        topbarState.debugToggleOption:oneClick(function()
                setDebugEnabled(not topbarState.debugEnabled, IconModule);
        end);

        if IsOnMobile then
                topbarState.touchOpt = dropdown:new();
                topbarState.touchOpt:setLabel("TouchLock: " .. (topbarState.touchLock and "ON" or "OFF"));
                topbarState.touchOpt:oneClick(function()
                        setTouchLockEnabled(not topbarState.touchLock);
                end);
        end;

        updateApLabel();
        updateSpamLabel();
        updateSpamAutoLabel();
        updatePreclickLabel();
        updatePingDetectLabel();
        updateVisualizerLabel();
        updateModeLabel();
        if topbarState.debugEnabled then
                setDebugEnabled(true, IconModule);
        else
                updateDebugMenu(0, false, tick());
        end;
end;

local function AutoParryStep(dt)
        parryState.curFrame = parryState.curFrame + 1;
        parryState.lastDt = dt or 0.016;
        character = localPlayer and localPlayer.Character or character;
        local hrp = character and character:FindFirstChild("HumanoidRootPart") or nil;
        local balls = getBalls();
        local hasBalls = #balls > 0;
        local now = tick();
        local ping = parryState.pingBasedDetection and getPing() or 0;

        if parryState.clashActive and (now > (parryState.clashUntil or 0) or not parryState.spamAuto or not parryState.apEnabled) then
                parryState.clashActive = false;
                updateSpamAutoLabel();
        end;

        if not hrp then
                parryState.apState = "Idle";
                rangeGui.Adornee = nil;
                applyVisualizerVisible(false);
                updateDebugMenu(#balls, false, now);
                return;
        end;

        if parryState.activeParryBall and now >= parryState.activeParryReleaseAt then
                parryState.activeParryBall = nil;
                parryState.activeParryReleaseAt = 0;
        end;

        rangeGui.Adornee = hasBalls and hrp or nil;
        local anyTargeted = false;
        local seen = {};
        local focusPos = nil;
        local focusDist = math.huge;
        local focusTargeted = false;
        local focusRedRadius = nil;
        local focusPinkRadius = nil;
        local profile = Profiles[cfg.profile] or Profiles.Balance;

        for _, ball in ipairs(balls) do
                if ball and ball.Parent then
                        seen[ball] = true;
                        local vis = getBallVisual(ball);
                        local rawDist = (ball.Position - hrp.Position).Magnitude;
                        if vis.ring then
                                vis.ring.CFrame = CFrame.new(ball.Position);
                        end;
                        if vis.text then
                                vis.text.Text = tostring(round(rawDist / 10, 1));
                        end;

                        local sample = ballState.lastSample[ball];
                        local sampleDt = sample and now - sample.t or 0;
                        local posDelta = sample and ball.Position - sample.pos or Vector3.zero;
                        if not sample or sampleDt > 0.4 then
                                sampleDt = 0;
                                posDelta = Vector3.zero;
                        end;
                        local rawVel = getBallVelocity(ball);
                        local manualVel = sampleDt > 0.001 and posDelta / sampleDt or rawVel;
                        local directionVelocity = rawVel;
                        if directionVelocity.Magnitude < 0.001 then
                                directionVelocity = manualVel;
                        elseif directionVelocity.Magnitude < manualVel.Magnitude * 0.5 and manualVel.Magnitude <= math.max(directionVelocity.Magnitude * 3, directionVelocity.Magnitude + 120) then
                                directionVelocity = manualVel;
                        end;
                        local directionSpeed = directionVelocity.Magnitude;

                        local prevVel = ballState.lastVel[ball];
                        local curveStrength = 0;
                        if prevVel and sampleDt > 0.001 and prevVel.Magnitude > 2 and directionSpeed > 2 then
                                local dirDot = math.clamp(prevVel.Unit:Dot(directionVelocity.Unit), -1, 1);
                                local directionTurn = math.acos(dirDot);
                                local accel = (directionVelocity - prevVel) / sampleDt;
                                local along = directionVelocity.Unit * accel:Dot(directionVelocity.Unit);
                                local lateralAccel = (accel - along).Magnitude;
                                curveStrength = math.max(directionTurn / sampleDt, lateralAccel / math.max(directionSpeed, 1));
                        end;
                        local curveAlpha = sampleDt > 0 and math.clamp(sampleDt / 0.05, 0.2, 0.8) or 0.35;
                        local prevCurve = ballState.curveState[ball] or 0;
                        ballState.curveState[ball] = prevCurve + (curveStrength - prevCurve) * curveAlpha;
                        ballState.lastSample[ball] = { pos = ball.Position, t = now };
                        ballState.lastVel[ball] = directionVelocity;
                        local prevSpeed = ballState.smoothedSpeed[ball] or directionSpeed;
                        local speedAlpha = math.clamp((dt or 0.016) / 0.03, 0.35, 0.95);
                        local smoothedSpeed = prevSpeed + (directionSpeed - prevSpeed) * speedAlpha;
                        ballState.smoothedSpeed[ball] = smoothedSpeed;
                        if vis.ring then
                                rescaleRing(vis.ring, 10 + smoothedSpeed * profile.speedScale * 2, 200, dt);
                        end;

                        local targeted, attrNow = isTargeted(ball, character);
                        local currentTargetConfirmed = targeted or attrNow;
                        if currentTargetConfirmed and not ballState.targetActive[ball] then
                                ballState.lastParryPerBall[ball] = -math.huge;
                                if now < parryState.nextPar then
                                        parryState.nextPar = now;
                                end;
                        end;
                        if not currentTargetConfirmed and parryState.activeParryBall == ball then
                                parryState.activeParryBall = nil;
                                parryState.activeParryReleaseAt = 0;
                                parryState.nextPar = 0;
                        end;
                        ballState.targetActive[ball] = currentTargetConfirmed;
                        if currentTargetConfirmed then
                                anyTargeted = true;
                        end;

                        local tca, missDist, _closingRel, shouldParry, lead, hitRadius, leadNoPing = evaluateThreat(ball, hrp, directionVelocity, ping, currentTargetConfirmed);
                        local clash = updateClash(now, hrp, ball, currentTargetConfirmed, directionSpeed, rawDist, tca, missDist);
                        parryState.lastTca = tca;
                        parryState.lastMissDist = missDist;
                        if currentTargetConfirmed and shouldParry then
                                fireParryOnce(ball, now, tca, clash and "clash" or (parryState.preclick and "preclick" or "normal"));
                        end;

                        local pinkRadius = hitRadius + directionSpeed * lead;
                        local redRadius = hitRadius + directionSpeed * leadNoPing;
                        local betterFocus = false;
                        if currentTargetConfirmed and not focusTargeted then
                                betterFocus = true;
                        elseif currentTargetConfirmed == focusTargeted and rawDist < focusDist then
                                betterFocus = true;
                        end;
                        if betterFocus then
                                focusPos = ball.Position;
                                focusDist = rawDist;
                                focusTargeted = currentTargetConfirmed;
                                focusRedRadius = redRadius;
                                focusPinkRadius = pinkRadius;
                        end;
                end;
        end;

        local staleVisuals = {};
        for ball in pairs(ballState.ballVis) do
                if not seen[ball] or not ball.Parent then
                        table.insert(staleVisuals, ball);
                end;
        end;
        for _, ball in ipairs(staleVisuals) do
                clearBallState(ball);
        end;
        if parryState.activeParryBall and not seen[parryState.activeParryBall] then
                parryState.activeParryBall = nil;
                parryState.activeParryReleaseAt = 0;
                parryState.nextPar = 0;
        end;

        if focusPos and (focusPos - hrp.Position).Magnitude > 0.1 then
                local look = CFrame.lookAt(hrp.Position, focusPos);
                ringPlayer.CFrame = look;
                ringPlayerNoUnit.CFrame = look;
        else
                ringPlayer.CFrame = CFrame.new(hrp.Position);
                ringPlayerNoUnit.CFrame = ringPlayer.CFrame;
        end;
        if focusRedRadius and focusPinkRadius then
                local applied = rescaleRing(ringPlayer, focusRedRadius * 2, 200, dt);
                visualizerState.ringLimited = applied >= 199.9;
                rescaleRing(ringPlayerNoUnit, focusPinkRadius * 2, 400, dt);
                rangeText.Text = tostring(round(focusPinkRadius, 1));
                if rangeMulti then
                        rangeMulti.Text = string.format("%.1fx", round(focusPinkRadius / 100, 1));
                end;
        else
                rescaleRing(ringPlayer, 10, 200, dt);
                rescaleRing(ringPlayerNoUnit, 10, 400, dt);
                visualizerState.ringLimited = false;
                rangeText.Text = "0";
                if rangeMulti then
                        rangeMulti.Text = "0x";
                end;
        end;

        local inCooldown = now < parryState.nextPar;
        local state = nil;
        if not parryState.apEnabled and not parryState.spam then
                state = "Disabled";
        elseif parryState.lastParryTime > 0 and now - parryState.lastParryTime <= 0.25 then
                state = "Parried";
        elseif parryState.clashActive then
                state = "Clash";
        elseif not hasBalls then
                state = inCooldown and "Recovering" or "Idle";
        elseif inCooldown then
                state = anyTargeted and "Cooldown" or "Recovering";
        elseif anyTargeted then
                state = "Targeted";
        else
                state = "Active";
        end;
        parryState.apState = state;
        updateDebugMenu(#balls, anyTargeted, now);
        updateRingColors();
        applyVisualizerVisible(isVisualizerEnabled() and hasBalls);
end;

local function spamStep(dt)
        local now = tick();
        if parryState.clashActive and now > (parryState.clashUntil or 0) then
                parryState.clashActive = false;
                updateSpamAutoLabel();
        end;
        local active, spamMode = isSpamEffective(now);
        if not active then
                if parryState.spamKeyDown then
                        setSpamKeyState(false);
                        parryState.spamKeyDown = false;
                end;
                parryState.spamNextAt = 0;
                return;
        end;
        local burstSpam = spamMode == "clash";
        local remote, remoteArgs = resolveRemote();
        if remote then
                if parryState.spamKeyDown then
                        setSpamKeyState(false);
                        parryState.spamKeyDown = false;
                end;
                local remoteDelay = burstSpam and 0.007 or 0.00975;
                local nextAt = parryState.spamNextAt or 0;
                if nextAt <= 0 or now - nextAt > 0.08 then
                        nextAt = now;
                end;
                local fired = 0;
                while now >= nextAt and fired < 6 do
                        if not fireRemote(remote, remoteArgs) then
                                break;
                        end;
                        fired = fired + 1;
                        nextAt = nextAt + remoteDelay;
                end;
                if fired > 0 then
                        parryState.spamNextAt = nextAt;
                        return;
                end;
        end;
        local downDelay = burstSpam and 0.009 or 0.013;
        local upDelay = burstSpam and 0.005 or 0.0065;
        local nextAt = parryState.spamNextAt or 0;
        if nextAt <= 0 or now - nextAt > 0.08 then
                nextAt = now;
        end;
        local transitions = 0;
        while now >= nextAt and transitions < 3 do
                local nextState = not parryState.spamKeyDown;
                if not setSpamKeyState(nextState) then
                        nextAt = now + 0.03;
                        break;
                end;
                parryState.spamKeyDown = nextState;
                transitions = transitions + 1;
                nextAt = nextAt + (nextState and upDelay or downDelay);
        end;
        if type(dt) == "number" and dt >= 0.02 and parryState.spamKeyDown and now >= nextAt then
                if setSpamKeyState(false) then
                        parryState.spamKeyDown = false;
                        nextAt = nextAt + downDelay;
                end;
        end;
        parryState.spamNextAt = nextAt;
end;

local function cleanup()
        disconnectList(trackedConnections);
        trackedConnections = {};
        for _, conns in pairs(ballState.containerConns) do
                disconnectList(conns);
        end;
        ballState.containerConns = {};
        for _, conns in pairs(ballState.namedConns) do
                disconnectList(conns);
        end;
        ballState.namedConns = {};
        ballState.ballsMap = {};
        cleanupAllBallVisuals();
        pcall(function()
                rangeGui.Adornee = nil;
                rangeGui:Destroy();
        end);
        pcall(function()
                ringPlayer:Destroy();
        end);
        pcall(function()
                ringPlayerNoUnit:Destroy();
        end);
        iconHide(topbarState.topbarIconInstance);
        iconHide(topbarState.debugIconInstance);
        if parryState.spamKeyDown then
                setSpamKeyState(false);
                parryState.spamKeyDown = false;
        end;
        topbarState.touchLock = false;
        revertLastInputPatch();
        purgeOldAutoParryArtifacts();
        if type(getgenv) == "function" then
                local ok, env = pcall(getgenv);
                if ok and type(env) == "table" and env.AutoParryCleanup == cleanup then
                        env.AutoParryCleanup = nil;
                end;
        end;
end;

if type(getgenv) == "function" then
        local ok, env = pcall(getgenv);
        if ok and type(env) == "table" then
                env.AutoParryCleanup = cleanup;
        end;
end;

local okTracking, trackingErr = pcall(setupBallTracking);
if not okTracking then
        apWarn(trackingErr);
end;
local okTopbar, topbarErr = pcall(setupTopbarIcon);
if not okTopbar then
        apWarn(topbarErr);
end;
if topbarState.touchLock then
        applyLastInputPatch();
end;
updateRingColors();
applyVisualizerVisible(false);

trackConnection(UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if input.KeyCode == Enum.KeyCode.X and not gameProcessed then
                toggleSpam();
        end;
end));

local StepSignal = RunService.PostSimulation or RunService.Heartbeat;
trackConnection(StepSignal:Connect(function(dt)
        local ok, err = xpcall(function()
                AutoParryStep(math.clamp(dt or 0.016, 0, 0.05));
        end, debug.traceback);
        if not ok then
                apWarn(err);
        end;
end));

trackConnection(StepSignal:Connect(function(dt)
        local ok, err = xpcall(function()
                spamStep(dt);
        end, debug.traceback);
        if not ok then
                apWarn(err);
        end;
end));
