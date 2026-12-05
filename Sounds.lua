if select(2, UnitClass("player")) ~= "SHAMAN" then return end

-- Sounds for the warnings: LibSharedMedia itself only has "None", so the sound selections would only list what other
-- addons register. TotemTimers registers a set of game sounds by FileDataID (no own files), collected from addons
-- that register game sounds the same way (ShamanStacks, Skada, BigWigs, NPCScan, VuhDo, WeakAuras). A name another
-- addon already registered is skipped by LibSharedMedia.

local LSM = LibStub("LibSharedMedia-3.0", true)
if not LSM then return end

local SOUNDS = {
    -- interface and PvP alerts
    { "Raid Warning", 567397 },
    { "Ready Check", 567409 },
    { "Alliance Flag Taken", 567466 },
    { "Horde Flag Taken", 567427 },
    { "Flag Taken", 569200 },
    { "Battleground Countdown End", 567438 },
    { "Battleground Countdown Timer", 567474 },
    { "Alarm Clock Warning 3", 567458 },
    { "LFG Dungeon Ready", 567465 },
    { "Player Invite", 567451 },
    { "Social Queueing Notification", 1542296 },
    { "Alliance Mine Cart Captured", 905224 },
    { "War Mode Deactivated", 2177533 },
    { "Battle.net Toast", 567402 },
    { "Mapping", 567416 },
    { "Auction Window Close", 567499 },
    { "Guild Level Up", 567528 },
    { "Quest Objective Complete", 642843 },
    { "Raid Loot Banner", 1130983 },
    { "Garrison Work Order Started", 1079886 },
    { "Order Hall Talent Select", 1489468 },
    -- spells and impacts
    { "Shaman Thunder", 568049 },
    { "Devastate Impact", 567956 },
    { "Rend Target", 568003 },
    { "Battle Shout Target", 568028 },
    { "Redirect Impact", 568062 },
    { "Shipyard Cannon Fire", 1192564 },
    { "Thorns", 569022 },
    { "Fel Portal", 569215 },
    { "Fel Nova", 568582 },
    { "Humm", 569518 },
    { "Short Circuit", 568975 },
    -- doodads and events
    { "Rubber Ducky", 566121 },
    { "Cartoon FX", 566543 },
    { "Explosion", 566982 },
    { "Shing!", 566240 },
    { "Wham!", 566946 },
    { "Simon Chime", 566076 },
    { "War Drums", 567275 },
    { "Cheer", 567283 },
    { "Tribal Bass Drum", 566027 },
    { "Elf Bell Toll", 566558 },
    { "Chimes", 1489461 },
    { "Gruntling Horn", 598196 },
    { "Scourge Horn", 567386 },
    { "Killed", 567394 },
    -- creature voices
    { "You Will Die!", 546633 },
    { "Beware", 543587 },
    { "Destruction", 553193 },
    { "Run Away", 552035 },
    { "Lich King Apocalypse", 554003 },
}

for _, sound in ipairs(SOUNDS) do
    LSM:Register("sound", sound[1], sound[2])
end
