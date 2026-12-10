--[[
  Auctionwell.Disenchant — what disenchanting a piece of gear gives, by quality, armor or weapon and item level.
  Our own table, typed from the public game facts on https://warcraft.wiki.gg/wiki/Disenchanting_tables
  (Classic item levels and materials only). Material ids checked by name against the Classic Era item database.
  UNVERIFIED on WoW Forever: the numbers are Classic ones. For example some addons report that uncommon weapons of
  item level 21-30 give Greater Magic Essence there. Correct a band only from results seen in the game.
  A quantity "min-max" is read as equally likely, so its mean is (min + max) / 2. No client API here.
]]

Auctionwell = Auctionwell or {}

local Disenchant = {}
Auctionwell.Disenchant = Disenchant

local WEAPON, ARMOR = 2, 4 -- item class ids
local NOT_GEAR = {
  [""] = true, INVTYPE_NON_EQUIP = true, INVTYPE_NON_EQUIP_IGNORE = true, INVTYPE_BODY = true, INVTYPE_TABARD = true,
  INVTYPE_BAG = true, INVTYPE_QUIVER = true, INVTYPE_AMMO = true,
}

-- English names, used while the client has not loaded a material yet
local NAMES = {
  [10940] = "Strange Dust", [11083] = "Soul Dust", [11137] = "Vision Dust", [11176] = "Dream Dust",
  [16204] = "Illusion Dust",
  [10938] = "Lesser Magic Essence", [10939] = "Greater Magic Essence", [10998] = "Lesser Astral Essence",
  [11082] = "Greater Astral Essence", [11134] = "Lesser Mystic Essence", [11135] = "Greater Mystic Essence",
  [11174] = "Lesser Nether Essence", [11175] = "Greater Nether Essence", [16202] = "Lesser Eternal Essence",
  [16203] = "Greater Eternal Essence",
  [10978] = "Small Glimmering Shard", [11084] = "Large Glimmering Shard", [11138] = "Small Glowing Shard",
  [11139] = "Large Glowing Shard", [11177] = "Small Radiant Shard", [11178] = "Large Radiant Shard",
  [14343] = "Small Brilliant Shard", [14344] = "Large Brilliant Shard", [20725] = "Nexus Crystal",
}
Disenchant.NAMES = NAMES

local function R(itemID, chance, min, max)
  return { itemID = itemID, chance = chance, min = min, max = max }
end

local function Band(low, high, ...)
  return { low = low, high = high, rows = { ... } }
end

-- uncommon: dust, essence, shard
local UNCOMMON_ARMOR = {
  Band(5, 15, R(10940, 0.80, 1, 2), R(10938, 0.20, 1, 2)),
  Band(16, 20, R(10940, 0.75, 2, 3), R(10939, 0.20, 1, 2), R(10978, 0.05, 1, 1)),
  Band(21, 25, R(10940, 0.75, 4, 6), R(10998, 0.15, 1, 2), R(10978, 0.10, 1, 1)),
  Band(26, 30, R(11083, 0.75, 1, 2), R(11082, 0.20, 1, 2), R(11084, 0.05, 1, 1)),
  Band(31, 35, R(11083, 0.75, 2, 5), R(11134, 0.20, 1, 2), R(11138, 0.05, 1, 1)),
  Band(36, 40, R(11137, 0.75, 1, 2), R(11135, 0.20, 1, 2), R(11139, 0.05, 1, 1)),
  Band(41, 45, R(11137, 0.75, 2, 5), R(11174, 0.20, 1, 2), R(11177, 0.05, 1, 1)),
  Band(46, 50, R(11176, 0.75, 1, 2), R(11175, 0.20, 1, 2), R(11178, 0.05, 1, 1)),
  Band(51, 55, R(11176, 0.75, 2, 5), R(16202, 0.20, 1, 2), R(14343, 0.05, 1, 1)),
  Band(56, 60, R(16204, 0.75, 1, 2), R(16203, 0.20, 1, 2), R(14344, 0.05, 1, 1)),
  Band(61, 65, R(16204, 0.75, 2, 5), R(16203, 0.20, 2, 3), R(14344, 0.05, 1, 1)),
}

local UNCOMMON_WEAPON = {
  Band(6, 15, R(10940, 0.20, 1, 2), R(10938, 0.80, 1, 2)),
  Band(16, 20, R(10940, 0.20, 2, 3), R(10939, 0.75, 1, 2), R(10978, 0.05, 1, 1)),
  Band(21, 25, R(10940, 0.15, 4, 6), R(10998, 0.75, 1, 2), R(10978, 0.10, 1, 1)),
  Band(26, 30, R(11083, 0.20, 1, 2), R(11082, 0.75, 1, 2), R(11084, 0.05, 1, 1)),
  Band(31, 35, R(11083, 0.20, 2, 5), R(11134, 0.75, 1, 2), R(11138, 0.05, 1, 1)),
  Band(36, 40, R(11137, 0.20, 1, 2), R(11135, 0.75, 1, 2), R(11139, 0.05, 1, 1)),
  Band(41, 45, R(11137, 0.20, 2, 5), R(11174, 0.75, 1, 2), R(11177, 0.05, 1, 1)),
  Band(46, 50, R(11176, 0.20, 1, 2), R(11175, 0.75, 1, 2), R(11178, 0.05, 1, 1)),
  Band(51, 55, R(11176, 0.22, 2, 5), R(16202, 0.75, 1, 2), R(14343, 0.03, 1, 1)),
  Band(56, 60, R(16204, 0.22, 1, 2), R(16203, 0.75, 1, 2), R(14344, 0.03, 1, 1)),
  Band(61, 65, R(16204, 0.22, 2, 5), R(16203, 0.75, 2, 3), R(14344, 0.03, 1, 1)),
}

-- rare and epic: the same for armor and weapons
local RARE = {
  Band(1, 25, R(10978, 1, 1, 1)),
  Band(26, 30, R(11084, 1, 1, 1)),
  Band(31, 35, R(11138, 1, 1, 1)),
  Band(36, 40, R(11139, 1, 1, 1)),
  Band(41, 45, R(11177, 1, 1, 1)),
  Band(46, 50, R(11178, 1, 1, 1)),
  Band(51, 55, R(14343, 1, 1, 1)),
  Band(56, 65, R(14344, 0.995, 1, 1), R(20725, 0.005, 1, 1)),
}

local EPIC = {
  Band(40, 45, R(11177, 1, 2, 4)),
  Band(46, 50, R(11178, 1, 2, 4)),
  Band(51, 55, R(14343, 1, 2, 4)),
  Band(56, 60, R(20725, 1, 1, 1)),
  Band(61, 88, R(20725, 1, 1, 2)),
}

local TABLES = {
  [2] = { [ARMOR] = UNCOMMON_ARMOR, [WEAPON] = UNCOMMON_WEAPON },
  [3] = { [ARMOR] = RARE, [WEAPON] = RARE },
  [4] = { [ARMOR] = EPIC, [WEAPON] = EPIC },
}

--- The rows { itemID, chance (0..1), min, max } for a piece of gear, or nil when it cannot be disenchanted or the
--- table does not cover it. The rows are the table itself: do not change them.
function Disenchant.Distribution(classID, equipLoc, quality, itemLevel)
  if type(equipLoc) ~= "string" or NOT_GEAR[equipLoc] or type(itemLevel) ~= "number" then
    return nil
  end
  local byClass = TABLES[quality or 0]
  for _, band in ipairs(byClass and byClass[classID or 0] or {}) do
    if itemLevel >= band.low and itemLevel <= band.high then
      return band.rows
    end
  end
end
