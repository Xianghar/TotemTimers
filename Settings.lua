if select(2, UnitClass("player")) ~= "SHAMAN" then
    return
end

local TRACKER_START = 5
local TRACKER_END = 8
local Timers = XiTimers.timers

local SpellIDs = TotemTimers.SpellIDs
local SpellNames = TotemTimers.SpellNames
local AvailableSpells = TotemTimers.AvailableSpells

local LSM = LibStub:GetLibrary("LibSharedMedia-3.0", true)

-- the button time texts inherit TotemTimersButtonTimeFont, so font and size are changed there
local function SetButtonTimeFont(font, size)
    local currentFont, currentSize = TotemTimersButtonTimeFont:GetFont()
    TotemTimersButtonTimeFont:SetFont(font or currentFont, size or currentSize, "OUTLINE")
end

--[[local TotemColors = {
    --[AIR_TOTEM_SLOT] = {0.7,0.7,1.0},
    [AIR_TOTEM_SLOT] = {1,1,1},
    [WATER_TOTEM_SLOT] = {0.4,0.4,1.0},
    [FIRE_TOTEM_SLOT] = {1.0,0.1,0.1},
    [EARTH_TOTEM_SLOT] = {0.7,0.5,0.3},
}]]
local TotemColors = TotemTimers.ElementColors

local SettingsFunctions

local PartyRangePositions = {
    ["TOP"] = { "BOTTOMLEFT", "TOPLEFT", "LEFT", "RIGHT", 1, 0 },
    ["LEFT"] = { "TOPRIGHT", "TOPLEFT", "TOP", "BOTTOM", 0, -1 },
    ["BOTTOM"] = { "TOPLEFT", "BOTTOMLEFT", "LEFT", "RIGHT", 1, 0 },
    ["RIGHT"] = { "TOPLEFT", "TOPRIGHT", "TOP", "BOTTOM", 0, -1 }
}

function TotemTimers.ProcessSetting(setting)
    if SettingsFunctions[setting] then
        SettingsFunctions[setting](TotemTimers.ActiveProfile[setting], XiTimers.timers)
        -- aura displays take over the look of the timer bars, they are only rebuilt if that changed
        TotemTimers.AuraDisplay.UpdateAll()
    end
end

function TotemTimers.ProcessAllSettings()
    for k, v in pairs(TotemTimers.ActiveProfile) do
        TotemTimers.ProcessSetting(k)
    end
end

SettingsFunctions = {
    --[[ShowTimerBars =
    function(value, Timers)
        for _,timer in pairs(Timers) do
            timer.visibleTimerBars = value
            for n,t in pairs(timer.timers) do
                if t>0 and value then
                    timer:ShowTimerBar(n)
                else
                    timer.timerBars[n].background:Hide()
                    timer.timerBars[n]:SetValue(0)
                end
            end
        end
    end,]]

    FlashRed = function(value, Timers)
        for _, timer in pairs(Timers) do
            timer.flashRed = value
        end
    end,

    TimeStyle = function(value, Timers)
        XiTimers.SetTimeStyle(value)
    end,

    TimerSize = function(value, Timers)
        local v = value
        local scale = v / 36
        if TotemTimers_MultiSpell and Timers[1].button:GetParent() == TotemTimers_MultiSpell then
            scale = 1
        end
        for e = 1, 4 do
            Timers[e]:SetScale(scale)
        end
        if TotemTimers_MultiSpell then
            TotemTimers_MultiSpell:SetScale(v / 36)
        end
        if TotemTimers.TotemicCallTimer then
            TotemTimers.TotemicCallTimer:SetScale(v / 36)
        end
    end,

    TrackerSize = function(value, Timers)
        for e = TRACKER_START, TRACKER_END do
            Timers[e]:SetScale(value / 36)
        end
    end,

    -- time size of totem timers, trackers, enhance cds and long cooldowns
    -- (Flame Shock duration and Maelstrom are sized by their own size settings)
    TimerTimeHeight = function(value, Timers)
        for e = 1, TRACKER_END do
            Timers[e]:SetTimeHeight(value)
        end
        if TotemTimers.TotemicCallTimer then
            TotemTimers.TotemicCallTimer:SetTimeHeight(value)
        end
        for _, t in pairs({ TotemTimers.EnhanceCDs or {}, TotemTimers.LongCooldowns or {} }) do
            for _, timer in pairs(t) do
                timer:SetTimeHeight(value)
            end
        end
        SetButtonTimeFont(nil, value + 5)
    end,

    TimerSpacing = function(value, Timers)
        for e = 1, 4 do
            Timers[e]:SetSpacing(value)
        end
    end,

    TrackerSpacing = function(value, Timers)
        for e = TRACKER_START, TRACKER_END do
            Timers[e]:SetSpacing(value)
        end
        --[[ for e=22, 23 do
            Timers[e]:SetSpacing(value)
        end ]]
    end,

    TimerTimeSpacing = function(value, Timers)
        for e = 1, 4 do
            Timers[e]:SetTimeSpacing(value)
        end
        if TotemTimers.TotemicCallTimer then
            TotemTimers.TotemicCallTimer:SetTimeSpacing(value)
            -- the totem timers keep their distance to its timer bar
            if TotemTimers_IsSetUp then TotemTimers.OrderTimers() end
        end
    end,

    TrackerTimeSpacing = function(value, Timers)
        for e = TRACKER_START, TRACKER_END do
            Timers[e]:SetTimeSpacing(value)
        end
        --[[ for e=22, 23 do
             Timers[e]:SetTimeSpacing(value)
         end ]]
    end,

    TimerTimePos = function(value, Timers)
        for e = 1, 4 do
            Timers[e]:SetTimerBarPos(value)
        end
        if TotemTimers.TotemicCallTimer then
            TotemTimers.TotemicCallTimer:SetTimerBarPos(value)
            if TotemTimers_IsSetUp then TotemTimers.OrderTimers() end
        end
    end,

    TrackerTimePos = function(value, Timers)
        for e = TRACKER_START, TRACKER_END do
            Timers[e]:SetTimerBarPos(value)
        end
    end,

    AnkhTracker = function(value, Timers)
        if value and AvailableSpells[SpellIDs.Ankh] then
            Timers[5]:Activate()
        else
            Timers[5]:Deactivate()
        end
        TotemTimers.OrderTrackers()
    end,

    ShieldTracker = function(value, Timers)
        Timers[6].ActiveWhileHidden = TotemTimers.ActiveProfile.ActivateHiddenTimers and not value
        if (value or TotemTimers.ActiveProfile.ActivateHiddenTimers) and (AvailableSpells[SpellIDs.LightningShield] or AvailableSpells[SpellIDs.WaterShield]) then
            Timers[6]:Activate()
        else
            Timers[6]:Deactivate()
        end
        TotemTimers.OrderTrackers()
    end,

    ShieldChargesOnly = function(value, Timers)
        TotemTimers.SetShieldUpdate()
    end,


    WeaponTracker = function(value, Timers)
        Timers[8].ActiveWhileHidden = TotemTimers.ActiveProfile.ActivateHiddenTimers and not value
        if (value or TotemTimers.ActiveProfile.ActivateHiddenTimers) and
                (AvailableSpells[SpellIDs.RockbiterWeapon] or AvailableSpells[SpellIDs.FlametongueWeapon] or AvailableSpells[SpellIDs.WindfuryWeapon])
        then
            Timers[8]:Activate()
        else
            Timers[8]:Deactivate()
        end
        TotemTimers.OrderTrackers()
    end,

    WeaponExpirationWarning = function(value, Timers)
        TotemTimers.WeaponTracker.warningPoint = value
    end,

    WeaponWarningStopPulse = function(value, Timers)
        TotemTimers.WeaponTracker.StopPulseAtWarning = value
    end,

    LastWeaponEnchant = function(value, Timers)
        local button = TotemTimers.WeaponTracker.button

        if type(value) ~= "number" then
            value = value and C_Spell.GetSpellIDForSpellIdentifier(value)
        end

        if value and value >= 5 and value <= 8 then
            local ds1 = value == 7 and SpellIDs.FlametongueWeapon or SpellIDs.WindfuryWeapon
            local ds2 = value == 6 and SpellIDs.FrostbrandWeapon or SpellIDs.FlametongueWeapon
            if value == 8 then ds2 = SpellIDs.RockbiterWeapon end

            button:SetAttribute("type1", "macro")
            button:SetAttribute("doublespell1", SpellNames[ds1])
            button:SetAttribute("doublespell2", SpellNames[ds2])
            button:SetAttribute("ds", 1)
            -- update rank and set macro from attribute because of ft-1/ft-button
            TotemTimers.UpdateRank(button)
        elseif value then
            local fallback = false
            if not C_Spell.GetSpellName(value) or not AvailableSpells[TotemTimers.GetBaseSpellID(value)] then
                fallback = true
                if AvailableSpells[SpellIDs.RockbiterWeapon] then
                    value = SpellIDs.RockbiterWeapon
                elseif AvailableSpells[SpellIDs.FlametongueWeapon] then
                    value = SpellIDs.FlametongueWeapon
                else
                    value = SpellIDs.RockbiterWeapon
                end
            end
            local saved = TotemTimers.ActiveProfile.LastWeaponEnchant
            button:SetAttribute("type1", "spell")
            button:SetAttribute("spell1", value)
            -- the attribute change saves the fallback (SaveLastEnchant); a saved enchant that isn't known (yet: on
            -- login the spells can read unknown) stays saved and is set again by the next spell update
            if fallback then TotemTimers.ActiveProfile.LastWeaponEnchant = saved end
        end
    end,

    LastWeaponEnchant2 = function(value, Timers)
        if not value then
            return
        end
        local type = "spell2"
        if TotemTimers.ActiveProfile.WeaponMenuOnRightclick then
            type = "spell3"
        end
        local saved = value
        if not C_Spell.GetSpellName(value) then
            value = SpellIDs.RockbiterWeapon
        end
        Timers[8].button:SetAttribute(type, value)
        -- keep the saved enchant if the fallback was saved by the attribute change (SaveLastEnchant)
        TotemTimers.ActiveProfile.LastWeaponEnchant2 = saved
    end,

    LastWeaponEnchant3 = function(value, Timers)
        if not value then
            return
        end
        if not C_Spell.GetSpellName(value) then
            value = SpellIDs.RockbiterWeapon
        end
        -- for sod alt-click only, no type4 needed
        Timers[8].button:SetAttribute("spell4", value)
    end,

    Order = function(value, Timers)
        for i = 1, 4 do
            Timers[i] = _G["XiTimers_Timer" .. value[i]].timer
        end
        TotemTimers.OrderTimers()
    end,

    OpenOnRightclick = function(value, Timers)
        -- rightclick destroys the totem unless the menus open on rightclick (the click would also destroy it: the
        -- menu's OnClick wrap doesn't stop the click's action), then middleclick destroys it; otherwise middleclick
        -- casts Totemic Recall
        local alwaysVisible = TotemTimers.ActiveProfile.MenusAlwaysVisible
        local rightclickMenu = value and not alwaysVisible
        local recall = not rightclickMenu
        for i = 1, 4 do
            local button = Timers[i].button
            if not alwaysVisible then
                button:SetAttribute("OpenMenu", rightclickMenu and "RightButton" or "mouseover")
            end
            -- the secure action looks up prefix..name..suffix, "*"..name..suffix, prefix..name.."*", "*"..name.."*"
            -- and name; "*totem-slot*" matches all buttons and modifiers ("*totem-slot" matches none of them)
            button:SetAttribute("*totem-slot*", Timers[i].nr)
            button:SetAttribute("*totem-slot", nil)
            button:SetAttribute("*totem-slot2", nil)
            button:SetAttribute("*type3", recall and "spell" or "destroytotem")
            button:SetAttribute("*spell3", recall and SpellIDs.TotemicRecall or nil)
            -- unmodified attributes take precedence over the "*" ones, clear the ones set by former versions
            button:SetAttribute("type3", nil)
            button:SetAttribute("spell3", nil)
            button:SetAttribute("*type2", not rightclickMenu and "destroytotem" or nil)
        end
        if TotemTimers_MultiSpell then
            if value and not TotemTimers.ActiveProfile.MenusAlwaysVisible then
                TotemTimers_MultiSpell:SetAttribute("OpenMenu", "RightButton")
                TotemTimers_MultiSpell:SetAttribute("*type2", nil)
                TotemTimers_MultiSpell:SetAttribute("*spell2", nil)
            else
                TotemTimers_MultiSpell:SetAttribute("OpenMenu", "mouseover")
                TotemTimers_MultiSpell:SetAttribute("*type2", "spell")
                TotemTimers_MultiSpell:SetAttribute("*spell2", SpellIDs.TotemicRecall)
            end
        end
    end,

    MenusAlwaysVisible = function(value, Timers)
        if value then
            for i = 1, 4 do
                Timers[i].button:SetAttribute("OpenMenu", "always")
            end
        end
        for i = 1, 4 do
            TTActionBars.bars[i]:SetAlwaysVisible(value)
        end
        if TotemTimers_MultiSpell then
            if value then
                TotemTimers_MultiSpell:SetAttribute("OpenMenu", "always")
            end
            TotemTimers_MultiSpell.actionBar:SetAlwaysVisible(value)
        end
    end,

    MiniIcons = function(value, Timers)
        for e = 1, 4 do
            if value then
                Timers[e].button.miniIconFrame:Show()
            else
                Timers[e].button.miniIconFrame:Hide()
            end
        end
    end,

    Show = function(value, Timers)
        if value then
            local activeTotems = {}
            for spell, data in pairs(TotemData) do
                if TotemTimers.AvailableSpells[spell] then activeTotems[data.element] = true end
            end
            for e = 1,4 do
                if activeTotems[Timers[e].nr] then
                    Timers[e]:Activate()
                end
            end
            --TotemTimersFrame:Show()
            TotemTimers.OrderTimers()
        else
            for i = 1, 4 do
                Timers[i]:Deactivate()
            end
            --TotemTimersFrame:Hide()
        end
        -- the Totemic Call button is shown with the totem timers
        TotemTimers.UpdateTotemicCallButton()
        -- the Gamepad UI bar slots are only set up for shown (activated) timers; ProcessAllSettings runs the settings
        -- in no fixed order, so the GamePad setting can have applied before the timers were activated
        if TotemTimers.GamePad and TotemTimers.GamePad.Apply then TotemTimers.GamePad.Apply() end
    end,

    TotemicCallButton = function(value, Timers)
        TotemTimers.UpdateTotemicCallButton()
    end,

    SwapMultiCastCall = function(value, Timers)
        if TotemTimers_IsSetUp then TotemTimers.OrderTimers() end
    end,

    ProcFlash = function(value, Timers)
        for i = 1, 4 do
            Timers[i].procFlash = value
        end
    end,

    TimeFont = function(value, Timers)
        local font = LSM:Fetch("font", value)
        if font then
            for _, timer in pairs(Timers) do
                timer:SetFont(font)
            end
            SetButtonTimeFont(font)
        end
    end,

    TimerBarTexture = function(value, Timers)
        local texture = LSM:Fetch("statusbar", value)
        if texture then
            local maelstrom = TotemTimers.Maelstrom
            for _, timer in pairs(Timers) do
                if not maelstrom or maelstrom ~= timer then
                    timer:SetBarTexture(texture)
                end
            end
        end
    end,

    ColorTimerBars = function(value, Timers)
        for i = 1, #Timers do
            if value and i < 5 then
                Timers[i]:SetBarColor(TotemColors[Timers[i].nr].r, TotemColors[Timers[i].nr].g, TotemColors[Timers[i].nr].b, 1)
            elseif Timers[i] ~= TotemTimers.FlameShockDuration and (not TotemTimers.Maelstrom or Timers[i] ~= TotemTimers.Maelstrom) then
                Timers[i]:SetBarColor(TotemTimers.ActiveProfile.TimerBarColor.r, TotemTimers.ActiveProfile.TimerBarColor.g,
                        TotemTimers.ActiveProfile.TimerBarColor.b, TotemTimers.ActiveProfile.TimerBarColor.a)

            end
        end
    end,

    ShowCooldowns = function(value, Timers)
        if TotemTimers_IsSetUp then
            TotemTimers.OrderTimers()
            for i = 1, 4 do
                TotemTimers.TotemEvent(Timers[i].button, "SPELL_UPDATE_COOLDOWN", i)
            end
        end
    end,

    BarBindings = function(value, Timers)
        local actionBars = {}
        for i = 1, 4 do
            table.insert(actionBars, Timers[i].actionBar)
        end
        if TotemTimers_MultiSpell then
            table.insert(actionBars, TotemTimers_MultiSpell.actionBar)
        end

        for index, actionBar in pairs(actionBars) do
            local element = 0
            if index < 5 then
                element = Timers[index].nr
            end

            for j = 1, #actionBar.buttons do
                local button = actionBar.buttons[j]
                local key = GetBindingKey("TOTEMTIMERSCAST" .. element .. j)
                if TotemTimers.ActiveProfile.BarBindings and not TotemTimers.ActiveProfile.MenusAlwaysVisible then
                    if TotemTimers.ActiveProfile.ReverseBarBindings then
                        button.hotkey:SetText(key or tostring(10 - j))
                        button:SetAttribute("binding", tostring(10 - j))
                    else
                        button.hotkey:SetText(key or tostring(j))
                        button:SetAttribute("binding", tostring(j))
                    end
                else
                    button.hotkey:SetText(key or "")
                    button:SetAttribute("binding", nil)
                end
            end
        end
    end,

    Tooltips = function(value, Timers)
        for i = 1, TRACKER_END do
            Timers[i].button:SetAttribute("tooltip", value)
        end
        for i = 1, TTActionBars.numbars do
            TTActionBars.bars[i]:SetTooltip(value)
        end
        if TotemTimers.LongCooldowns then
            for _, timer in pairs(TotemTimers.LongCooldowns) do
                timer.button:SetAttribute("tooltip", value)
            end
        end
    end,

    TotemTimerBarWidth = function(value, Timers)
        for i = 1, 4 do
            for j = 1, Timers[i].nrOfTimers do
                Timers[i].timerBars[j]:SetWidth(value)
            end
        end
        if TotemTimers.TotemicCallTimer then
            TotemTimers.TotemicCallTimer.timerBars[1]:SetWidth(value)
            if TotemTimers_IsSetUp then TotemTimers.OrderTimers() end
        end
    end,

    TrackerTimerBarWidth = function(value, Timers)
        for i = TRACKER_START, TRACKER_END do
            for j = 1, Timers[i].nrOfTimers do
                Timers[i].timerBars[j]:SetWidth(value)
            end
        end
        --[[ for i=22,23 do
            for j=1,Timers[i].nrOfTimers do
                Timers[i].timerBars[j]:SetWidth(value)
            end
        end ]]
    end,

    ActivateHiddenTimers = function(value, Timers)
        TotemTimers.ProcessSetting("ShieldTracker")
        TotemTimers.ProcessSetting("EarthShieldTracker")
        TotemTimers.ProcessSetting("WeaponTracker")
    end,

    ShowKeybinds = function(value, Timers)
        for _, t in pairs(Timers) do
            if value then
                t.button.hotkey:Show()
            else
                t.button.hotkey:Hide()
            end
        end
    end,

    -- the positions of the active Edit Mode layout (EditMode.lua)
    FramePositions = function(value, Timers)
        if InCombatLockdown() then return end
        for name, pos in pairs(TotemTimers.GetLayoutPositions().FramePositions) do
            if _G[name] and pos and pos[1] then
                _G[name]:ClearAllPoints()
                _G[name]:SetPoint(pos[1], pos[2], pos[3], pos[4], pos[5])
            end
        end
        -- the right Clearcasting spell alert mirrors the left one's position
        if TotemTimers.UpdateProcOverlays then TotemTimers.UpdateProcOverlays() end
    end,

    WeaponBarDirection = function(value, Timers)
        TotemTimers.WeaponTracker.actionBar:SetDirection(value, TotemTimers.ActiveProfile.TrackerArrange)
    end,

    WeaponMenuOnRightclick = function(value, Timers)
        if value then
            XiTimers.timers[8].button:SetAttribute("OpenMenu", "RightButton")
        else
            XiTimers.timers[8].button:SetAttribute("OpenMenu", "mouseover")
        end
        TotemTimers.ProcessSetting("LastWeaponEnchant2")
    end,

    OOCAlpha = function(value, Timers)
        for i = 1, 8 do
            Timers[i].OOCAlpha = value
        end
        if TotemTimers.TotemicCallTimer then
            TotemTimers.TotemicCallTimer.OOCAlpha = value
        end
        XiTimers.invokeOOCFader()
        if TotemTimers_MultiSpell then
            TotemTimers_MultiSpell.OOCAlpha = value
        end
    end,

    MouseoverAlpha = function(value, Timers)
        XiTimers.SetMouseoverAlpha(value)
    end,


    TimersOnButtons = function(value, Timers)
        local timers = {}
        for i = 1, 8 do timers[i] = Timers[i] end
        -- the Totemic Call button, too
        table.insert(timers, TotemTimers.TotemicCallTimer)
        for _, timer in ipairs(timers) do
            timer.timerOnButton = value
            if timer.timers[1] then
                timer:ShowTimer()
            end
            if timer.nrOfTimers > 1 and timer.timers[2] then
                timer:Start(2, timer.timers[2])
            end
        end
        -- the totem timers keep their distance to the Totemic Call button's timer bar
        if TotemTimers_IsSetUp then TotemTimers.OrderTimers() end
    end,


    TimeColor = function(value, Timers)
        for i = 1, #Timers do
            Timers[i].button.time:SetTextColor(value.r, value.g, value.b, value.a)
            Timers[i].timeColor = value
            for j = 1, #Timers[i].timerBars do
                Timers[i].timerBars[j].time:SetTextColor(value.r, value.g, value.b, value.a)
            end
        end
    end,

    -- the range dots of totem buffs are aura containers (see UpdateRangeDots in SetupTimers.lua)
    CheckPlayerRange = function(value, Timers)
        TotemTimers.UpdateRangeDots()
    end,

    -- "tint": the player's buff tints the totem icon green, "dot": a green dot
    PlayerRangeStyle = function(value, Timers)
        if TotemTimers.GamePad then TotemTimers.GamePad.UpdateRangeDotLayout() end
        TotemTimers.UpdateRangeDots()
    end,

    CheckRaidRange = function(value, Timers)
        TotemTimers.UpdateRangeDots()
        if value then
            for i = 1, 4 do
                if Timers[i].active then
                    Timers[i].button:RegisterEvent("GROUP_ROSTER_UPDATE")
                end
            end
            TotemTimers.UpdateParty()
        else
            for i = 1, 4 do
                Timers[i].button:UnregisterEvent("GROUP_ROSTER_UPDATE")
                for j = 1, 4 do
                    Timers[i].button.partyRange[j]:Hide()
                end
            end
        end
    end,

    PartyRangePosition = function(value, Timers)
        if not PartyRangePositions[value] then
            return
        end
        for i = 1, 4 do
            local button = Timers[i].button
            button.partyRange[1]:ClearAllPoints();
            button.partyRange[1]:SetPoint(PartyRangePositions[value][1],
                    button,
                    PartyRangePositions[value][2],
                    PartyRangePositions[value][5],
                    PartyRangePositions[value][6]);
            for j = 2, 4 do
                button.partyRange[j]:ClearAllPoints();
                button.partyRange[j]:SetPoint(PartyRangePositions[value][3],
                        button.partyRange[j - 1],
                        PartyRangePositions[value][4],
                        PartyRangePositions[value][5],
                        PartyRangePositions[value][6]);
            end
        end
    end,


    --[[ HideInVehicle =
        function(value, Timers)
            if value then
                for k,v in pairs(Timers) do
                    RegisterStateDriver(v.button,"invehicle","[bonusbar:5]hide;show")
                end
                --RegisterStateDriver(TotemTimers.MB,"invehicle","[bonusbar:5]hide;show")
            else
                for k,v in pairs(Timers) do
                    UnregisterStateDriver(v.button,"invehicle")
                end
                --UnregisterStateDriver(TotemTimers.MB,"invehicle")
            end
        end, --]]

    StopPulse = function(value, Timers)
        for i = 1, 4 do
            Timers[i].StopPulse = value
        end
    end,
    TrackerStopPulse = function(value, Timers)
        for i = 6, 8 do
            Timers[i].StopPulse = value
        end
    end,


    Timer_Clickthrough = function(value, Timers)
        for i = 1, 4 do
            Timers[i].button:EnableMouse(not value)
        end
        if TotemTimers.TotemicCallTimer then
            TotemTimers.TotemicCallTimer.button:EnableMouse(not value)
        end
    end,

    Tracker_Clickthrough = function(value, Timers)
        for i = TRACKER_START, TRACKER_END do
            Timers[i].button:EnableMouse(not value)
        end
    end,

    CooldownAlpha = function(value, Timers)
        for i = 1, #Timers do
            Timers[i].button.cooldown:SetAlpha(value)
        end
        for i = 1, #TTActionBars.bars do
            local bar = TTActionBars.bars[i]
            for j = 1, #bar.buttons do
                bar.buttons[j].cooldown:SetAlpha(value)
            end
        end
    end,

    --[[ CrowdControlSize =
        function(value, Timers)
    		TotemTimers.CrowdControl[1]:SetScale(value/36)
    		TotemTimers.CrowdControl[2]:SetScale(value/36)
        end,
        
    CrowdControlTimePos =
        function(value, Timers)
  			TotemTimers.CrowdControl[1]:SetTimerBarPos(value)
			TotemTimers.CrowdControl[2]:SetTimerBarPos(value)
        end,
        
    CrowdControlClickthrough = 
        function(value, Timers)
            TotemTimers.CrowdControl[1].button:EnableMouse(not value)
			TotemTimers.CrowdControl[2].button:EnableMouse(not value)            
        end,
        
    CrowdControlEnable =
        function(value)
			local Timers = TotemTimers.CrowdControl
            if not value then				
                Timers[1]:Deactivate()
                Timers[2]:Deactivate()
                TotemTimers_CrowdControlFrame:Hide()
            else
                if TotemTimers.ActiveProfile.CrowdControlHex and AvailableSpells[SpellIDs.Hex] then Timers[1]:Activate() else Timers[1]:Deactivate() end
                if TotemTimers.ActiveProfile.CrowdControlBindElemental and AvailableSpells[SpellIDs.BindElemental] then Timers[2]:Activate() else Timers[2]:Deactivate() end
                TotemTimers_CrowdControlFrame:Show() 
            end
        end,
 ]]

}

SettingsFunctions.ReverseBarBindings = SettingsFunctions.BarBindings

SettingsFunctions.GamePad = function(value, Timers)
    TotemTimers.GamePad.Apply()
end
SettingsFunctions.GamePadLayerKey = SettingsFunctions.GamePad
SettingsFunctions.GamePadHideTimers = SettingsFunctions.GamePad
SettingsFunctions.GamePadTimers = SettingsFunctions.GamePad



    SettingsFunctions.ShieldLeftButton = function(value, Timers)
        value = TotemTimers.UpdateSpellRank(value)
        Timers[6].button:SetAttribute("*spell1", value)
        Timers[6]:SetManaCheck(value)
    end

    SettingsFunctions.ShieldRightButton = function(value, Timers)
        value = TotemTimers.UpdateSpellRank(value)
        Timers[6].button:SetAttribute("*spell2", value)
    end

    SettingsFunctions.ShieldMiddleButton = function(value, Timers)
        value = TotemTimers.UpdateSpellRank(value)
        Timers[6].button:SetAttribute("*spell3", value)
    end

    SettingsFunctions.ShieldButton4 = function(value, Timers)
        value = TotemTimers.UpdateSpellRank(value)
        Timers[6].button:SetAttribute("*spell4", value)
    end

    SettingsFunctions.EarthShieldTracker = function(value, Timers)
        Timers[7].ActiveWhileHidden = TotemTimers.ActiveProfile.ActivateHiddenTimers and not value
        if (value or TotemTimers.ActiveProfile.ActivateHiddenTimers) and AvailableSpells[SpellIDs.EarthShield] then
            Timers[7]:Activate()
        else
            Timers[7]:Deactivate()
        end
        TotemTimers.OrderTrackers()
    end

    -- the Earth Shield settings below also run with the dummy timer of WoW Forever (EarthShield.lua), which has no
    -- name, main tank bar or update functions

    SettingsFunctions.ESChargesOnly = function(value, Timers)
        if TotemTimers.SetEarthShieldUpdate then
            TotemTimers.SetEarthShieldUpdate()
        end
    end

    SettingsFunctions.EarthShieldTargetName = function(value, Timers)
        if not Timers[7].name then return end
        if value then
            Timers[7].name:Show()
        else
            Timers[7].name:Hide()
        end
    end

    SettingsFunctions.ESMainTankMenuDirection = function(value, Timers)
        local actionBar = TotemTimers.EarthShieldTracker and TotemTimers.EarthShieldTracker.actionBar
        if actionBar then
            actionBar:SetDirection(value, TotemTimers.ActiveProfile.TrackerArrange)
        end
    end

if TotemFrame then

    --local TotemFrameScript = TotemFrame:GetScript("OnShow")

    SettingsFunctions.HideBlizzTimers = function(value)
        if value then
            TotemFrame:UnregisterEvent("PLAYER_TOTEM_UPDATE")
            TotemFrame:UnregisterEvent("PLAYER_ENTERING_WORLD")
            TotemFrame:SetScript("OnShow", function()
                TotemFrame:Hide()
            end)
            TotemFrame:Hide()
        --[[ else
             TotemFrame:RegisterEvent("PLAYER_TOTEM_UPDATE")
            TotemFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
            TotemFrame:Show()
            TotemFrame:SetScript("OnShow", TotemFrameScript) ]]
        end
    end
end



    -- combat cooldowns (CombatCDs.lua): the cooldown buttons (TotemTimers.EnhanceCDs), the Flame Shock timer and the
    -- Maelstrom tracker. Settings are applied in any order, so those changing sizes or positions lay out again.
    local function LayoutCombatCDs()
        if TotemTimers.LayoutEnhanceCDs and TotemTimers.FlameShockDuration then
            TotemTimers.LayoutEnhanceCDs()
        end
    end

    -- all buttons of the combat cooldowns
    local function CombatCDTimers()
        local timers = {}
        for _, timer in pairs(TotemTimers.EnhanceCDs or {}) do table.insert(timers, timer) end
        if TotemTimers.FlameShockDuration then table.insert(timers, TotemTimers.FlameShockDuration) end
        if TotemTimers.Maelstrom then table.insert(timers, TotemTimers.Maelstrom) end
        return timers
    end

    SettingsFunctions.CooldownSpacing = function(value, Timers)
        for _, timer in pairs(TotemTimers.EnhanceCDs or {}) do
            timer:SetSpacing(value)
        end
        LayoutCombatCDs()
    end

    -- the size of the cooldown buttons (the Flame Shock timer and the Maelstrom tracker have size settings of their own)
    SettingsFunctions.EnhanceCDsSize = function(value)
        for _, timer in pairs(TotemTimers.EnhanceCDs or {}) do
            timer:SetScale(value / 36)
        end
        LayoutCombatCDs()
    end

    SettingsFunctions.FlameShockDurationSize = function(value)
        if not TotemTimers.FlameShockDuration then return end
        TotemTimers.FlameShockDuration.size = value
        LayoutCombatCDs()
    end

    -- the Flame Shock time only on the Gamepad UI's Flame Shock buttons: the timer button is (de)activated
    SettingsFunctions.FlameShockDurationGamePadOnly = function(value)
        if InCombatLockdown() then return end
        if TotemTimers.ConfigEnhanceCDs and TotemTimers.FlameShockDuration then
            TotemTimers.ConfigEnhanceCDs()
            LayoutCombatCDs()
        end
    end

    SettingsFunctions.FlameShockDurationOnTop = function(value)
        LayoutCombatCDs()
    end

    SettingsFunctions.EnhanceCDsOneRow = function(value)
        LayoutCombatCDs()
    end

    -- the time of the cooldowns on the buttons or on a timer bar below them
    SettingsFunctions.CDTimersOnButtons = function(value, Timers)
        for _, timer in pairs(TotemTimers.EnhanceCDs or {}) do
            timer.timerOnButton = value
            if timer.timers[1] then
                timer:ShowTimer()
            end
            timer:SetTimerBarPos(timer.timerBarPos)
        end
        LayoutCombatCDs()
    end

    SettingsFunctions.HideEnhanceCDsOOC = function(value)
        if InCombatLockdown() then return end
        for _, timer in pairs(CombatCDTimers()) do
            timer.HideOOC = value
            timer.button:SetAttribute("HideOOC", value)
        end
        if TotemTimers.ConfigEnhanceCDs and TotemTimers.FlameShockDuration then
            TotemTimers.ConfigEnhanceCDs()
            LayoutCombatCDs()
        end
    end

    -- the Stormstrike button pulses when its cooldown ends early (reset)
    SettingsFunctions.EnhanceCDsStopPulse = function(value, Timers)
        if TotemTimers.UpdateCDStopPulse then TotemTimers.UpdateCDStopPulse() end
    end

    SettingsFunctions.EnhanceCDs_Clickthrough = function(value)
        if InCombatLockdown() then return end
        for _, timer in pairs(CombatCDTimers()) do
            timer.button:EnableMouse(not value)
        end
    end

    -- out-of-combat opacity of the combat cooldowns (the Maelstrom stack icon follows the tracker's button,
    -- CombatCDs.lua), faded by XiTimers' out-of-combat fader
    SettingsFunctions.EnhanceCDsOOCAlpha = function(value)
        for _, timer in pairs(CombatCDTimers()) do
            timer.OOCAlpha = value
        end
        XiTimers.invokeOOCFader()
    end

    SettingsFunctions.EnhanceCDs = function(value)
        if not TotemTimers.ActivateEnhanceCDs then return end
        if value then
            TotemTimers.ActivateEnhanceCDs()
        else
            TotemTimers.DeactivateEnhanceCDs()
        end
    end

    if LE_EXPANSION_LEVEL_CURRENT == LE_EXPANSION_CLASSIC then

        SettingsFunctions.MultiCast = function(value)
            TotemTimers.MultiSpellActivate()
        end

        -- the TT Cast macro in the multicast menu
        SettingsFunctions.MultiCastMacroButton = function(value)
            if TotemTimers_MultiSpell and TotemTimers_MultiSpell.active then
                TotemTimers.MultiSpellActivate()
            end
        end
    end

    -- Maelstrom tracker (CombatCDs.lua); settings are applied in any order, so the size lays out again
    SettingsFunctions.MaelstromSize = function(value)
        if not TotemTimers.Maelstrom then return end
        TotemTimers.Maelstrom.size = value
        if TotemTimers.LayoutEnhanceCDs then
            TotemTimers.LayoutEnhanceCDs()
        end
    end

    -- the Maelstrom stack icon above the bar (CombatCDs.lua), settings of its own (the stacks are always shown on
    -- the bar): MaelstromLayout ("both", "bar", "icon") shows bar and/or icon (mw5 always pulses at
    -- 5 stacks), MaelstromIconSize scales it. The layout (de)activates the tracker button, so it is configured again.
    SettingsFunctions.MaelstromLayout = function(value)
        if TotemTimers.ConfigEnhanceCDs and TotemTimers.Maelstrom then
            TotemTimers.ConfigEnhanceCDs()
            TotemTimers.LayoutEnhanceCDs()
        end
    end


    SettingsFunctions.MaelstromIconAtCharacter = function(value)
        if TotemTimers.Maelstrom and TotemTimers.LayoutEnhanceCDs then
            TotemTimers.LayoutEnhanceCDs()
            -- opacity: above the character the game's opacity of proc graphics
            TotemTimers.UpdateMaelstromIcon()
        end
    end

    -- proc graphics at the character (CombatCDs.lua)
    SettingsFunctions.StormstrikeOverlay = function(value)
        if TotemTimers.UpdateProcOverlays then TotemTimers.UpdateProcOverlays() end
    end
    SettingsFunctions.ClearcastingOverlay = SettingsFunctions.StormstrikeOverlay
    SettingsFunctions.LightningMasteryOverlay = SettingsFunctions.StormstrikeOverlay
    SettingsFunctions.FarseerRageOverlay = SettingsFunctions.StormstrikeOverlay

    SettingsFunctions.MaelstromIconSize = function(value)
        if TotemTimers.Maelstrom and TotemTimers.LayoutEnhanceCDs then
            TotemTimers.LayoutEnhanceCDs()
        end
    end

    --[[SettingsFunctions.LongCooldownsStopPulse = function(value, Timers)
        for _, timer in pairs(TotemTimers.LongCooldowns) do
            timer.NoBuffStopPulse = value
        end
    end

    SettingsFunctions.LongCooldowns = function(value, Timers)
        TotemTimers.ActivateLongCooldowns(value)
    end

    SettingsFunctions.LongCooldownsArrange = function(value, Timers)
        TotemTimers.LayoutLongCooldowns()
    end]]

