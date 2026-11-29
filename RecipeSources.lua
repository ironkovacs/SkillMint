local _, SkillMint = ...

local Sources = {}
SkillMint.RecipeSources = Sources

local rows = {}

local function Add(profession, name, source, place, npc, price, faction, reputation)
	rows[#rows + 1] = {
		profession = profession,
		name = name,
		source = source,
		place = place,
		npc = npc,
		price = price,
		faction = faction,
		reputation = reputation,
	}
end

local function CityTailor(name, faction)
	local npc = "Tailoring supplier"
	local place = "Any major city"
	if faction == "Alliance" then
		npc = "Alexandra Bolero"
		place = "Stormwind"
	elseif faction == "Horde" then
		npc = "Borya"
		place = "Orgrimmar"
	end
	Add("Tailoring", name, "vendor", place, npc, nil, faction, nil)
end

CityTailor("Phoenix Gloves", "Alliance")
CityTailor("Phoenix Pants", "Alliance")
CityTailor("Spider Belt", "Alliance")
CityTailor("Star Belt", "Alliance")
CityTailor("Boots of the Enchanter", "Alliance")
CityTailor("Shadow Hood", "Alliance")
CityTailor("Spider Silk Slippers", "Alliance")
CityTailor("Icy Cloak", "Alliance")
CityTailor("Earthen Vest", "Alliance")
CityTailor("Green Silk Armor", "Alliance")
CityTailor("Hands of Darkness", "Alliance")
CityTailor("Truefaith Gloves", "Alliance")
CityTailor("Azure Silk Cloak", "Alliance")
CityTailor("Crimson Silk Cloak", "Alliance")
CityTailor("Phoenix Gloves", "Horde")
CityTailor("Phoenix Pants", "Horde")
CityTailor("Spider Belt", "Horde")
CityTailor("Star Belt", "Horde")
CityTailor("Boots of the Enchanter", "Horde")
CityTailor("Shadow Hood", "Horde")
CityTailor("Spider Silk Slippers", "Horde")
CityTailor("Icy Cloak", "Horde")
CityTailor("Earthen Vest", "Horde")
CityTailor("Green Silk Armor", "Horde")
CityTailor("Hands of Darkness", "Horde")
CityTailor("Truefaith Gloves", "Horde")
CityTailor("Azure Silk Cloak", "Horde")
CityTailor("Crimson Silk Cloak", "Horde")

Add("Tailoring", "Red Woolen Bag", "vendor", "Southshore", "Mallen Swain", nil, "Alliance", nil)
Add("Tailoring", "Gray Woolen Robe", "vendor", "Southshore", "Mallen Swain", nil, "Alliance", nil)
Add("Tailoring", "Red Woolen Bag", "vendor", "Tarren Mill", "Jun'ha", nil, "Horde", nil)
Add("Tailoring", "Gray Woolen Robe", "vendor", "Tarren Mill", "Jun'ha", nil, "Horde", nil)
Add("Tailoring", "Admiral's Hat", "vendor", "Booty Bay", "Xizk Goodstitch", nil, nil, nil)
Add("Tailoring", "Tuxedo Shirt", "vendor", "Booty Bay", "Xizk Goodstitch", nil, nil, nil)
Add("Tailoring", "Tuxedo Pants", "vendor", "Booty Bay", "Xizk Goodstitch", nil, nil, nil)
Add("Tailoring", "Tuxedo Jacket", "vendor", "Booty Bay", "Xizk Goodstitch", nil, nil, nil)
Add("Tailoring", "Black Swashbuckler's Shirt", "vendor", "Booty Bay", "Cowardly Crosby", nil, nil, nil)
Add("Tailoring", "Pink Mageweave Shirt", "vendor", "Gadgetzan", "Vizzklick", nil, nil, nil)
Add("Tailoring", "Lavender Mageweave Shirt", "vendor", "Gadgetzan", "Vizzklick", nil, nil, nil)
Add("Tailoring", "Orange Martial Shirt", "vendor", "Gadgetzan", "Vizzklick", nil, nil, nil)
Add("Tailoring", "Runecloth Bag", "vendor", "Everlook", "Qia", nil, nil, nil)
Add("Tailoring", "Mooncloth", "vendor", "Everlook", "Qia", nil, nil, nil)
Add("Tailoring", "Mantle of the Timbermaw", "vendor", "Timbermaw Hold", "Meilosh", nil, nil, "Timbermaw Hold Friendly")
Add("Tailoring", "Wisdom of the Timbermaw", "vendor", "Timbermaw Hold", "Meilosh", nil, nil, "Timbermaw Hold Friendly")
Add("Tailoring", "Sylvan Shoulders", "vendor", "Cenarion Hold", "Mishta", nil, nil, "Cenarion Circle Honored")
Add("Tailoring", "Sylvan Vest", "vendor", "Cenarion Hold", "Mishta", nil, nil, "Cenarion Circle Honored")
Add("Tailoring", "Satchel of Cenarius", "vendor", "Cenarion Hold", "Mishta", nil, nil, "Cenarion Circle Revered")

Add("Tailoring", "Robes of Arcana", "dungeon", "Scarlet Monastery", nil, nil, nil, nil)
Add("Tailoring", "Crimson Silk Robe", "dungeon", "Scarlet Monastery", nil, nil, nil, nil)
Add("Tailoring", "Truefaith Vestments", "dungeon", "Stratholme", nil, nil, nil, nil)
Add("Tailoring", "Mooncloth Robe", "dungeon", "Stratholme", nil, nil, nil, nil)
Add("Tailoring", "Robe of the Void", "dungeon", "Scholomance", nil, nil, nil, nil)
Add("Tailoring", "Robe of the Archmage", "drop", "Azshara", nil, nil, nil, nil)
Add("Tailoring", "Gloves of Spell Mastery", "drop", "Eastern Kingdoms", nil, nil, nil, nil)
Add("Tailoring", "Bottomless Bag", "drop", "Azeroth", nil, nil, nil, nil)
Add("Tailoring", "Flarecore Gloves", "dungeon", "Molten Core", nil, nil, nil, nil)
Add("Tailoring", "Flarecore Mantle", "dungeon", "Molten Core", nil, nil, nil, nil)
Add("Tailoring", "Flarecore Robe", "dungeon", "Molten Core", nil, nil, nil, nil)
Add("Tailoring", "Flarecore Leggings", "dungeon", "Molten Core", nil, nil, nil, nil)
Add("Tailoring", "Flarecore Wraps", "dungeon", "Molten Core", nil, nil, nil, nil)
Add("Tailoring", "Core Felcloth Bag", "dungeon", "Molten Core", nil, nil, nil, nil)
Add("Tailoring", "Belt of the Archmage", "dungeon", "Molten Core", nil, nil, nil, nil)

Add("Alchemy", "Gift of Arthas", "vendor", "Undercity", "Algernon", nil, "Horde", nil)
Add("Alchemy", "Elixir of Demonslaying", "vendor", "Darnassus", "Ulthir", nil, "Alliance", nil)
Add("Alchemy", "Philosopher's Stone", "vendor", "Any major city", "Alchemy supplier", nil, nil, nil)
Add("Alchemy", "Limited Invulnerability Potion", "drop", "Azeroth", nil, nil, nil, nil)
Add("Alchemy", "Major Healing Potion", "drop", "Azeroth", nil, nil, nil, nil)
Add("Alchemy", "Greater Arcane Elixir", "drop", "Azeroth", nil, nil, nil, nil)
Add("Alchemy", "Mageblood Potion", "drop", "Azeroth", nil, nil, nil, nil)
Add("Alchemy", "Greater Stoneshield Potion", "drop", "Azeroth", nil, nil, nil, nil)
Add("Alchemy", "Elixir of Shadow Power", "drop", "Azeroth", nil, nil, nil, nil)
Add("Alchemy", "Transmute: Arcanite", "drop", "Azeroth", nil, nil, nil, nil)
Add("Alchemy", "Flask of the Titans", "dungeon", "Scholomance", nil, nil, nil, nil)
Add("Alchemy", "Flask of Distilled Wisdom", "dungeon", "Dire Maul", nil, nil, nil, nil)
Add("Alchemy", "Flask of Supreme Power", "dungeon", "Dire Maul", nil, nil, nil, nil)
Add("Alchemy", "Flask of Chromatic Resistance", "dungeon", "Blackwing Lair", nil, nil, nil, nil)

Add("Blacksmithing", "Fiery Chain Girdle", "vendor", "Blackrock Depths", "Lokhtos Darkbargainer", nil, nil, "Thorium Brotherhood Friendly")
Add("Blacksmithing", "Dark Iron Bracers", "vendor", "Blackrock Depths", "Lokhtos Darkbargainer", nil, nil, "Thorium Brotherhood Friendly")
Add("Blacksmithing", "Fiery Chain Shoulders", "vendor", "Blackrock Depths", "Lokhtos Darkbargainer", nil, nil, "Thorium Brotherhood Honored")
Add("Blacksmithing", "Dark Iron Helm", "vendor", "Blackrock Depths", "Lokhtos Darkbargainer", nil, nil, "Thorium Brotherhood Honored")
Add("Blacksmithing", "Dark Iron Leggings", "vendor", "Blackrock Depths", "Lokhtos Darkbargainer", nil, nil, "Thorium Brotherhood Revered")
Add("Blacksmithing", "Dark Iron Destroyer", "vendor", "Blackrock Depths", "Lokhtos Darkbargainer", nil, nil, "Thorium Brotherhood Exalted")
Add("Blacksmithing", "Sulfuron Hammer", "dungeon", "Molten Core", nil, nil, nil, nil)
Add("Blacksmithing", "Lionheart Helm", "drop", "Azeroth", nil, nil, nil, nil)
Add("Blacksmithing", "Arcanite Champion", "drop", "Azeroth", nil, nil, nil, nil)
Add("Blacksmithing", "Invulnerable Mail", "drop", "Azeroth", nil, nil, nil, nil)
Add("Blacksmithing", "Stronghold Gauntlets", "drop", "Azeroth", nil, nil, nil, nil)

Add("Leatherworking", "Warbear Harness", "vendor", "Timbermaw Hold", "Meilosh", nil, nil, "Timbermaw Hold Honored")
Add("Leatherworking", "Warbear Woolies", "vendor", "Timbermaw Hold", "Meilosh", nil, nil, "Timbermaw Hold Honored")
Add("Leatherworking", "Devilsaur Gauntlets", "drop", "Un'Goro Crater", nil, nil, nil, nil)
Add("Leatherworking", "Devilsaur Leggings", "drop", "Un'Goro Crater", nil, nil, nil, nil)
Add("Leatherworking", "Stormshroud Pants", "drop", "Azeroth", nil, nil, nil, nil)
Add("Leatherworking", "Stormshroud Armor", "drop", "Azeroth", nil, nil, nil, nil)
Add("Leatherworking", "Hide of the Wild", "drop", "Azeroth", nil, nil, nil, nil)
Add("Leatherworking", "Corehound Boots", "dungeon", "Molten Core", nil, nil, nil, nil)
Add("Leatherworking", "Molten Helm", "dungeon", "Molten Core", nil, nil, nil, nil)

Add("Enchanting", "Enchant Weapon - Crusader", "drop", "Western Plaguelands", nil, nil, nil, nil)
Add("Enchanting", "Enchant Weapon - Healing Power", "dungeon", "Molten Core", nil, nil, nil, nil)
Add("Enchanting", "Enchant Weapon - Spell Power", "dungeon", "Molten Core", nil, nil, nil, nil)
Add("Enchanting", "Enchant Weapon - Major Intellect", "drop", "Azeroth", nil, nil, nil, nil)
Add("Enchanting", "Enchant Chest - Greater Stats", "drop", "Azeroth", nil, nil, nil, nil)
Add("Enchanting", "Smoking Heart of the Mountain", "dungeon", "Blackrock Depths", nil, nil, nil, nil)

Add("Engineering", "Goblin Jumper Cables XL", "drop", "Azeroth", nil, nil, nil, nil)
Add("Engineering", "Force Reactive Disk", "drop", "Azeroth", nil, nil, nil, nil)
Add("Engineering", "Biznicks 247x128 Accurascope", "drop", "Azeroth", nil, nil, nil, nil)
Add("Engineering", "Flawless Arcanite Rifle", "drop", "Azeroth", nil, nil, nil, nil)
Add("Engineering", "Arcane Bomb", "drop", "Azeroth", nil, nil, nil, nil)
Add("Engineering", "Core Marksman Rifle", "dungeon", "Molten Core", nil, nil, nil, nil)

Add("Cooking", "Savory Deviate Delight", "drop", "The Barrens", nil, nil, nil, nil)
Add("Cooking", "Dragonbreath Chili", "drop", "Azeroth", nil, nil, nil, nil)
Add("Cooking", "Runn Tum Tuber Surprise", "dungeon", "Dire Maul", nil, nil, nil, nil)
Add("Cooking", "Tender Wolf Steak", "vendor", "Any major city", "Cooking supplier", nil, nil, nil)
Add("Cooking", "Monster Omelet", "vendor", "Any major city", "Cooking supplier", nil, nil, nil)
Add("Cooking", "Undermine Clam Chowder", "vendor", "Booty Bay", "Cooking supplier", nil, nil, nil)
Add("Cooking", "Smoked Desert Dumplings", "vendor", "Cenarion Hold", "Calandrath", nil, nil, nil)

Add("First Aid", "Heavy Silk Bandage", "vendor", "Any major city", "First aid supplier", nil, nil, nil)
Add("First Aid", "Mageweave Bandage", "vendor", "Any major city", "First aid supplier", nil, nil, nil)
Add("First Aid", "Runecloth Bandage", "vendor", "Any major city", "First aid supplier", nil, nil, nil)
Add("First Aid", "Heavy Runecloth Bandage", "vendor", "Any major city", "First aid supplier", nil, nil, nil)
Add("First Aid", "Strong Anti-Venom", "vendor", "Any major city", "First aid supplier", nil, nil, nil)
Add("First Aid", "Powerful Anti-Venom", "vendor", "Any major city", "First aid supplier", nil, nil, nil)

local function SameProfession(rowProfession, openProfession)
	if not rowProfession or not openProfession then
		return false
	end
	local row = rowProfession:lower()
	local open = openProfession:lower()
	if row == open then
		return true
	end
	if open:find(row, 1, true) or row:find(open, 1, true) then
		return true
	end
	return false
end

function Sources.ForProfession(professionName)
	local list = {}
	for i = 1, #rows do
		if SameProfession(rows[i].profession, professionName) then
			list[#list + 1] = rows[i]
		end
	end
	return list
end
