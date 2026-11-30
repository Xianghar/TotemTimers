--[[ Credits for localization go to
        Sayclub (koKR), StingerSoft (ruRU), a9012456 (zhTW),
        Sabre (zhCN), vanilla_snow (zhCN), tnt2ray (zhCN),
        Vante (esES), DonSlonik (ruRU), Оригинал (ruRU),
        natural_leaf (zhTW), ckeurk (frFR), oXid_FoX (frFR),
        Hemathio (ruRU), wowuicn (zhCN), laincat (zhTW),
        provirus111 (ruRU), lsjyzjl (zhCN), Rubapowa (esES),
        BNSSNB (zhTW), cebolaassassina (ptBR)
]]

if select(2,UnitClass("player")) ~= "SHAMAN" then return end

local addon, TotemTimers = ...

_G["TotemTimers"] = TotemTimers

TotemTimers.timers = XiTimers

-- for debugging
-- SetCVar("addonCombatRestrictionsForced", 1)


TotemTimers.Modules = {}
TotemTimers.SpellUpdaters = {}

TotemTimers.ElementColors = {
    [FIRE_TOTEM_SLOT] = CreateColorFromHexString("FFFF7500"),
    [EARTH_TOTEM_SLOT] = CreateColorFromHexString("FFCBA57B"),
    [WATER_TOTEM_SLOT] = CreateColor(0.4,0.4,1), --CreateColorFromHexString("FF76c7f3"),
    [AIR_TOTEM_SLOT] = CreateColor(1,1,1),
}


local updateAfterCombat = false
-- the update after combat must execute the profile even if spells and talents are unchanged (setup in combat)
local forceUpdateAfterCombat = false
local macroNeedsUpdate = false
-- character macros arrive from the server after PLAYER_ENTERING_WORLD, until then
-- GetMacroIndexByName/GetNumMacros don't know them
local macrosLoaded = false
local duplicateMacroCheckNeeded = false

-- zone changes: from the loading screen until a moment after it, the game's data can read empty (weapon enchants,
-- totems), timers stopped then play no warnings (TotemTimers.IsZoning)
local ZONING_GRACE = 3
local loadingScreen = false
local loadingScreenEnd = -ZONING_GRACE
-- Between PLAYER_LEAVING_WORLD and PLAYER_ENTERING_WORLD the spell book and the action slots read incomplete
-- (multicast slots empty, known totems unknown, the instance type wrong; PLAYER_TALENT_UPDATE fires in between with
-- that data), from PLAYER_ENTERING_WORLD on everything reads right (and SPELLS_CHANGED follows). Spell and talent
-- events in between are ignored (TotemTimers.IsLoadingWorld).
local leftWorld = false
-- the first spell update after entering the world executes the profile even if spells and talents read unchanged
local forceSpellUpdate = false
local loadingFrame = CreateFrame("Frame")
loadingFrame:RegisterEvent("LOADING_SCREEN_ENABLED")
loadingFrame:RegisterEvent("LOADING_SCREEN_DISABLED")
loadingFrame:RegisterEvent("PLAYER_LEAVING_WORLD")
loadingFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
loadingFrame:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_LEAVING_WORLD" then
        leftWorld = true
    elseif event == "PLAYER_ENTERING_WORLD" then
        leftWorld = false
        forceSpellUpdate = true
    else
        loadingScreen = event == "LOADING_SCREEN_ENABLED"
        if not loadingScreen then
            loadingScreenEnd = GetTime()
        end
    end
end)

function TotemTimers.IsZoning()
    return loadingScreen or GetTime() - loadingScreenEnd < ZONING_GRACE
end

function TotemTimers.IsLoadingWorld()
    return leftWorld
end

-- the setup waits for the first PLAYER_ENTERING_WORLD and the first SPELLS_CHANGED (in either order): before the
-- spell book is built, known spells can read unknown (IsPlayerSpell) and the setup would fall back to other spells;
-- if SPELLS_CHANGED doesn't come, the setup runs SPELLS_FALLBACK_DELAY seconds after PLAYER_ENTERING_WORLD
local SPELLS_FALLBACK_DELAY = 5
local enteredWorld = false
local spellsLoaded = false

local function TrySetup()
    if TotemTimers_IsSetUp or not (enteredWorld and spellsLoaded) then return end
    TotemTimers.SetupGlobals()
end

-- spell and talent events come in bursts (and SPELLS_CHANGED often without a change): they are collected into one
-- update SPELL_UPDATE_DELAY seconds later, which only executes the profile if spells, talents, specialization or
-- profile changed (TotemTimers.ChangedTalents)
local SPELL_UPDATE_DELAY = 0.3
local spellUpdatePending = false

local function RunSpellUpdate()
    spellUpdatePending = false
    if leftWorld then return end
    if InCombatLockdown() then
        updateAfterCombat = true
        return
    end
    local force = forceSpellUpdate
    forceSpellUpdate = false
    TotemTimers.ChangedTalents(force)
end

local function ScheduleSpellUpdate()
    if spellUpdatePending then return end
    spellUpdatePending = true
    C_Timer.After(SPELL_UPDATE_DELAY, RunSpellUpdate)
end

local function TotemTimers_OnEvent(self, event, ...)
    if event == "PLAYER_ENTERING_WORLD" then
        TotemTimersFrame:UnregisterEvent("PLAYER_ENTERING_WORLD")
        local _, isReloadingUi = ...
        -- after a UI reload the macros are already there, UPDATE_MACROS doesn't come again
        if isReloadingUi then
            macrosLoaded = true
            TotemTimers.DeleteDuplicateMacros()
        end
        enteredWorld = true
        if not spellsLoaded then
            C_Timer.After(SPELLS_FALLBACK_DELAY, function()
                spellsLoaded = true
                TrySetup()
            end)
        end
        TrySetup()
    elseif event == "SPELLS_CHANGED" and not TotemTimers_IsSetUp then
        spellsLoaded = true
        TrySetup()
    elseif event == "UPDATE_MACROS" then
        -- stays registered: the character macros can arrive in a later UPDATE_MACROS than
        -- the account macros; the duplicate check is cheap and finds nothing on later calls
        macrosLoaded = true
        TotemTimers.DeleteDuplicateMacros()
        if macroNeedsUpdate and TotemTimers_IsSetUp then
            TotemTimers.UpdateMacro()
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        --TotemTimers_ProcessQueue()
        if updateAfterCombat then
            local force = forceUpdateAfterCombat or forceSpellUpdate
            updateAfterCombat = false
            forceUpdateAfterCombat = false
            forceSpellUpdate = false
            TotemTimers.ChangedTalents(force)
        end
        if duplicateMacroCheckNeeded then
            TotemTimers.DeleteDuplicateMacros()
        end
        if macroNeedsUpdate then
            TotemTimers.UpdateMacro()
        end
        --elseif event == "PLAYER_ALIVE" then
        -- TotemTimers.ProcessSetting("EnhanceCDs")
        --TotemTimers.options.args.enhancecds.args["2"].name = select(2,GetSpecializationInfo(2)) or "Enhancement"
        --TotemTimers.options.args.enhancecds.args["1"].name = select(2,GetSpecializationInfo(1)) or "Elemental"
        --TotemTimers.options.args.enhancecds.args["3"].name = select(2,GetSpecializationInfo(3)) or "Restoration"
        --[[elseif event == "CHARACTER_POINTS_CHANGED" then
            local nr = select(1,...)
            if nr > 1 then
                TotemTimers.ChangedTalents()
            elseif nr == -1 then
                TotemTimers.GetTalents()
            end]]
        --[[ elseif event == "PLAYER_TALENT_UPDATE" or event == "PLAYER_SPECIALIZATION_CHANGED" or event == "SPELLS_CHANGED" then
            if InCombatLockdown() then
                updateAfterCombat = true
            else
                TotemTimers.ChangedTalents()
            end --]]
    elseif event == "SPELLS_CHANGED" or event == "CHARACTER_POINTS_CHANGED" or event == "PLAYER_TALENT_UPDATE"
            or event == "LEARNED_SPELL_IN_TAB" or event == "TRAIT_CONFIG_LIST_UPDATED" or event == "TRAIT_CONFIG_UPDATED" then

        if leftWorld then
            -- the spell book reads incomplete while loading the world: ignored, SPELLS_CHANGED follows after
            -- PLAYER_ENTERING_WORLD
        elseif InCombatLockdown() then
            updateAfterCombat = true
        else
            ScheduleSpellUpdate()
        end

    elseif event == "UPDATE_BINDINGS" then
        ClearOverrideBindings(TotemTimersFrame)
        TotemTimers.InitializeBindings()
    end
end

TotemTimersFrame:SetScript("OnEvent", TotemTimers_OnEvent)
TotemTimersFrame:RegisterEvent("UPDATE_MACROS")
-- before the setup only for its start (TrySetup), after it for the spell updates
TotemTimersFrame:RegisterEvent("SPELLS_CHANGED")

function TotemTimers.SetupGlobals()
	if TotemTimers_IsSetUp then
		return
	end
	if select(2,UnitClass("player")) == "SHAMAN" then
        TotemTimers.GetSpecialization()
		TotemTimers.GetSpells()
        TotemTimers.GetTalents()
		TotemTimers.UpdateProfiles()
        TotemTimers.SelectActiveProfile()

        for _,initFunction in pairs(TotemTimers.Modules) do
            initFunction()
        end


        local sink = LibStub("LibSink-2.0")
        if sink then
            sink.SetSinkStorage(TotemTimers,TotemTimers_GlobalSettings.Sink)
        end
		--TotemTimers.CreateTimers()
		--TotemTimers.CreateTrackers()
        --TotemTimers.SetWeaponTrackerSpells()

        if TotemTimers.Init then
            for k,v in pairs(Init) do v() end
        end

        --TotemTimers.CreateEnhanceCDs()
        -- TotemTimers.CreateCrowdControl()
		-- TotemTimers.CreateLongCooldowns()

        TotemTimers.ProcessAllSettings()

		TotemTimers.OrderTimers()
		--TotemTimers_OrderTrackers()
		TotemTimersFrame:Show()
        TotemTimers.SetupEditMode()

        TotemTimers.InitSetButtons()


		--set the slashcommand
		SLASH_TOTEMTIMERS1 = "/totemtimers";
		SLASH_TOTEMTIMERS2 = "/tt";
		SlashCmdList["TOTEMTIMERS"] = TotemTimers_Slash

		--TotemTimers_LastGUIPane = TotemTimers_GUI_General

        TotemTimers.InitializeBindings()
        -- hooksecurefunc("SaveBindings", function() ClearOverrideBindings(TotemTimersFrame) TotemTimers.InitializeBindings() end)

		local events = {
            "PLAYER_REGEN_ENABLED",
            "UPDATE_BINDINGS",
            "LEARNED_SPELL_IN_TAB",
            "CHARACTER_POINTS_CHANGED",
            "PLAYER_TALENT_UPDATE",
            "TRAIT_CONFIG_LIST_UPDATED",
            "TRAIT_CONFIG_UPDATED",
            --"SPELLS_CHANGED",
            --"PLAYER_SPECIALIZATION_CHANGED",
        }
        --if WOW_PROJECT_ID ~= WOW_PROJECT_CLASSIC then
            table.insert(events, "SPELLS_CHANGED")
        --end
        for _, event in pairs(events) do
            if C_EventUtils.IsEventValid(event) then TotemTimersFrame:RegisterEvent(event) end
        end

		TotemTimers.InitMasque()
		-- TotemTimers.RangeFrame:RegisterEvent("GROUP_ROSTER_UPDATE")
        -- TotemTimers.RangeFrame:Show()
        TotemTimers.SetCastButtonSpells()

        XiTimers.invokeOOCFader()
        -- the timers are updated by a frame without parent: TotemTimersFrame is under UIParent (an Edit Mode anchor)
        -- and stops its OnUpdate while the interface is hidden
        local updateFrame = CreateFrame("Frame", "TotemTimers_UpdateFrame")
        updateFrame:SetScript("OnUpdate", XiTimers.UpdateTimers)
		TotemTimersFrame:EnableMouse(false)
        XiTimers.InitWarnings(TotemTimers.ActiveProfile.Warnings)

        -- TotemTimers.LayoutCrowdControl()
        --TotemTimers.ApplySkin()
	else
		TotemTimersFrame:Hide()
	end
	TotemTimers.UpdateMacro()
	TotemTimers_IsSetUp = true
    -- the setup runs after the first SPELLS_CHANGED, no spell update follows it: the update is run here (weapon
    -- tracker menu, highest known ranks on all buttons and menus, spell updaters; see ChangedTalents)
    if select(2, UnitClass("player")) == "SHAMAN" then
        if InCombatLockdown() then
            updateAfterCombat = true
            forceUpdateAfterCombat = true
        else
            forceSpellUpdate = false
            TotemTimers.ChangedTalents(true)
        end
    end
    --TotemTimersFrame:UnregisterEvent("PLAYER_ENTERING_WORLD")
end

function TotemTimers_Slash()
	if InCombatLockdown() then
		DEFAULT_CHAT_FRAME:AddMessage("Can't open TT options in combat.")
		return
	end

    if Settings then
        -- wow10: opening the settings panel at a category doesn't work for addons in WoW Forever (it shows its first
        -- category), so the options are shown in an own AceConfig window, starting at the general options
        local ACD = LibStub("AceConfigDialog-3.0")
        if TotemTimers.BuildSetsOptions then TotemTimers.BuildSetsOptions() end
        if not TotemTimers.OptionsWindowOpened then
            ACD:SetDefaultSize("TotemTimers", 860, 660)
        end
        ACD:Open("TotemTimers")
        if not TotemTimers.OptionsWindowOpened then
            ACD:SelectGroup("TotemTimers", "general")
            TotemTimers.OptionsWindowOpened = true
        end
    else
        -- wow classic
        InterfaceAddOnsList_Update()
        InterfaceOptionsFrame_OpenToCategory(TotemTimers.LastGUIPanel)
    end
end


local function pairsByKeys (t, f)
      local a = {}
      for n in pairs(t) do table.insert(a, n) end
      table.sort(a, f)
      local i = 0      -- iterator variable
      local iter = function ()   -- iterator function
        i = i + 1
        if a[i] == nil then return nil
        else return a[i], t[a[i]]
        end
      end
      return iter
    end


local text

local function addVar(var, indent)
    local text = ""
    if type(var) == "table" then
        text = text.." {|n"
        for k,v in pairs(var) do
            for i=1,indent+4 do text = text.." " end
            text = text..'["'..k..'"] = '
            text = text..addVar(v, indent+4)
        end
        for i=1,indent do text = text.." " end
        text = text.."}|n"
    else
        text = text..tostring(var).."|n"
    end
    return text
end

local DebugText = ""

function TotemTimers.ResetDebug()
    DebugText = ""
end

function TotemTimers.AddDebug(text)
    DebugText = DebugText..text.."|n"
end

local AceGUI = LibStub('AceGUI-3.0')
local L = LibStub("AceLocale-3.0"):GetLocale("TotemTimers", true)
local debugframe = AceGUI:Create("Frame")
debugframe:Hide()
debugframe:SetTitle("TotemTimers Debug")
debugframe:SetStatusText(L["Ctrl-C to copy text"])
debugframe:SetLayout("Fill")
debugframe.editbox = AceGUI:Create("MultiLineEditBox")
debugframe.editbox:SetLabel(nil)
debugframe.editbox:DisableButton(true)
debugframe:AddChild(debugframe.editbox)


function TotemTimers.ShowDebug()
	local text = ""
    text = text .. DebugText .."|n"
	text = text.."Settings:|n"
	for k,v in pairsByKeys(TotemTimers.ActiveProfile) do
		text = text..'    ["'..k..'"] = '
        text = text .. addVar(v, 4)
	end
	text=text.."|n|n"
    text=text.."Available spells:|n"
	for k,v in pairsByKeys(TotemTimers.AvailableSpells) do
		text = text..'    ["'..k..'"] = '
        text = text..addVar(v, 4)
	end
	--[[text = "EnhanceCDs option: "..tostring(TotemTimers_Settings["EnhanceCDs"]).."|n"
	local name,_,_,_,rank = GetTalentInfo(2,28)
	text = text..tostring(name)..": "..tostring(rank).."|n"
    name,_,_,_,rank = GetTalentInfo(2,21)
	text = text..tostring(name)..": "..tostring(rank).."|n"
    name,_,_,_,rank = GetTalentInfo(2,23)
	text = text..tostring(name)..": "..tostring(rank).."|n"
	text = text.."SS-Timer: "..tostring(XiTimers.timers[9].active).."|n"
	text = text.."ES-Timer: "..tostring(XiTimers.timers[10].active).."|n"
	text = text.."LL-Timer: "..tostring(XiTimers.timers[11].active).."|n"
	text = text.."EC Pos: "
	local a,b,c,d,e = TotemTimers_EnhanceCDsFrame:GetPoint(1)
	if a then
		text=text..a.." "
		if b then text = text..b:GetName() else text = text.."nil " end
		text = text..tostring(c).." "..tostring(d).." "..tostring(e)
	end
	text=text.."|n"]]
	debugframe.editbox:SetText(text)
	debugframe.editbox:HighlightText()
	debugframe:Show()
end

-- shows any text in the debug window, from which it can be copied
function TotemTimers.ShowDebugText(text)
    debugframe.editbox:SetText(text)
    debugframe.editbox:HighlightText()
    debugframe:Show()
end


local skin = false
local mask = nil

local DoubleIcons = {}

function TotemTimers.SetDoubleTexCoord(button, flash)
    if DoubleIcons[button] then
        button.icons[1]:ClearAllPoints()
        button.icons[1]:SetPoint("RIGHT", button, "CENTER")
        button.icons[2]:Show()
        if not skin then
            button.icons[1]:SetWidth(18)
            button.icons[1]:SetHeight(36)
            button.icons[2]:SetWidth(18)
            button.icons[2]:SetHeight(36)
            button.icons[1]:SetTexCoord(0,0.5,0,1)
            button.icons[2]:SetTexCoord(0.5,1,0,1)
            --[[if flash and button.flash then
                button.flash[1]:SetTexCoord(0,0.5,0,1)
                button.flash[1]:SetWidth(18)
                button.flash[1]:SetHeight(36)
                button.flash[1]:ClearAllPoints()
                button.flash[1]:SetPoint("RIGHT", button, "CENTER")
                button.flash[2]:SetTexCoord(0.5,1,0,1)
            end]]
        else
            local icon = XiTimers.timers[1].button.icons[1]
            --local flash = XiTimers.timers[1].button.flash[1]
			local width = icon:GetWidth() / 2
			--local height = icon:GetHeight() / 2
            button.icons[1]:SetWidth(width)
            button.icons[2]:SetWidth(width)
            --button.icons[1]:SetHeight(height)
            --button.icons[2]:SetHeight(height)
            local ULx, ULy, LLx, LLy, URx, URy, LRx, LRy = icon:GetTexCoord()
            button.icons[1]:SetTexCoord(ULx, ULy, LLx, LLy, URx/2, URy, LRx/2, LRy)
            button.icons[2]:SetTexCoord((1-ULx)/2, ULy, (1-LLx)/2, LLy, URx, URy, LRx, LRy)
            button.icons[2]:Show()
            --[[if flash and button.flash then
                button.flash[2]:SetTexture(button.flash[1]:GetTexture())
                button.flash[1]:SetTexCoord(0,0.5,0,1)
                button.flash[2]:SetTexCoord(0.5,1,0,1)
            end]]
        end
    else
        button.icons[1]:ClearAllPoints()
        button.icons[1]:SetPoint("CENTER", button, "CENTER")
        button.icons[2]:Hide()
        if not skin then
            button.icons[1]:SetWidth(36)
            button.icons[1]:SetHeight(36)
            button.icons[1]:SetTexCoord(0,1,0,1)
            --[[if flash and button.flash then
                button.flash[1]:SetTexCoord(0,1,0,1)
            end ]]
        else
            local icon = XiTimers.timers[1].button.icons[1]
            button.icons[1]:SetWidth(icon:GetWidth())
            button.icons[1]:SetHeight(icon:GetHeight())
            local ULx, ULy, LLx, LLy, URx, URy, LRx, LRy = icon:GetTexCoord()
            button.icons[1]:SetTexCoord(ULx, ULy, LLx, LLy, URx, URy, LRx, LRy)
            --[[if flash and button.flash then
                button.flash[1]:SetTexCoord(XiTimers.timers[1].button.flash[1]:GetTexCoord())
            end]]
        end
    end
end

function TotemTimers.SetDoubleTexture(button, isdouble, flash)
    if isdouble then
        DoubleIcons[button] = true
    else
        DoubleIcons[button] = nil
    end
    TotemTimers.SetDoubleTexCoord(button, flash)
end

function TotemTimers.ApplySkin(newSkin)
    skin = newSkin

    for k,v in pairs(DoubleIcons) do
        TotemTimers.SetDoubleTexCoord(k, k == XiTimers.timers[8].button)
    end

    if not skin then
        for i = 1, #XiTimers.timers do
            local normal = XiTimers.timers[i].button:GetNormalTexture()
            normal:SetTexture()
            normal:Hide()
        end
        for i = 1, #TTActionBars.bars do
            for b = 1, #TTActionBars.bars[i].buttons do
                local normal = TTActionBars.bars[i].buttons[b]:GetNormalTexture()
                normal:SetTexture()
                normal:Hide()
            end
        end
    end
end



local Sink = LibStub:GetLibrary("LibSink-2.0")
local L = LibStub("AceLocale-3.0"):GetLocale("TotemTimers")

-- LibSink's "Floating Combat Text" output (also its fallback for "Default" without SCT/MikSBT) calls
-- CombatText:AddMessage from addon code. That taints the font string pool of Blizzard_CombatText, after which
-- every combat text message of the game runs tainted and fails on secret values. Messages for that output are
-- shown in an own message frame instead.
local function UsesBlizzardCombatText()
    local handler = Sink.override and Sink.handlers[Sink.override] and Sink.override
    if not handler then
        local storage = TotemTimers_GlobalSettings and TotemTimers_GlobalSettings.Sink
        handler = storage and storage.sink20OutputSink
    end
    local sctEnabled = _G.SCT and _G.SCT:IsEnabled()
    local msbtEnabled = _G.MikSBT and not _G.MikSBT.IsModDisabled()
    if handler == "Blizzard" then return true end
    if handler == "SCT" and sctEnabled or handler == "MikSBT" and msbtEnabled then return false end
    if handler and handler ~= "Default" and handler ~= "SCT" and handler ~= "MikSBT" and Sink.handlers[handler] then
        return false
    end
    -- LibSink's default: SCT or MikSBT if available, Blizzard's floating combat text otherwise
    return not sctEnabled and not msbtEnabled
end

local messageFrame
local function GetMessageFrame()
    if not messageFrame then
        messageFrame = CreateFrame("MessageFrame", "TotemTimers_MessageFrame", UIParent)
        messageFrame:SetSize(800, 90)
        messageFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 180)
        messageFrame:SetFrameStrata("HIGH")
        local font = CombatTextFont and CombatTextFont:GetFont() or STANDARD_TEXT_FONT
        messageFrame:SetFont(font, 24, "OUTLINE")
        messageFrame:SetShadowOffset(1, -1)
        messageFrame:SetJustifyH("CENTER")
        messageFrame:SetInsertMode("TOP")
        messageFrame:SetFading(true)
        messageFrame:SetTimeVisible(2)
        messageFrame:SetFadeDuration(1)
    end
    return messageFrame
end

function TotemTimers.Pour(text, r, g, b, icon)
    if not Sink or not text then return end
    if UsesBlizzardCombatText() then
        if icon then text = "\124T"..icon..":20:20:0:0:64:64:4:60:4:60\124t "..text end
        GetMessageFrame():AddMessage(text, r or 1, g or 1, b or 1)
    else
        Sink:Pour(TotemTimers, text, r, g, b, nil, nil, nil, nil, nil, icon)
    end
end

function TotemTimers.ThrowWarning(wtype, object, icon)
    local warning = TotemTimers.ActiveProfile.Warnings[wtype]
    if warning then
        TotemTimers.Pour(format(L[wtype], object), warning.r, warning.g, warning.b, icon)
    end
end



local ElementNames = {
    [EARTH_TOTEM_SLOT] = "Earth",
    [FIRE_TOTEM_SLOT] = "Fire",
    [WATER_TOTEM_SLOT] = "Water",
    [AIR_TOTEM_SLOT] = "Air",
}

local MaxCharacterMacros = Constants.MacroConsts and Constants.MacroConsts.MAX_CHARACTER_MACROS
        or MAX_CHARACTER_MACROS or 18
local MaxAccountMacros = Constants.MacroConsts and Constants.MacroConsts.MAX_ACCOUNT_MACROS
        or MAX_ACCOUNT_MACROS or 120
-- question mark icon (INV_Misc_QuestionMark): the macro shows the icon of the spell it casts
local DynamicMacroIcon = 134400

-- Removes duplicates of TotemTimers' own character macros (created by earlier versions
-- that ran before the character macros were loaded). Keeps the one with the lowest index,
-- the one GetMacroIndexByName returns and UpdateMacro edits.
function TotemTimers.DeleteDuplicateMacros()
    if not macrosLoaded then return end
    if InCombatLockdown() then
        duplicateMacroCheckNeeded = true
        return
    end
    duplicateMacroCheckNeeded = false

    local ownNames = { ["TT Cast"] = true }
    for _, element in pairs(ElementNames) do
        ownNames["TT " .. element] = true
    end

    local _, numCharacterMacros = GetNumMacros()
    local first = MaxAccountMacros + 1
    local last = MaxAccountMacros + numCharacterMacros

    local seen, duplicates = {}, {}
    for index = first, last do
        local name = GetMacroInfo(index)
        if name and ownNames[name] then
            if seen[name] then
                table.insert(duplicates, index)
            else
                seen[name] = true
            end
        end
    end

    -- delete from the highest index down, deleting shifts the following macros
    for i = #duplicates, 1, -1 do
        DeleteMacro(duplicates[i])
    end
end

function TotemTimers.UpdateMacro()
    --if TotemTimers.Settings.Style == "buff" then return end
    if not macrosLoaded then
        macroNeedsUpdate = true
    elseif not InCombatLockdown() then
        macroNeedsUpdate = false
        local _, used = GetNumMacros()
        local macroIndex = GetMacroIndexByName("TT Cast")
        --if used == 18 and macroIndex == 0 then return end
        local reset = TotemTimers.ActiveProfile.MacroReset
        if TotemTimers.ActiveProfile.MacroResetCombat ~= false then
            reset = "combat/" .. reset
        end
        local sequence = "#showtooltips\n/castsequence reset="..reset.." ";
        local timers = XiTimers.timers

        for i=1,4 do
            local timer = timers[i]

            local spell = timer.button:GetAttribute("*spell1")

            if (tonumber(spell)) then
                local spellName = C_Spell.GetSpellName(spell)
                if GetSpellSubText then
                    local rank = GetSpellSubtext(spell)
                    if rank then spellName = spellName .. '('..rank..')' end
                end
                spell = spellName
            end

            if spell then
                if timer.active and TotemTimers.ActiveProfile.IncludeInMacro[timer.nr] then
                    sequence = sequence .. spell..", "
                end

                local elementMacro = "/cast "..spell
                local macroName = "TT "..ElementNames[timer.nr]
                local index = GetMacroIndexByName(macroName)

                if used < MaxCharacterMacros or index ~= 0 then
                    if index == 0 then
                        CreateMacro(macroName, DynamicMacroIcon, elementMacro, true)
                        used = used + 1
                    else
                        EditMacro(index, macroName, DynamicMacroIcon, elementMacro)
                    end
                end
            end
        end

        sequence = strsub(sequence, 1, strlen(sequence)-2)

        local nr = GetMacroIndexByName("TT Cast")
        if nr == 0 then
            -- CreateMacro throws an error when the character macros are full
            if used < MaxCharacterMacros then
                CreateMacro("TT Cast", DynamicMacroIcon, sequence, true)
            end
        else
            EditMacro(nr, "TT Cast", DynamicMacroIcon, sequence)
        end
        -- the macro's entry in the multicast menu (MultiSpell.lua)
        if TotemTimers.UpdateCastMacroIcons then TotemTimers.UpdateCastMacroIcons() end
    else
        macroNeedsUpdate = true
    end
end
