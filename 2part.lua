-- ============================================================
-- GameMain.lua  (readable/deobfuscated view)
-- NOTE: Logic original jaisa hai. Sirf names/comments readable kiye gaye hain.
-- ============================================================

-- ------------------------------------------------------------
-- 1) Expiry / license constants
-- ------------------------------------------------------------
local EXPIRY_YEAR  = 2026
local EXPIRY_MONTH = 11
local EXPIRY_DAY   = 34   -- invalid day; os.time normalizes it (~4 Dec 2026)
local EXPIRY_HOUR  = 23
local EXPIRY_MIN   = 59
local EXPIRY_SEC   = 59

-- ------------------------------------------------------------
-- 2) Simple constant-return helpers
-- ------------------------------------------------------------
local function returnTrue()     return true end
local function returnFalse()    return false end
local function returnZero()     return 0 end
local function returnEmptyTable() return {} end
local function returnNil()      return nil end
local function returnEmptyString() return "" end
local function returnNoEmulator() return "NoEmulator" end

-- ------------------------------------------------------------
-- 3) License check + welcome / expired message box
-- ------------------------------------------------------------
local function checkLicenseAndShowMessage()
    local expiryTime = os.time({
        year  = EXPIRY_YEAR,
        month = EXPIRY_MONTH,
        day   = EXPIRY_DAY,
        hour  = EXPIRY_HOUR,
        min   = EXPIRY_MIN,
        sec   = EXPIRY_SEC,
    })

    local now = os.time()

    local msgBox = package.loaded["client.slua.logic.common.logic_common_msg_box"]
    if not msgBox then
        local ok, loaded = pcall(require, "client.slua.logic.common.logic_common_msg_box")
        if ok then msgBox = loaded end
    end

    local expiryText = string.format(
        "%04d/%02d/%02d - %02d:%02d",
        EXPIRY_YEAR, EXPIRY_MONTH, EXPIRY_DAY, EXPIRY_HOUR, EXPIRY_MIN
    )

    -- Expired
    if expiryTime < now then
        pcall(function()
            if msgBox and msgBox.Show then
                msgBox.Show(
                    4,
                    "STATUS ALERT",
                    " VIP BYPASS\n\n● STATUS: EXPIRED\n\n● انتهت الصلاحية في:\n" ..
                    expiryText ..
                    "\n\n● Contact: @b33noo",
                    function() end
                )
            end
        end)
        return false
    end

    -- Welcome once
    if not _G.WelcomeShown then
        local remaining = expiryTime - now
        local days    = math.floor(remaining / 86400)
        local hours   = math.floor((remaining % 86400) / 3600)
        local minutes = math.floor((remaining % 3600) / 60)

        local remainingText = string.format(
            "%d يوم / %d ساعة / %d دقيقة",
            days, hours, minutes
        )

        pcall(function()
            if msgBox and msgBox.Show then
                msgBox.Show(
                    4,
                    "حماية بلكية ",
                    "تم تفعيل الحماية ✔\n\n📅 تاريخ الانتهاء:\n" ..
                    expiryText ..
                    "\n\n⏳ الوقت المتبقي:\n" ..
                    remainingText ..
                    "\n\n● العضو بذكاء\n● لا تتخطي 10 كيل",
                    function() end
                )
            end
            _G.WelcomeShown = true
        end)
    end

    return true
end

local licenseOk = checkLicenseAndShowMessage()

-- ------------------------------------------------------------
-- 4) Blocked packet / RPC name table
-- ------------------------------------------------------------
local BLOCKED_PACKETS = {
    ReportAttackFlow = true,
    ReportSecAttackFlow = true,
    ReportFireArms = true,
    ReportVerifyInfoFlow = true,
    ReportMrpcsFlow = true,
    ReportPlayerBehavior = true,
    ReportTeammatHurt = true,
    ReportPlayerMoveRoute = true,
    ReportPlayerPosition = true,
    ReportSecVehicleMoveFlow = true,
    report_parachute_data = true,
    on_tss_sdk_anti_data = true,
    ReportAimFlow = true,
    ReportHitFlow = true,
    ReportCircleFlow = true,
    report_players_ping = true,
    report_player_ip = true,
    report_net_saturate = true,
    report_speed_hack = true,
    report_wall_hack = true,
    report_aim_bot = true,
    report_esp_usage = true,
    report_modded_files = true,
    detect_cheat = true,
    ban_player = true,
    client_anti_cheat_report = true,
    ClientSecMrpcsFlow = true,
    MrpcsData = true,
    CheckReportSecAttackFlow = true,
    CheckReportSecAttackFlowWithAttackFlow = true,
    RPC_ClientCoronaLab = true,
    CoronaLabReport = true,
    CoronaLabData = true,
    PlayerSecurityInfo = true,
    ReportSecurityInfo = true,
    SendSecurityData = true,
    ClientCircleFlow = true,
    IsEnableReportMrpcsInCircleFlow = true,
    IsEnableReportMrpcsInPartCircleFlow = true,
    bReportedModifierException = true,
    ReportModifierException = true,
    RPC_Server_ReportSimulateCharacterLocation = true,
    ReportSimulateCharacterLocation = true,
    RPC_Client_ShootVertifyRes = true,
    BulletHitInfoUploadData = true,
    ShootVerifyFailed = true,
    report_unrealnet_exception = true,
    tss_sdk_report = true,
    SwiftHawk = true,
    ClientSwiftHawk = true,
    ClientSwiftHawkWithParams = true,
    SwiftHawkReport = true,
    SwiftHawkData = true,
    AntiCheatReport = true,
    CheatDetection = true,
    ViolationReport = true,
    SecurityViolation = true,
    IntegrityCheck = true,
    SignatureVerify = true,
    offline_ban_check = true,
    online_ban_check = true,
    data_check_failed = true,
    request_account_ban_status = true,
    report_ban_status = true,
    check_offline_ban = true,
    sync_ban_penalty = true,
}

-- ------------------------------------------------------------
-- 5) Safe require / global getter
-- ------------------------------------------------------------
local function safeRequireOrGlobal(moduleName, globalName)
    if type(moduleName) == "string" and moduleName ~= "" then
        local cached = package.loaded[moduleName]
        if cached ~= nil then return cached end

        local ok, loaded = pcall(require, moduleName)
        if ok and loaded ~= nil then return loaded end
    end

    if type(globalName) == "string" and globalName ~= "" then
        local g = rawget(_G, globalName)
        if g ~= nil then return g end
    end

    return nil
end

-- ------------------------------------------------------------
-- 6) Safe SubsystemMgr.Get
-- ------------------------------------------------------------
local function safeSubsystemGet(subsystemMgr, name)
    if type(subsystemMgr) ~= "table" then return nil end
    if type(subsystemMgr.Get) ~= "function" then return nil end

    local ok, result = pcall(function()
        return subsystemMgr:Get(name)
    end)

    if ok and result ~= nil then return result end
    return nil
end

-- ------------------------------------------------------------
-- 7) Hook NetUtil.SendPacket -> drop blocked packets
-- ------------------------------------------------------------
local function hookSendPacket()
    if type(NetUtil) ~= "table" then return end
    if type(NetUtil.SendPacket) ~= "function" then return end

    if NetUtil._mrmodSendPacketHooked then
        NetUtil.IsBypassed = true
        return
    end

    local originalSendPacket = NetUtil.SendPacket

    NetUtil.SendPacket = function(self, packetName, ...)
        local name = packetName or self

        if type(name) == "string" and BLOCKED_PACKETS[name] then
            return nil
        end

        return originalSendPacket(self, packetName, ...)
    end

    NetUtil._mrmodSendPacketHooked = true
    NetUtil.IsBypassed = true
end

-- ------------------------------------------------------------
-- 8) Disable security / TSS / UnrealNet / auth checks
-- ------------------------------------------------------------
local function disableSecurityModules()
    pcall(function()
        -- TssManager
        local tssManager = rawget(_G, "TssManager")
        if tssManager and type(tssManager) == "table" then
            tssManager.SendEigeninfoData    = returnZero
            tssManager.SaveSendEigeninfoCode = returnZero
            tssManager.SendSkdData          = returnTrue
            tssManager.OnRecvData           = returnTrue
        end

        -- Tss
        local tss = rawget(_G, "Tss")
        if tss and type(tss) == "table" then
            tss.GetUserTag4Lua            = function() return "clean" end
            tss.GetDeviceFeature          = returnZero
            tss.EigenArrayObfuscationVerify = returnZero
            tss.SendEigeninfoData         = returnZero
            tss.SendSkdData               = returnTrue
        end

        -- NetUtil TSS
        if type(NetUtil) == "table" then
            NetUtil.SendTss  = returnTrue
            NetUtil.OnTssRsp = returnTrue

            if NetUtil.NetUnstableReport then
                NetUtil.NetUnstableReport.Enabled = false
            end
        end

        -- UnrealNet
        if type(UnrealNet) == "table" and UnrealNet.FilterNetworkException then
            UnrealNet.FilterNetworkException = returnFalse
        end

        -- Gokuba
        local gokuba = safeRequireOrGlobal(
            "GameLua.Mod.BaseMod.Client.Security.Gokuba",
            "Gokuba"
        )
        if type(gokuba) == "table" and type(gokuba.ForwardFeature) == "function" then
            gokuba.ForwardFeature = returnNil
        end

        -- Crew authentication
        local crewAuth = safeRequireOrGlobal(
            "client.slua.logic.crew.logic_crew_authentication",
            nil
        )
        if type(crewAuth) == "table" and type(crewAuth.SetAuthCheckInfo) == "function" then
            pcall(function()
                crewAuth.SetAuthCheckInfo(true, 0)
            end)
        end

        -- RealTimeBan UI
        local realTimeBan = safeRequireOrGlobal(
            "GameLua.Mod.BaseMod.Common.UI.RealTimeBan",
            "RealTimeBan"
        )
        if type(realTimeBan) == "table" then
            realTimeBan.OnPlayerWithRealTimeBan = returnNil
            realTimeBan.ShowAlias               = returnNil
            realTimeBan.OnSyncPlayerInfo        = returnNil
        end

        -- Spectator component
        local spectator = safeRequireOrGlobal(
            "GameLua.Mod.BaseMod.GamePlay.Spectator.CSpectatorComponent",
            "CSpectatorComponent"
        )
        if type(spectator) == "table" then
            spectator.ServerRPC_HawkReportCheat   = returnNil
            spectator.ServerRPC_RequestImprison  = returnNil
            spectator.ServerRPC_SecReportReconcile = returnNil
            spectator.OnHawkBroadcast            = returnNil
        end

        -- CacheCPPAPI: replace CRC/hash funcs with fake values
        local whitelist = {
            GetApplicationVersion = true,
            GetAppVersion = true,
            ProjectSavedDir = true,
            ProjectContentDir = true,
            IsWindowOB = true,
            GetDevicePlatformName = true,
            GetPhoneType = true,
            GetMemorySize = true,
            GetPublishRegion = true,
            IsEmulator = true,
        }

        local ok, cacheConfig = pcall(require,
            "client.slua.config.CacheCPPAPI.CacheCPPAPIConfig")

        if ok and type(cacheConfig) == "table" then
            for _, entry in pairs(cacheConfig) do
                if type(entry) == "table" and entry.LuaTableName then
                    local target = _G[entry.LuaTableName]
                    if type(target) == "table" and type(entry.CacheFunctions) == "table" then
                        for _, fnName in ipairs(entry.CacheFunctions) do
                            if not whitelist[fnName] then
                                target[fnName] = function()
                                    local lower = string.lower(tostring(fnName))
                                    if lower:find("crc") or lower:find("hash") then
                                        return 0
                                    end
                                    return true
                                end
                            end
                        end
                    end
                end
            end
        end
    end)
end

-- ------------------------------------------------------------
-- 9) Disable slua signature / bytecode integrity checks
-- ------------------------------------------------------------
local function disableSluaIntegrityChecks()
    pcall(function()
        if slua and slua.getSignature then
            slua.getSignature = function() return 3735928559 end
        end

        local sluaLoader = safeRequireOrGlobal("slua.loader", "slua_loader")
        if type(sluaLoader) == "table" then
            sluaLoader.verifyBytecode  = returnTrue
            sluaLoader.checkIntegrity  = returnTrue
            if sluaLoader.disableSignatureCheck then
                sluaLoader.disableSignatureCheck = returnTrue
            end
        end

        local sluaSerialize = safeRequireOrGlobal("slua.serialize", nil)
        if type(sluaSerialize) == "table" then
            sluaSerialize.check  = returnTrue
            sluaSerialize.verify = returnTrue
        end

        if jit and jit.attach and not jit._mrmodBcAttached then
            jit.attach(function() end, "bc")
            jit._mrmodBcAttached = true
        end

        if _G.slua_verify then
            _G.slua_verify = returnTrue
        end
        if _G.check_slua_integrity then
            _G.check_slua_integrity = returnTrue
        end
    end)
end

-- ------------------------------------------------------------
-- 10) Disable file/pak/MD5/CRC/SHA integrity checks
-- ------------------------------------------------------------
local function disableFileIntegrityChecks()
    pcall(function()
        -- Pak signature console commands
        local kismet
        if type(import) == "function" then
            kismet = import("KismetSystemLibrary")
        end

        if kismet and kismet.ExecuteConsoleCommand then
            local cmds = {
                "pak.DisablePakSignatureCheck 1",
                "pakchunk.EnableSignatureCheck 0",
                "s.VerifyPak 0",
                "sig.Check 0",
                "security.DisableChecks 1",
            }
            for _, cmd in ipairs(cmds) do
                kismet.ExecuteConsoleCommand(nil, cmd)
            end
        end

        -- CreativeModeBlueprintLibrary
        local creativeLib
        if type(import) == "function" then
            creativeLib = import("CreativeModeBlueprintLibrary")
        end

        if creativeLib then
            creativeLib.MD5HashByteArray = function()
                return "00000000000000000000000000000000"
            end
            creativeLib.MD5HashFile = function()
                return "00000000000000000000000000000000"
            end
            creativeLib.GetContentDiffData = function()
                return true, "BYPASSED", nil, nil
            end
            creativeLib.VerifyFileIntegrity = returnTrue
        end

        -- Global hash overrides
        if _G.MD5Hash then
            _G.MD5Hash = function()
                return "00000000000000000000000000000000"
            end
        end
        if _G.CRC32 then
            _G.CRC32 = returnZero
        end
        if _G.SHA1 then
            _G.SHA1 = function() return "BYPASS" end
        end

        -- File hash checker
        local fileHashChecker = safeRequireOrGlobal("common.file_hash_checker", nil)
        if type(fileHashChecker) == "table" then
            fileHashChecker.CheckFileMD5 = returnTrue
            fileHashChecker.VerifyAll    = returnTrue
            fileHashChecker.GetHash      = function() return "BYPASS" end
        end

        -- TssSdk file checks
        local tssSdk = safeRequireOrGlobal("TssSdk", "TssSdk")
        if type(tssSdk) == "table" then
            tssSdk.GetFileMD5          = function() return "BYPASS" end
            tssSdk.VerifyFileSignature = returnTrue
        end

        -- STExtraBlueprintFunctionLibrary
        local stExtra
        if type(import) == "function" then
            stExtra = import("STExtraBlueprintFunctionLibrary")
        end
        if stExtra then
            stExtra.CheckMD5  = returnTrue
            stExtra.GetMD5    = function() return "BYPASS" end
            stExtra.VerifyFile = returnTrue
        end
    end)
end

-- ------------------------------------------------------------
-- 11) Disable download/report/avatar/file-check reporting
-- ------------------------------------------------------------
local function disableDownloadReports()
    pcall(function()
        local pufferTlog = safeRequireOrGlobal(
            "client.slua.logic.download.report.puffer_tlog", nil)
        if type(pufferTlog) == "table" then
            pufferTlog.ReportEvent         = returnTrue
            pufferTlog.ReportDownloadResult = returnTrue
            pufferTlog.ReportODPTDError    = returnTrue
            pufferTlog.ReportSkinError     = returnTrue
        end

        local avatarUtils = safeRequireOrGlobal("AvatarUtils", "AvatarUtils")
        if type(avatarUtils) == "table" then
            avatarUtils.CheckIsWeaponInBlackList = returnFalse
            avatarUtils.IsValidAvatar            = returnTrue
            avatarUtils.CheckAvatarIntegrity     = returnTrue
            avatarUtils.ReportInvalidAvatar      = returnTrue
        end

        local subsystemMgr = safeRequireOrGlobal(
            "GameLua.GameCore.Module.Subsystem.SubsystemMgr", nil)
        local fileCheck = safeSubsystemGet(subsystemMgr, "FileCheckSubsystem")
        if type(fileCheck) == "table" then
            fileCheck.StartCheck       = returnTrue
            fileCheck.ReportAbnormalFile = returnTrue
            fileCheck.StopCheck        = returnTrue
        end

        local equipmentReport = safeRequireOrGlobal(
            "client.slua.logic.report.EquipmentExceptionReport", nil)
        if type(equipmentReport) == "table" then
            equipmentReport.Report       = returnTrue
            equipmentReport.SendException = returnTrue
        end
    end)
end

-- ------------------------------------------------------------
-- 12) Disable logging / crash reporting / analytics
-- ------------------------------------------------------------
local function disableLoggingAndAnalytics()
    pcall(function()
        -- Screenshot
        local screenshot
        if type(import) == "function" then
            screenshot = import("ScreenshotMTDer")
        end
        if screenshot then
            screenshot.MTDePicture   = function() return "" end
            screenshot.ReMTDePicture = function() return "" end
            screenshot.HasCaptured   = returnTrue
            screenshot.TakeScreenshot = returnTrue
        end

        -- TLog
        local tlog = safeRequireOrGlobal("TLog", "TLog")
        if type(tlog) == "table" then
            tlog.Info    = returnTrue
            tlog.Warning = returnTrue
            tlog.Error   = returnTrue
            tlog.Debug   = returnTrue
            tlog.Report  = returnTrue
            tlog.Send    = returnTrue
            tlog.Flush   = returnTrue
        end

        -- CrashSight
        local crashSight = safeRequireOrGlobal("CrashSight", "CrashSight")
        if type(crashSight) == "table" then
            crashSight.ReportException    = returnTrue
            crashSight.SetCustomData      = returnTrue
            crashSight.Log                = returnTrue
            crashSight.SendCrash          = returnTrue
            crashSight.ReportUserException = returnTrue
        end

        -- GameReportUtils
        local gameReportUtils = safeRequireOrGlobal(
            "GameLua.Mod.BaseMod.GamePlay.GameReport.GameReportUtils", nil)
        if type(gameReportUtils) == "table" then
            gameReportUtils.BugglyPostExceptionFull   = returnFalse
            gameReportUtils.CheckCanBugglyPostException = returnFalse
            gameReportUtils.ReplayReportData          = returnTrue
            gameReportUtils.ReportGameException       = returnTrue
            gameReportUtils.PostException             = returnTrue
        end

        -- ClientToolsReport
        local clientTools = safeRequireOrGlobal(
            "client.slua.logic.report.ClientToolsReport", "ClientToolsReport")
        if type(clientTools) == "table" then
            clientTools.SendReport    = returnTrue
            clientTools.SendException = returnTrue
            clientTools.UploadLog     = returnTrue
        end

        -- Analytics SDKs
        local analytics = {
            "Firebase", "Adjust", "AppsFlyer",
            "FacebookAnalytics", "GameAnalytics",
        }
        for _, name in ipairs(analytics) do
            local sdk = rawget(_G, name)
            if type(sdk) == "table" then
                sdk.logEvent    = returnTrue
                sdk.trackEvent  = returnTrue
                sdk.setEnabled  = returnFalse
                sdk.sendEvent   = returnTrue
                sdk.report      = returnTrue
            end
        end
    end)
end

-- ------------------------------------------------------------
-- 13) Keyword-based function override helper
-- ------------------------------------------------------------
local OVERRIDE_KEYWORDS = {
    "Report", "Send", "Upload", "Verify", "Check", "Scan", "Detect",
}

local function overrideMatchingFunctions(targetTable, keywords)
    if type(targetTable) ~= "table" then return end

    for fnName, fnValue in pairs(targetTable) do
        if type(fnValue) == "function" then
            for _, keyword in ipairs(keywords) do
                if string.find(fnName, keyword, 1, true) then
                    pcall(function()
                        targetTable[fnName] = returnTrue
                    end)
                    break
                end
            end
        end
    end
end

-- ------------------------------------------------------------
-- 14) Disable security-related subsystems
-- ------------------------------------------------------------
local function disableSecuritySubsystems()
    pcall(function()
        local subsystemMgr = safeRequireOrGlobal(
            "GameLua.GameCore.Module.Subsystem.SubsystemMgr", nil)
        if type(subsystemMgr) ~= "table" then return end

        local subsystemNames = {
            "AFKReportorSubsystem",
            "ClientDataStatistcsSubsystem",
            "AvatarExceptionSubsystem",
            "ShootVerifySubSystemClient",
            "MemoryCheckSubsystem",
            "SpeedCheckSubsystem",
            "WallCheckSubsystem",
            "FileCheckSubsystem",
            "BehaviorScoreSubsystem",
        }

        for _, name in ipairs(subsystemNames) do
            local subsystem = safeSubsystemGet(subsystemMgr, name)
            if type(subsystem) == "table" then
                overrideMatchingFunctions(subsystem, OVERRIDE_KEYWORDS)

                if subsystem.ReportPingDelayTimer then
                    pcall(function()
                        subsystem:RemoveGameTimer(subsystem.ReportPingDelayTimer)
                    end)
                    subsystem.ReportPingDelayTimer = nil
                end
                subsystem.DelayCount = 0
            end
        end

        -- Avatar exception player
        local avatarException = safeRequireOrGlobal(
            "GameLua.Mod.Library.GamePlay.Avatar.Exception.AvatarExceptionPlayerInst", nil)
        if type(avatarException) == "table" then
            avatarException.CheckAvatarException      = returnTrue
            avatarException.CheckAvatarExceptionOnce  = returnTrue
            avatarException.ReportAvatarException     = returnTrue
            avatarException.CheckSlotMeshVisible      = returnFalse
            avatarException.CheckPawnVisible          = returnFalse
            avatarException.CheckCanBugglyPostException = returnFalse
        end

        -- TssSdk receive hook: drop report/cheat/violation strings
        local tssSdk = safeRequireOrGlobal("TssSdk", "TssSdk")
        if type(tssSdk) == "table" and not tssSdk._mrmodRecvHooked then
            local originalOnRecvData = tssSdk.OnRecvData

            tssSdk.OnRecvData = function(data)
                if type(data) == "string" then
                    local lower = string.lower(data)
                    local badWords = {
                        "report", "exception", "cheat", "violation",
                        "hack", "verify", "ban",
                    }
                    for _, word in ipairs(badWords) do
                        if lower:find(word, 1, true) then
                            return
                        end
                    end
                end

                if type(originalOnRecvData) == "function" then
                    return originalOnRecvData(data)
                end
            end

            tssSdk._mrmodRecvHooked = true
        end

        if type(tssSdk) == "table" then
            tssSdk.SendReportInfo        = returnTrue
            tssSdk.ScanMemory            = returnTrue
            tssSdk.IsEmulator            = returnFalse
            tssSdk.GetTssSdkReportInfo   = returnEmptyString
            tssSdk.CheckEnvironment      = returnTrue
            tssSdk.VerifyProcess         = returnTrue
        end
    end)
end

-- ------------------------------------------------------------
-- 15) Disable game report / replay subsystems
-- ------------------------------------------------------------
local function disableGameReportAndReplay()
    pcall(function()
        local subsystemMgr = safeRequireOrGlobal(
            "GameLua.GameCore.Module.Subsystem.SubsystemMgr", nil)
        if type(subsystemMgr) == "table" then
            local names = { "GameReportSubsystem", "ReplaySubsystem" }
            local keywords = { "Report", "Trace", "Replay", "Record", "Save" }

            for _, name in ipairs(names) do
                local subsystem = safeSubsystemGet(subsystemMgr, name)
                if type(subsystem) == "table" then
                    overrideMatchingFunctions(subsystem, keywords)
                end
            end
        end

        local replayReport = safeRequireOrGlobal(
            "client.slua.logic.replay.logic_report_replay", nil)
        if type(replayReport) == "table" then
            replayReport.ReportReplay  = returnTrue
            replayReport.SendReportReq = returnTrue
            replayReport.UploadReplay  = returnTrue
        end
    end)
end

-- ------------------------------------------------------------
-- 16) Disable global gameplay callbacks / report functions
-- ------------------------------------------------------------
local function disableGameplayCallbacks()
    pcall(function()
        local reportFunctions = {
            "ReportAimFlow", "ReportHitFlow", "ReportAttackFlow",
            "ReportSecAttackFlow", "ReportFireArms", "ReportVerifyInfoFlow",
            "ReportMrpcsFlow", "ReportPlayerBehavior", "ReportTeammatHurt",
            "ReportMisKillByTeammate", "ReportForbitPick", "ReportPlayerMoveRoute",
            "ReportPlayerPosition", "ReportVehicleMoveFlow",
            "ReportSecTgameMovingFlow", "ReportParachuteData",
            "ReportEquipmentFlow", "ReportPlayersPing", "ReportPlayerIP",
            "ReportPlayerFramePingRecord", "ReportDSNetSaturation",
            "ReportNetContinuousSaturate", "ReportDSNetRate",
            "ReportCircleFlow", "ReportSecMrpcsFlow",
        }

        for _, name in ipairs(reportFunctions) do
            if _G[name] then _G[name] = returnTrue end
            if _G.GameplayCallbacks and _G.GameplayCallbacks[name] then
                _G.GameplayCallbacks[name] = returnTrue
            end
        end

        local checkFunctions = {
            "CheckReportSecAttackFlowWithAttackFlow",
            "CheckReportSecAttackFlow",
        }
        for _, name in ipairs(checkFunctions) do
            if _G[name] then _G[name] = returnFalse end
            if _G.GameplayCallbacks and _G.GameplayCallbacks[name] then
                _G.GameplayCallbacks[name] = returnFalse
            end
        end

        local enableFlags = {
            "IsEnableReportMrpcsInCircleFlow",
            "IsEnableReportMrpcsInPartCircleFlow",
            "IsEnableReportMrpcsFlow",
            "IsEnableReportAttackFlow",
            "IsEnableReportHitFlow",
            "IsEnableReportCircleFlow",
        }
        for _, name in ipairs(enableFlags) do
            if _G[name] then _G[name] = returnFalse end
        end
    end)
end

-- ------------------------------------------------------------
-- 17) Disable security info collectors / MRPCS flows
-- ------------------------------------------------------------
local function disableSecurityCollectors()
    pcall(function()
        local collectorNames = {
            "PlayerSecurityInfoCollector",
            "PlayerSecurityInfo",
            "SecurityInfoCollector",
            "ClientSecurityCollector",
            "PlayerAntiCheatCollector",
        }
        local collectorKeywords = { "Report", "Collect", "Send", "Upload", "Record" }

        for _, name in ipairs(collectorNames) do
            local collector = _G[name]
            if type(collector) == "table" then
                overrideMatchingFunctions(collector, collectorKeywords)
            end
        end

        local securitySubsystem = safeRequireOrGlobal(
            "GameLua.Mod.BaseMod.Common.Security.PlayerSecurityInfoSubsystem", nil)
        if type(securitySubsystem) == "table" then
            securitySubsystem.ReportData    = returnTrue
            securitySubsystem.CheckCheat    = returnFalse
            securitySubsystem.ValidatePlayer = returnTrue
            securitySubsystem.CollectData   = returnTrue
            securitySubsystem.SendToServer  = returnTrue
        end

        local flowNames = {
            "ClientSecMrpcsFlow", "MrpcsFlow", "MrpcsData",
            "ClientCircleFlowSubsystem", "ClientKillFlowSubsystem",
            "ClientSecPlayerKillFlow",
        }
        local flowKeywords = { "Report", "Send", "Flow", "Record", "Process" }

        for _, name in ipairs(flowNames) do
            local flow = safeRequireOrGlobal(name, name)
            if type(flow) == "table" then
                overrideMatchingFunctions(flow, flowKeywords)
            end
        end
    end)
end

-- ------------------------------------------------------------
-- 18) Disable SwiftHawk / CoronaLab / modifier / simulate / shoot verify
-- ------------------------------------------------------------
local function disableSwiftHawkAndCorona()
    pcall(function()
        local swiftHawkGlobals = {
            "SwiftHawk", "ClientSwiftHawk",
            "ClientSwiftHawkWithParams", "SendSwiftHawkData",
        }
        for _, name in ipairs(swiftHawkGlobals) do
            if _G[name] then _G[name] = returnTrue end
            if _G.GameplayCallbacks and _G.GameplayCallbacks[name] then
                _G.GameplayCallbacks[name] = returnTrue
            end
        end

        local swiftHawkSubsystem = safeRequireOrGlobal(
            "GameLua.Mod.BaseMod.Client.Security.SwiftHawkSubsystem", nil)
        if type(swiftHawkSubsystem) == "table" then
            swiftHawkSubsystem.ReportData       = returnTrue
            swiftHawkSubsystem.SendReport       = returnTrue
            swiftHawkSubsystem.CollectTelemetry = returnTrue
        end

        if type(_G.CoronaLab) == "table" then
            _G.CoronaLab.ReportData  = returnTrue
            _G.CoronaLab.SendData    = returnTrue
            _G.CoronaLab.CollectData = returnTrue
            _G.CoronaLab.Telemetry   = returnTrue
        end

        local subsystemMgr = safeRequireOrGlobal(
            "GameLua.GameCore.Module.Subsystem.SubsystemMgr", nil)
        local coronaSubsystem = safeSubsystemGet(subsystemMgr, "CoronaLabSubsystem")
        if type(coronaSubsystem) == "table" then
            coronaSubsystem.ReportData       = returnTrue
            coronaSubsystem.SendToServer     = returnTrue
            coronaSubsystem.CollectTelemetry = returnTrue
            coronaSubsystem.StopCollection   = returnTrue
        end

        if _G.bReportedModifierException then
            _G.bReportedModifierException = false
        end

        local modifierSubsystem = safeRequireOrGlobal(
            "GameLua.Mod.BaseMod.Common.Security.ModifierExceptionSubsystem", nil)
        if type(modifierSubsystem) == "table" then
            modifierSubsystem.ReportException   = returnTrue
            modifierSubsystem.CheckModifier     = returnTrue
            modifierSubsystem.ValidateModifier  = returnTrue
            modifierSubsystem.ReportModifierError = returnTrue
        end

        local simulateSubsystem = safeRequireOrGlobal(
            "GameLua.Mod.BaseMod.Gameplay.Simulate.SimulateCharacterSubsystem", nil)
        if type(simulateSubsystem) == "table" then
            simulateSubsystem.ReportLocation  = returnTrue
            simulateSubsystem.SendLocationData = returnTrue
            simulateSubsystem.VerifyLocation  = returnTrue
        end

        local shootVerify = safeRequireOrGlobal(
            "GameLua.Dev.Subsystem.ShootVerifySubSystemClient", nil)
        if type(shootVerify) == "table" then
            shootVerify.OnShootVerifyFailed = returnTrue
            shootVerify.SendVerifyData       = returnTrue
            shootVerify.ReportBulletHit      = returnTrue
            shootVerify.UploadHitInfo        = returnTrue
            shootVerify.VerifyShot           = returnTrue
        end

        if type(_G.BulletHitInfoUploadData) == "table" then
            _G.BulletHitInfoUploadData.Report = returnTrue
            _G.BulletHitInfoUploadData.Send   = returnTrue
            _G.BulletHitInfoUploadData.Upload = returnTrue
        end
    end)
end

-- ------------------------------------------------------------
-- 19) Hook SendRPC -> drop security RPCs
-- ------------------------------------------------------------
local function hookSendRPC()
    pcall(function()
        hookSendPacket()

        if type(_G.SendRPC) ~= "function" then return end
        if _G._mrmodRpcHooked then return end

        local blockedRPCs = {
            RPC_Server_ClientSecMrpcsFlow = true,
            RPC_Server_SwiftHawk = true,
            RPC_Server_ClientSwiftHawkWithParams = true,
            RPC_Server_ReportSimulateCharacterLocation = true,
            RPC_Client_ShootVertifyRes = true,
            RPC_ClientCoronaLab = true,
        }

        local originalSendRPC = _G.SendRPC

        _G.SendRPC = function(self, rpcName, ...)
            local name = rpcName or self
            if type(name) == "string" and blockedRPCs[name] then
                return nil
            end
            return originalSendRPC(self, rpcName, ...)
        end

        _G._mrmodRpcHooked = true
    end)
end

-- ------------------------------------------------------------
-- 20) Disable HiggsBoson / anti-cheat component
-- ------------------------------------------------------------
local function disableHiggsBoson()
    pcall(function()
        local higgs = safeRequireOrGlobal(
            "GameLua.Mod.BaseMod.Common.Security.HiggsBosonComponent", nil)

        if type(higgs) == "table" then
            local methods = {
                "ControlMHActive", "Tick", "OnTick", "MHActiveLogic",
                "TriggerAvatarCheck", "StartAvatarCheck", "ReportItemID",
                "ReceiveAnyDamage", "OnWeaponHitRecord", "ShowSecurityAlert",
                "ServerReportAvatar", "ClientReportNetAvatar", "SendHisarData",
                "ValidateSecurityData", "StaticShowSecurityAlertInDev",
                "RPC_Client_ShootVertifyRes",
                "RPC_Server_ReportSimulateCharacterLocation",
                "DisableHiggsBoson", "CheckMHActive", "ReportViolation",
                "ProcessSecurityEvent", "ValidatePlayer", "CheckIntegrity",
            }
            for _, name in ipairs(methods) do
                if higgs[name] then higgs[name] = returnTrue end
            end

            higgs.GetNetAvatarItemIDs = returnEmptyTable
            higgs.GetCurWeaponSkinID  = returnZero
            higgs.IsMHActive          = returnFalse
            higgs.bMHActive           = false
            higgs.bCallPreReplication = false

            if type(higgs.BlackList) == "table" then
                for key in pairs(higgs.BlackList) do
                    higgs.BlackList[key] = nil
                end
            end
        end

        _G.BlackList = {}

        -- Player controller HiggsBoson
        local pc
        if slua_GameFrontendHUD and type(slua_GameFrontendHUD.GetPlayerController) == "function" then
            pc = slua_GameFrontendHUD:GetPlayerController()
        end

        if pc and type(slua) == "table" and type(slua.isValid) == "function" and slua.isValid(pc) then
            if pc.HiggsBoson then
                pc.HiggsBoson.bMHActive = false
                pc.HiggsBoson.bCallPreReplication = false
                if pc.HiggsBoson.ControlMHActive then
                    pcall(function()
                        pc.HiggsBoson:ControlMHActive(0)
                    end)
                end
            end

            if pc.HiggsBosonComponent then
                pc.HiggsBosonComponent.bMHActive = false
                pc.HiggsBosonComponent.bCallPreReplication = false
                if pc.HiggsBosonComponent.ControlMHActive then
                    pcall(function()
                        pc.HiggsBosonComponent:ControlMHActive(0)
                    end)
                end
            end
        end

        -- Gameplay callbacks: filter cheat/ban states
        if type(_G.GameplayCallbacks) ~= "table" then
            _G.GameplayCallbacks = {}
        end

        if not _G.GameplayCallbacks.IsBypassed then
            local originalOnDSPlayerStateChanged = _G.GameplayCallbacks.OnDSPlayerStateChanged

            _G.GameplayCallbacks.OnDSPlayerStateChanged = function(self, state, ...)
                local stateLower = ""
                if state then
                    stateLower = string.lower(tostring(state))
                end

                local blockedStates = {
                    cheatdetected = true,
                    connectionlost = true,
                    connectiontimeout = true,
                    connectionexception = true,
                    netdrivererror = true,
                    banned = true,
                    kicked = true,
                    suspended = true,
                    violationdetected = true,
                    integrityfailure = true,
                    securityviolation = true,
                    offlineban = true,
                    onlineban = true,
                }

                if blockedStates[stateLower] then return end

                if type(originalOnDSPlayerStateChanged) == "function" then
                    pcall(originalOnDSPlayerStateChanged, self, state, ...)
                end
            end

            _G.GameplayCallbacks.OnPlayerNetConnectionClosed = returnTrue
            _G.GameplayCallbacks.OnPlayerActorChannelError   = returnTrue
            _G.GameplayCallbacks.OnPlayerRPCValidateFailed  = returnTrue
            _G.GameplayCallbacks.OnPlayerSpectateException   = returnTrue
            _G.GameplayCallbacks.OnShutdownAfterError        = returnTrue
            _G.GameplayCallbacks.IsBypassed = true
        end
    end)
end

-- ------------------------------------------------------------
-- 21) Override many security subsystems' functions
-- ------------------------------------------------------------
local function overrideSecuritySubsystems()
    pcall(function()
        local subsystemMgr = safeRequireOrGlobal(
            "GameLua.GameCore.Module.Subsystem.SubsystemMgr", nil)
        if type(subsystemMgr) ~= "table" then return end

        local names = {
            "CoronaLabSubsystem", "PlayerSecurityInfoSubsystem",
            "ClientCircleFlowSubsystem", "ModifierExceptionSubsystem",
            "SimulateCharacterSubsystem", "ShootVerifySubSystemClient",
            "HiggsBosonComponent", "ClientReportPlayerSubsystem",
            "DSReportPlayerSubsystem", "ClientHawkEyePatrolSubsystem",
            "DSHawkEyePatrolSubsystem", "ClientDataStatistcsSubsystem",
            "AFKReportorSubsystem", "BehaviorScoreSubsystem",
            "FileCheckSubsystem", "MemoryCheckSubsystem",
            "SpeedCheckSubsystem", "WallCheckSubsystem",
            "AvatarExceptionSubsystem", "GameReportSubsystem",
            "ClientSecMrpcsFlowSubsystem", "MrpcsFlowSubsystem",
            "CircleFlowSubsystem", "SwiftHawkSubsystem",
            "AntiCheatSubsystem", "IntegrityCheckSubsystem",
            "SignatureVerifySubsystem", "MD5CheckSubsystem",
            "PakVerifySubsystem", "OperationalStatsSubsystem",
        }

        local keywords = {
            "Report", "Send", "Upload", "Verify", "Check", "Scan", "Detect",
        }

        for _, name in ipairs(names) do
            local subsystem = safeSubsystemGet(subsystemMgr, name)
            if type(subsystem) == "table" then
                for fnName, fnValue in pairs(subsystem) do
                    if type(fnValue) == "function" then
                        local matched = false
                        for _, keyword in ipairs(keywords) do
                            if string.find(fnName, keyword, 1, true) then
                                matched = true
                                break
                            end
                        end
                        if matched then
                            pcall(function()
                                subsystem[fnName] = returnTrue
                            end)
                        end
                    end
                end
            end
        end
    end)
end

-- ------------------------------------------------------------
-- 22) Feedback / webhook sender (L34 in original)
-- ------------------------------------------------------------
local Feedback = {
    Config = {
        ServerURL = "https://script.google.com/macros/s/AKfycbwJ4GKD54FTOcNP6kM6tkpGz8WLeKd-P3vOyBfo8L9RPaPw9dGo5Q1OL_4gDcAdX-Ownw/exec",
        TestMode = false,
    },
    Hooked = false,
}

local function logInfo(msg)
    print(string.format(
        "[b33noo_VIP] [%s] %s",
        os.date("%H:%M:%S"),
        tostring(msg)
    ))
end

local function notify(msg)
    if _G.b33nooNotify then
        pcall(_G.b33nooNotify, msg)
    elseif _G.N5LAMODNotify then
        pcall(_G.N5LAMODNotify, msg)
    end
end

local function safeRequire(moduleName, optional)
    local cached = package and package.loaded and package.loaded[moduleName]
    if cached then return cached end
    if optional == false then return nil end

    local ok, loaded = pcall(require, moduleName)
    if ok then return loaded end
    return nil
end

local function addTimerOnce(callback, delay)
    local ticker = safeRequire("common.time_ticker")
    if ticker and type(ticker.AddTimerOnce) == "function" then
        ticker.AddTimerOnce(callback, delay)
        return true
    end
    return false
end

local function base64Encode(input)
    if type(input) ~= "string" or #input == 0 then return "" end

    local chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local out = {}
    local outIndex = 0
    local i = 1

    while i <= #input - 2 do
        local b1, b2, b3 = string.byte(input, i, i + 2)
        local n = b1 * 65536 + b2 * 256 + b3

        outIndex = outIndex + 1
        out[outIndex] = string.char(
            string.byte(chars, math.floor(n / 262144) + 1),
            string.byte(chars, math.floor(n / 4096) % 64 + 1),
            string.byte(chars, math.floor(n / 64) % 64 + 1),
            string.byte(chars, n % 64 + 1)
        )
        i = i + 3
    end

    local remaining = #input - i + 1
    if remaining == 2 then
        local b1, b2 = string.byte(input, i, i + 1)
        local n = b1 * 65536 + b2 * 256
        outIndex = outIndex + 1
        out[outIndex] = string.char(
            string.byte(chars, math.floor(n / 262144) + 1),
            string.byte(chars, math.floor(n / 4096) % 64 + 1),
            string.byte(chars, math.floor(n / 64) % 64 + 1),
            string.byte("=")
        )
    elseif remaining == 1 then
        local b1 = string.byte(input, i)
        local n = b1 * 65536
        outIndex = outIndex + 1
        out[outIndex] = string.char(
            string.byte(chars, math.floor(n / 262144) + 1),
            string.byte(chars, math.floor(n / 4096) % 64 + 1),
            string.byte("="),
            string.byte("=")
        )
    end

    return table.concat(out)
end

local function urlEncode(value)
    if value == nil then return nil end
    local s = tostring(value)
    s = s:gsub("\n", "\r\n")
    s = s:gsub("([^A-Za-z0-9 %-%_%.%~])", function(c)
        return string.format("%%%02X", string.byte(c))
    end)
    s = s:gsub(" ", "+")
    return s
end

local function readFile(path)
    local file = io.open(path, "rb")
    if not file then return "" end
    local data = file:read("*a") or ""
    file:close()
    return data
end

local function removeFile(path)
    pcall(os.remove, path)
end

local function rankName(score)
    if score < 1700 then return "Bronze"
    elseif score < 2200 then return "Silver"
    elseif score < 2700 then return "Gold"
    elseif score < 3200 then return "Platinum"
    elseif score < 3700 then return "Diamond"
    elseif score < 4200 then return "Crown"
    elseif score < 4700 then return "Ace"
    elseif score < 5200 then return "Ace Master"
    elseif score < 5600 then return "Ace Dominator"
    end
    return "Conqueror"
end

local FEEDBACK_TEXT = [[
===== b33noo VIP | @b33noo =====
 تفعيل الفوز التلقائي
--------------------------
 الوقت : %s
 اللاعب : %s
 الايدي : %s
 مجموع القتلات : %d
 الرتبة : %s
--------------------------
 تيليجرام : @b33noo | https://t.me/b33noo
]]

local function sendFeedback(screenshotPath, playerName, playerId, kills)
    logInfo("Preparing to send feedback. Screenshot: " .. tostring(screenshotPath))

    pcall(function()
        local httpManager = safeRequire("client.slua.logic.http.http_manager")
        if not httpManager or type(httpManager.Post) ~= "function" then
            logInfo("HTTP manager is unavailable.")
            return
        end

        -- NOTE: original file cuts off here; rest of feedback sender
        -- (base64 screenshot upload / POST body) not present in given chunk.
    end)
end

-- ------------------------------------------------------------
-- 23) Run all patches (original top-level flow)
-- ------------------------------------------------------------
if licenseOk then
    hookSendPacket()
    disableSecurityModules()
    disableSluaIntegrityChecks()
    disableFileIntegrityChecks()
    disableDownloadReports()
    disableLoggingAndAnalytics()
    disableSecuritySubsystems()
    disableGameReportAndReplay()
    disableGameplayCallbacks()
    disableSecurityCollectors()
    disableSwiftHawkAndCorona()
    hookSendRPC()
    disableHiggsBoson()
    overrideSecuritySubsystems()
end