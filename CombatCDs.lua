if select(2,UnitClass("player")) ~= "SHAMAN" then return end

-- Combat cooldowns: a row (or two) of cooldown buttons of the spells of the specialization
-- (TotemTimers.CombatCooldownSpells), the Flame Shock duration timer and the Maelstrom tracker.

local _, TotemTimers = ...

local SpellIDs = TotemTimers.SpellIDs
local SpellTextures = TotemTimers.SpellTextures
local SpellNames = TotemTimers.SpellNames
local AvailableSpells = TotemTimers.AvailableSpells

local cds = {}
TotemTimers.EnhanceCDs = cds

local role = 2

local CDSpells = TotemTimers.CombatCooldownSpells

-- number of cooldown spells per specialization (also the bound of the order changes in the options)
local numCDSpells = {}
local maxCDSpells = 0
for spec, spells in pairs(CDSpells) do
    numCDSpells[spec] = #spells
    maxCDSpells = math.max(maxCDSpells, #spells)
end
TotemTimers.num_CD_Spells = numCDSpells

-- order of the cooldown buttons of a specialization (indices into CDSpells[spec]): the saved order
-- (EnhanceCDs_Order) without indices beyond the spell list and duplicates, missing indices appended; saved back
local function GetCDOrder(spec)
    local saved = TotemTimers.ActiveProfile.EnhanceCDs_Order[spec] or {}
    local order, seen = {}, {}
    for i = 1, #saved do
        local index = saved[i]
        if type(index) == "number" and index >= 1 and index <= (numCDSpells[spec] or 0) and not seen[index] then
            seen[index] = true
            order[#order + 1] = index
        end
    end
    for index = 1, numCDSpells[spec] or 0 do
        if not seen[index] then order[#order + 1] = index end
    end
    TotemTimers.ActiveProfile.EnhanceCDs_Order[spec] = order
    return order
end

local FlameShockDuration = null
local Maelstrom, MaelstromIcon --, MaelstromButton
-- stacks of a full Maelstrom bar (like the old tracker: Lightning Bolt/Chain Lightning are instant at 5)
local MAELSTROM_MAX_STACKS = 5
TotemTimers.MaelstromMaxStacks = MAELSTROM_MAX_STACKS -- also the glow of the Gamepad UI's Lightning Bolt buttons

-- the buttons of the spells made free by Clearcasting glow while the Clearcasting buff of Elemental Focus is up
-- (TotemTimers.ClearcastingAuraSpells). The aura can be secret, so the game decides: an AuraDisplay in glow mode per
-- cooldown button, minApplications 0 (Clearcasting has no stacks, the glow shows while the aura is up), enabled for
-- these spells (SetCooldownSpell). Also the Gamepad UI buttons of these spells (GamePad/GamePadActionButtons.lua).
local CLEARCASTING_SLOT = "clearcasting"
local CLEARCASTING_SPELLS = {
    [SpellIDs.FlameShock] = true,
    [SpellIDs.EarthShock] = true,
    [SpellIDs.FrostShock] = true,
    [SpellIDs.ChainLightning] = true,
    [SpellIDs.FireNova] = true,
    [SpellIDs.LightningBolt] = true,
}
TotemTimers.ClearcastingSpells = CLEARCASTING_SPELLS

-- cooldown spells with a buff: while it is up the button shows the buff's time (number or timer bar) and a blue
-- swipe (the bar timer's blue, like the Flame Shock swipe on Gamepad UI buttons) instead of the cooldown; the buff can
-- be secret, so an AuraDisplay (buff) per cooldown button draws it, one slot per spell, enabled for the assigned spell
local COOLDOWN_BUFFS = {
    [SpellIDs.ElementalMastery] = TotemTimers.LightningMasteryAuraSpells, -- Lightning Mastery on Forever
    [SpellIDs.ShamanisticRage] = TotemTimers.FarseerRageAuraSpells, -- Rage of the Farseer on Forever
}
TotemTimers.CooldownBuffs = COOLDOWN_BUFFS -- also the Gamepad UI buttons of these spells (GamePadActionButtons.lua)
TotemTimers.CooldownBuffSwipeColor = { 0.6, 0.6, 1, 0.7 }

-- Lightning Bolt only without the Maelstrom talent (with it, it glows at 5 Maelstrom stacks)
function TotemTimers.IsClearcastingSpell(spellID)
    if not spellID or not CLEARCASTING_SPELLS[spellID] then return false end
    return spellID ~= SpellIDs.LightningBolt or not TotemTimers.AvailableTalents.Maelstrom
end

-- a spell dragged (shift + drag from another cooldown button, or from the spell book) onto a cooldown button swaps
-- the two buttons (secure _onreceivedrag: kind "spell", the cursor info's spell ID is the fourth value)
local function ChangeCDOrder(self, _, _, spell)
    if InCombatLockdown() or not spell or not CDSpells[role] then return end

    local spell1 = TotemTimers.GetBaseSpellID(spell)
    local spell2 = self.cdspell and TotemTimers.GetBaseSpellID(self.cdspell)

    local order = GetCDOrder(role)
    local orderIndex1, orderIndex2
    for orderIndex, spellIndex in ipairs(order) do
        local cdspell = cds[spellIndex] and cds[spellIndex].button.cdspell
        if cdspell and TotemTimers.GetBaseSpellID(cdspell) == spell1 then orderIndex1 = orderIndex end
        if cdspell and TotemTimers.GetBaseSpellID(cdspell) == spell2 then orderIndex2 = orderIndex end
    end

    if orderIndex1 and orderIndex2 and orderIndex1 ~= orderIndex2 then
        order[orderIndex1], order[orderIndex2] = order[orderIndex2], order[orderIndex1]
        if TotemTimers.OrderCDs then TotemTimers.OrderCDs(tostring(role)) end
        TotemTimers.LayoutEnhanceCDs()
    end
end

function TotemTimers.CreateEnhanceCDs()
    -- cooldown buttons, as many as the longest spell list; the spells are assigned by ConfigEnhanceCDs
    for i = 1, maxCDSpells do
        local cd = XiTimers:new(1)
        cds[i] = cd
        cd.dontFlash = true
        cd.button.anchorframe = TotemTimers_EnhanceCDsFrame
        cd.button:SetAttribute("*type*", "spell")
        -- the icon is dimmed while the spell is on cooldown
        cd.reverseAlpha = true
        cd.alpha = 0.7
        cd.showCooldown = true
        cd.button.icons[1]:SetAlpha(1)
        cd.button.cooldown.noCooldownCount = true
        -- secure action buttons act on key down (CVar ActionButtonUseKeyDown), a button registered only for "Up"
        -- clicks never casts
        cd.button:RegisterForClicks("AnyDown")
        cd.Activate = function(self)
            XiTimers.Activate(self)
            local handler = self.button:GetScript("OnEvent")
            if handler then
                handler(self.button, "SPELL_UPDATE_COOLDOWN")
                handler(self.button, "PLAYER_TOTEM_UPDATE", FIRE_TOTEM_SLOT)
            end
            self:UpdateGCD()
        end

        local ccSpells = {}
        for _, id in pairs(TotemTimers.ClearcastingAuraSpells or {}) do
            ccSpells[id] = true
        end
        if next(ccSpells) then
            local display = TotemTimers.AuraDisplay:new(cd.button, "player", {
                glow = { region = cd.button, minApplications = 0 },
            })
            if display then
                -- above the cooldown swipe
                display:AddSlot(CLEARCASTING_SLOT, ccSpells, 3)
                display:SetSlotEnabled(CLEARCASTING_SLOT, false)
                cd.clearcastingDisplay = display
            end
        end

        local buffDisplay = TotemTimers.AuraDisplay:new(cd.button, "player", {
            buff = true, swipeTexture = "Interface\\Buttons\\WHITE8X8", swipeColor = TotemTimers.CooldownBuffSwipeColor,
        })
        if buffDisplay then
            for spell, auras in pairs(COOLDOWN_BUFFS) do
                local ids = {}
                for _, id in pairs(auras) do ids[id] = true end
                if next(ids) then
                    -- above everything of the cooldown (swipe, GCD, the time frame at + 10, the timer bar), so
                    -- only the buff is visible while it is up
                    buffDisplay:AddSlot("buff" .. spell, ids, 11)
                    buffDisplay:SetSlotEnabled("buff" .. spell, false)
                end
            end
            cd.buffDisplay = buffDisplay
        end
    end

    FlameShockDuration = XiTimers:new(1)
    TotemTimers.FlameShockDuration = FlameShockDuration
    -- leftclick casts Flame Shock (secure action buttons act on key down, see the Maelstrom button)
    FlameShockDuration.button:RegisterForClicks("AnyDown")
    FlameShockDuration.button.icons[1]:SetVertexColor(1,1,1)
    FlameShockDuration.button.bar:SetStatusBarColor(1,0.2,0.2,0.8)

    FlameShockDuration.button.icons[1]:SetTexture(SpellTextures[SpellIDs.FlameShock])
    FlameShockDuration.button.anchorframe = TotemTimers_EnhanceCDsFrame
    FlameShockDuration.dontAlpha = true
    FlameShockDuration.dontFlash = true
    FlameShockDuration.button:SetAttribute("*type1", "spell")
    FlameShockDuration.button:SetAttribute("spell1", SpellNames[SpellIDs.FlameShock])
    FlameShockDuration.button.icons[1]:SetAlpha(1)
	FlameShockDuration.rangeCheck = SpellNames[SpellIDs.FlameShock]
	FlameShockDuration.manaCheck = SpellNames[SpellIDs.FlameShock]
	FlameShockDuration.forceBar = true
    FlameShockDuration.timerBarPos = nil
    FlameShockDuration.timerBars[1]:ClearAllPoints()
    FlameShockDuration.timerBars[1]:SetPoint("LEFT", FlameShockDuration.button, "LEFT")
    FlameShockDuration.timerBars[1]:SetFrameStrata("LOW")
    FlameShockDuration:SetBarColor(1,0.5,0)

    -- The debuff can be secret, so it is displayed by an AuraDisplay (see AuraDisplay.lua) on the target.
    -- The XiTimers timer itself is never started, its (hidden) timer bar is the anchor and look of the
    -- display's bar: forceBar, starting at the button under the icon, as wide as set by LayoutEnhanceCDs.
    local display = TotemTimers.AuraDisplay:new(FlameShockDuration.button, "target")
    if display then
        display.iconAboveBar = true
        local spellIDs = {}
        for _, id in pairs(TotemTimers.FlameShockAuraSpells or { SpellIDs.FlameShock }) do
            spellIDs[id] = true
        end
        display:AddSlot("flameshock", spellIDs, 2, "HARMFUL|PLAYER")
        FlameShockDuration.auraDisplay = display
    end


    -- shift + drag picks the spell up (to drop it on another cooldown button: they swap places); the combat
    -- cooldowns are moved in the Edit Mode (EditMode.lua)
    for i = 1, #cds do
        cds[i].button:RegisterForDrag("LeftButton")
        cds[i].button:SetAttribute("_ondragstart", [[if IsShiftKeyDown() then
                                                    return "spell", self:GetAttribute("spell1")
                                              end]])
        cds[i].button:SetAttribute("_onreceivedrag", [[ if kind == "spell" then
                                                   control:CallMethod("ChangeCDOrder", value, ...)
                                                    return "clear"
                                              end]])
        cds[i].button.ChangeCDOrder = ChangeCDOrder
    end


    -- Maelstrom Weapon tracker: the stacks of the buff fill the bar and are shown on it. The buff can be secret,
    -- so it is displayed by an AuraDisplay (see AuraDisplay.lua) with an application bar; the stack count is never
    -- read in Lua, the XiTimers timer isn't started (its hidden timer bar is anchor and look of the display's bar).
    -- The button is clicked on itself and on its bar (its hit rect reaches over the bar, see LayoutEnhanceCDs):
    -- leftclick Lightning Bolt, rightclick Chain Lightning.
    Maelstrom = XiTimers:new(1)
    TotemTimers.Maelstrom = Maelstrom

    Maelstrom.button.icons[1]:SetVertexColor(1,1,1)
    Maelstrom.button.icons[1]:SetTexture((C_Spell.GetSpellTexture(SpellIDs.Maelstrom)))
    Maelstrom.button.anchorframe = TotemTimers_EnhanceCDsFrame
    Maelstrom.dontAlpha = true
    Maelstrom.dontFlash = true
    Maelstrom.button:SetAttribute("*type*", "spell")
    -- like the other timer buttons: secure action buttons act on key down (CVar ActionButtonUseKeyDown), a button
    -- registered only for "Up" clicks never casts
    Maelstrom.button:RegisterForClicks("AnyDown")
    Maelstrom.button:SetAttribute("spell1", SpellIDs.LightningBolt)
    Maelstrom.button:SetAttribute("spell2", SpellIDs.ChainLightning)
    Maelstrom.button.icons[1]:SetAlpha(1)
    Maelstrom.rangeCheck = SpellNames[SpellIDs.LightningBolt]
    Maelstrom.manaCheck = SpellNames[SpellIDs.LightningBolt]
    Maelstrom.forceBar = true
    Maelstrom.timerBarPos = nil
    Maelstrom.timerBars[1]:ClearAllPoints()
    Maelstrom.timerBars[1]:SetPoint("LEFT", Maelstrom.button, "LEFT")
    Maelstrom.timerBars[1]:SetFrameStrata("LOW")
    Maelstrom:SetTimeWidth(100)
    -- the bar shows a lightning bolt in the style of the Lightning Bolt icon, drawn for the bar's shape without the
    -- icon's border (textures/lightning_bar.tga, tools/lightning_texture.py), uncolored; the aura display takes over
    -- texture and colors of this bar (the bar texture setting TimerBarTexture skips Maelstrom)
    local lightningTexture = "Interface\\AddOns\\TotemTimers\\textures\\lightning_bar"
    Maelstrom.timerBars[1]:SetStatusBarTexture(lightningTexture)
    Maelstrom.timerBars[1].background:SetStatusBarTexture(lightningTexture)
    Maelstrom:SetBarColor(1, 1, 1, 1)
    Maelstrom.button.icons[1]:SetAllPoints(Maelstrom.button)
    Maelstrom.Update = function() end

    local spellIDs = {}
    for _, id in pairs(TotemTimers.MaelstromAuraSpells or {}) do
        spellIDs[id] = true
    end

    local msDisplay = TotemTimers.AuraDisplay:new(Maelstrom.button)
    if msDisplay then
        msDisplay.iconAboveBar = true
        msDisplay.maxApplications = MAELSTROM_MAX_STACKS
        msDisplay:SetTimeShown(false)
        msDisplay:AddSlot("maelstrom", spellIDs, 2)
        Maelstrom.auraDisplay = msDisplay

        -- glow around button and bar (the hidden timer bar spans both) from 5 stacks on, decided by the game (an
        -- aura feeds only one application bar per slot button, so the glow has a display of its own); below the
        -- stack display, so the glow only brightens around it
        local glowDisplay = TotemTimers.AuraDisplay:new(Maelstrom.button, "player", {
            glow = { region = Maelstrom.timerBars[1], minApplications = MAELSTROM_MAX_STACKS },
        })
        if glowDisplay then
            glowDisplay:AddSlot("maelstromglow", spellIDs, 1)
            Maelstrom.glowDisplay = glowDisplay
        end
    end

    -- the large stack icon above the bar: textures/mw<n> for n stacks (the images add a bolt per stack, mw5 adds the
    -- emblem), from 5 stacks on mw5 with a slight pulse. The stacks can be secret, so each image is an AuraDisplay
    -- in image mode of its own (one application bar per slot button), shown by the game for exactly its count
    -- (mw5: from 5 on). The icon has its own settings (MaelstromLayout "bar" hides it,
    -- MaelstromIconSize) and is no child of the button: it stays visible when the Gamepad UI option
    -- GamePadHideTimers makes the button invisible; it is shown with the active tracker (UpdateMaelstromIcon).
    MaelstromIcon = CreateFrame("Frame", "TotemTimers_MaelstromIcon", UIParent)
    TotemTimers.MaelstromIcon = MaelstromIcon
    MaelstromIcon:SetSize(100, 50)
    MaelstromIcon:SetFrameStrata(Maelstrom.button:GetFrameStrata())
    MaelstromIcon:SetFrameLevel(Maelstrom.button:GetFrameLevel())
    MaelstromIcon:Hide()
    Maelstrom.iconDisplays = {}
    for count = 1, MAELSTROM_MAX_STACKS do
        local last = count == MAELSTROM_MAX_STACKS
        local display = TotemTimers.AuraDisplay:new(MaelstromIcon, "player", {
            image = {
                region = MaelstromIcon,
                texture = "Interface/AddOns/TotemTimers/textures/mw" .. count,
                applications = count,
                exact = not last,
                pulse = last,
            },
        })
        if display then
            display:AddSlot("maelstrom" .. count, spellIDs, 3 + count)
            Maelstrom.iconDisplays[count] = display
        end
    end

    -- Fulmination (Stormstrike reset) and Clearcasting at the character
    TotemTimers.CreateProcOverlays()

    -- the glow of the Lightning Bolt/Chain Lightning buttons needs the stack count in Lua, which can be secret (the
    -- Gamepad UI's Lightning Bolt buttons show stacks and glow with AuraDisplays); 5 stacks are detected from Lightning
    -- Bolt's cost and cast time for the warning and the pulse (IsMaelstromAtMax)
end

table.insert(TotemTimers.Modules, TotemTimers.CreateEnhanceCDs)

-- preview of the stack icon while the options are open: the 5 stacks image (with its pulse) over the icon, so
-- size changes are seen directly; the real icon is made invisible meanwhile. A plain frame of its own (the aura
-- displays only show what the game decides), created on first use.
local maelstromPreview

local function GetMaelstromPreview()
    if maelstromPreview then return maelstromPreview end
    local preview = CreateFrame("Frame", nil, UIParent)
    preview:SetAllPoints(MaelstromIcon)
    preview:SetFrameStrata(MaelstromIcon:GetFrameStrata())
    preview:SetFrameLevel(MaelstromIcon:GetFrameLevel() + 10)
    preview:Hide()
    local texture = preview:CreateTexture(nil, "OVERLAY")
    texture:SetAllPoints(preview)
    texture:SetTexture("Interface/AddOns/TotemTimers/textures/mw" .. MAELSTROM_MAX_STACKS)
    -- the same pulse as the image mode of AuraDisplay
    local pulse = preview:CreateAnimationGroup()
    pulse:SetLooping("BOUNCE")
    local scale = pulse:CreateAnimation("Scale")
    scale:SetTarget(texture)
    scale:SetScaleFrom(1, 1)
    scale:SetScaleTo(1.06, 1.06)
    scale:SetOrigin("CENTER", 0, 0)
    scale:SetDuration(0.4)
    scale:SetSmoothing("IN_OUT")
    preview.pulse = pulse
    maelstromPreview = preview
    return preview
end

-- Maelstrom tracker enabled (talent and options, set by ConfigEnhanceCDs); the layout setting MaelstromLayout
-- decides what is shown: "both" (bar + stack icon), "bar" (bar only), "icon" (stack icon only, in the place of the
-- bar, the button isn't activated), "gamepad" (neither, only the overlays of the Gamepad UI's Lightning Bolt
-- buttons, GamePad/GamePadActionButtons.lua, which need the tracker enabled in every layout)
local maelstromEnabled = false
local MAELSTROM_LAYOUTS = { both = true, bar = true, icon = true, gamepad = true }

local function GetMaelstromLayout()
    local layout = TotemTimers.ActiveProfile.MaelstromLayout
    return MAELSTROM_LAYOUTS[layout] and layout or "both"
end

TotemTimers.GetMaelstromLayout = GetMaelstromLayout

-- Flame Shock timer enabled (spell known and enabled for the specialization, set by ConfigEnhanceCDs); with option
-- FlameShockDurationGamePadOnly the timer button isn't activated and the time is only shown on the Gamepad UI's
-- Flame Shock buttons (GamePad/GamePadActionButtons.lua, which need the timer enabled), like the Maelstrom layout
-- "gamepad"
local flameShockEnabled = false

function TotemTimers.IsFlameShockEnabled()
    return flameShockEnabled
end

function TotemTimers.IsFlameShockGamePadOnly()
    return TotemTimers.ActiveProfile.FlameShockDurationGamePadOnly and true or false
end

function TotemTimers.IsMaelstromEnabled()
    return maelstromEnabled
end

-- the stack icon is shown while the tracker is enabled with the layouts "both" and "icon"; while the options or the
-- Edit Mode are open the preview replaces it
-- opacity of the icon: above the character it follows the game's opacity of proc graphics (CVar
-- spellActivationOverlayOpacity, "Spell Alert Opacity", 0 to 1; SpellActivationOverlay.lua sets it as the alpha of
-- its frame), otherwise opaque
local function GetProcOverlayAlpha()
    local value = tonumber(C_CVar.GetCVar("spellActivationOverlayOpacity"))
    if not value then return 1 end
    return math.max(0, math.min(1, value))
end

local function GetMaelstromIconAlpha()
    if not TotemTimers.ActiveProfile.MaelstromIconAtCharacter then return 1 end
    return GetProcOverlayAlpha()
end

function TotemTimers.UpdateMaelstromIcon()
    if not MaelstromIcon or not TotemTimers.ActiveProfile then return end
    local layout = GetMaelstromLayout()
    local shown = maelstromEnabled and (layout == "both" or layout == "icon")
    MaelstromIcon:SetShown(shown)
    local inEditMode = TotemTimers.IsInEditMode and TotemTimers.IsInEditMode() or false
    local previewShown = shown and (inEditMode or TotemTimers.IsOptionsShown and TotemTimers.IsOptionsShown()) or false
    -- the out-of-combat fade of the tracker (EnhanceCDsOOCAlpha, mouseover alpha) on top
    local alpha = GetMaelstromIconAlpha() * (Maelstrom.button:GetAlpha() or 1)
    MaelstromIcon:SetAlpha(previewShown and 0 or alpha)
    if previewShown or maelstromPreview then
        local preview = GetMaelstromPreview()
        preview:SetShown(previewShown)
        -- in the Edit Mode without the out-of-combat fade, so it can be placed even if that fades it out
        preview:SetAlpha(inEditMode and GetMaelstromIconAlpha() or alpha)
        if previewShown then
            preview.pulse:Play()
        else
            preview.pulse:Stop()
        end
    end
    -- the Fulmination overlay sits above the icon, and both follow the game's opacity of proc graphics
    if TotemTimers.UpdateProcOverlays then TotemTimers.UpdateProcOverlays() end
end

TotemTimers.OptionsShownChanged = function(shown)
    TotemTimers.UpdateMaelstromIcon()
end

-- the tracker's button was faded (out of combat, mouseover): the icon isn't its child, so it follows here
hooksecurefunc(XiTimers, "UpdateFade", function() TotemTimers.UpdateMaelstromIcon() end)

-- the game's opacity of proc graphics changed (Options > Combat or Accessibility)
local cvarFrame = CreateFrame("Frame")
cvarFrame:RegisterEvent("CVAR_UPDATE")
cvarFrame:SetScript("OnEvent", function(_, _, name)
    if type(name) == "string" and name:lower() == "spellactivationoverlayopacity" then
        TotemTimers.UpdateMaelstromIcon()
    end
end)

-- 5 Maelstrom stacks in Lua: the stack count can be secret, but Lightning Bolt's mana cost and cast time are read
-- from the spell (not secret on Forever so far): each stack takes 20% off both, at 5 stacks it is instant and free.
-- Both must be 0 (Clearcasting alone makes it only free). Secret or missing values mean unknown, nothing happens.
-- On reaching 5 stacks (not on every check at 5): the Maelstrom warning (sound, Warnings.Maelstrom) and, with option
-- MaelstromStopPulse, the stop pulse from the stack icon. Checked on UNIT_AURA of the player (payload never read)
-- and SPELL_UPDATE_USABLE, again 0.1 s later (cost and cast time can change after the aura event), while the tracker
-- is enabled.
local function IsSecret(value)
    return issecretvalue and issecretvalue(value) or false
end

local UpdateFulminationOverlay

-- any Maelstrom stacks in Lua (for the position of the Fulmination spell alert): out of combat from the aura if it
-- isn't secret, otherwise from Lightning Bolt's mana cost, which each stack lowers by 20%: below the highest cost seen
-- for this rank means stacks (other cost reductions are rare), cost and cast time 0 means 5 stacks. Cost 0 with a
-- cast time is Clearcasting and tells nothing. nil: unknown.
local lightningBoltMaxCost, lightningBoltCostSpell

local function HasMaelstromStacks()
    if not InCombatLockdown() and C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID then
        local known, found = true, false
        for _, id in pairs(TotemTimers.MaelstromAuraSpells or {}) do
            local aura = C_UnitAuras.GetPlayerAuraBySpellID(id)
            if IsSecret(aura) then known = false break end
            if aura then found = true end
        end
        if known and found then return true end
        -- not found: still read the cost below, to learn the full cost
    end
    local spell = SpellNames[SpellIDs.LightningBolt]
    if not spell then return nil end
    local info = C_Spell.GetSpellInfo(spell)
    local castTime = info and info.castTime
    if type(castTime) ~= "number" or IsSecret(castTime) then return nil end
    if info.spellID ~= lightningBoltCostSpell then
        lightningBoltCostSpell = info.spellID
        lightningBoltMaxCost = nil
    end
    local costs = C_Spell.GetSpellPowerCost(spell)
    if IsSecret(costs) then return nil end
    local cost = 0
    for _, costInfo in ipairs(costs or {}) do
        if IsSecret(costInfo.name) then return nil end
        if costInfo.name == "MANA" then
            cost = costInfo.cost
            if type(cost) ~= "number" or IsSecret(cost) then return nil end
        end
    end
    if cost <= 0 then
        if castTime <= 0 then return true end
        return nil
    end
    if not lightningBoltMaxCost or cost > lightningBoltMaxCost then lightningBoltMaxCost = cost end
    return cost < lightningBoltMaxCost * 0.95
end

local maelstromStacks = false

function TotemTimers.HasMaelstromStacks()
    return maelstromStacks
end

local function IsMaelstromAtMax()
    local spell = SpellNames[SpellIDs.LightningBolt]
    if not spell then return nil end
    local info = C_Spell.GetSpellInfo(spell)
    local castTime = info and info.castTime
    if type(castTime) ~= "number" or IsSecret(castTime) then return nil end
    local cost = 0 -- no cost entry: free
    local costs = C_Spell.GetSpellPowerCost(spell)
    if IsSecret(costs) then return nil end
    for _, costInfo in ipairs(costs or {}) do
        if IsSecret(costInfo.name) then return nil end
        if costInfo.name == "MANA" then
            cost = costInfo.cost
            if type(cost) ~= "number" or IsSecret(cost) then return nil end
        end
    end
    return castTime <= 0 and cost <= 0
end

-- the stop pulse with the 5 stacks image (mw5), from the stack icon if shown, else from the tracker button or the
-- Gamepad UI's Lightning Bolt button. The pulse frame is an action button (Animation.lua): for the 2:1 image it gets
-- the image's shape, without the button's icon mask and slot art (set up once, the tracker's own animation)
local MAELSTROM_PULSE_HEIGHT = 45

local function SetupMaelstromPulse(animation)
    if animation.mw5 then return end
    animation.mw5 = true
    local button = animation.button
    button:SetSize(MAELSTROM_PULSE_HEIGHT * 2, MAELSTROM_PULSE_HEIGHT)
    if button.IconMask then animation.icon:RemoveMaskTexture(button.IconMask) end
    if button.SlotBackground then button.SlotBackground:Hide() end
    if button.SlotArt then button.SlotArt:Hide() end
    animation.icon:SetTexCoord(0, 1, 0, 1)
    animation:SetTexture("Interface/AddOns/TotemTimers/textures/mw" .. MAELSTROM_MAX_STACKS)
end

function TotemTimers.PlayMaelstromPulse()
    if not Maelstrom or not Maelstrom.animation then return end
    local anchor
    if MaelstromIcon:IsVisible() then
        anchor = MaelstromIcon
    elseif Maelstrom.button:IsVisible() and Maelstrom.button:GetEffectiveAlpha() > 0 then
        anchor = Maelstrom.button
    else
        local GamePad = TotemTimers.GamePad
        anchor = GamePad and GamePad.FindActionButton and GamePad.FindActionButton(SpellNames[SpellIDs.LightningBolt])
    end
    SetupMaelstromPulse(Maelstrom.animation)
    Maelstrom.animation:Play(anchor)
end

local maelstromAtMax = nil
local maelstromCheckPending = false
local maelstromFrame = CreateFrame("Frame")

local function CheckMaelstromStacks()
    local stacks = HasMaelstromStacks()
    if stacks ~= nil and stacks ~= maelstromStacks then
        maelstromStacks = stacks
        if UpdateFulminationOverlay then UpdateFulminationOverlay() end
    end
    local atMax = IsMaelstromAtMax()
    if atMax == nil then return end
    if atMax and maelstromAtMax == false then
        XiTimers.PlayWarning(Maelstrom, "Maelstrom")
        if TotemTimers.ActiveProfile.MaelstromStopPulse then
            TotemTimers.PlayMaelstromPulse()
        end
    end
    maelstromAtMax = atMax
end

maelstromFrame:SetScript("OnEvent", function()
    CheckMaelstromStacks()
    if not maelstromCheckPending then
        maelstromCheckPending = true
        C_Timer.After(0.1, function()
            maelstromCheckPending = false
            if maelstromEnabled then CheckMaelstromStacks() end
        end)
    end
end)

-- (un)registers the checks with the tracker; the state is read without playing anything, so enabling the tracker (or
-- a reload) at 5 stacks doesn't trigger
local function UpdateMaelstromWatch()
    if maelstromEnabled then
        maelstromFrame:RegisterUnitEvent("UNIT_AURA", "player")
        maelstromFrame:RegisterEvent("SPELL_UPDATE_USABLE")
        maelstromAtMax = IsMaelstromAtMax()
        local stacks = HasMaelstromStacks()
        if stacks ~= nil then maelstromStacks = stacks end
    else
        maelstromFrame:UnregisterAllEvents()
        maelstromAtMax = nil
        maelstromStacks = false
    end
end

-- the Gamepad UI buttons with Flame Shock show its duration while the Flame Shock timer is active
-- (GamePad/GamePadActionButtons.lua, loaded later)
local function UpdateGamePadButtons()
    local GamePad = TotemTimers.GamePad
    if GamePad and GamePad.UpdateActionButtons then
        GamePad.UpdateActionButtons()
    end
end

-- Glow of a cooldown button: the game's proc glow of the spell (procGlow) and, for the spells in RESET_GLOW, a glow
-- when the cooldown ends early (resetGlow: for RESET_GLOW seconds or until the spell goes on cooldown again). The
-- glow is shown while either is on.
local RESET_GLOW = {
    [SpellIDs.StormStrike] = 3,
}

local function UpdateCooldownGlow(timer)
    local button = timer.button
    if button.procGlow or button.resetGlow then
        timer:ShowOverlayGlow()
    else
        timer:HideOverlayGlow()
    end
end

-- names of the spells whose reset glow is on, also shown on the Gamepad UI buttons of these spells
-- (GamePad/GamePadActionButtons.lua, with option GamePadTimers)
local resetGlowNames = {}

function TotemTimers.GetResetGlowNames()
    return resetGlowNames
end

local function UpdateResetGlowNames()
    wipe(resetGlowNames)
    for _, cd in ipairs(cds) do
        local name = cd.button.resetGlow and cd.button.cdspell and SpellNames[cd.button.cdspell]
        if name then resetGlowNames[name] = true end
    end
    local GamePad = TotemTimers.GamePad
    if GamePad and GamePad.UpdateResetGlows then GamePad.UpdateResetGlows() end
    UpdateFulminationOverlay()
end

-- proc graphics at the character, in the style of the game's spell activation overlays (SpellActivationOverlay.lua:
-- a 204.8 square frame at the screen center, "Top" overlays 204.8 x 102.4 on its top edge, "Left"/"Right" 102.4 x
-- 204.8 beside it, the right one mirrored), opacity from the game's "Spell Alert Opacity" (CVar
-- spellActivationOverlayOpacity). Textures of the Cataclysm client (from the SpellActivationOverlay addon):
-- * Fulmination (textures/fulmination) while the Stormstrike button shows its reset glow (known in Lua), option
--   StormstrikeOverlay; above the Maelstrom stack icon when that is shown above the character, otherwise in the
--   icon's place (anchor TotemTimers_MaelstromIconFrame, the "Top" position by default)
-- * Echo of the Elements (textures/echo_of_the_elements) left and right while Clearcasting (Elemental Focus) is up,
--   option ClearcastingOverlay. The aura can be secret, so the game decides: an AuraDisplay in image mode per side
--   with applications 0 (shown while the aura is up, like the Clearcasting glow), losing its color from top to bottom
--   over the aura's duration like the Lightning Mastery lightning (image option drain). The left image is moved in the Edit
--   Mode (anchor TotemTimers_ClearcastingFrame), the right one mirrors it around the screen center
-- * a lightning bolt in the same shape (textures/echo_lightning, generated by tools/echo_lightning_texture.py) on both
--   sides while Lightning Mastery (TotemTimers.LightningMasteryAuraSpells) is up, option LightningMasteryOverlay;
--   shifted inwards by half its width from the Clearcasting images (so they overlap by half) and drawn below them.
--   It loses its color from top to bottom over the aura's duration (AuraDisplay image option drain)
-- * Rage of the Farseer (TotemTimers.FarseerRageAuraSpells, option FarseerRageOverlay) the same way, as swirling crimson
--   energy in the style of Bloodlust (textures/farseer_rage, tools/echo_lightning_texture.py bloodlust); see
--   SIDE_OVERLAYS
local PROC_LONG_SIDE = 256 * 0.8
local PROC_SHORT_SIDE = 128 * 0.8
local fulminationOverlay
local clearcastingOverlay

local function SetPulse(group, play)
    if play then
        if not group:IsPlaying() then group:Play() end
    else
        group:Stop()
    end
end

local function CreatePulse(texture)
    local group = texture:CreateAnimationGroup()
    group:SetLooping("BOUNCE")
    local scale = group:CreateAnimation("Scale")
    scale:SetScaleFrom(1, 1)
    scale:SetScaleTo(1.06, 1.06)
    scale:SetOrigin("CENTER", 0, 0)
    scale:SetDuration(0.4)
    scale:SetSmoothing("IN_OUT")
    return group
end

UpdateFulminationOverlay = function()
    local overlay = fulminationOverlay
    local profile = TotemTimers.ActiveProfile
    if not overlay or not profile then return end
    local shown = profile.StormstrikeOverlay and SpellNames[SpellIDs.StormStrike]
            and resetGlowNames[SpellNames[SpellIDs.StormStrike]] or false
    overlay:ClearAllPoints()
    if MaelstromIcon and MaelstromIcon:IsShown() and profile.MaelstromIconAtCharacter then
        if maelstromStacks then
            -- stack icon showing: the visible bottom of the Fulmination image (row 106 of 128) on the top of the
            -- large outer bolts of the stack images (row 52 of 128 in mw3-mw5)
            overlay:SetPoint("BOTTOM", MaelstromIcon, "TOP", 0,
                    -MaelstromIcon:GetHeight() * 52 / 128 - overlay:GetHeight() * 22 / 128)
        else
            -- no stacks: in the stack icon's place
            overlay:SetPoint("BOTTOM", MaelstromIcon, "BOTTOM")
        end
    else
        overlay:SetPoint("BOTTOM", TotemTimers_MaelstromIconFrame, "CENTER")
    end
    overlay:SetAlpha(GetProcOverlayAlpha())
    overlay:SetShown(shown)
    SetPulse(overlay.pulse, shown)
end

-- the left image sits on the anchor TotemTimers_ClearcastingFrame (moved in the Edit Mode), the right one mirrors its
-- position around the screen center (the anchor is a child of UIParent with scale 1: same units)
local function MirrorClearcastingOverlay()
    local right = clearcastingOverlay and clearcastingOverlay.regions.RIGHT
    if not right then return end
    local x, y = TotemTimers_ClearcastingFrame:GetCenter()
    local ux, uy = UIParent:GetCenter()
    if not x or not ux then return end
    right:ClearAllPoints()
    right:SetPoint("CENTER", UIParent, "CENTER", ux - x, y - uy)
end

-- the side spell alerts: Clearcasting on the anchor, the inner ones (Lightning Mastery, Rage of the Farseer; talents
-- of different trees, never both) further in by shift (part of the width, default half), below it. key: displays and
-- preview textures, option, aura spells (TotemData), talent spell (preview), texture
local SIDE_OVERLAYS = {
    { key = "clearcasting", option = "ClearcastingOverlay", auras = "ClearcastingAuraSpells", slot = CLEARCASTING_SLOT,
      texture = "Interface/AddOns/TotemTimers/textures/echo_of_the_elements" },
    { key = "lightningMastery", option = "LightningMasteryOverlay", auras = "LightningMasteryAuraSpells",
      slot = "lightningmastery", inner = true, talent = 16166,
      texture = "Interface/AddOns/TotemTimers/textures/echo_lightning" },
    { key = "farseerRage", option = "FarseerRageOverlay", auras = "FarseerRageAuraSpells",
      slot = "farseerrage", inner = true, shift = 0.35, talent = 425336,
      texture = "Interface/AddOns/TotemTimers/textures/farseer_rage",
      -- the game's Bloodlust head effect (spells/bloodlust_player_state_head.m2) on the widest part of the swirl
      -- (offset for the left side, mirrored on the right), partly transparent
      model = { file = 165727, alpha = 1.0, size = 160, x = -16.8, y = 6.4 } },
}

-- the side spell alerts shown by the options (only those with aura spells), by key
local function GetSideOverlaysShown(profile)
    local shown = {}
    for _, kind in ipairs(SIDE_OVERLAYS) do
        shown[kind.key] = profile[kind.option] and #clearcastingOverlay.displays[kind.key] > 0 or false
    end
    return shown
end

-- the inner image of the Edit Mode preview: the one of the known talent, else the first shown one
local function GetPreviewInnerKey(shown)
    local first
    for _, kind in ipairs(SIDE_OVERLAYS) do
        if kind.inner and shown[kind.key] then
            if IsPlayerSpell(kind.talent) then return kind.key end
            first = first or kind.key
        end
    end
    return first
end

local function UpdateClearcastingOverlay()
    local overlay = clearcastingOverlay
    local profile = TotemTimers.ActiveProfile
    if not overlay or not profile then return end
    local shown = GetSideOverlaysShown(profile)
    overlay:SetAlpha(GetProcOverlayAlpha())
    for _, kind in ipairs(SIDE_OVERLAYS) do
        for _, display in ipairs(overlay.displays[kind.key]) do
            display:SetSlotEnabled(kind.slot, shown[kind.key])
        end
    end
    MirrorClearcastingOverlay()
    -- preview of the images while the Edit Mode is open; its OnUpdate keeps the right side mirrored while the
    -- left one is dragged
    local preview = overlay.preview
    local innerKey = GetPreviewInnerKey(shown)
    local any = false
    for _, kind in ipairs(SIDE_OVERLAYS) do
        local previewShown = kind.inner and kind.key == innerKey or not kind.inner and shown[kind.key]
        any = any or previewShown
        for _, texture in ipairs(preview[kind.key]) do texture:SetShown(previewShown) end
    end
    preview:SetAlpha(GetProcOverlayAlpha())
    preview:SetShown(any and TotemTimers.IsInEditMode and TotemTimers.IsInEditMode() or false)
end

-- the left images' regions, for the Edit Mode selection of their anchor (nil without a side spell alert)
function TotemTimers.GetClearcastingOverlayRegions()
    local profile = TotemTimers.ActiveProfile
    if not clearcastingOverlay or not profile then return end
    local shown = GetSideOverlaysShown(profile)
    local regions = {}
    if shown.clearcasting then regions[#regions + 1] = clearcastingOverlay.regions.LEFT end
    local innerKey = GetPreviewInnerKey(shown)
    if innerKey then regions[#regions + 1] = clearcastingOverlay.innerRegions[innerKey].LEFT end
    return #regions > 0 and regions or nil
end

function TotemTimers.UpdateProcOverlays()
    UpdateFulminationOverlay()
    UpdateClearcastingOverlay()
end

function TotemTimers.CreateProcOverlays()
    local strata = MaelstromIcon and MaelstromIcon:GetFrameStrata() or "MEDIUM"

    fulminationOverlay = CreateFrame("Frame", "TotemTimers_FulminationOverlay", UIParent)
    fulminationOverlay:SetSize(PROC_LONG_SIDE, PROC_SHORT_SIDE)
    fulminationOverlay:SetFrameStrata(strata)
    fulminationOverlay:EnableMouse(false)
    local texture = fulminationOverlay:CreateTexture(nil, "ARTWORK")
    texture:SetAllPoints(fulminationOverlay)
    texture:SetTexture("Interface/AddOns/TotemTimers/textures/fulmination")
    fulminationOverlay.pulse = CreatePulse(texture)
    fulminationOverlay:Hide()

    local function SpellSet(ids)
        local set = {}
        for _, id in pairs(ids or {}) do
            set[id] = true
        end
        return next(set) and set
    end

    -- the left side on its anchor (by default beside the square frame at the screen center), the right side
    -- mirrored (MirrorClearcastingOverlay); the Clearcasting regions are the position of all side spell alerts
    local overlay = CreateFrame("Frame", "TotemTimers_ClearcastingOverlay", UIParent)
    clearcastingOverlay = overlay
    overlay:SetSize(PROC_LONG_SIDE, PROC_LONG_SIDE)
    overlay:SetPoint("CENTER", UIParent, "CENTER")
    overlay:SetFrameStrata(strata)
    overlay:EnableMouse(false)
    overlay.displays = {}
    overlay.regions = {}
    overlay.innerRegions = {}
    local preview = CreateFrame("Frame", nil, UIParent)
    preview:SetAllPoints(UIParent)
    preview:SetFrameStrata(strata)
    preview:EnableMouse(false)
    preview:Hide()
    preview:SetScript("OnUpdate", MirrorClearcastingOverlay)
    -- the anchor's offset from the screen center changes with the screen size if it isn't anchored at the center
    preview:RegisterEvent("DISPLAY_SIZE_CHANGED")
    preview:RegisterEvent("UI_SCALE_CHANGED")
    preview:SetScript("OnEvent", MirrorClearcastingOverlay)
    for _, kind in ipairs(SIDE_OVERLAYS) do
        overlay.displays[kind.key] = {}
        preview[kind.key] = {}
    end
    overlay.preview = preview

    -- the image of a side spell alert, losing its color from top to bottom over the aura's duration (drain)
    local function AddImage(kind, region, side)
        local previewTexture = preview:CreateTexture(nil, kind.inner and "BORDER" or "ARTWORK")
        previewTexture:SetAllPoints(region)
        previewTexture:SetTexture(kind.texture)
        if side == "RIGHT" then previewTexture:SetTexCoord(1, 0, 0, 1) end
        table.insert(preview[kind.key], previewTexture)
        local model
        if kind.model then
            model = { file = kind.model.file, alpha = kind.model.alpha, size = kind.model.size,
                      x = (side == "RIGHT" and -1 or 1) * kind.model.x, y = kind.model.y }
            pcall(function()
                local previewModel = CreateFrame("PlayerModel", nil, preview)
                previewModel:SetSize(model.size, model.size)
                previewModel:SetPoint("CENTER", region, "CENTER", model.x, model.y)
                previewModel:SetKeepModelOnHide(true)
                previewModel:SetModel(model.file)
                previewModel:SetModelAlpha(model.alpha)
                table.insert(preview[kind.key], previewModel)
            end)
        end
        local spells = SpellSet(TotemTimers[kind.auras])
        if not spells then return end
        local display = TotemTimers.AuraDisplay:new(region, "player", {
            image = {
                region = region,
                texture = kind.texture,
                applications = 0,
                pulse = true,
                drain = true,
                model = model,
                texCoord = side == "RIGHT" and { 1, 0, 0, 1 } or nil,
            },
        })
        if display then
            display:AddSlot(kind.slot, spells, 3)
            table.insert(overlay.displays[kind.key], display)
        end
    end

    for _, side in ipairs({ "LEFT", "RIGHT" }) do
        local region = CreateFrame("Frame", nil, overlay)
        region:SetSize(PROC_SHORT_SIDE, PROC_LONG_SIDE)
        if side == "LEFT" then
            region:SetPoint("CENTER", TotemTimers_ClearcastingFrame, "CENTER")
        end
        overlay.regions[side] = region
        region:SetFrameLevel(overlay:GetFrameLevel() + 10)
        for _, kind in ipairs(SIDE_OVERLAYS) do
            local target = region
            if kind.inner then
                -- the inner spell alerts further in by their shift, below the Clearcasting image
                target = CreateFrame("Frame", nil, overlay)
                target:SetSize(PROC_SHORT_SIDE, PROC_LONG_SIDE)
                target:SetPoint("CENTER", region, "CENTER",
                    (side == "LEFT" and 1 or -1) * PROC_SHORT_SIDE * (kind.shift or 0.5), 0)
                target:SetFrameLevel(overlay:GetFrameLevel() + 1)
                overlay.innerRegions[kind.key] = overlay.innerRegions[kind.key] or {}
                overlay.innerRegions[kind.key][side] = target
            end
            AddImage(kind, target, side)
        end
    end

    TotemTimers.UpdateProcOverlays()
end

local function SetResetGlow(button, duration)
    -- a token per glow, so the end of an older one doesn't hide a newer one
    local token = duration and {} or nil
    button.resetGlow = token
    UpdateCooldownGlow(button.timer)
    UpdateResetGlowNames()
    if token then
        C_Timer.After(duration, function()
            if button.resetGlow == token then
                button.resetGlow = nil
                UpdateCooldownGlow(button.timer)
                UpdateResetGlowNames()
            end
        end)
    end
end

-- the cooldown timer was stopped before its duration ran out (XiTimers:Stop, like the early expiration warnings):
-- the cooldown was reset, glow for the spells in RESET_GLOW, with option EnhanceCDsStopPulse also the stop pulse
local function OnEarlyStop(timer)
    local button = timer.button
    local glow = button.cdspell and RESET_GLOW[button.cdspell]
    if glow and timer.active then
        SetResetGlow(button, glow)
        if timer.ResetPulse then
            timer:PlayStopPulse()
        end
    end
end

-- events of a cooldown button: the cooldown of its spell, and the game's proc glow of the spell.
-- The cooldown can be secret, so the timer is started with a DurationObject of the cooldown and only the never
-- secret isActive and isOnGCD flags of the cooldown info are read (like the Ankh tracker).
local function CooldownEvent(self, event, spellID)
    local spell = self.cdspell and SpellNames[self.cdspell]
    if not spell then return end
    if event == "SPELL_UPDATE_COOLDOWN" then
        local info = C_Spell.GetSpellCooldown(spell)
        if not info or not info.isActive then
            self.timer:Stop(1)
        elseif info.isOnGCD then
            -- only the global cooldown is left: the own cooldown ended or was reset during it (an early stop only if
            -- it would have run longer than the GCD, XiTimers:EarlyStop)
            if self.timer.timers[1] then
                self.timer:Stop(1, C_Spell.GetSpellCooldownDuration(spell))
            end
        elseif not self.timer.timers[1] then
            local durObj = C_Spell.GetSpellCooldownDuration(spell, true)
            if durObj then
                self.timer:Start(1, durObj)
                -- on cooldown again: the glow of an early end ends
                if self.resetGlow then SetResetGlow(self, nil) end
            end
        end
    elseif event == "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW" or event == "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE" then
        if not spellID or IsSecret(spellID) then return end
        if C_Spell.GetSpellName(spellID) == spell then
            self.procGlow = event == "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW" or nil
            UpdateCooldownGlow(self.timer)
        end
    end
end

local COOLDOWN_EVENTS = {}
for _, event in ipairs({ "SPELL_UPDATE_COOLDOWN", "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE" }) do
    if C_EventUtils.IsEventValid(event) then table.insert(COOLDOWN_EVENTS, event) end
end

-- the totem timer of the fire element (the timers 1-4 can be reordered, Settings.lua Order)
local function GetFireTotemTimer()
    for i = 1, 4 do
        local timer = XiTimers.timers[i]
        if timer and timer.nr == FIRE_TOTEM_SLOT then return timer end
    end
end

-- Searing and Magma Totem have no cooldown: their buttons show the remaining time of the totem while it is the
-- active fire totem. The totem data can be secret, so the time is taken from the fire totem timer (its totem,
-- activeTotem, is also known in combat, see SetupTimers.lua TotemEvent), after it has handled PLAYER_TOTEM_UPDATE
-- (TotemTimers.TotemTimerUpdated, the totem timers evaluate the event a moment later); without an active fire totem
-- timer the buttons show nothing.
local function UpdateFireTotemButton(self)
    local timer = self.timer
    if not timer.active then return end
    local fire = GetFireTotemTimer()
    local durObj = fire and fire.active and fire.timers[1]
    local totem = fire and fire.activeTotem
    if durObj and totem and self.cdspell
            and TotemTimers.GetBaseSpellID(totem) == TotemTimers.GetBaseSpellID(self.cdspell) then
        if timer.timers[1] ~= durObj then timer:Start(1, durObj) end
    elseif timer.timers[1] then
        timer:Stop(1)
    end
end

-- called on activation (cd.Activate), a frame later so a fire totem timer activated in the same setup is included
local function FireTotemEvent(self, event, slot)
    if event ~= "PLAYER_TOTEM_UPDATE" or slot ~= FIRE_TOTEM_SLOT then return end
    C_Timer.After(0, function() UpdateFireTotemButton(self) end)
end

function TotemTimers.TotemTimerUpdated(element)
    if element ~= FIRE_TOTEM_SLOT then return end
    for _, cd in ipairs(cds) do
        if cd.button:GetScript("OnEvent") == FireTotemEvent then
            UpdateFireTotemButton(cd.button)
        end
    end
end

-- spells cast by the right and middle button of the shock buttons
local SHOCK_ALTERNATIVES = {
    [SpellIDs.FlameShock] = { SpellIDs.EarthShock, SpellIDs.FrostShock },
    [SpellIDs.EarthShock] = { SpellIDs.FlameShock, SpellIDs.FrostShock },
}

-- option EnhanceCDsStopPulse: only the Stormstrike button pulses, and only when its cooldown ends early (reset,
-- OnEarlyStop), not on every stop (StopPulse stays off)
local function UpdateStopPulse(cd)
    local profile = TotemTimers.ActiveProfile
    cd.ResetPulse = profile and profile.EnhanceCDsStopPulse and cd.button.cdspell == SpellIDs.StormStrike or false
end

function TotemTimers.UpdateCDStopPulse()
    for _, cd in ipairs(cds) do
        UpdateStopPulse(cd)
    end
end

-- assigns the spell (from CombatCooldownSpells, nil: none) to a cooldown button
local function SetCooldownSpell(cd, spell)
    local button = cd.button
    -- a timer of the previous spell
    if cd.timers[1] then
        cd.stopQuiet = true
        cd:Stop(1)
    end
    cd:CancelEarlyStop(1)
    button.procGlow = nil
    if button.resetGlow then
        button.resetGlow = nil
        UpdateResetGlowNames()
    end
    if cd.HideOverlayGlow then cd:HideOverlayGlow() end
    button.cdspell = spell
    UpdateStopPulse(cd)
    if cd.clearcastingDisplay then
        cd.clearcastingDisplay:SetSlotEnabled(CLEARCASTING_SLOT, TotemTimers.IsClearcastingSpell(spell))
    end
    if cd.buffDisplay then
        for buffSpell in pairs(COOLDOWN_BUFFS) do
            cd.buffDisplay:SetSlotEnabled("buff" .. buffSpell, buffSpell == spell)
        end
    end
    if not spell then return end

    local isFireTotem = spell == SpellIDs.Searing or spell == SpellIDs.Magma

    button.icons[1]:SetTexture(SpellTextures[spell])
    local alternatives = SHOCK_ALTERNATIVES[spell]
    button:SetAttribute("spell1", spell)
    button:SetAttribute("spell2", alternatives and alternatives[1] or nil)
    button:SetAttribute("spell3", alternatives and alternatives[2] or nil)
    button:SetAttribute("orderspell", spell)
    -- the highest known ranks
    TotemTimers.UpdateRank(button)

    -- totems have no range
    cd.rangeCheck = not isFireTotem and SpellNames[spell] or nil
    cd.manaCheck = SpellNames[spell]
    cd.prohibitCooldown = false
    cd.playerEvents = {}
    if isFireTotem then
        -- updated by the fire totem timer (TotemTimers.TotemTimerUpdated)
        cd.events = {}
        button:SetScript("OnEvent", FireTotemEvent)
        cd.OnEarlyStop = nil
    else
        cd.events = { unpack(COOLDOWN_EVENTS) }
        button:SetScript("OnEvent", CooldownEvent)
        cd.OnEarlyStop = OnEarlyStop
    end
end

function TotemTimers.ConfigEnhanceCDs()
    role = TotemTimers.Specialization --GetSpecialization()
    if not role then role = 0 end

    for i = 1, #cds do
        cds[i]:Deactivate()
    end
    FlameShockDuration:Deactivate()
    flameShockEnabled = false
    Maelstrom:Deactivate()
    maelstromEnabled = false
    UpdateMaelstromWatch()
    TotemTimers.UpdateMaelstromIcon()

    if role == 0 or not TotemTimers.ActiveProfile.EnhanceCDs then
        UpdateGamePadButtons()
        return
    end

    local spells = CDSpells[role] or {}
    for i = 1, #cds do
        SetCooldownSpell(cds[i], spells[i])
    end

    if AvailableSpells[SpellIDs.FlameShock] and TotemTimers.ActiveProfile.EnhanceCDsFlameShockDuration_Specialization[role] then
        flameShockEnabled = true
        if not TotemTimers.IsFlameShockGamePadOnly() then
            FlameShockDuration:Activate()
        end
    end

    if TotemTimers.AvailableTalents.Maelstrom and TotemTimers.ActiveProfile.EnhanceCDsMaelstrom then
        maelstromEnabled = true
        local layout = GetMaelstromLayout()
        if layout == "both" or layout == "bar" then
            Maelstrom:Activate()
        end
    end
    UpdateMaelstromWatch()
    TotemTimers.UpdateMaelstromIcon()
    UpdateGamePadButtons()

    local enabled = TotemTimers.ActiveProfile.EnhanceCDs_Spells[role] or {}
    for i = 1, #spells do
        if enabled[i] and AvailableSpells[spells[i]] then
            cds[i]:Activate()
        end
    end
end


-- side of the game's proc graphics frame at the screen center (SpellActivationOverlay.lua: 256 * 0.8)
local OVERLAY_LONG_SIDE = 256 * 0.8

local function SizeToWidthHeight(size)
    size = min(3, size or 1)

    local spacing = TotemTimers.ActiveProfile.CooldownSpacing
    local height = 19 + (size-1) * 4

    --button + bar = 3 normal buttons + spacing, 4 btn for size 2, 5 btn for size 3
    local width = 108 + spacing * 2
    width = width + (size-1) * (36 + spacing)

    return width, height
end

-- the cooldown buttons in one row centered on the anchor frame, or with more than 5 buttons (and not
-- EnhanceCDsOneRow) in two rows; returns the top and bottom edge of the rows relative to the anchor frame's center
local function LayoutCooldownRows(activeCDs)
    local frame = TotemTimers_EnhanceCDsFrame
    local numActiveCDs = #activeCDs
    local topRow, bottomRow = numActiveCDs, 0

    if numActiveCDs > 5 and not TotemTimers.ActiveProfile.EnhanceCDsOneRow then
        topRow = floor(numActiveCDs / 2)
        bottomRow = ceil(numActiveCDs / 2)
    end

    local split = ceil(topRow / 2)
    if topRow % 2 == 0 then
        activeCDs[split]:SetPoint("RIGHT", frame, "CENTER", true)
    else
        activeCDs[split]:SetPoint("CENTER", frame)
    end

    for i = split - 1, 1, -1 do
        activeCDs[i]:Anchor(activeCDs[i + 1], "RIGHT")
    end
    for i = split + 1, topRow do
        activeCDs[i]:Anchor(activeCDs[i - 1], "LEFT")
    end

    if bottomRow > 0 then
        local bottomSplit = topRow + ceil(bottomRow / 2)
        if bottomRow == topRow then
            activeCDs[bottomSplit]:Anchor(activeCDs[split], "TOP")
        elseif topRow % 2 == 0 then
            activeCDs[bottomSplit]:Anchor(activeCDs[split], "TOPLEFT", "BOTTOM", true)
        else
            activeCDs[bottomSplit]:Anchor(activeCDs[split], "TOPRIGHT", "BOTTOM", true)
        end
        for i = bottomSplit - 1, topRow + 1, -1 do
            activeCDs[i]:Anchor(activeCDs[i + 1], "RIGHT")
        end
        for i = bottomSplit + 1, numActiveCDs do
            activeCDs[i]:Anchor(activeCDs[i - 1], "LEFT")
        end
    end

    -- the buttons are 36 high, scaled by EnhanceCDsSize; their offsets (spacing, timer bars) are in their own scale
    local cd = activeCDs[1]
    local scale = cd.button:GetScale()
    local topBorder, bottomBorder = cd:GetBorder("TOP"), cd:GetBorder("BOTTOM")
    local top = (18 + topBorder) * scale
    local bottom = -(18 + bottomBorder) * scale
    if bottomRow > 0 then
        bottom = bottom - (cd.spacing + topBorder + 36 + bottomBorder) * scale
    end
    return top, bottom
end

function TotemTimers.LayoutEnhanceCDs()
    if role == 0 then return end

    local activeCDs = {}
    if CDSpells[role] then
        for _, index in ipairs(GetCDOrder(role)) do
            if cds[index] and cds[index].active then
                table.insert(activeCDs, cds[index])
            end
        end
    end
    for i = 1, #cds do
        cds[i]:ClearAnchors()
        cds[i].button:ClearAllPoints()
    end
    FlameShockDuration.button:ClearAllPoints()

    local width, height = SizeToWidthHeight(FlameShockDuration.size)

    FlameShockDuration:SetTimeWidth(width)
    FlameShockDuration:SetTimeHeight(height)
    FlameShockDuration.button:SetSize(height, height)
    FlameShockDuration.button.icons[1]:SetAllPoints(FlameShockDuration.button)

    local msWidth, msHeight = SizeToWidthHeight(Maelstrom.size)
    Maelstrom.button:ClearAllPoints()
    Maelstrom:SetTimeWidth(msWidth)
    Maelstrom:SetTimeHeight(msHeight)
    Maelstrom.button:SetSize(msHeight, msHeight)
    Maelstrom.button.icons[1]:SetAllPoints(Maelstrom.button)
    -- the bar starts at the button and is msWidth wide: a negative right inset extends the button's clickable area
    -- over the whole bar
    Maelstrom.button:SetHitRectInsets(0, msHeight - msWidth, 0, 0)

    -- the stack icon above the bar (centered over button + bar, the hidden timer bar spans both; the images are
    -- 2:1 with the bolts in their lower half, so the icon reaches a little into the bar's top); its size setting
    -- MaelstromIconSize scales it (1 = 75% of the bar's width)
    -- option MaelstromIconAtCharacter: the icon above the character instead, where the game shows proc graphics at
    -- the top (SpellActivationOverlay.lua: a 204.8 square frame at the screen center, "Top" overlays 204.8 x 102.4
    -- (2:1 like the mw textures) on its top edge); MaelstromIconSize scales it there too. Its bottom edge is at the
    -- anchor frame TotemTimers_MaelstromIconFrame (default on that top edge), moved in the Edit Mode
    local atCharacter = TotemTimers.ActiveProfile.MaelstromIconAtCharacter
    local iconScale = TotemTimers.ActiveProfile.MaelstromIconSize or 1
    local iconWidth = atCharacter and OVERLAY_LONG_SIDE * iconScale or msWidth * 0.75 * iconScale
    MaelstromIcon:SetSize(iconWidth, iconWidth / 2)
    MaelstromIcon:ClearAllPoints()
    -- displays whose look depends on these sizes (glow outset, mask margin) are rebuilt if they changed
    for _, display in pairs(Maelstrom.iconDisplays or {}) do display:ScheduleBuild() end
    if Maelstrom.glowDisplay then Maelstrom.glowDisplay:ScheduleBuild() end
    -- the icon alone in the place of the bar (not with the icon above the character)
    local iconOnly = maelstromEnabled and GetMaelstromLayout() == "icon" and not atCharacter
    if atCharacter then
        MaelstromIcon:SetPoint("BOTTOM", TotemTimers_MaelstromIconFrame, "CENTER")
    elseif not iconOnly then
        MaelstromIcon:SetPoint("BOTTOM", Maelstrom.timerBars[1], "TOP", 0, -iconWidth / 2 * 0.15)
    end

    local frame = TotemTimers_EnhanceCDsFrame
    local halfSpacing = TotemTimers.ActiveProfile.CooldownSpacing / 2

    if #activeCDs > 0 then
        -- the cooldown rows centered on the anchor frame; the Flame Shock timer above them (FlameShockDurationOnTop)
        -- or below them, the Maelstrom tracker (bar or, with layout "icon", the stack icon) above everything
        local spacing = TotemTimers.ActiveProfile.CooldownSpacing
        local top, bottom = LayoutCooldownRows(activeCDs)
        local y = top + spacing
        if FlameShockDuration.active and TotemTimers.ActiveProfile.FlameShockDurationOnTop then
            FlameShockDuration.button:SetPoint("BOTTOMLEFT", frame, "CENTER", -width / 2, y)
            y = y + height + spacing
        else
            FlameShockDuration.button:SetPoint("TOPLEFT", frame, "CENTER", -width / 2, bottom - spacing)
        end
        if iconOnly then
            MaelstromIcon:SetPoint("BOTTOM", frame, "CENTER", 0, y)
        end
        -- the inactive button (layout "icon") keeps a position (its bar isn't shown)
        Maelstrom.button:SetPoint("BOTTOMLEFT", frame, "CENTER", -msWidth / 2, y)
    elseif iconOnly then
        -- without cooldown buttons the Flame Shock timer and the Maelstrom tracker (each button + bar) are centered
        -- on the anchor frame, with both active the Maelstrom tracker on top
        -- the icon alone in the place of the bar: above the Flame Shock timer, otherwise centered on the anchor
        if FlameShockDuration.active then
            MaelstromIcon:SetPoint("BOTTOM", frame, "CENTER", 0, halfSpacing)
            FlameShockDuration.button:SetPoint("TOPLEFT", frame, "CENTER", -width / 2, -halfSpacing)
        else
            MaelstromIcon:SetPoint("CENTER", frame, "CENTER")
            FlameShockDuration.button:SetPoint("LEFT", frame, "CENTER", -width / 2, 0)
        end
        -- the inactive button keeps a position (its bar isn't shown)
        Maelstrom.button:SetPoint("LEFT", frame, "CENTER", -msWidth / 2, 0)
    elseif FlameShockDuration.active and Maelstrom.active then
        Maelstrom.button:SetPoint("BOTTOMLEFT", frame, "CENTER", -msWidth / 2, halfSpacing)
        FlameShockDuration.button:SetPoint("TOPLEFT", frame, "CENTER", -width / 2, -halfSpacing)
    else
        Maelstrom.button:SetPoint("LEFT", frame, "CENTER", -msWidth / 2, 0)
        FlameShockDuration.button:SetPoint("LEFT", frame, "CENTER", -width / 2, 0)
    end
end

function TotemTimers.ActivateEnhanceCDs()
    TotemTimers.ConfigEnhanceCDs()
    TotemTimers.LayoutEnhanceCDs()
end

function TotemTimers.DeactivateEnhanceCDs()
    for i = 1, #cds do
        cds[i]:Deactivate()
    end
    FlameShockDuration:Deactivate()
    flameShockEnabled = false
    Maelstrom:Deactivate()
    maelstromEnabled = false
    UpdateMaelstromWatch()
    TotemTimers.UpdateMaelstromIcon()
    UpdateGamePadButtons()
end
