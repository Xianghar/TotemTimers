if select(2,UnitClass("player")) ~= "SHAMAN" then return end

local _, TotemTimers = ...

TotemTimers.IsForever = true

_G["TotemTimers"] = TotemTimers


TotemTimers.SpellIDs = {

    Tremor = 8143, --
    Stoneskin = 8071, --
    Stoneclaw = 5730, --
    StrengthOfEarth = 8075, --
    EarthBind = 2484, --

    Searing = 3599, --
    FireNova = 408341, --
    Magma = 8190, --
    FrostResistance = 8181, --
    Flametongue = 8227, --
    
    HealingStream = 5394, --
    ManaTide = 16190, --
    PoisonCleansing = 8166, --
    DiseaseCleansing = 8170, --
    ManaSpring = 5675, --
    FireResistance = 8184, --
    
    Grounding = 8177, --
    NatureResistance = 10595, --
    Windfury = 8512, --
    Sentry = 6495, --
    Windwall = 15107, --
    GraceOfAir = 8835, --

    Ankh = 20608,
    LightningShield = 324,

    RockbiterWeapon = 8017,
    FlametongueWeapon = 8024,
    FrostbrandWeapon = 8033,
    WindfuryWeapon = 8232,

    EarthShock = 8042,
    FrostShock = 8056,
    FlameShock = 8050,
    StormStrike = 17364,

    LightningBolt = 403,
    ChainLightning = 421,
    HealingWave = 331,
    LesserHealingWave = 8004,
    ChainHeal = 1064,

    ElementalMastery = 16166,
    NaturesSwiftness = 16188,

    -- SoD
    LavaLash = 408507,
    MoltenBlast = 425339,
    WaterShield = 408510,
    EarthShield = 408514,
    DualWield = 674,
    SpiritAlpha = 408696,
    ShamanisticRage = 425336,
    AncestralGuidance = 409324,
    Maelstrom = 408498,
    HealingRain = 415236,
    Riptide = 408521,
    FeralSpirit = 440580,


    TotemicRecall = 36936,
    TotemicCall = 437009, -- Season of Discovery rune id

    CallOfElements = 66842,
    CallOfAncestors = 66843,
    CallOfSpirits = 66844,


    --[[ WaterShield = 52127,
    EarthShield = 974,
    TotemicRecall = 36936,
    
    StormStrike = 17364,
    PrimalStrike = 73899,
    EarthShock = 8042,
    FrostShock = 8056,
    FlameShock = 8050,
    LavaLash = 60103,
    LightningBolt = 403,
    ChainLightning = 421,
    LavaBurst = 51505,
    Maelstrom = 51530,
    WindShear = 57994,
    ShamanisticRage = 30823,
    FeralSpirit = 51533,
    ElementalMastery = 16166,
    Thunderstorm = 51490,
    HealingRain = 73920,
    Riptide = 61295,
    UnleashElements = 73680,
	UnleashLife = 73685,
    SpiritwalkersGrace = 79206,
    Ascendance = 114049,
	AscendanceEnhancement = 114051,
	AscendanceElemental = 114050,
	AscendanceRestoration = 114052,
     
    CallOfElements = 108285,
    SpiritWalk = 58875,
    AstralShift = 108271,
    TotemicCall = 108287,
    AncestralSwiftness = 16188,
    AncestralGuidance = 108281,
    ElementalBlast = 117014,
    
    LiquidMagma = 152255,
    LavaSurge = 77762,
    
    Hex = 51514,
    
    UnleashFlame = 73683,
	UnleashFlameEle = 165462,
    Volcano = 99207,
	
	Bloodlust = 2825,
	Heroism = 32182,
	AstralShift = 108271,
	Stormblast = 115356,
	PurifySpirit = 77130,
	
	ChainHeal = 1064, ]]
}

local SpellIDs = TotemTimers.SpellIDs

TotemTimers.SpellIDsForceNames = {
   --[[ [SpellIDs.WaterShield] = true,
    [SpellIDs.EarthShield] = true,
    [SpellIDs.FireNova] = true,]]
}


TotemData = {
	[TotemTimers.SpellIDs.Tremor] = {
        element = EARTH_TOTEM_SLOT,
        flashInterval = 4,
        warningPoint = 2,
    },
    [TotemTimers.SpellIDs.Stoneskin] = {
        element = EARTH_TOTEM_SLOT,
        buff = 8072,
    },
    [TotemTimers.SpellIDs.Stoneclaw] = {
        element = EARTH_TOTEM_SLOT,
        warningPoint = 5,
    },
    [TotemTimers.SpellIDs.StrengthOfEarth] = {
        element = EARTH_TOTEM_SLOT,
        buff = 8076,
    },
    [TotemTimers.SpellIDs.EarthBind] = {
        element = EARTH_TOTEM_SLOT,
        flashInterval = 3,
        flashDelay = 1,
        warningPoint = 5,
    },
	[TotemTimers.SpellIDs.Searing] = {
		element = FIRE_TOTEM_SLOT,
        warningPoint = 5,
	},
	[TotemTimers.SpellIDs.Magma] = {
		element = FIRE_TOTEM_SLOT,
	},
    [TotemTimers.SpellIDs.FrostResistance] = {
        element = FIRE_TOTEM_SLOT,
        buff = 8182,
    },
    [TotemTimers.SpellIDs.Flametongue] = {
        element = FIRE_TOTEM_SLOT,
        buff = 8230,
    },
    [TotemTimers.SpellIDs.HealingStream] = {
		element = WATER_TOTEM_SLOT,
        range = 1600,
		warningPoint = 4,
        buff = 5672,
	},
    [TotemTimers.SpellIDs.ManaTide] = {
        element = WATER_TOTEM_SLOT,
        warningPoint = 2,
        buff = 16191,
    },
    [TotemTimers.SpellIDs.PoisonCleansing] = {
        element = WATER_TOTEM_SLOT,
        flashInterval = 5,
        rangeCheck = 20,
    },
    [TotemTimers.SpellIDs.DiseaseCleansing] = {
        element = WATER_TOTEM_SLOT,
        flashInterval = 5,
        rangeCheck = 20,
    },
    [TotemTimers.SpellIDs.ManaSpring] = {
        element = WATER_TOTEM_SLOT,
        buff = 5677,
    },
    [TotemTimers.SpellIDs.FireResistance] = {
        element = WATER_TOTEM_SLOT,
        buff = 8185,
    },
	[TotemTimers.SpellIDs.Grounding] = {
		element = AIR_TOTEM_SLOT,
        range = 100,
		warningPoint = 5,
		flashInterval = 10,
        buff = 8178,
	},
    [TotemTimers.SpellIDs.NatureResistance] = {
        element = AIR_TOTEM_SLOT,
        buff = 10596,
    },
    [TotemTimers.SpellIDs.Windfury] = {
        element = AIR_TOTEM_SLOT,
        buff = 8515,
    },
    [TotemTimers.SpellIDs.Sentry] = {
        element = AIR_TOTEM_SLOT,
    },
    [TotemTimers.SpellIDs.Windwall] = {
        element = AIR_TOTEM_SLOT,
        buff = 15108,
    },
    [TotemTimers.SpellIDs.GraceOfAir] = {
        element = AIR_TOTEM_SLOT,
        buff = 8836,
    },
}

-- totems summoned by items, by the spell the item casts: like TotemData (element, buff, ...) plus the item, whose icon
-- the timer shows. Not in TotemData, so they get no menu button and no options. The item spells can have the name of
-- a shaman totem (24854 is "Mana Spring Totem"), so they are recognized by ID, never by name.
TotemTimers.ItemTotems = {
    -- Enamored Water Spirit: Ancient Mana Spring Totem, buff "Mana Spring" 24853
    [24854] = { element = WATER_TOTEM_SLOT, buff = 24853, item = 20503 },
}

local TotemCount = {}
for k,v in pairs(TotemData) do
    TotemCount[v.element] = (TotemCount[v.element] or 0) + 1
end
TotemTimers.TotemCount = TotemCount


for k,v in pairs(TotemData) do
    if  v.buff then v.buffName = C_Spell.GetSpellName(v.buff) end
end


TotemTimers.TotemCooldowns = {
    [EARTH_TOTEM_SLOT] = {
        SpellIDs.EarthBind,
        SpellIDs.Stoneclaw,
    },
    [WATER_TOTEM_SLOT] = {
        SpellIDs.ManaTide,
    },
    [FIRE_TOTEM_SLOT] = {
    },
    [AIR_TOTEM_SLOT] = {
        SpellIDs.Grounding,
    },
}

TotemTimers.WeaponEnchants = {
    [3] = SpellIDs.FlametongueWeapon,
    [4] = SpellIDs.FlametongueWeapon,
    [5] = SpellIDs.FlametongueWeapon,
    [523] = SpellIDs.FlametongueWeapon,
    [1665] = SpellIDs.FlametongueWeapon,
    [1666] = SpellIDs.FlametongueWeapon,
    [2634] = SpellIDs.FlametongueWeapon,
    [3779] = SpellIDs.FlametongueWeapon,
    [3780] = SpellIDs.FlametongueWeapon,
    [3781] = SpellIDs.FlametongueWeapon,
    [7567] = SpellIDs.FlametongueWeapon,
    [1] = SpellIDs.RockbiterWeapon,
    [6] = SpellIDs.RockbiterWeapon,
    [29] = SpellIDs.RockbiterWeapon,
    [503] = SpellIDs.RockbiterWeapon,
    [504] = SpellIDs.RockbiterWeapon,
    [683] = SpellIDs.RockbiterWeapon,
    [1663] = SpellIDs.RockbiterWeapon,
    [1664] = SpellIDs.RockbiterWeapon,
    [2632] = SpellIDs.RockbiterWeapon,
    [2633] = SpellIDs.RockbiterWeapon,
    [3018] = SpellIDs.RockbiterWeapon,
    [7568] = SpellIDs.RockbiterWeapon,
    [283] = SpellIDs.WindfuryWeapon,
    [284] = SpellIDs.WindfuryWeapon,
    [525] = SpellIDs.WindfuryWeapon,
    [1669] = SpellIDs.WindfuryWeapon,
    [2636] = SpellIDs.WindfuryWeapon,
    [3785] = SpellIDs.WindfuryWeapon,
    [3786] = SpellIDs.WindfuryWeapon,
    [3787] = SpellIDs.WindfuryWeapon,
    [7569] = SpellIDs.WindfuryWeapon,
    [2] = SpellIDs.FrostbrandWeapon,
    [12] = SpellIDs.FrostbrandWeapon,
    [5244] = SpellIDs.FrostbrandWeapon,
    [1667] = SpellIDs.FrostbrandWeapon,
    [1668] = SpellIDs.FrostbrandWeapon,
    [2635] = SpellIDs.FrostbrandWeapon,
    [3782] = SpellIDs.FrostbrandWeapon,
    [3783] = SpellIDs.FrostbrandWeapon,
    [3784] = SpellIDs.FrostbrandWeapon,
    [7566] = SpellIDs.FrostbrandWeapon,
}

for i = 3018, 3044 do TotemTimers.WeaponEnchants[i] = SpellIDs.RockbiterWeapon end


-- WoW Forever has no Earth Shield, so the shield lists only have Lightning and Water Shield
TotemTimers.ShieldButtons = {
    SpellIDs.LightningShield,
    SpellIDs.WaterShield,
}

TotemTimers.ShieldSpells = {
    SpellIDs.LightningShield,
    SpellIDs.WaterShield,
}

-- aura spell IDs of all ranks of the shields, used by the aura container of the shield tracker
TotemTimers.ShieldAuraSpells = {
    [SpellIDs.LightningShield] = { 324, 325, 905, 945, 8134, 10431, 10432 },
    [SpellIDs.WaterShield] = { 408510 },
}

-- aura spell IDs of all ranks of Flame Shock, used by the aura container of the Flame Shock timer (debuff on the target)
TotemTimers.FlameShockAuraSpells = { 8050, 8052, 8053, 10447, 10448, 29228 }

-- talents read from the talent tree (TotemTimers.GetTalents): key in TotemTimers.AvailableTalents -> spells of the
-- talent (compared by ID and by name)
TotemTimers.TalentSpells = {
    Maelstrom = { SpellIDs.Maelstrom }, -- Maelstrom Weapon (rune spell, talent)
}

-- aura spell IDs of the Maelstrom Weapon buff (triggered by SpellIDs.Maelstrom), used by the aura container of the
-- Maelstrom tracker
TotemTimers.MaelstromAuraSpells = { 408505 }

-- aura spell IDs of the Clearcasting buff of the talent Elemental Focus (16164), the shock buttons glow while it is up
TotemTimers.ClearcastingAuraSpells = { 16246 }

-- aura spell IDs of the buff of the talent Lightning Mastery (16166, the ID of Classic's Elemental Mastery; 15 s), the
-- side spell alert with the lightning bolt is shown while it is up
TotemTimers.LightningMasteryAuraSpells = { 16166 }

-- aura spell IDs of the buff of the talent Rage of the Farseer (425336; 30% attack speed, 25 s), the side spell alert
-- in red and orange is shown while it is up
TotemTimers.FarseerRageAuraSpells = { 425336 }

-- aura spell IDs of all ranks of the totem buffs, by the buff of TotemData (rank 1), used by the aura containers
-- of the range dots
TotemTimers.TotemBuffAuraSpells = {
    [8072] = { 8072, 8156, 8157, 10403, 10404, 10405 }, -- Stoneskin
    [8076] = { 8076, 8162, 8163, 10441, 25362 }, -- Strength of Earth
    [8182] = { 8182, 10476, 10477 }, -- Frost Resistance
    [5672] = { 5672, 6371, 6372, 10460, 10461 }, -- Healing Stream
    [16191] = { 16191, 17355, 17360 }, -- Mana Tide
    [5677] = { 5677, 10491, 10493, 10494 }, -- Mana Spring
    [24853] = { 24853 }, -- Mana Spring of the Ancient Mana Spring Totem (Enamored Water Spirit, ItemTotems)
    [8185] = { 8185, 10534, 10535 }, -- Fire Resistance
    [8178] = { 8178 }, -- Grounding
    [10596] = { 10596, 10598, 10599 }, -- Nature Resistance
    [15108] = { 15108, 15109, 15110 }, -- Windwall
    [8836] = { 8836, 10626, 25360 }, -- Grace of Air
    [25909] = { 25909 }, -- Tranquil Air
    -- WoW Forever: the weapon totems give auras instead of weapon enchants
    [8230] = { 8230, 8250, 10521, 15036 }, -- Flametongue
    [8515] = { 8515, 10609, 10612 }, -- Windfury
}

TotemTimers.CombatCooldownSpells = {
    [2] = {
        SpellIDs.StormStrike,
        SpellIDs.FlameShock,
        SpellIDs.EarthShock,
        SpellIDs.Searing,
        SpellIDs.Magma,
        SpellIDs.FireNova,
        SpellIDs.ShamanisticRage, -- Rage of the Farseer on Forever
    },
    [1] = {
        SpellIDs.FlameShock,
        SpellIDs.EarthShock,
        SpellIDs.ChainLightning,
        SpellIDs.LightningBolt,
        SpellIDs.Searing,
        SpellIDs.Magma,
        SpellIDs.FireNova,
        SpellIDs.ElementalMastery, -- Lightning Mastery on Forever
    },
    [3] = {
        SpellIDs.FlameShock,
        SpellIDs.EarthShock,
        SpellIDs.Riptide,
    },
}


TotemTimers.LongCooldownSpells = {
    {
        spell = SpellIDs.SpiritAlpha,
        customOnEvent = "SpiritAlphaEvent",
        events = { "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_SENT", "PLAYER_REGEN_ENABLED" }
    },
    {
        spell = SpellIDs.ManaTide,
        totem = SpellIDs.ManaTide,
        element = WATER_TOTEM_SLOT,
        customOnEvent = "CDTotemEvent",
    },
    {
        spell = SpellIDs.ShamanisticRage,
        buff = SpellIDs.ShamanisticRage,
    },
    {
        spell = SpellIDs.AncestralGuidance,
        buff = SpellIDs.AncestralGuidance,
    },
    {
        spell = SpellIDs.ElementalMastery,
        buff = SpellIDs.ElementalMastery,
    },
    {
        spell = SpellIDs.NaturesSwiftness,
        buff = SpellIDs.NaturesSwiftness,
    },
    {
        spell = SpellIDs.FeralSpirit,
        customOnEvent = "FeralSpiritEvent",
    },
}


TotemTimers.MaelstromSpells = {
    SpellIDs.LightningBolt,
    SpellIDs.ChainLightning,
    SpellIDs.LesserHealingWave,
}
