if select(2,UnitClass("player")) ~= "SHAMAN" then return end

local _, TotemTimers = ...

local SpellIDs = TotemTimers.SpellIDs
local SpellNames = TotemTimers.SpellNames
local Version = 12.1

TotemTimers.DefaultGlobalSettings = {
	Version = Version,
    Profiles = {},
    Sink = {
        sink20OutputSink="Default",
    },
}

TotemTimers_Profiles = {
    ["default"] = {}
}
TotemTimers_GlobalSettings = {}

TotemTimers.DefaultProfile = {

    --General            
        FlashRed = true,
        --ShowTimerBars = true,
        HideBlizzTimers = true,
        Tooltips = true,
        TooltipsAtButtons = true,
        TimeFont = "Friz Quadrata TT",
        TimeColor = {r=1,g=1,b=1,a=1},
        TimerBarTexture = "Blizzard",
        TimerBarColor = {r=0.5,g=0.5,b=1.0,a=1.0},
        ShowKeybinds = true,
        HideInVehicle = true,
        StopPulse = false,
        TrackerStopPulse = false,
        EnhanceCDsStopPulse = false,
        TimersOnButtons = false,
        LavaSurgeAura = true,
        LavaSurgeGlow = true,
        FulminationAura = true,
        FulminationGlow = true,
        CooldownAlpha = 0.8,
        
        LastTotems = {
            [WATER_TOTEM_SLOT] = SpellNames[SpellIDs.HealingStream],
            [FIRE_TOTEM_SLOT] = SpellNames[SpellIDs.Searing],
            [EARTH_TOTEM_SLOT] = SpellNames[SpellIDs.Stoneskin],
            [AIR_TOTEM_SLOT] = SpellNames[SpellIDs.Grounding],
        },
        
    --Timers 
        Show = true,
        Order = {1,2,3,4,},
        Arrange = "horizontal",
        TimeStyle = "m-mm:ss-s",
        TimerTimePos = "BOTTOM",   
        CastBarDirection = "auto",
        TimerSize = 32,
        TimerTimeHeight = 12,	
        TimerSpacing = 5,
        TimerTimeSpacing = 0,
        TotemTimerBarWidth = 36,
        TotemMenuSpacing = 0,
        OpenOnRightclick = false,
        MenusAlwaysVisible = false,
        BarBindings = true,
        ReverseBarBindings = false,
        GamePad = true,
        GamePadLayerKey = "PADLTRIGGER+PADRTRIGGER", -- LT + RT, see GamePad.lua
        GamePadTimers = true,
        GamePadHideTimers = true,
        GamePadUpdateRanks = false,
        GamePadUpdateRanksOnLogin = false,
        MiniIcons = true,
        ProcFlash = true,
        ColorTimerBars = false,
        ShowCooldowns = true,
        CheckPlayerRange = true,
        PlayerRangeStyle = "tint",
        CheckRaidRange = true,
        PartyRangePosition = "TOP",
        ShowRaidRangeTooltip = true,
        Timer_Clickthrough = false,
        IncludeInMacro = {[1] = true, [2] = true, [3] = true, [4] = true,},
        MacroReset = 15,
        MacroResetCombat = true,
        MultiCast = true,
        MultiCastMacroButton = true,
        DisabledMultiSpells = {},
        TotemicCallButton = true,
        SwapMultiCastCall = false,
        
    --Trackers
        TrackerArrange = "horizontal",
        TrackerTimePos = "BOTTOM",
        TrackerSize = 30,
        TrackerSpacing = 5,
        TrackerTimeSpacing = 0,
        TrackerTimerBarWidth = 36,
        AnkhTracker = true,
        ShieldTracker = true,
        WeaponTracker = true,
        WeaponBarDirection = "auto",
        WeaponMenuOnRightclick = false,
        LastWeaponEnchant = TotemTimers.SpellIDs.RockbiterWeapon,
        WeaponGlow = true,
        EarthShieldTracker = true,
        EarthShieldLeftButton = "recast", 
        EarthShieldRightButton = "target",
        EarthShieldMiddleButton = "targettarget",
        EarthShieldButton4 = "player",
        ShieldLeftButton = SpellIDs.LightningShield,
        ShieldRightButton = SpellIDs.WaterShield,
        ShieldMiddleButton = SpellIDs.TotemicRecall,
        -- WoW Forever has no Earth Shield, button 4 casts nothing there by default
        ShieldButton4 = not (WOW_PROJECT_CAMELOT and WOW_PROJECT_ID == WOW_PROJECT_CAMELOT) and SpellIDs.EarthShield or nil,
        EarthShieldTargetName = true,
        ESMainTankMenu = true,
        ESMainTankMenuDirection = "auto",
        ESChargesOnly = false,
        Tracker_Clickthrough = false,
        ShieldChargesOnly = true,
        EarthShieldOnSelf = false,
        WeaponExpirationWarning = 30,
        WeaponWarningStopPulse = false,

        
    --Warnings
        ActivateHiddenTimers = false,
        Warnings = {
            TotemWarning = {
                r = 1,
                g = 0,
                b = 0,
                a = 1,
                sound = "",
                text = "Totem Expiring",
                enabled = true,
            },
            TotemExpiration = {
                r = 1,
                g = 0,
                b = 0,
                a = 1,
                sound = "",
                text = "Totem Expired",            
                enabled = true,
            },
            TotemDestroyed = {
                r = 1,
                g = 0,
                b = 0,
                a = 1,
                sound = "",
                text = "Totem Destroyed",            
                enabled = true,
            },
            Shield = {
                r = 1,
                g = 0,
                b = 0,
                a = 1,
                sound = "",
                text = "Shield removed",            
                enabled = true,
            },
            EarthShield = {
                r = 1,
                g = 0,
                b = 0,
                a = 1,
                sound = "",
                text = "Shield removed",            
                enabled = true,
            },
            Maelstrom = {
                r = 1,
                g = 0,
                b = 0,
                a = 1,
                sound = "",
                text = "Maelstrom",
                enabled = true,
            },
            Weapon = {
                r = 1,
                g = 0,
                b = 0,
                a = 1,
                sound = "",
                text = "Shield removed",
                enabled = true,
            }
        },
        
        LastMainEnchants = {},
        LastOffEnchants = {},

    --Totems
        TotemOrder = {},
        TotemSets = {},
        HiddenTotems = {},

    --CrowdControl
        CrowdControlEnable = true,
        CrowdControlArrange = "horizontal",
        CrowdControlTimePos = "BOTTOM",
        CrowdControlSize = 30,
        CrowdControlClickthrough = false,
		CrowdControlBindElemental = true,
		CrowdControlHex = true,

    --EnhanceCDs
        EnhanceCDs_Spells = {
            [2] = {
                [1] = true, --SpellIDs.StormStrike
                [2] = true, --SpellIDs.EarthShock
                [3] = true, --SpellIDs.LavaLash
                [4] = true, --SpellIDs.FireNova
                [5] = true, --SpellIDs.Magma
                [6] = true, --SpellIDs.ShamanisticRage
                [7] = true, --SpellIDs.WindShear
                [8] = true, --SpellIDs.LightningShield
                [9] = true, -- Unleash Elements,
                [10] = true, -- Spiritwalkers Grace
				[11] = true,
				[12] = true,
                [20] = true, --SpellIDs.FeralSpirit
                [21] = true, --SpellIDs.FlameShock
                [22] = true, --SpellIDs.Maelstrom
            },
            [1] = {
                [1] = true, --SpellIDs.FlameShock,
                [2] = true, --SpellIDs.LavaBurst,
                [3] = true, --SpellIDs.ChainLightning,
                [4] = true, --SpellIDs.Thunderstorm,
                [5] = true, --SpellIDs.ElementalMastery,            
                [6] = true, -- Searing
                [7] = true, --FireNova
                [8] = true, --Lightning Shield
                [9] = true, -- Wind Shear
                [10] = true, -- Unleash Elements,
                [11] = true, -- Spiritwalkers Grace
                [20] = true, -- Flame Shock duration
            },
            [3] = {
                [1] = true, --SpellIDs.Riptide,
                [2] = true, --SpellIDs.WaterShield,
                [3] = true, --SpellIDs.HealingRain,
                [4] = true, --SpellIDs.EarthShock
                [5] = true, -- Wind Shear
                [6] = true, -- Unleash Elements,
                [7] = true, -- Spiritwalkers Grace
                [20] = true, -- Flame Shock duration
            },
        },
        EnhanceCDs_Order = {
            [2] = {
                [1] = 1, --SpellIDs.StormStrike
                [2] = 2, --SpellIDs.EarthShock
                [3] = 3, --SpellIDs.LavaLash
                [4] = 4, --SpellIDs.FireNova
                [5] = 5, --SpellIDs.Magma
                [6] = 6, --SpellIDs.ShamanisticRage
                [7] = 7, --SpellIDs.WindShear
                [8] = 8, --SpellIDs.LightningShield
                [9] = 9, -- Unleash Elements
                [10] = 10, -- Spiritwalker's Grace
				[11] = 11,
				[12] = 12,
            },
            [1] = {
                [1] = 1, --SpellIDs.FlameShock,
                [2] = 2, --SpellIDs.LavaBurst,
                [3] = 3, --SpellIDs.ChainLightning,
                [4] = 4, --SpellIDs.Thunderstorm,
                [5] = 5, --SpellIDs.ElementalMastery,
                [6] = 6, -- Searing
                [7] = 7, --FireNova
                [8] = 8, -- Lightning Shield Counter
                [9] = 9, -- Wind Shear
                [10] = 10, -- Unleash Elements
                [11] = 11, -- Spiritwalker's Grace
                [10] = 10,
                [11] = 11,
                [12] = 12,
            },
            [3] = {
                [1] = 1, 
                [2] = 2, 
                [3] = 3, 
                [4] = 4, -- Wind Shear
                [5] = 5, 
                [6] = 6,
                [7] = 7,
				[8] = 8,
				[9] = 9,
                [10] = 10,
                [11] = 11,
                [12] = 12,
            },
        },
        EnhanceCDs = true,
        EnhanceCDsSize = 30,
        EnhanceCDsMaelstromHeight = 14,
        ShowOmniCCOnEnhanceCDs = true,
        OOCAlpha = 1,
        MouseoverAlpha = 1,
        EnhanceCDsOOCAlpha = 0.4,
        CDTimersOnButtons = true,
        FlameShockDurationOnTop = true,
        EnhanceCDsClickthrough = false,
        EnhanceCDsFlameShockDuration = true,
        EnhanceCDsFlameShockDuration_Specialization = {true, true, true},
        FlameShockDurationSize = 2,
        -- the Flame Shock time only on the Gamepad UI's Flame Shock buttons, no timer button
        FlameShockDurationGamePadOnly = false,
        EnhanceCDsMaelstrom = true,
        MaelstromSize = 2,
        -- "both" (bar + stack icon), "bar" (bar only), "icon" (stack icon only, in the place of the bar)
        MaelstromLayout = "both",
        MaelstromIconSize = 1,
        -- the stack icon above the character (where the game shows proc graphics) instead of above the bar
        MaelstromIconAtCharacter = true,
        -- stop pulse from the stack icon on reaching 5 stacks (detected from Lightning Bolt, CombatCDs.lua)
        MaelstromStopPulse = true,
        -- proc graphics at the character (CombatCDs.lua): Fulmination while the Stormstrike button shows its reset
        -- glow, Echo of the Elements left and right while Clearcasting is up
        StormstrikeOverlay = true,
        ClearcastingOverlay = true,
        LightningMasteryOverlay = true,
        FarseerRageOverlay = true,
        EnhanceCDsOneRow = false,


		
		
		LongCooldowns = true,
        LongCooldownSpells = {},
		LongCooldownsArrange = "horizontal",
        LongCooldownsStopPulse = false,

		CooldownSpacing = 5,
    
        -- positions of the anchor frames (children of UIParent, moved in the Edit Mode, EditMode.lua): the totem
        -- timers and trackers below the player frame of the Edit Mode's "Modern" layout (its lower right corner at
        -- 300 left of the screen's bottom center, 250 up; the totem row centered under it, the multicast button at
        -- the anchor, the timers right of it), the combat cooldowns below the character, the always visible menus
        -- (MenusAlwaysVisible, growing to the right) above the player frame
        FramePositions = {
            TotemTimersFrame = {"BOTTOM", "UIParent", "BOTTOM", -471, 219},
            TotemTimers_TrackerFrame = {"BOTTOM", "UIParent", "BOTTOM", -451, 130},
            TotemTimers_EnhanceCDsFrame = {"CENTER", "UIParent", "CENTER", 0, -180},
            TotemTimers_MultiSpellFrame = {"BOTTOM", "UIParent", "BOTTOM", -532, 362},
            -- bottom edge of the Maelstrom stack icon above the character (MaelstromIconAtCharacter): on the top edge
            -- of the game's proc graphics frame (204.8 square at the screen center)
            TotemTimers_MaelstromIconFrame = {"CENTER", "UIParent", "CENTER", 0, 102.4},
            -- center of the left Clearcasting spell alert image (left of the proc graphics frame), the right image
            -- mirrors it around the screen center
            TotemTimers_ClearcastingFrame = {"CENTER", "UIParent", "CENTER", -153.6, 0},
            TotemTimers_CastBar1 = {"BOTTOM", "UIParent", "BOTTOM", -532, 398},
            TotemTimers_CastBar2 = {"BOTTOM", "UIParent", "BOTTOM", -532, 434},
            TotemTimers_CastBar3 = {"BOTTOM", "UIParent", "BOTTOM", -532, 470},
            TotemTimers_CastBar4 = {"BOTTOM", "UIParent", "BOTTOM", -532, 506},
        },

        -- buttons of the loose arrangement (Arrange/TrackerArrange "free"), offsets in the button's scale (TimerSize /
        -- 36, TrackerSize / 36): the rows of the anchors above
        TimerPositions = {
            [1] = {"BOTTOM", "UIParent", "BOTTOM", -447, 246},
            [2] = {"BOTTOM", "UIParent", "BOTTOM", -488, 246},
            [3] = {"BOTTOM", "UIParent", "BOTTOM", -405, 246},
            [4] = {"BOTTOM", "UIParent", "BOTTOM", -363, 246},
            [5] = {"BOTTOM", "UIParent", "BOTTOM", -541, 156},
            [6] = {"BOTTOM", "UIParent", "BOTTOM", -499, 156},
            [7] = {"BOTTOM", "UIParent", "BOTTOM", -457, 156},
            [8] = {"BOTTOM", "UIParent", "BOTTOM", -415, 156},
        },

        -- FramePositions and TimerPositions per Edit Mode layout name, created from the two tables above when
        -- something is moved in a layout (EditMode.lua)
        LayoutPositions = {},

}

TotemTimers.ActiveProfile = TotemTimers_Profiles.default


local function copy(object) 
    if type(object) ~= "table" then
        return object
    else
        local newtable = {}
        for k,v in pairs(object) do
            newtable[k] = copy(v)
        end
        return newtable
    end
end




function TotemTimers.CreateProfile(name)
    if not TotemTimers_Profiles[name] then
        TotemTimers.ResetProfile(name)
        return true
    else
        return false
    end
end


function TotemTimers.DeleteProfile(name)
    if name == "default" then return end
    TotemTimers_Profiles[name] = nil
    for u,p in pairs(TotemTimers_GlobalSettings.Profiles) do
        for i = 1,3 do
            for _,v in pairs({"none","party","arena","pvp","raid"}) do
                if p[i][v] == name then
                    p[i][v] = "default"
                end
            end
        end
    end
end

function TotemTimers.ResetProfile(name)
    TotemTimers_Profiles[name] = copy(TotemTimers.DefaultProfile)
    if #TotemTimers_Profiles[name].TotemOrder == 0 then
		for i=1,4 do
			TotemTimers_Profiles[name].TotemOrder[i] = {}
		end
		for k,v in pairs(TotemData) do
			table.insert(TotemTimers_Profiles[name].TotemOrder[v.element], k)
		end
	end
end

function TotemTimers.ResetAllProfiles()
    TotemTimers_Profiles = {
        ["default"] = {}
    }
    TotemTimers.ResetProfile("default")
end

function TotemTimers.SelectActiveProfile()
    local player = UnitName("player")
    local specialization = TotemTimers.Specialization -- = GetSpecialization()
    if not specialization then specialization = 2 end
    local _,instance = IsInInstance()
	if not instance then instance = "none" end
    TotemTimers.ActiveProfile = TotemTimers_Profiles[TotemTimers_GlobalSettings.Profiles[player][specialization][instance]] or TotemTimers_Profiles.default
end


function TotemTimers.ExecuteProfile()
    TotemTimers.ProcessAllSettings()
    TotemTimers.SetCastButtonSpells()
    TotemTimers.ProgramSetButtons()
    TotemTimers.SetWeaponTrackerSpells()
	XiTimers.InitWarnings(TotemTimers.ActiveProfile.Warnings)
end

local SettingsConverters = {
    [11.0] = function() TotemTimers_GlobalSettings.Version = 11.1 end,
    [11.1] = function() TotemTimers_GlobalSettings.Version = 11.2 end,
    [11.2] = function()
        for k,profile in pairs(TotemTimers_Profiles) do
            if profile.OOCAlpha == 0.4 then profile.OOCAlpha = 1 end
        end
        TotemTimers_GlobalSettings.Version = 11.3
    end,
    -- TrackerTimeHeight and EnhanceCDsTimeHeight were merged into TimerTimeHeight
    [11.3] = function()
        for k,profile in pairs(TotemTimers_Profiles) do
            profile.TrackerTimeHeight = nil
            profile.EnhanceCDsTimeHeight = nil
        end
        TotemTimers_GlobalSettings.Version = 11.4
    end,
    -- the twisting timer and the Windfury Totem downrank option were removed
    [11.4] = function()
        for k,profile in pairs(TotemTimers_Profiles) do
            profile.TwistingTimer = nil
            profile.WindfuryDownrank = nil
            profile.EnhanceCDsTotemTwisting = nil
        end
        TotemTimers_GlobalSettings.Version = 11.5
    end,
    -- the default of TimeStyle was "mm:ss" by mistake, while the timers were shown in Blizzard style; the default is
    -- now "m-mm:ss-s"
    [11.5] = function()
        for k,profile in pairs(TotemTimers_Profiles) do
            profile.TimeStyle = "m-mm:ss-s"
        end
        TotemTimers_GlobalSettings.Version = 11.6
    end,
    -- the Maelstrom option "number only" became the layout setting MaelstromLayout ("bar": without the stack icon)
    [11.6] = function()
        for k,profile in pairs(TotemTimers_Profiles) do
            if profile.MaelstromNumberOnly then profile.MaelstromLayout = "bar" end
            profile.MaelstromNumberOnly = nil
        end
        TotemTimers_GlobalSettings.Version = 11.7
    end,
    -- "Flame Shock on top" (FlameShockDurationOnTop) is on by default now, also for existing profiles; the Power Surge
    -- options were removed (no Power Surge in WoW Forever)
    [11.7] = function()
        for k,profile in pairs(TotemTimers_Profiles) do
            profile.FlameShockDurationOnTop = true
            profile.PowerSurge = nil
            profile.PowerSurgeOverlay = nil
            if profile.Warnings then profile.Warnings.PowerSurge = nil end
            -- the Maelstrom option "stop pulse animation" was removed (mw5 always pulses)
            profile.MaelstromStopPulse = nil
        end
        TotemTimers_GlobalSettings.Version = 11.9
    end,
    -- the combat cooldown options "Overlay Glow" (glow of the action bar buttons) and the Flame Shock timer's "Stop
    -- Pulse Animation" were removed, neither had an effect anymore
    [11.8] = function()
        for k,profile in pairs(TotemTimers_Profiles) do
            profile.OverlayGlow = nil
            profile.FlameShockDurationStopPulse = nil
        end
        TotemTimers_GlobalSettings.Version = 11.9
    end,
    [11.9] = function()
        -- the anchor frames were moved by dragging the buttons (option Lock) and had no parent (scale 1); now they
        -- are children of UIParent, moved in the Edit Mode: the saved offsets are converted to UIParent's scale
        -- (runs in the setup, after PLAYER_ENTERING_WORLD, the UI scale is known), they are the starting positions of
        -- every Edit Mode layout (LayoutPositions)
        local scale = UIParent:GetEffectiveScale()
        for _, profile in pairs(TotemTimers_Profiles) do
            profile.Lock = nil
            profile.FramePositions.TotemTimers_CrowdControlFrame = nil
            profile.FramePositions.TotemTimers_LongCooldownsFrame = nil
            for name, pos in pairs(profile.FramePositions) do
                if pos[1] and (pos[2] == nil or pos[2] == "UIParent") then
                    profile.FramePositions[name] = { pos[1], "UIParent", pos[3] or pos[1], (pos[4] or 0) / scale,
                                                     (pos[5] or 0) / scale }
                end
            end
        end
        TotemTimers_GlobalSettings.Version = 12.0
    end,
    -- up to 20.31 the specialization was always 2 on WoW Forever, since 20.32 it is the talent tree with the most
    -- points: what was set for spec 2 is carried over to specs 1 and 3, but only where nothing was set for them yet
    [12.0] = function()
        local instances = {"none", "party", "raid", "pvp", "arena", "scenario"}
        local function IsUntouched(specProfiles)
            if type(specProfiles) ~= "table" then return true end
            for key, name in pairs(specProfiles) do
                if name ~= "default" then return false end
            end
            return true
        end
        -- profile assignments per player: only if specs 1 and 3 are both still all "default"
        for _, playerProfiles in pairs(TotemTimers_GlobalSettings.Profiles or {}) do
            local spec2 = playerProfiles[2]
            if type(spec2) == "table" and not IsUntouched(spec2)
                    and IsUntouched(playerProfiles[1]) and IsUntouched(playerProfiles[3]) then
                for _, spec in ipairs({1, 3}) do
                    local specProfiles = {}
                    for _, instance in ipairs(instances) do
                        specProfiles[instance] = spec2[instance] or "default"
                    end
                    playerProfiles[spec] = specProfiles
                end
            end
        end
        -- multicast exclusions (keys spec .. multicast spell .. element): only if the profile has no key of spec 1
        -- or 3 yet (also no false, a slot included again)
        for _, profile in pairs(TotemTimers_Profiles) do
            local disabled = profile.DisabledMultiSpells
            if type(disabled) == "table" then
                local otherSet = false
                for key in pairs(disabled) do
                    local spec = tostring(key):sub(1, 1)
                    if spec == "1" or spec == "3" then
                        otherSet = true
                        break
                    end
                end
                if not otherSet then
                    local copies = {}
                    for key, value in pairs(disabled) do
                        local rest = tostring(key):match("^2(.+)$")
                        if rest then
                            copies["1" .. rest] = value
                            copies["3" .. rest] = value
                        end
                    end
                    for key, value in pairs(copies) do disabled[key] = value end
                end
            end
        end
        TotemTimers_GlobalSettings.Version = Version
    end,
}

	
function TotemTimers.UpdateProfiles()

    if not TotemTimers_Profiles then TotemTimers_Profiles = {default={}} end
    
	if not TotemTimers_GlobalSettings.Version or TotemTimers_GlobalSettings.Version < 11.0 then
		DEFAULT_CHAT_FRAME:AddMessage("TotemTimers: Too old or no saved settings found, loading defaults...")
        TotemTimers_GlobalSettings = {}
		TotemTimers.ResetAllProfiles()
	elseif TotemTimers_GlobalSettings.Version ~= Version then
        if not SettingsConverters[TotemTimers_GlobalSettings.Version] then
            DEFAULT_CHAT_FRAME:AddMessage("TotemTimers: Unknown settings found, loading defaults...")
            TotemTimers_GlobalSettings = {}
            TotemTimers.ResetAllProfiles()
        else
            while SettingsConverters[TotemTimers_GlobalSettings.Version] do
                SettingsConverters[TotemTimers_GlobalSettings.Version]()
            end
        end
    end


	for k,v in pairs(TotemTimers.DefaultProfile) do
        for _,profile in pairs(TotemTimers_Profiles) do
            if profile[k] == nil then
                profile[k] = copy(v)
            end
        end
	end

	for _,profile in pairs(TotemTimers_Profiles) do
	    if profile.ShowTimerBars == false then
	        profile.TimerBarColor.a = 0
	    end
	    profile.ShowTimerBars = nil
		for i,j in pairs(TotemTimers.DefaultProfile.FramePositions) do
			if not profile.FramePositions[i] then
				profile.FramePositions[i] = copy(j)
			end
		end
	end
    
    for _,profile in pairs(TotemTimers_Profiles) do 
        if #profile.TotemOrder == nil or #profile.TotemOrder < 4 then -- create totemorder array
            for i=1,4 do
                profile.TotemOrder[i] = {}
            end			
            --[[for k,v in pairs(TotemData) do
                table.insert(profile.TotemOrder[v.element], k)
            end]]
        end
		
		local totems = {} -- add missing totems to order if old settings exist
		for i=1,4 do
            --remove totems not available in new expansions, needs to go backwards in table because table.remove reduces keys
            for t=#profile.TotemOrder[i],1,-1 do
                if not TotemData[profile.TotemOrder[i][t]] then
                    table.remove(profile.TotemOrder[i], t)
                end
            end
			for t=1,#profile.TotemOrder[i] do
				totems[profile.TotemOrder[i][t]] = true
			end
		end
		for k,v in pairs(TotemData) do
			if not totems[k] then table.insert(profile.TotemOrder[v.element], k) end
		end

        for k,v in pairs(TotemTimers.DefaultProfile.Warnings) do
            if not profile.Warnings[k] then profile.Warnings[k] = copy(v) end
        end

		
		for i = 1,3 do
			for k,v in pairs(TotemTimers.DefaultProfile.EnhanceCDs_Spells[i]) do
				if profile.EnhanceCDs_Spells[i][k] == nil then
					profile.EnhanceCDs_Spells[i][k] = v
				end
			end
			for k,v in pairs(TotemTimers.DefaultProfile.EnhanceCDs_Order[i]) do
				if profile.EnhanceCDs_Order[i][k] == nil then
					profile.EnhanceCDs_Order[i][k] = v
				end
			end
		end
		--[[ for k,v in pairs(TotemTimers.DefaultProfile.LongCooldownSpells) do
			if profile.LongCooldownSpells[k] == nil then
				profile.LongCooldownSpells[k] = v
			end
		end ]]
    end
    
    for k,v in pairs(TotemTimers.DefaultGlobalSettings) do
        if TotemTimers_GlobalSettings[k] == nil then
            TotemTimers_GlobalSettings[k] = copy(v)
        end
    end
    
    local player = UnitName("player")
    if not TotemTimers_GlobalSettings.Profiles[player] then
        TotemTimers_GlobalSettings.Profiles[player] = {
            [1] = {none="default",pvp="default",arena="default",party="default",raid="default",scenario="default"},
            [2] = {none="default",pvp="default",arena="default",party="default",raid="default",scenario="default"},
            [3] = {none="default",pvp="default",arena="default",party="default",raid="default",scenario="default"},
        }
    end
	for i=1,3 do
		if not TotemTimers_GlobalSettings.Profiles[player][i].scenario then
			TotemTimers_GlobalSettings.Profiles[player][i].scenario = "default"
		end
	end
end

-- resets the positions of all Edit Mode layouts of the profile
function TotemTimers.ResetProfilePositions(name)
    TotemTimers_Profiles[name].FramePositions = copy(TotemTimers.DefaultProfile.FramePositions)
    TotemTimers_Profiles[name].TimerPositions = copy(TotemTimers.DefaultProfile.TimerPositions)
    TotemTimers_Profiles[name].LayoutPositions = {}
    TotemTimers.ApplyFramePositions()
end

function TotemTimers.CopyProfile(p1,p2)
    TotemTimers_Profiles[p2] = copy(TotemTimers_Profiles[p1])
end

function TotemTimers.CopyFramePositions(p1, p2)
    TotemTimers_Profiles[p2].FramePositions = copy(TotemTimers_Profiles[p1].FramePositions)
    TotemTimers_Profiles[p2].TimerPositions = copy(TotemTimers_Profiles[p1].TimerPositions)
    TotemTimers_Profiles[p2].LayoutPositions = copy(TotemTimers_Profiles[p1].LayoutPositions)
end


local GeneralList = {
    "FlashRed", --"ShowTimerBars",
    "HideBlizzTimers", "Tooltips", "TooltipsAtButtons",
    "TimeFont", "TimeColor", "TimerBarTexture",
    "TimerBarColor", "ShowKeybinds", "HideInVehicle",
    "TimersOnButtons", "LavaSurgeAura",
    "LavaSurgeGlow", "FulminationAura", "FulminationGlow",
    "StopPulse", "TrackerStopPulse", "CooldownAlpha", "OOCAlpha", "MouseoverAlpha",
}

function TotemTimers.CopyGeneralSettings(p1,p2)
    for k,v in pairs(GeneralList) do
        TotemTimers_Profiles[p2][v] = copy(TotemTimers_Profiles[p1][v])
    end
end


local TimerList = {
    "Show", "Order", "Arrange", "TimeStyle",
    "TimerTimePos", "CastBarDirection", "TimerSize", "TimerTimeHeight",
    "TimerSpacing", "TimerTimeSpacing", "TotemTimerBarWidth", "TotemMenuSpacing",
    "OpenOnRightclick", "MenusAlwaysVisible", "BarBindings", "ReverseBarBindings",
    "MiniIcons", "ProcFlash", "ColorTimerBars", "ShowCooldowns", 
    "CheckPlayerRange", "PlayerRangeStyle", "CheckRaidRange", "PartyRangePosition", "ShowRaidRangeTooltip",
    "Timer_Clickthrough", "IncludeInMacro", "MacroReset", "MacroResetCombat",
    "MultiCast", "MultiCastMacroButton", "MultiCastMacro", "DisabledMultiSpells", "TotemicCallButton", "SwapMultiCastCall",
    "GamePad", "GamePadLayerKey", "GamePadTimers", "GamePadHideTimers", "GamePadUpdateRanks", "GamePadUpdateRanksOnLogin",
}

function TotemTimers.CopyTimerSettings(p1,p2)
    for k,v in pairs(TimerList) do
        TotemTimers_Profiles[p2][v] = copy(TotemTimers_Profiles[p1][v])
    end
end

local TrackerList = {
    "TrackerArrange", "TrackerTimePos", "TrackerSize",
    "TrackerSpacing", "TrackerTimeSpacing", "TrackerTimerBarWidth", "AnkhTracker",
    "ShieldTracker", "EarthShieldTracker", 
    "EarthShieldLeftButton", "EarthShieldRightButton", "EarthShieldMiddleButton",
    "EarthShieldButton4", "ShieldLeftButton", "ShieldRightButton", "ShieldMiddleButton",
    "EarthShieldTargetName", "ESMainTankMenu", "ESMainTankMenuDirection", "ESChargesOnly",
    "Tracker_Clickthrough", "WeaponTracker", "WeaponBarDirection",
    "WeaponMenuOnRightclick", "LastWeaponEnchant", "LastMainEnchants", "LastOffEnchants",
    "WeaponGlow", "WeaponExpirationWarning", "WeaponWarningStopPulse",
    "ShieldButton4", "ShieldChargesOnly", "EarthShieldOnSelf",
}

function TotemTimers.CopyTrackerSettings(p1,p2)
    for k,v in pairs(TrackerList) do
        TotemTimers_Profiles[p2][v] = copy(TotemTimers_Profiles[p1][v])
    end
end


-- combat cooldowns (EnhanceCDs.lua, LongCooldowns.lua), not loaded at the moment (see the TOC), as is its
-- copy button in GUI/Profiles.lua
--[[ local CDList = {
    "EnhanceCDs_Spells", "EnhanceCDs_Order", "EnhanceCDs", "EnhanceCDsSize", "EnhanceCDsOneRow",
    "EnhanceCDsMaelstromHeight", "ShowOmniCCOnEnhanceCDs", "EnhanceCDsStopPulse",
    "EnhanceCDsOOCAlpha", "CDTimersOnButtons", "EnhanceCDsClickthrough",
    "FlameShockDurationOnTop", "EnhanceCDsFlameShockDuration", "EnhanceCDsFlameShockDuration_Specialization",
    "FlameShockDurationSize", "FlameShockDurationGamePadOnly",
    "EnhanceCDsMaelstrom", "MaelstromSize", "MaelstromLayout", "MaelstromIconSize", "MaelstromIconAtCharacter",
    "MaelstromStopPulse",
    "LongCooldownSpells", "LongCooldownsStopPulse",
}

function TotemTimers.CopyCDSettings(p1,p2)
    for k,v in pairs(CDList) do
        TotemTimers_Profiles[p2][v] = copy(TotemTimers_Profiles[p1][v])
    end
end ]]


local TotemList = {
    "TotemOrder", "HiddenTotems", "TotemSets", "LastTotems",
}

function TotemTimers.CopyTotemSettings(p1,p2)
    for k,v in pairs(TotemList) do
        TotemTimers_Profiles[p2][v] = copy(TotemTimers_Profiles[p1][v])
    end
end


local CCList = {
    "CrowdControlEnable", "CrowdControlArrange", "CrowdControlTimePos", 
    "CrowdControlSize", "CrowdControlClickthrough",
}

function TotemTimers.CopyCrowdControlSettings(p1,p2)
    for k,v in pairs(CCList) do
        TotemTimers_Profiles[p2][v] = copy(TotemTimers_Profiles[p1][v])
    end
end


local WarningsList = {
    "ActivateHiddenTimers", "Warnings",
}

function TotemTimers.CopyWarnings(p1,p2)
    for k,v in pairs(WarningsList) do
        TotemTimers_Profiles[p2][v] = copy(TotemTimers_Profiles[p1][v])
    end
end
