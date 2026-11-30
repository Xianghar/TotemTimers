if select(2, UnitClass("player")) ~= "SHAMAN" then
    return
end

local _, TotemTimers = ...

local L = LibStub("AceLocale-3.0"):GetLocale("TotemTimers")

local Timers = XiTimers.timers

local SpellNames = TotemTimers.SpellNames
local SpellIDs = TotemTimers.SpellIDs
local SpellTextures = TotemTimers.SpellTextures
local AvailableSpells = TotemTimers.AvailableSpells
local AvailableTalents = TotemTimers.AvailableTalents
local NameToSpellID = TotemTimers.NameToSpellID

local weapon = nil

function TotemTimers.CreateWeaponTracker()
    weapon = XiTimers:new(2)

    weapon.button.icons[1]:SetTexture(SpellTextures[SpellIDs.RockbiterWeapon])
    weapon.button.icons[2]:SetTexture(SpellTextures[SpellIDs.RockbiterWeapon])

    weapon.button.anchorframe = TotemTimers_TrackerFrame
    weapon.button:SetAttribute("*type*", "spell")
    weapon.button:SetAttribute("ctrl-spell1", ATTRIBUTE_NOOP)
    weapon.Update = TotemTimers.WeaponUpdate
    weapon.button:RegisterForClicks("LeftButtonDown", "RightButtonDown", "MiddleButtonDown")
    weapon.timerBars[1]:SetMinMaxValues(0, 3600)
    weapon.flashall = true
    weapon.warningPoint = 30
    weapon.numButtonTimers = 2

    weapon.Activate = function(self)
        XiTimers.Activate(self)
        if not TotemTimers.ActiveProfile.WeaponTracker then
            self.button:Hide()
        end
    end
    TotemTimers.SetNumWeaponTimers()

    weapon.actionBar = TTActionBars:new(8, weapon.button, nil, TotemTimers_TrackerFrame, "weapontimer")

    weapon.button.tooltip = TotemTimers.Tooltips.WeaponTimer:new(weapon.button)

    weapon.button.SaveLastEnchant = function(self, name)
        if name == "spell1" then
            TotemTimers.ActiveProfile.LastWeaponEnchant = self:GetAttribute("spell1")
        elseif name == "spell2" or name == "spell3" then
            TotemTimers.ActiveProfile.LastWeaponEnchant2 = self:GetAttribute("spell2") or self:GetAttribute("spell3")
        elseif name == "spell4" then
            TotemTimers.ActiveProfile.LastWeaponEnchant3 = self:GetAttribute("spell4")
        elseif name == "doublespell2" then
            local ds2 = self:GetAttribute("doublespell2")
            if ds2 then
                local ds1 = self:GetAttribute("doublespell1")
                if ds1 ~= SpellNames[SpellIDs.WindfuryWeapon] then
                    TotemTimers.ActiveProfile.LastWeaponEnchant = 7
                elseif ds2 == SpellNames[SpellIDs.FlametongueWeapon] then
                    TotemTimers.ActiveProfile.LastWeaponEnchant = 5
                elseif ds2 == SpellNames[SpellIDs.FrostbrandWeapon] then
                    TotemTimers.ActiveProfile.LastWeaponEnchant = 6
                elseif ds2 == SpellNames[SpellIDs.RockbiterWeapon] then
                    TotemTimers.ActiveProfile.LastWeaponEnchant = 8
                end
            end
        end
        local spellType = name:sub(1, -2)
        for i=1,2 do
            if not self.timer.timers[i] then
            local spell = self:GetAttribute(spellType..i)
                if not spell and i == 2 then spell = self:GetAttribute(spellType..1) end
                if spell then
                    self.icons[i]:SetTexture((C_Spell.GetSpellTexture(spell)))
                end
            end
        end
    end


    weapon.button:SetAttribute("_onattributechanged", [[ if name == "spell1" or name == "doublespell1" or name == "doublespell2" or name == "spell2" or name == "spell3" then
                                                             control:CallMethod("SaveLastEnchant", name)
                                                         end
                                                         if name == "doublespell1" or name == "doublespell2" then
                                                            if self:GetAttribute(name) then self:SetAttribute("ds", 1) end
                                                         elseif name == "ds" then
                                                            local ds = self:GetAttribute("ds")
                                                            self:SetAttribute("macrotext", "/cast [@none] "..self:GetAttribute("doublespell"..ds).."\n/use "..(15+ds).."\n/click StaticPopup1Button1")
                                                         end]])

    weapon.button:WrapScript(weapon.button, "PostClick", [[ if button == "LeftButton" then
                                                                 local ds1 = self:GetAttribute("doublespell1")
                                                                 if ds1 then
                                                                     if IsControlKeyDown() or self:GetAttribute("ds") ~= 1 then
 																		 self:SetAttribute("ds",1)
                                                                     else
 																		 self:SetAttribute("ds",2)
                                                                     end
                                                                 end
                                                            end]])

    weapon.button:SetAttribute("ctrl-type1", "cancelaura")
    weapon.button:SetAttribute("ctrl-target-slot1", GetInventorySlotInfo("MainHandSlot"))
    weapon.button:SetAttribute("ctrl-type2", "cancelaura")
    weapon.button:SetAttribute("ctrl-target-slot2", GetInventorySlotInfo("SecondaryHandSlot"))
    weapon.nobars = true
    weapon.Stop = function(self, timer)
        XiTimers.Stop(self, timer)
        self.button.bar:Show()
    end
    weapon.button.bar:Show()
    weapon.button.bar:SetStatusBarColor(0.7, 1, 0.7, 0.7)

    weapon.Start = function(self, ...)
        XiTimers.Start(self, ...)
        self.running = 1
    end
    weapon.Stop = function(self, ...)
        XiTimers.Stop(self, ...)
        self.running = 1
        TotemTimers.WeaponEnchantChanged()
    end
    weapon.running = 1
    weapon.slotChanged = {}

    for i = 1,weapon.actionBar.numbuttons do
        weapon.actionBar.buttons[i].useSpellNames = true
    end
    weapon.events = { "PLAYER_EQUIPMENT_CHANGED" }
    if C_EventUtils.IsEventValid("WEAPON_ENCHANT_CHANGED") then
        table.insert(weapon.events, "WEAPON_ENCHANT_CHANGED")
    end

    -- both events make the next update read the enchants (otherwise they are polled every POLL_INTERVAL seconds)
    weapon.button:SetScript("OnEvent", function(self, event, slot, ...)
        if event == "PLAYER_EQUIPMENT_CHANGED" then
            if (slot == 16) then weapon.slotChanged[1] = true
            elseif (slot == 17) then weapon.slotChanged[2] = true
            end
        end
        weapon.pollNow = true
    end)

    TotemTimers.WeaponTracker = weapon
end

table.insert(TotemTimers.Modules, TotemTimers.CreateWeaponTracker)


function TotemTimers.SetWeaponTrackerSpells()
    weapon.actionBar:ResetSpells()
    for i = 1,weapon.actionBar.numbuttons do
        local button = weapon.actionBar.buttons[i]
        button.icons[1]:ClearAllPoints()
        button.icons[2]:ClearAllPoints()
        button.icons[1]:SetPoint("LEFT", button)
        button.icons[2]:SetPoint("LEFT", button, "CENTER")
    end

    for _,spellID in pairs({SpellIDs.WindfuryWeapon, SpellIDs.RockbiterWeapon,
                SpellIDs.FlametongueWeapon, SpellIDs.FrostbrandWeapon, SpellIDs.EarthlivingWeapon}) do
        if AvailableSpells[spellID] then
            weapon.actionBar:AddSpell(spellID)
        end
    end

    -- WoW Forever has no dual wield
    if not TotemTimers.IsForever and AvailableTalents.DualWield then
        if AvailableSpells[SpellIDs.WindfuryWeapon] and AvailableSpells[SpellIDs.FlametongueWeapon] then
            weapon.actionBar:AddDoubleSpell(SpellIDs.WindfuryWeapon, SpellIDs.FlametongueWeapon)
        end
        if AvailableSpells[SpellIDs.WindfuryWeapon] and AvailableSpells[SpellIDs.FrostbrandWeapon] then
            weapon.actionBar:AddDoubleSpell(SpellIDs.WindfuryWeapon, SpellIDs.FrostbrandWeapon)
        end
        if AvailableSpells[SpellIDs.FlametongueWeapon]
                and SpellIDs.FlametongueWeapon  ~= C_Spell.GetSpellIDForSpellIdentifier(SpellNames[SpellIDs.FlametongueWeapon]) then
            weapon.actionBar:AddDoubleSpell(SpellIDs.FlametongueWeapon, SpellIDs.FlametongueWeapon)
            --set ft-1/ft-button visually apart from ft-button by switching texture positions
            local button = weapon.actionBar.buttons[weapon.actionBar.numspells]
            button.icons[1]:ClearAllPoints()
            button.icons[2]:ClearAllPoints()
            button.icons[1]:SetPoint("LEFT", button, "CENTER")
            button.icons[2]:SetPoint("LEFT", button)
        end
    end
end

local mainMsg = ""
local offMsg = ""

local WeaponEnchants = TotemTimers.WeaponEnchants
-- full duration of weapon enchants
local ENCHANT_DURATION = 3600
-- per hand: enchant id and expiration time of the running timer
local enchantIDs = {}
local expirations = {}

local WeaponSlots = { Enum.WeaponSlot.MainHand, Enum.WeaponSlot.OffHand }

-- temporary enchant (weapon imbue, oil, stone) of a hand, timeLeft is in milliseconds
local function GetTemporaryEnchant(hand)
    local enchants = C_Item.GetWeaponEnchantInfo(WeaponSlots[hand])
    if not enchants then return end
    for _, info in ipairs(enchants) do
        if info.hasEnchant and info.enchantType == Enum.ItemEnchantType.Imbue then
            return info
        end
    end
end

-- an enchant started or ended: the time on the Gamepad UI buttons of the enchants follows
function TotemTimers.WeaponEnchantChanged()
    if TotemTimers.GamePad and TotemTimers.GamePad.UpdateActionButtons then
        TotemTimers.GamePad.UpdateActionButtons()
        -- the remaining time on the d-pad up slot (bar mode)
        TotemTimers.GamePad.UpdateBarDurations()
    end
end

-- glow of the Gamepad UI buttons of the enchants (GamePad.SetWeaponGlow): all while an enchant is missing, by
-- enchant name for enchants about to expire
local glowNames = {}

-- the enchants are read every POLL_INTERVAL seconds (and right after WEAPON_ENCHANT_CHANGED/PLAYER_EQUIPMENT_CHANGED,
-- pollNow), not every frame; the timer visuals are updated every frame (XiTimers.Update)
local POLL_INTERVAL = 0.2
local nextPoll = 0

function TotemTimers.WeaponUpdate(self, elapsed)
    nextPoll = nextPoll - (elapsed or 0)
    if nextPoll > 0 and not weapon.pollNow then
        XiTimers.Update(self, elapsed)
        return
    end
    nextPoll = POLL_INTERVAL
    weapon.pollNow = false
    local hands = weapon.numtimers or 1
    local showGlow = false
    local glowAll = false
    wipe(glowNames)
    local now = GetTime()
    for hand = 1,hands do
        local info = GetTemporaryEnchant(hand)
        local timeLeft = info and info.timeLeft and info.timeLeft / 1000 or 0
        if timeLeft > 0 then
            local enchantID = info.enchantID
            local expiration = now + timeLeft
            -- restart on a new enchant or a refreshed one, small differences come from polling
            if weapon.slotChanged[hand] or not self.timers[hand] or enchantID ~= enchantIDs[hand]
                    or expiration > expirations[hand] + 1 then
                weapon.slotChanged[hand] = false
                enchantIDs[hand] = enchantID

                local durObj = C_DurationUtil.CreateDuration()
                durObj:SetTimeFromEnd(expiration, ENCHANT_DURATION)
                self:Start(hand, durObj)

                local texture, spell
                if WeaponEnchants[enchantID] then
                    texture = SpellTextures[WeaponEnchants[enchantID]]
                    spell = SpellNames[WeaponEnchants[enchantID]]
                else
                    local itemID = GetInventoryItemID("player", 15 + hand)
                    spell = itemID and C_Item.GetItemNameByID(itemID)
                    texture = info.enchantIconID
                end

                self["enchant"..hand] = spell
                self.button.icons[hand]:SetTexture(texture)
                self.warningIcons[hand] = texture
                self.warningSpells[hand] = spell
                self.expirationMsgs[hand] = "Weapon"
                self.earlyExpirationMsgs[hand] = "Weapon"
                TotemTimers.WeaponEnchantChanged()
            end
            expirations[hand] = expiration
        elseif self.timers[hand] and not TotemTimers.IsZoning() then
            -- around a loading screen the enchant can read missing for a moment: the timer keeps running, if the
            -- enchant is still missing after it, it is stopped (with the warning) then
            self:Stop(hand)
        end
        -- in combat the button glows while an enchant is missing (timeLeft 0) or about to expire
        if InCombatLockdown() and timeLeft < self.warningPoint then
            showGlow = true
            if timeLeft > 0 and self["enchant"..hand] then
                glowNames[self["enchant"..hand]] = true
            else
                glowAll = true
            end
        end
    end

    local glowEnabled = TotemTimers.Specialization == 2 and TotemTimers.ActiveProfile.WeaponGlow
    if showGlow and glowEnabled then
        self:ShowOverlayGlow()
    else
        self:HideOverlayGlow()
    end
    if TotemTimers.GamePad and TotemTimers.GamePad.SetWeaponGlow then
        TotemTimers.GamePad.SetWeaponGlow(glowEnabled and glowAll, glowEnabled and glowNames or nil)
    end

    XiTimers.Update(self, elapsed)
end

function TotemTimers.SetNumWeaponTimers()
    -- WoW Forever has no dual wield, so the offhand is never checked
    local dualWield = not TotemTimers.IsForever and AvailableTalents.DualWield
    weapon.handsToCheck = dualWield and 2 or 1
    TotemTimers.SetDoubleTexture(weapon.button, dualWield, true)
    weapon.numtimers = dualWield and 2 or 1
    weapon:SetTimerBarPos(weapon.timerBarPos)
    if not dualWield then weapon:Stop(2) end
end

table.insert(TotemTimers.SpellUpdaters, TotemTimers.SetNumWeaponTimers)
