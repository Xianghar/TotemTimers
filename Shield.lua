if select(2, UnitClass("player")) ~= "SHAMAN" then
    return
end

local L = LibStub("AceLocale-3.0"):GetLocale("TotemTimers")

local Timers = XiTimers.timers

local SpellNames = TotemTimers.SpellNames
local SpellIDs = TotemTimers.SpellIDs
local SpellTextures = TotemTimers.SpellTextures

local shield = nil


-- The shield aura can be secret, so it is displayed by an AuraDisplay (see AuraDisplay.lua) over the tracker button.
-- Two slots: Lightning/Water Shield on top, Earth Shield (only with EarthShieldOnSelf) below.
-- WoW Forever has no Earth Shield, there only the Lightning/Water Shield slot exists.

local SLOT_SHIELD = "shield"
local SLOT_EARTHSHIELD = "earthshield"

local hasEarthShield = not (WOW_PROJECT_CAMELOT and WOW_PROJECT_ID == WOW_PROJECT_CAMELOT)

local function SpellIDSet(...)
    local set = {}
    for i = 1, select("#", ...) do
        for _, id in pairs(TotemTimers.ShieldAuraSpells[select(i, ...)] or {}) do
            set[id] = true
        end
    end
    return set
end

local function CreateAuraDisplay()
    local display = TotemTimers.AuraDisplay:new(shield.button)
    if not display then return end
    if hasEarthShield then
        display:AddSlot(SLOT_EARTHSHIELD, SpellIDSet(SpellIDs.EarthShield), 2)
    end
    display:AddSlot(SLOT_SHIELD, SpellIDSet(SpellIDs.LightningShield, SpellIDs.WaterShield), 4)
    shield.auraDisplay = display
end


function TotemTimers.CreateShieldTracker()
    shield = XiTimers:new(1)
    shield.button.icons[1]:SetTexture(SpellTextures[SpellIDs.LightningShield])
    shield.button.anchorframe = TotemTimers_TrackerFrame
    shield.button:SetScript("OnEvent", TotemTimers.ShieldEvent)
    shield.events[1] = "UNIT_SPELLCAST_SUCCEEDED"
    shield.Activate = function(self)
        XiTimers.Activate(self)
        TotemTimers.ShieldEvent(self.button, "UNIT_AURA", "player")
        if not TotemTimers.ActiveProfile.ShieldTracker then
            self.button:Hide()
        end
        TotemTimers.UpdateShieldSound()
    end
    shield.Deactivate = function(self)
        XiTimers.Deactivate(self)
        TotemTimers.UpdateShieldSound()
    end
    shield.button:SetAttribute("*type*", "spell")
    shield.button:SetAttribute("*unit*", "player")
    shield.button:RegisterForClicks("AnyDown")


    for k,v in pairs(TotemTimers.ShieldButtons) do
        shield.button:SetAttribute("*spell"..k, v)
    end


    CreateAuraDisplay()

    TotemTimers.ShieldTracker = shield
end

table.insert(TotemTimers.Modules, TotemTimers.CreateShieldTracker)


local ShieldChargesOnly = false

-- charges only: the time and the swipe of the aura display are hidden, only the charges are shown
local function ConfigShieldButtonUpdate(sco)
    local display = Timers[6].auraDisplay
    if display then
        display:SetTimeShown(not sco)
    end
end

function TotemTimers.SetShieldUpdate()
    ShieldChargesOnly = TotemTimers.ActiveProfile.ShieldChargesOnly
    ConfigShieldButtonUpdate(ShieldChargesOnly)
    TotemTimers.ShieldEvent(Timers[6].button, "UNIT_AURA", "player")
end


-- Shield warning (Warnings.Shield): the aura can be secret in combat, so the game itself plays the sound when
-- Lightning or Water Shield is removed (expired, last charge used, replaced): C_UnitAuras.AddAuraSound with the
-- trigger "Removed", one registration per spell ID of the shield ranks. Sound only, no text. Registered while the
-- shield tracker is active (also with "Show warnings of disabled trackers"), the warning enabled and a sound selected;
-- (re)registered out of combat only.
local LSM = LibStub:GetLibrary("LibSharedMedia-3.0", true)
local shieldSoundIDs = {}
local shieldSoundPending = false
local shieldSoundFrame = CreateFrame("Frame")

function TotemTimers.UpdateShieldSound()
    if not C_UnitAuras or not C_UnitAuras.AddAuraSound then return end
    if InCombatLockdown() then
        if not shieldSoundPending then
            shieldSoundPending = true
            shieldSoundFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
        end
        return
    end
    shieldSoundPending = false
    shieldSoundFrame:UnregisterEvent("PLAYER_REGEN_ENABLED")

    if C_UnitAuras.RemoveAuraSound then
        for _, id in ipairs(shieldSoundIDs) do
            pcall(C_UnitAuras.RemoveAuraSound, id)
        end
    end
    wipe(shieldSoundIDs)

    local profile = TotemTimers.ActiveProfile
    local warning = profile and profile.Warnings and profile.Warnings.Shield
    -- LibSharedMedia's "None" is the number 1, not a sound file
    if not (shield and shield.active and warning and warning.enabled and warning.sound and warning.sound ~= ""
            and warning.sound ~= "None") then
        return
    end
    local sound = LSM and LSM:Fetch("sound", warning.sound, true)
    if not sound then return end

    local trigger = Enum.UnitAuraSoundTrigger and Enum.UnitAuraSoundTrigger.Removed or 2
    for _, spell in ipairs({ SpellIDs.LightningShield, SpellIDs.WaterShield }) do
        for _, id in pairs(TotemTimers.ShieldAuraSpells[spell] or {}) do
            local info = { unitToken = "player", spellID = id, outputChannel = "Master" }
            if type(sound) == "number" then
                info.soundFileID = sound
            else
                info.soundFileName = sound
            end
            local ok, soundID = pcall(C_UnitAuras.AddAuraSound, trigger, info)
            if ok and soundID then
                table.insert(shieldSoundIDs, soundID)
            end
        end
    end
end

shieldSoundFrame:SetScript("OnEvent", function()
    TotemTimers.UpdateShieldSound()
end)


-- UNIT_AURA is only sent by the addon itself to apply settings, the aura container tracks the auras
function TotemTimers.ShieldEvent(self, event, unit)
    if event == "UNIT_AURA" and unit == "player" then
        local display = self.timer.auraDisplay
        if display and hasEarthShield then
            display:SetSlotEnabled(SLOT_EARTHSHIELD, TotemTimers.ActiveProfile.EarthShieldOnSelf)
        end
    end
end
