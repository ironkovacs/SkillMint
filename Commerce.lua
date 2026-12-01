local _, SkillMint = ...

local Commerce = {}
SkillMint.Commerce = Commerce

local crates = {}
local recipes = {}
local recipeNames

local function Fill(itemID, name, quantity)
	return { itemID = itemID, name = name, quantity = quantity }
end

local function AddCrate(name, rank, rankOrder, level, favor, silver, fills)
	crates[#crates + 1] = {
		name = "Waylaid Crate: " .. name,
		short = name,
		rank = rank,
		rankKey = rank:lower(),
		rankOrder = rankOrder,
		level = level,
		favor = favor,
		silver = silver,
		fills = fills,
	}
end

AddCrate("Apprentice Textiles", "Apprentice", 1, 10, 5, 250, {
	Fill(2589, "Linen Cloth", 40),
	Fill(2318, "Light Leather", 20),
})
AddCrate("Apprentice Ore", "Apprentice", 1, 10, 5, 250, {
	Fill(2770, "Copper Ore", 20),
	Fill(2771, "Tin Ore", 20),
})
AddCrate("Apprentice Herbs", "Apprentice", 1, 10, 5, 250, {
	Fill(2447, "Peacebloom", 20),
	Fill(765, "Silverleaf", 20),
	Fill(2449, "Earthroot", 10),
	Fill(785, "Mageroyal", 10),
	Fill(2450, "Briarthorn", 10),
})
AddCrate("Apprentice Curiosities", "Apprentice", 1, 10, 5, 250, {
	Fill(10940, "Strange Dust", 20),
	Fill(10939, "Greater Magic Essence", 4),
	Fill(10978, "Small Glimmering Shard", 6),
	Fill(11084, "Large Glimmering Shard", 2),
})
AddCrate("Apprentice Fabrics", "Apprentice", 1, 10, 10, 500, {
	Fill(4231, "Cured Light Hide", 2),
	Fill(2996, "Bolt of Linen Cloth", 20),
})
AddCrate("Apprentice Ingots", "Apprentice", 1, 10, 10, 500, {
	Fill(2840, "Copper Bar", 20),
	Fill(3576, "Tin Bar", 20),
	Fill(2841, "Bronze Bar", 10),
})
AddCrate("Apprentice Parts", "Apprentice", 1, 10, 10, 500, {
	Fill(4359, "Handful of Copper Bolts", 16),
	Fill(4361, "Copper Tube", 16),
	Fill(4363, "Copper Modulator", 4),
})

AddCrate("Journeyman Textiles", "Journeyman", 2, 10, 10, 500, {
	Fill(2592, "Wool Cloth", 40),
	Fill(4306, "Silk Cloth", 40),
	Fill(2319, "Medium Leather", 20),
})
AddCrate("Journeyman Ore", "Journeyman", 2, 10, 10, 500, {
	Fill(2775, "Silver Ore", 10),
	Fill(2772, "Iron Ore", 20),
})
AddCrate("Journeyman Herbs", "Journeyman", 2, 10, 10, 500, {
	Fill(3820, "Stranglekelp", 10),
	Fill(2453, "Bruiseweed", 10),
	Fill(3355, "Wild Steelbloom", 10),
	Fill(3369, "Grave Moss", 10),
	Fill(3356, "Kingsblood", 10),
})
AddCrate("Journeyman Curiosities", "Journeyman", 2, 10, 10, 500, {
	Fill(11083, "Soul Dust", 20),
	Fill(11082, "Greater Astral Essence", 4),
	Fill(11138, "Small Glowing Shard", 6),
	Fill(11139, "Large Glowing Shard", 2),
})
AddCrate("Journeyman Fabrics", "Journeyman", 2, 10, 20, 1000, {
	Fill(2997, "Bolt of Woolen Cloth", 6),
	Fill(4305, "Bolt of Silk Cloth", 10),
	Fill(4233, "Cured Medium Hide", 2),
})
AddCrate("Journeyman Ingots", "Journeyman", 2, 10, 20, 1000, {
	Fill(2842, "Silver Bar", 10),
	Fill(3575, "Iron Bar", 20),
})
AddCrate("Journeyman Parts", "Journeyman", 2, 10, 20, 1000, {
	Fill(4371, "Bronze Tube", 8),
	Fill(4375, "Whirring Bronze Gizmo", 7),
	Fill(4382, "Bronze Framework", 4),
	Fill(10558, "Gold Power Core", 45),
})

AddCrate("Expert Textiles", "Expert", 3, 20, 15, 750, {
	Fill(4338, "Mageweave Cloth", 40),
	Fill(4234, "Heavy Leather", 20),
})
AddCrate("Expert Ore", "Expert", 3, 20, 15, 750, {
	Fill(2776, "Gold Ore", 10),
	Fill(3858, "Mithril Ore", 20),
})
AddCrate("Earthly Expert Herbs", "Expert", 3, 20, 15, 750, {
	Fill(3357, "Liferoot", 20),
	Fill(3818, "Fadeleaf", 10),
	Fill(3821, "Goldthorn", 10),
	Fill(3358, "Khadgar's Whisker", 10),
})
AddCrate("Flowering Expert Herbs", "Expert", 3, 20, 15, 750, {
	Fill(3819, "Wintersbite", 10),
	Fill(4625, "Firebloom", 10),
	Fill(8831, "Purple Lotus", 20),
	Fill(8836, "Arthas' Tears", 10),
})
AddCrate("Expert Curiosities", "Expert", 3, 20, 15, 750, {
	Fill(11137, "Vision Dust", 20),
	Fill(11135, "Greater Mystic Essence", 4),
	Fill(11177, "Small Radiant Shard", 6),
	Fill(11178, "Large Radiant Shard", 2),
})
AddCrate("Expert Fabrics", "Expert", 3, 20, 30, 1500, {
	Fill(4339, "Bolt of Mageweave", 8),
	Fill(4236, "Cured Heavy Hide", 2),
})
AddCrate("Expert Ingots", "Expert", 3, 20, 30, 1500, {
	Fill(3860, "Mithril Bar", 20),
	Fill(3859, "Steel Bar", 15),
	Fill(3577, "Gold Bar", 10),
})
AddCrate("Expert Parts", "Expert", 3, 20, 30, 1500, {
	Fill(4387, "Iron Strut", 8),
	Fill(10559, "Mithril Tube", 5),
	Fill(10560, "Unstable Trigger", 12),
	Fill(10561, "Mithril Casing", 5),
})

AddCrate("Artisan Textiles", "Artisan", 4, 35, 20, nil, {
	Fill(14047, "Runecloth", 40),
	Fill(4304, "Thick Leather", 20),
	Fill(8170, "Rugged Leather", 20),
})
AddCrate("Artisan Ore", "Artisan", 4, 35, 20, nil, {
	Fill(7911, "Truesilver Ore", 10),
	Fill(10620, "Thorium Ore", 20),
	Fill(11370, "Dark Iron Ore", 20),
})
AddCrate("Earthly Artisan Herbs", "Artisan", 4, 35, 20, nil, {
	Fill(13464, "Golden Sansam", 10),
	Fill(8838, "Sungrass", 20),
	Fill(8839, "Blindweed", 10),
	Fill(8845, "Ghost Mushroom", 10),
	Fill(8846, "Gromsblood", 10),
})
AddCrate("Flowering Artisan Herbs", "Artisan", 4, 35, 20, nil, {
	Fill(13463, "Dreamfoil", 20),
	Fill(13465, "Mountain Silversage", 20),
	Fill(13466, "Plaguebloom", 20),
	Fill(13467, "Icecap", 20),
})
AddCrate("Artisan Curiosities", "Artisan", 4, 35, 20, nil, {
	Fill(11176, "Dream Dust", 20),
	Fill(11175, "Greater Nether Essence", 4),
	Fill(14343, "Small Brilliant Shard", 6),
	Fill(14344, "Large Brilliant Shard", 2),
})
AddCrate("Artisan Fabrics", "Artisan", 4, 35, 40, nil, {
	Fill(14048, "Bolt of Runecloth", 8),
	Fill(8172, "Cured Thick Hide", 2),
})
AddCrate("Artisan Ingots", "Artisan", 4, 35, 40, nil, {
	Fill(11371, "Dark Iron Bar", 2),
	Fill(6037, "Truesilver Bar", 10),
	Fill(12359, "Thorium Bar", 20),
})
AddCrate("Artisan Parts", "Artisan", 4, 35, 40, nil, {
	Fill(15994, "Thorium Widget", 5),
	Fill(18631, "Truesilver Transformer", 5),
	Fill(16000, "Thorium Tube", 2),
})

local function Reputation(profession, favor)
	if profession == "Alchemy" or profession == "Enchanting" then
		if favor <= 45 then
			return nil
		end
		if favor <= 120 then
			return "Friendly"
		end
		return "Honored"
	end
	if profession == "Engineering" then
		if favor <= 45 then
			return nil
		end
		if favor <= 180 then
			return "Friendly"
		end
		return "Honored"
	end
	if favor <= 45 then
		return nil
	end
	if favor <= 60 then
		return "Friendly"
	end
	return "Honored"
end

local function RepOrder(reputation)
	if reputation == "Honored" then
		return 2
	end
	if reputation == "Friendly" then
		return 1
	end
	return 0
end

local function AddRecipes(profession, rows)
	for i = 1, #rows do
		local row = rows[i]
		local reputation = Reputation(profession, row[3])
		recipes[#recipes + 1] = {
			profession = profession,
			name = row[1],
			skill = row[2],
			favor = row[3],
			itemID = row[4],
			reputation = reputation,
			repOrder = RepOrder(reputation),
		}
	end
end

AddRecipes("Alchemy", {
	{ "Elixir of Lesser Spirit", 65, 45, 250381 },
	{ "Lesser Mageblood Elixir", 75, 45, 250376 },
	{ "Elixir of Lesser Intellect", 95, 45, 250388 },
	{ "Lesser Cleric's Elixir", 95, 45, 250367 },
	{ "Lesser Arcane Elixir", 120, 45, 250378 },
	{ "Mender's Potion", 130, 45, 250990 },
	{ "Spellblasting Potion", 135, 45, 250978 },
	{ "Frenzy Potion", 140, 45, 250984 },
	{ "Elixir of Greater Spirit", 165, 120, 250383 },
	{ "Greater Mageblood Elixir", 175, 120, 250377 },
	{ "Disorienting Smog Potion", 180, 120 },
	{ "Greater Cleric's Elixir", 195, 120, 250369 },
	{ "Elixir of Greater Fortitude", 200, 120, 250371 },
	{ "Dragonfire Potion", 245, 120, 250997 },
	{ "Elixir of the Phalanx", 250, 180, 250365 },
	{ "Caustic Smog Potion", 265, 180, 250995 },
	{ "Elixir of Cunning", 275, 180, 250364 },
	{ "Elixir of Ferocity", 275, 180, 250386 },
	{ "Elixir of Sages", 275, 180, 250374 },
	{ "Elixir of the Whale", 275, 180, 250384 },
	{ "Potion of Venomous Blood", 275, 180, 250994 },
	{ "Elixir of the Owl", 280, 180, 250373 },
	{ "Major Mender's Potion", 280, 180, 250993 },
	{ "Potion of Elemental Purging", 280, 180, 250998 },
	{ "Elixir of Nature Power", 285, 180, 250379 },
	{ "Elixir of Wicked Regeneration", 285, 180, 250372 },
	{ "Major Spellblasting Potion", 285, 180, 250981 },
	{ "Major Frenzy Potion", 290, 240, 250987 },
	{ "Elixir of the Grizzly", 300, 240, 250387 },
})

AddRecipes("Blacksmithing", {
	{ "Acolyte's Chain Belt", 45, 30, 251368 },
	{ "Crusader's Chain Belt", 45, 30, 251369 },
	{ "Guard's Chain Belt", 45, 30, 251366 },
	{ "Protector's Chain Belt", 45, 30, 251367 },
	{ "Veteran's Chain Belt", 45, 30, 251365 },
	{ "Acolyte's Gloves", 80, 30, 251363 },
	{ "Crusader's Gloves", 80, 30, 251364 },
	{ "Guard's Gloves", 80, 30, 251361 },
	{ "Protector's Gloves", 80, 30, 251362 },
	{ "Veteran's Gloves", 80, 30, 251360 },
	{ "Acolyte's Boots", 85, 30, 251358 },
	{ "Crusader's Boots", 85, 30, 251359 },
	{ "Guard's Boots", 85, 30, 251356 },
	{ "Protector's Boots", 85, 30, 251357 },
	{ "Veteran's Boots", 85, 30, 251355 },
	{ "Acolyte's Silvered Chain Helm", 95, 30, 251383 },
	{ "Crusader's Silvered Chain Helm", 95, 30, 251384 },
	{ "Guard's Silvered Chain Helm", 95, 30, 251381 },
	{ "Protector's Silvered Chain Helm", 95, 30, 251382 },
	{ "Veteran's Silvered Chain Helm", 95, 30, 251380 },
	{ "Acolyte's Silvered Chain Shirt", 110, 30, 251373 },
	{ "Crusader's Silvered Chain Shirt", 110, 30, 251374 },
	{ "Guard's Silvered Chain Shirt", 110, 30, 251371 },
	{ "Protector's Silvered Chain Shirt", 110, 30, 251372 },
	{ "Veteran's Silvered Chain Shirt", 110, 30, 251370 },
	{ "Acolyte's Silvered Chain Leggings", 125, 30, 251378 },
	{ "Crusader's Silvered Chain Leggings", 125, 30, 251379 },
	{ "Guard's Silvered Chain Leggings", 125, 30, 251376 },
	{ "Protector's Silvered Chain Leggings", 125, 30, 251377 },
	{ "Veteran's Silvered Chain Leggings", 125, 30, 251375 },
	{ "Justicar's Gauntlet", 175, 60, 251422 },
	{ "Officer's Gauntlet", 175, 60, 251418 },
	{ "Prefect's Gauntlet", 175, 60, 251421 },
	{ "Sentinel's Gauntlet", 175, 60, 251419 },
	{ "Warder's Gauntlet", 175, 60, 251420 },
	{ "Justicar's Pauldrons", 210, 60, 251432 },
	{ "Officer's Pauldrons", 210, 60, 251428 },
	{ "Prefect's Pauldrons", 210, 60, 251431 },
	{ "Sentinel's Pauldrons", 210, 60, 251429 },
	{ "Warder's Pauldrons", 210, 60, 251430 },
	{ "Justicar's Wristguards", 225, 90, 251437 },
	{ "Officer's Wristguard", 225, 90, 251433 },
	{ "Prefect's Wristguard", 225, 90, 251436 },
	{ "Sentinel's Wristguard", 225, 90, 251434 },
	{ "Warder's Wristguard", 225, 90, 251435 },
	{ "Justicar's Sabatons", 240, 90, 251417 },
	{ "Officer's Sabatons", 240, 90, 251413 },
	{ "Prefect's Sabatons", 240, 90, 251416 },
	{ "Sentinel's Sabatons", 240, 90, 251414 },
	{ "Warder's Sabatons", 240, 90, 251415 },
	{ "Justicar's Waistguard", 250, 90, 251427 },
	{ "Officer's Waistguard", 250, 90, 251423 },
	{ "Prefect's Waistguard", 250, 90, 251426 },
	{ "Sentinel's Waistguard", 250, 90, 251424 },
	{ "Thorium Cestus", 250, 90, 251466 },
	{ "Thorium Greatmace", 250, 90, 251465 },
	{ "Warder's Waistguard", 250, 90, 251425 },
	{ "Enriched Thorium Breastplate", 300, 120, 251447 },
	{ "Enriched Thorium Helm", 300, 120, 251449 },
	{ "Enriched Thorium Leggings", 300, 120, 251448 },
	{ "Legionite Glaive", 300, 120, 251471 },
})

AddRecipes("Cooking", {
	{ "Venomous Smoothie", 25, 30, 249885 },
	{ "Slimy Smoothie", 100, 30, 249886 },
	{ "Mrrggl Smrrthle", 125, 30, 249887 },
	{ "Calcified Smoothie", 180, 60, 249888 },
	{ "Spicy Smoothie", 200, 60, 249889 },
	{ "Wicked Smoothie", 250, 90, 249890 },
})

AddRecipes("Enchanting", {
	{ "Mystic Mushroom", 130, 45, 249476 },
	{ "Polished Driftwood Icon", 130, 45, 249478 },
	{ "Tenets of the Silver Hand", 130, 45, 249477 },
	{ "Enchant Weapon - Insight", 140, 45, 249479 },
	{ "Enchant Weapon - Recovery", 140, 45, 249480 },
	{ "Enchant Weapon - Revelation", 140, 45, 249481 },
	{ "Glimmering Staff", 140, 45, 249482 },
	{ "Orb of Mystic Insight", 140, 45, 249484 },
	{ "Orb of Souls", 140, 45, 249485 },
	{ "Soulstaff", 140, 45, 249483 },
	{ "Enchant Necklace - Agility", 210, 120, 249504 },
	{ "Enchant Necklace - Deflection", 210, 120, 249505 },
	{ "Enchant Necklace - Healing Power", 210, 120, 249503 },
	{ "Enchant Necklace - Spell Power", 210, 120, 249502 },
	{ "Enchant Necklace - Strength", 210, 120, 249496 },
	{ "Libram of Invocation", 210, 120, 249494 },
	{ "Talons of Wrath", 210, 120, 249493 },
	{ "Totem of Ancestral Protection", 210, 120, 249495 },
	{ "Dreamstaff", 220, 120, 249507 },
	{ "Enchant Chest - Absorption", 220, 120, 249510 },
	{ "Radiant Staff", 220, 120, 249506 },
	{ "Truesilver Conduit", 220, 120, 249508 },
	{ "Twisting Essence Jar", 220, 120, 249509 },
	{ "Brilliant Wand", 275, 180, 249537 },
	{ "Enchant 2H Weapon - Mighty Healing Power", 300, 240, 249526 },
	{ "Enchant 2H Weapon - Mighty Spell Power", 300, 240, 249525 },
	{ "Enchant 2H Weapon - Spellblasting", 300, 240, 274394 },
	{ "Enchant Bracer - Greater Spellpower", 300, 240, 274401 },
	{ "Enchant Bracer - Superior Deflection", 300, 240, 249539 },
	{ "Enchant Bracer - Superior Intellect", 300, 240, 249538 },
	{ "Enchant Cloak - Agility", 300, 240, 274399 },
	{ "Enchant Gloves - Arcane Power", 300, 240, 249534 },
	{ "Enchant Gloves - Holy Power", 300, 240, 249536 },
	{ "Enchant Gloves - Natural Power", 300, 240, 249535 },
	{ "Enchant Gloves - Superior Strength", 300, 240, 274398 },
	{ "Enchant Off Hand - Wisdom", 300, 240, 274393 },
	{ "Idol of the Dream", 300, 240, 249529 },
	{ "Libram of Holy Alacrity", 300, 240, 249530 },
	{ "Totem of Thunder", 300, 240, 249532 },
})

AddRecipes("Engineering", {
	{ "SAF-T Dynamite", 25, 45, 264202 },
	{ "SAF-T Tabs", 25, 45, 264201 },
	{ "SAF-T Copper Bomb", 55, 45, 264203 },
	{ "Satchel of Copper Bombs", 85, 45, 285285 },
	{ "EZ-Thro Wrap", 100, 45, 264204 },
	{ "EZ-Thro Copper Bomb XL", 130, 45, 264205 },
	{ "No Slip SAF-T Padding", 145, 45, 264206 },
	{ "Satchel of Bronze Bombs", 165, 180, 285286 },
	{ "Clanking Cord", 175, 180, 280323 },
	{ "Gizmo Girdle", 175, 180, 280322 },
	{ "SAF-T Bell", 175, 180, 264209 },
	{ "Whimsical Waistwrap", 175, 180, 280321 },
	{ "EZ-Thro Fireproof Fuse", 190, 180, 264211 },
	{ "Bent Goggles", 200, 180, 280326 },
	{ "Dented Goggles", 200, 180, 280328 },
	{ "Floppy Goggles", 200, 180, 280325 },
	{ "Stuckbutton Goggles", 200, 180, 280327 },
	{ "Compact Critter Carrier", 225, 270, 264217 },
	{ "Emergency Field Cloak", 225, 270, 264216 },
	{ "Satchel of Iron Bombs", 230, 270, 285287 },
	{ "SAF-T Disposable Parachute", 250, 270, 264220 },
	{ "Satchel of Dark Iron Bombs", 285, 270, 285288 },
	{ "Gnomish Poultryizer", 300, 360, 264234 },
	{ "Stealthman 52", 300, 360, 264237 },
	{ "Ultralight Goblin Glider", 300, 360, 264235 },
	{ "Ultrasafe Rechargeable Battery", 300, 360, 264232 },
})

AddRecipes("Leatherworking", {
	{ "Brawler's Leather Belt", 60, 30, 252765 },
	{ "Defender's Leather Belt", 60, 30, 252767 },
	{ "Stormrider's Leather Belt", 60, 30, 252769 },
	{ "Totemic Leather Belt", 60, 30, 252768 },
	{ "Trapper's Leather Belt", 60, 30, 252766 },
	{ "Wisdom's Leather Belt", 60, 30, 252770 },
	{ "Brawler's Leather Boots", 70, 30, 252786 },
	{ "Defender's Leather Boots", 70, 30, 252788 },
	{ "Stormrider's Leather Boots", 70, 30, 252790 },
	{ "Totemic Leather Boots", 70, 30, 252789 },
	{ "Trapper's Leather Boots", 70, 30, 252787 },
	{ "Wisdom's Leather Boots", 70, 30, 252791 },
	{ "Brawler's Leather Tunic", 80, 30, 252805 },
	{ "Defender's Leather Tunic", 80, 30, 252807 },
	{ "Stormrider's Leather Tunic", 80, 30, 252809 },
	{ "Totemic Leather Tunic", 80, 30, 252808 },
	{ "Trapper's Leather Tunic", 80, 30, 252806 },
	{ "Wisdom's Leather Tunic", 80, 30, 252810 },
	{ "Brawler's Leather Gloves", 90, 30, 252777 },
	{ "Defender's Leather Gloves", 90, 30, 252779 },
	{ "Stormrider's Leather Gloves", 90, 30, 252781 },
	{ "Totemic Leather Gloves", 90, 30, 252780 },
	{ "Trapper's Leather Gloves", 90, 30, 252778 },
	{ "Wisdom's Leather Gloves", 90, 30, 252782 },
	{ "Brawler's Leather Legguards", 100, 30, 252820 },
	{ "Defender's Leather Kilt", 100, 30, 252822 },
	{ "Stormrider's Leather Kilt", 100, 30, 252824 },
	{ "Totemic Leather Leggings", 100, 30, 252823 },
	{ "Trapper's Leather Legguards", 100, 30, 252821 },
	{ "Wisdom's Leather Leggings", 100, 30, 252825 },
	{ "Brawler's Leather Hood", 110, 30, 252798 },
	{ "Defender's Leather Hood", 110, 30, 252800 },
	{ "Stormrider's Leather Hood", 110, 30, 252802 },
	{ "Totemic Leather Hood", 110, 30, 252801 },
	{ "Trapper's Leather Hood", 110, 30, 252799 },
	{ "Wisdom's Leather Hood", 110, 30, 252803 },
	{ "Skirmisher's Leather Gloves", 175, 60, 252840 },
	{ "Forceful Thick Armor Kit", 185, 60, 252834 },
	{ "Mender's Leather Gloves", 200, 60, 252842 },
	{ "Prowler's Leather Gloves", 200, 60, 252836 },
	{ "Skulker's Leather Gloves", 200, 60, 252837 },
	{ "Skycaller's Leather Gloves", 200, 60, 252841 },
	{ "Stalker's Leather Gloves", 200, 60, 252838 },
	{ "Warden's Leather Gloves", 200, 60, 252839 },
	{ "Mender's Leather Shoulders", 210, 60, 252852 },
	{ "Mender's Mail Shoulders", 210, 60, 252903 },
	{ "Prowler's Leather Shoulders", 210, 60, 252848 },
	{ "Skirmisher's Mail Shoulders", 210, 60, 252902 },
	{ "Skulker's Leather Shoulder", 210, 60, 252849 },
	{ "Skycaller's Leather Shoulders", 210, 60, 252851 },
	{ "Skycaller's Mail Shoulders", 210, 60, 252901 },
	{ "Stalker's Mail Shoulders", 210, 60, 252900 },
	{ "Warden's Leather Shoulders", 210, 60, 252850 },
	{ "Mender's Leather Bracers", 220, 90, 252857 },
	{ "Mender's Mail Bracers", 220, 90, 252907 },
	{ "Prowler's Leather Bracers", 220, 90, 252853 },
	{ "Skirmisher's Mail Bracers", 220, 90, 252906 },
	{ "Skulker's Leather Bracers", 220, 90, 252854 },
	{ "Skycaller's Leather Bracers", 220, 90, 252856 },
	{ "Skycaller's Mail Bracers", 220, 90, 252905 },
	{ "Stalker's Mail Bracers", 220, 90, 252904 },
	{ "Warden's Leather Bracers", 220, 90, 252855 },
	{ "Mender's Leather Waistguard", 225, 90, 252876 },
	{ "Mender's Mail Belt", 225, 90, 252925 },
	{ "Prowler's Leather Waistguard", 225, 90, 252872 },
	{ "Skirmisher's Mail Belt", 225, 90, 252924 },
	{ "Skulker's Leather Waistguard", 225, 90, 252873 },
	{ "Skycaller's Leather Waistguard", 225, 90, 252875 },
	{ "Skycaller's Mail Belt", 225, 90, 252923 },
	{ "Stalker's Mail Belt", 225, 90, 252922 },
	{ "Warden's Leather Waistguard", 225, 90, 252874 },
	{ "Mender's Leather Boots", 235, 90, 252864 },
	{ "Mender's Mail Sabatons", 235, 90, 252913 },
	{ "Mystic Rugged Armor Kit", 235, 90, 252941 },
	{ "Prowler's Leather Boots", 235, 90, 252860 },
	{ "Skirmisher's Mail Sabatons", 235, 90, 252912 },
	{ "Skulker's Leather Boots", 235, 90, 252861 },
	{ "Skycaller's Leather Boots", 235, 90, 252863 },
	{ "Skycaller's Mail Sabatons", 235, 90, 252911 },
	{ "Stalker's Mail Sabatons", 235, 90, 252910 },
	{ "Warden's Leather Boots", 235, 90, 252862 },
})

AddRecipes("Tailoring", {
	{ "Flame Boots", 60, 30, 253894 },
	{ "Pearly Boots", 60, 30, 253898 },
	{ "Pristine Boots", 60, 30, 253890 },
	{ "Shadow Boots", 60, 30, 253896 },
	{ "Shining Boots", 60, 30, 253900 },
	{ "Silky Boots", 60, 30, 253892 },
	{ "Flame Gloves", 75, 30, 253918 },
	{ "Pearly Gloves", 75, 30, 253922 },
	{ "Pristine Gloves", 75, 30, 253914 },
	{ "Shadow Gloves", 75, 30, 253920 },
	{ "Shining Gloves", 75, 30, 253924 },
	{ "Silky Gloves", 75, 30, 253916 },
	{ "Flame Sash", 85, 30, 253930 },
	{ "Pearly Sash", 85, 30, 253934 },
	{ "Pristine Sash", 85, 30, 253926 },
	{ "Shadow Sash", 85, 30, 253932 },
	{ "Shining Sash", 85, 30, 253936 },
	{ "Silky Sash", 85, 30, 253928 },
	{ "Flame Circlet", 100, 30, 253954 },
	{ "Pearly Circlet", 100, 30, 253958 },
	{ "Pristine Circlet", 100, 30, 253950 },
	{ "Shadow Circlet", 100, 30, 253956 },
	{ "Shining Circlet", 100, 30, 253960 },
	{ "Silky Circlet", 100, 30, 253952 },
	{ "Flame Gown", 110, 30, 253966 },
	{ "Pearly Gown", 110, 30, 253970 },
	{ "Pristine Gown", 110, 30, 253962 },
	{ "Shadow Gown", 110, 30, 253968 },
	{ "Shining Gown", 110, 30, 253972 },
	{ "Silky Gown", 110, 30, 253964 },
	{ "Flame Leggings", 125, 30, 253992 },
	{ "Pearly Leggings", 125, 30, 253996 },
	{ "Pristine Leggings", 125, 30, 253988 },
	{ "Shadow Leggings", 125, 30, 253994 },
	{ "Shining Leggings", 125, 30, 253998 },
	{ "Silky Leggings", 125, 30, 253990 },
	{ "Black Handwraps", 165, 60, 254028 },
	{ "Fiery Handwraps", 165, 60, 254026 },
	{ "Frothing Handwraps", 165, 60, 254024 },
	{ "Golden Handwraps", 165, 60, 254030 },
	{ "Radiant Handwraps", 165, 60, 254032 },
	{ "Mageweave Reagent Bag", 190, 60, 254036 },
	{ "Netherflame Shoulders", 195, 60, 254054 },
	{ "Netherfroth Shoulders", 195, 60, 254052 },
	{ "Nethergeld Shoulders", 195, 60, 254050 },
	{ "Netherlight Shoulders", 195, 60, 254060 },
	{ "Netherpearl Shoulders", 195, 60, 254056 },
	{ "Nethershine Shoulders", 195, 60, 254058 },
	{ "Netherflame Cuffs", 205, 60, 254066 },
	{ "Netherfroth Cuffs", 205, 60, 254064 },
	{ "Nethergeld Cuffs", 205, 60, 254062 },
	{ "Netherlight Cuffs", 205, 60, 254072 },
	{ "Netherpearl Cuffs", 205, 60, 254068 },
	{ "Nethershine Cuffs", 205, 60, 254070 },
	{ "Black Waistcord", 215, 60, 254088 },
	{ "Fiery Waistcord", 215, 60, 254086 },
	{ "Frothing Waistcord", 215, 60, 254084 },
	{ "Gilded Waistcord", 215, 60, 254082 },
	{ "Golden Waistcord", 215, 60, 254090 },
	{ "Radiant Waistcord", 215, 60, 254092 },
	{ "Runecloth Reagent Bag", 215, 60, 254080 },
	{ "Black Sandals", 235, 90, 254114 },
	{ "Fiery Sandals", 235, 90, 254112 },
	{ "Frothing Sandals", 235, 90, 254110 },
	{ "Gilded Sandals", 235, 90, 254108 },
	{ "Golden Sandals", 235, 90, 254116 },
	{ "Radiant Sandals", 235, 90, 254118 },
})

local function BareName(name)
	if type(name) ~= "string" then
		return ""
	end
	local bare = name:gsub("^[Pp]attern:%s*", "")
	bare = bare:gsub("^[Pp]lans:%s*", "")
	bare = bare:gsub("^[Rr]ecipe:%s*", "")
	bare = bare:gsub("^[Ss]chematic:%s*", "")
	bare = bare:gsub("^[Ff]ormula:%s*", "")
	return bare
end

local function EnsureNames()
	if recipeNames then
		return
	end
	recipeNames = {}
	for i = 1, #recipes do
		recipeNames[recipes[i].name:lower()] = true
	end
end

function Commerce.IsRecipe(name)
	local bare = BareName(name)
	if bare == "" then
		return false
	end
	EnsureNames()
	return recipeNames[bare:lower()] and true or false
end

function Commerce.RecipesFor(professionName)
	local list = {}
	for i = 1, #recipes do
		if SkillMint.Util.SameProfession(recipes[i].profession, professionName) then
			list[#list + 1] = recipes[i]
		end
	end
	return list
end

local function CrateDB()
	return SkillMint.GetDB().crateItems
end

local function LinkName(link)
	if type(link) ~= "string" then
		return nil
	end
	return link:match("%[(.-)%]")
end

local function BagItem(bag, slot)
	if C_Container and C_Container.GetContainerItemInfo then
		local info = C_Container.GetContainerItemInfo(bag, slot)
		if type(info) == "table" then
			return info.itemID, info.stackCount or info.count or 1, info.hyperlink
		end
	end
	local itemID
	if C_Container and C_Container.GetContainerItemID then
		itemID = C_Container.GetContainerItemID(bag, slot)
	elseif GetContainerItemID then
		itemID = GetContainerItemID(bag, slot)
	end
	if not itemID then
		return nil
	end
	local count = 1
	local link
	if C_Container and C_Container.GetContainerItemLink then
		link = C_Container.GetContainerItemLink(bag, slot)
	elseif GetContainerItemLink then
		link = GetContainerItemLink(bag, slot)
	end
	if GetContainerItemInfo then
		local _, stack = GetContainerItemInfo(bag, slot)
		if type(stack) == "number" and stack > 0 then
			count = stack
		end
	end
	return itemID, count, link
end

local function RememberBags()
	local wanted = {}
	for i = 1, #crates do
		wanted[crates[i].name:lower()] = crates[i].name
	end
	local counts = {}
	local saved = CrateDB()
	local slotsOf = (C_Container and C_Container.GetContainerNumSlots) or GetContainerNumSlots
	if not slotsOf then
		return counts
	end
	for bag = 0, 4 do
		local slots = slotsOf(bag) or 0
		for slot = 1, slots do
			local itemID, count, link = BagItem(bag, slot)
			local name = LinkName(link)
			if itemID and not name and SkillMint.Recipes and SkillMint.Recipes.GetItemName then
				name = SkillMint.Recipes.GetItemName(itemID)
			end
			if name and wanted[name:lower()] then
				local key = name:lower()
				counts[key] = (counts[key] or 0) + (count or 1)
				saved[key] = itemID
			end
		end
	end
	return counts
end

local function BagCount(itemID)
	if SkillMint.Recipes and SkillMint.Recipes.GetBagCount then
		return SkillMint.Recipes.GetBagCount(itemID) or 0
	end
	return 0
end

local function PriceFill(fill)
	local prices = SkillMint.Prices
	local cost
	local quote
	local vendor
	if prices and fill.itemID then
		-- nil when the recorded listings cannot cover the whole quantity.
		cost = prices.GetAuctionCost(fill.itemID, fill.quantity)
		quote = prices.GetQuote(fill.itemID)
		local unit = prices.GetVendorBuyPrice(fill.itemID)
		if unit and unit > 0 then
			vendor = math.floor((unit * fill.quantity) + 0.5)
		end
	end
	return {
		itemID = fill.itemID,
		name = fill.name,
		quantity = fill.quantity,
		cost = cost,
		vendor = vendor,
		bag = BagCount(fill.itemID),
		quote = quote,
		short = not cost and quote and quote.price and true or false,
	}
end

local function Evaluate(crate, bagCounts)
	local saved = CrateDB()
	local key = crate.name:lower()
	local options = {}
	local cheapest
	local hasMaterials = false
	for i = 1, #crate.fills do
		local priced = PriceFill(crate.fills[i])
		if priced.bag >= priced.quantity then
			hasMaterials = true
			priced.inBags = true
		end
		if priced.cost and (not cheapest or priced.cost < cheapest.cost) then
			cheapest = priced
		end
		options[#options + 1] = priced
	end
	if cheapest then
		cheapest.cheapest = true
	end
	local cratePrice
	local crateNone = false
	local itemID = saved[key]
	if itemID and SkillMint.Prices then
		cratePrice = SkillMint.Prices.GetAuctionCost(itemID, 1)
		if not cratePrice then
			crateNone = SkillMint.Prices.GetQuote(itemID).none or false
		end
	end
	local totalCost
	local rate
	if cratePrice and cheapest then
		totalCost = cratePrice + cheapest.cost
		if crate.favor and crate.favor > 0 then
			rate = totalCost / crate.favor
		end
	end
	return {
		name = crate.name,
		short = crate.short,
		rank = crate.rank,
		rankKey = crate.rankKey,
		rankOrder = crate.rankOrder,
		level = crate.level,
		favor = crate.favor,
		silver = crate.silver,
		itemID = itemID,
		hasCrate = (bagCounts[key] or 0) > 0,
		hasMaterials = hasMaterials,
		fills = options,
		fillCost = cheapest and cheapest.cost or nil,
		fillName = cheapest and cheapest.name or nil,
		fillQty = cheapest and cheapest.quantity or nil,
		fillItemID = cheapest and cheapest.itemID or nil,
		fillInBags = cheapest and cheapest.inBags or false,
		cratePrice = cratePrice,
		crateNone = crateNone,
		totalCost = totalCost,
		goldPerFavor = rate,
	}
end

function Commerce.Lookup(name)
	if type(name) ~= "string" or name == "" then
		return nil
	end
	local key = name:lower()
	for i = 1, #crates do
		if crates[i].name:lower() == key then
			return Evaluate(crates[i], RememberBags())
		end
	end
	return nil
end

function Commerce.CrateRows()
	local bagCounts = RememberBags()
	local rows = {}
	for i = 1, #crates do
		rows[#rows + 1] = Evaluate(crates[i], bagCounts)
	end
	return rows
end

function Commerce.RememberCrate(name, itemID)
	if type(name) ~= "string" or name == "" or type(itemID) ~= "number" or itemID <= 0 then
		return
	end
	CrateDB()[name:lower()] = itemID
	if C_Item and C_Item.RequestLoadItemDataByID then
		C_Item.RequestLoadItemDataByID(itemID)
	end
end

function Commerce.ScanEntries()
	local entries = {}
	local seen = {}
	-- Fill materials are bought in quantity, so they need price depth.
	for i = 1, #crates do
		local fills = crates[i].fills
		for f = 1, #fills do
			local itemID = fills[f].itemID
			if itemID and not seen[itemID] then
				seen[itemID] = true
				entries[#entries + 1] = { itemID = itemID, depth = true }
			end
		end
	end
	local saved = CrateDB()
	for i = 1, #crates do
		local name = crates[i].name
		local itemID = saved[name:lower()]
		if type(itemID) == "number" and itemID > 0 then
			if not seen[itemID] then
				seen[itemID] = true
				entries[#entries + 1] = { itemID = itemID }
			end
		else
			entries[#entries + 1] = {
				name = name,
				query = name,
				crate = true,
			}
		end
	end
	return entries
end
