local _, SkillMint = ...

local Recipes = {}
SkillMint.Recipes = Recipes

local schematicByID = {}
local cacheKey

local function EnumValue(enumName, field, fallback)
	local enumTable = Enum and Enum[enumName]
	if enumTable and enumTable[field] ~= nil then
		return enumTable[field]
	end
	return fallback
end

local OPTIMAL = EnumValue("TradeskillRelativeDifficulty", "Optimal", 0)
local MEDIUM = EnumValue("TradeskillRelativeDifficulty", "Medium", 1)
local EASY = EnumValue("TradeskillRelativeDifficulty", "Easy", 2)
local TRIVIAL = EnumValue("TradeskillRelativeDifficulty", "Trivial", 3)
local ENCHANT = EnumValue("TradeskillRecipeType", "Enchant", 3)

local DIFFICULTY = {
	[OPTIMAL] = { chance = 1, approx = false, grey = false, label = "orange", color = "ffff7f3f" },
	[MEDIUM] = { chance = 0.75, approx = true, grey = false, label = "yellow", color = "ffffff00" },
	[EASY] = { chance = 0.25, approx = true, grey = false, label = "green", color = "ff40bf40" },
	[TRIVIAL] = { chance = 0, approx = false, grey = true, label = "grey", color = "ff9d9d9d" },
}

local function SkillPair(info)
	if type(info) ~= "table" then
		return nil, nil
	end
	local level = info.skillLevel or info.skillRank or info.rank
	local maxLevel = info.maxSkillLevel or info.maxSkillRank or info.maxRank
	if type(level) ~= "number" or level <= 0 then
		level = nil
	end
	if type(maxLevel) ~= "number" or maxLevel <= 0 then
		maxLevel = nil
	end
	return level, maxLevel
end

function Recipes.GetSkillLevel()
	local level
	local maxLevel
	if C_TradeSkillUI then
		level, maxLevel = SkillPair(C_TradeSkillUI.GetChildProfessionInfo and C_TradeSkillUI.GetChildProfessionInfo())
		if not level then
			level, maxLevel = SkillPair(C_TradeSkillUI.GetBaseProfessionInfo and C_TradeSkillUI.GetBaseProfessionInfo())
		end
	end
	if not level and GetTradeSkillLine then
		local _, rank, maxRank = GetTradeSkillLine()
		if type(rank) == "number" and rank > 0 then
			level = rank
			maxLevel = maxRank
		end
	end
	return level, maxLevel
end

function Recipes.GetProfessionName()
	local name
	if C_TradeSkillUI then
		local child = C_TradeSkillUI.GetChildProfessionInfo and C_TradeSkillUI.GetChildProfessionInfo()
		local base = C_TradeSkillUI.GetBaseProfessionInfo and C_TradeSkillUI.GetBaseProfessionInfo()
		if type(child) == "table" and child.professionName and child.professionName ~= "" then
			name = child.professionName
		elseif type(base) == "table" and base.professionName and base.professionName ~= "" then
			name = base.professionName
		end
	end
	if (not name or name == "") and GetTradeSkillLine then
		local tradeName = GetTradeSkillLine()
		if type(tradeName) == "string" and tradeName ~= "" and tradeName ~= "UNKNOWN" then
			name = tradeName
		end
	end
	return name
end

function Recipes.GetSkillUpChance(info)
	local entry = info and DIFFICULTY[info.relativeDifficulty]
	local chance, approx, isGrey, label, color
	if entry then
		chance = entry.chance
		approx = entry.approx
		isGrey = entry.grey
		label = entry.label
		color = entry.color
	else
		local skill = Recipes.GetSkillLevel()
		local greyAt = info and info.maxTrivialLevel
		if greyAt and skill and skill >= greyAt then
			chance, approx, isGrey, label, color = 0, false, true, "grey", "ff9d9d9d"
		elseif greyAt and skill and skill < greyAt then
			chance, approx, isGrey, label, color = 0.75, true, false, "yellow", "ffffff00"
		else
			approx, isGrey, label, color = false, false, "unknown", "ffffffff"
		end
	end
	if info and info.canSkillUp == false and isGrey then
		chance = 0
		approx = false
		label = "grey"
		color = "ff9d9d9d"
	end
	return chance, approx, isGrey, label, color
end

function Recipes.GetBagCount(itemID)
	if not itemID then
		return 0
	end
	if C_Item and C_Item.GetItemCount then
		return C_Item.GetItemCount(itemID, false, false, false, false) or 0
	end
	if GetItemCount then
		return GetItemCount(itemID, false) or 0
	end
	return 0
end

function Recipes.IsReady()
	return C_TradeSkillUI and C_TradeSkillUI.IsTradeSkillReady and C_TradeSkillUI.IsTradeSkillReady() and true or false
end

local function ItemName(itemID)
	if not itemID then
		return nil
	end
	if C_Item and C_Item.GetItemNameByID then
		local name = C_Item.GetItemNameByID(itemID)
		if name then
			return name
		end
	end
	if C_Item and C_Item.GetItemInfo then
		local info = C_Item.GetItemInfo(itemID)
		if type(info) == "table" and info.itemName then
			return info.itemName
		end
	end
	if GetItemInfo then
		local name = GetItemInfo(itemID)
		if name then
			return name
		end
	end
	if C_Item and C_Item.RequestLoadItemDataByID then
		C_Item.RequestLoadItemDataByID(itemID)
	end
	return nil
end

local function ItemIDFromLink(link)
	if type(link) ~= "string" then
		return nil
	end
	if C_Item and C_Item.GetItemInfoInstant then
		local itemID = C_Item.GetItemInfoInstant(link)
		if type(itemID) == "number" then
			return itemID
		end
	end
	return tonumber(link:match("item:(%d+)"))
end

local function ProfessionKey()
	if not C_TradeSkillUI then
		return 0
	end
	local child = C_TradeSkillUI.GetChildProfessionInfo and C_TradeSkillUI.GetChildProfessionInfo()
	if type(child) == "table" and (child.professionID or child.profession) then
		return child.professionID or child.profession
	end
	local base = C_TradeSkillUI.GetBaseProfessionInfo and C_TradeSkillUI.GetBaseProfessionInfo()
	if type(base) == "table" then
		return base.professionID or base.profession or 0
	end
	return 0
end

function Recipes.GetProfessionLabel()
	if not Recipes.IsReady() then
		return nil
	end
	local name = Recipes.GetProfessionName() or "Profession"
	local level, maxLevel = Recipes.GetSkillLevel()
	if level and maxLevel then
		return string.format("%s %d/%d", name, level, maxLevel)
	end
	if level then
		return string.format("%s %d", name, level)
	end
	return name
end

local function IsBasicSlot(slot)
	if type(slot) ~= "table" then
		return false
	end
	if slot.required == false or slot.hiddenInCraftingForm then
		return false
	end
	local basic = Enum and Enum.CraftingReagentType and Enum.CraftingReagentType.Basic
	if slot.reagentType ~= nil and basic ~= nil and slot.reagentType ~= basic then
		return false
	end
	return (slot.quantityRequired or 0) > 0
end

local function ReadSchematic(recipeID, info)
	local cached = schematicByID[recipeID]
	if cached then
		return cached
	end
	local ok, schematic = pcall(C_TradeSkillUI.GetRecipeSchematic, recipeID, false)
	if not ok or type(schematic) ~= "table" then
		return {
			schematicFailed = true,
			reagents = {},
			isEnchant = info.isEnchantingRecipe and true or false,
		}
	end

	local isEnchant = info.isEnchantingRecipe and true or false
	if schematic.recipeType == ENCHANT then
		isEnchant = true
	end

	local quantityMin = schematic.quantityMin or 0
	local quantityMax = schematic.quantityMax or quantityMin
	if not isEnchant and quantityMin <= 0 and quantityMax <= 0 then
		quantityMin = 1
		quantityMax = 1
	end
	local outputAveraged = quantityMin ~= quantityMax
	local outputCount = quantityMin
	if outputAveraged then
		outputCount = (quantityMin + quantityMax) / 2
	end

	local totals = {}
	local order = {}
	local blocked = false
	for _, slot in ipairs(schematic.reagentSlotSchematics or {}) do
		if IsBasicSlot(slot) then
			local reagent = slot.reagents and slot.reagents[1]
			local itemID = reagent and reagent.itemID
			if itemID then
				if not totals[itemID] then
					order[#order + 1] = itemID
					totals[itemID] = 0
				end
				totals[itemID] = totals[itemID] + (slot.quantityRequired or 1)
			else
				blocked = true
			end
		end
	end

	local reagents = {}
	for _, itemID in ipairs(order) do
		reagents[#reagents + 1] = {
			itemID = itemID,
			quantityRequired = totals[itemID],
		}
	end

	local outputItemID = schematic.outputItemID
	if not outputItemID then
		outputItemID = ItemIDFromLink(info.hyperlink)
	end

	cached = {
		outputItemID = outputItemID,
		quantityMin = quantityMin,
		quantityMax = quantityMax,
		outputCount = outputCount,
		outputAveraged = outputAveraged,
		isEnchant = isEnchant,
		reagents = reagents,
		blocked = blocked,
	}
	schematicByID[recipeID] = cached
	return cached
end

function Recipes.GetLearned()
	if not Recipes.IsReady() or not C_TradeSkillUI.GetAllRecipeIDs or not C_TradeSkillUI.GetRecipeInfo then
		return {}
	end
	local key = ProfessionKey()
	if key ~= cacheKey then
		schematicByID = {}
		cacheKey = key
	end

	local ids = C_TradeSkillUI.GetAllRecipeIDs()
	if type(ids) ~= "table" then
		return {}
	end

	local seen = {}
	local recipes = {}
	for _, recipeID in ipairs(ids) do
		if recipeID and not seen[recipeID] then
			seen[recipeID] = true
			local info = C_TradeSkillUI.GetRecipeInfo(recipeID)
			if type(info) == "table" and info.learned ~= false and not info.isDummyRecipe and not info.isGatheringRecipe and not info.isRecraft then
				local chance, approx, isGrey, label, color = Recipes.GetSkillUpChance(info)
				local static = ReadSchematic(recipeID, info)
				local reagents = {}
				local shortages = {}
				local craftable = not static.blocked and not static.schematicFailed
				for _, reagent in ipairs(static.reagents or {}) do
					local bagCount = Recipes.GetBagCount(reagent.itemID)
					local name = ItemName(reagent.itemID)
					local copy = {
						itemID = reagent.itemID,
						name = name,
						quantityRequired = reagent.quantityRequired,
						bagCount = bagCount,
					}
					reagents[#reagents + 1] = copy
					if bagCount < reagent.quantityRequired then
						craftable = false
						shortages[#shortages + 1] = {
							itemID = reagent.itemID,
							name = name,
							have = bagCount,
							need = reagent.quantityRequired,
						}
					end
				end
				if static.outputItemID then
					ItemName(static.outputItemID)
				end
				local name = info.name or ("Recipe " .. recipeID)
				recipes[#recipes + 1] = {
					recipeID = recipeID,
					name = name,
					coloredName = "|c" .. color .. name .. "|r",
					icon = info.icon,
					hyperlink = info.hyperlink,
					isEnchant = static.isEnchant and true or false,
					isGrey = isGrey and true or false,
					relativeDifficulty = info.relativeDifficulty,
					difficultyLabel = label,
					color = color,
					chance = chance,
					chanceApprox = approx and true or false,
					canSkillUp = info.canSkillUp,
					maxTrivialLevel = info.maxTrivialLevel,
					numSkillUps = info.numSkillUps,
					outputItemID = static.outputItemID,
					quantityMin = static.quantityMin,
					quantityMax = static.quantityMax,
					outputCount = static.outputCount,
					outputAveraged = static.outputAveraged and true or false,
					reagents = reagents,
					craftable = craftable and true or false,
					shortages = shortages,
					blocked = static.blocked and true or false,
					schematicFailed = static.schematicFailed and true or false,
				}
			end
		end
	end
	return recipes
end

function Recipes.GetItemName(itemID)
	return ItemName(itemID)
end

local function KnownSets()
	local spells = {}
	local names = {}
	if not Recipes.IsReady() or not C_TradeSkillUI.GetAllRecipeIDs or not C_TradeSkillUI.GetRecipeInfo then
		return spells, names
	end
	local ids = C_TradeSkillUI.GetAllRecipeIDs()
	if type(ids) ~= "table" then
		return spells, names
	end
	for _, recipeID in ipairs(ids) do
		local info = C_TradeSkillUI.GetRecipeInfo(recipeID)
		if type(info) == "table" and info.learned ~= false then
			spells[recipeID] = true
			if info.name then
				names[info.name:lower()] = true
			end
		end
	end
	return spells, names
end

local RECIPE_PREFIXES = {
	Tailoring = { "Pattern: " },
	Leatherworking = { "Pattern: " },
	Blacksmithing = { "Plans: " },
	Alchemy = { "Recipe: " },
	Cooking = { "Recipe: " },
	Enchanting = { "Formula: " },
	Engineering = { "Schematic: " },
	["First Aid"] = { "Manual: ", "Formula: " },
}

local recipeItemCache = {}

local function InstantItemID(itemName)
	if C_Item and C_Item.GetItemInfoInstant then
		local itemID = C_Item.GetItemInfoInstant(itemName)
		if type(itemID) == "number" and itemID > 0 then
			return itemID
		end
	end
	if GetItemInfo then
		return ItemIDFromLink(select(2, GetItemInfo(itemName)))
	end
end

function Recipes.FindRecipeItemID(name, profession)
	if not name or name == "" then
		return nil
	end
	local key = (profession or "") .. "\0" .. name
	if recipeItemCache[key] ~= nil then
		if recipeItemCache[key] == false then
			return nil
		end
		return recipeItemCache[key]
	end
	local direct = InstantItemID(name)
	if direct then
		recipeItemCache[key] = direct
		return direct
	end
	local prefixes = RECIPE_PREFIXES[profession]
	if not prefixes then
		prefixes = { "Pattern: ", "Plans: ", "Recipe: ", "Schematic: ", "Formula: ", "Manual: " }
	end
	for i = 1, #prefixes do
		local itemID = InstantItemID(prefixes[i] .. name)
		if itemID then
			recipeItemCache[key] = itemID
			return itemID
		end
	end
	recipeItemCache[key] = false
	return nil
end

local function RecipeSkillNumbers(info)
	local required
	if type(info) == "table" then
		local keys = { "requiredSkillLevel", "minSkillLevel", "learnedSkillLevel" }
		for i = 1, #keys do
			local value = info[keys[i]]
			if type(value) == "number" and value > 0 and value < 500 then
				required = value
				break
			end
		end
		local greyAt = info.maxTrivialLevel
		if type(greyAt) == "number" and greyAt > 0 then
			return required, greyAt
		end
	end
	return required, required
end

local function ClientUnlearned()
	local list = {}
	if not Recipes.IsReady() or not C_TradeSkillUI.GetAllRecipeIDs or not C_TradeSkillUI.GetRecipeInfo then
		return list
	end
	local ids = C_TradeSkillUI.GetAllRecipeIDs()
	if type(ids) ~= "table" then
		return list
	end
	local seen = {}
	for _, recipeID in ipairs(ids) do
		if recipeID and not seen[recipeID] then
			seen[recipeID] = true
			local info = C_TradeSkillUI.GetRecipeInfo(recipeID)
			if type(info) == "table" and info.learned == false and not info.isDummyRecipe and not info.isGatheringRecipe and not info.isRecraft then
				local required, skillSort = RecipeSkillNumbers(info)
				local _, _, isGrey = Recipes.GetSkillUpChance(info)
				list[#list + 1] = {
					spell = recipeID,
					name = info.name or ("Recipe " .. recipeID),
					icon = info.icon,
					source = "unknown",
					hyperlink = info.hyperlink,
					skillRequired = required,
					skillSort = skillSort,
					relativeDifficulty = info.relativeDifficulty,
					isGrey = isGrey and true or false,
				}
			end
		end
	end
	return list
end

function Recipes.GetSourceCatalog()
	local profession = Recipes.GetProfessionName()
	local spells, names = KnownSets()
	local rows = {}
	local seen = {}
	local sources = SkillMint.RecipeSources
	local data = sources and sources.ForProfession and sources.ForProfession(profession) or {}
	local client = ClientUnlearned()
	local clientByName = {}
	for i = 1, #client do
		local key = client[i].name and client[i].name:lower()
		if key then
			clientByName[key] = client[i]
		end
	end
	local playerFaction = UnitFactionGroup and UnitFactionGroup("player")
	for i = 1, #data do
		local row = data[i]
		if row.faction and row.faction ~= "" and playerFaction and row.faction ~= playerFaction then
			row = nil
		end
		local learned = row and ((row.spell and spells[row.spell]) or (row.name and names[row.name:lower()]))
		if row and not learned then
			local known = row.name and clientByName[row.name:lower()]
			if known then
				row.skillRequired = row.skillRequired or known.skillRequired
				row.skillSort = row.skillSort or known.skillSort
				row.relativeDifficulty = row.relativeDifficulty or known.relativeDifficulty
				row.isGrey = known.isGrey and true or false
				row.spell = row.spell or known.spell
			end
			row.itemID = row.itemID or ItemIDFromLink(row.hyperlink) or Recipes.FindRecipeItemID(row.name, profession)
			rows[#rows + 1] = row
			if row.spell then
				seen[row.spell] = true
			end
			if row.name then
				seen[row.name:lower()] = true
			end
		end
	end
	for i = 1, #client do
		local row = client[i]
		local key = row.name and row.name:lower()
		if not seen[row.spell] and not (key and seen[key]) then
			row.itemID = row.itemID or ItemIDFromLink(row.hyperlink) or Recipes.FindRecipeItemID(row.name, profession)
			rows[#rows + 1] = row
		end
	end
	table.sort(rows, function(a, b)
		return (a.name or "") < (b.name or "")
	end)
	return rows
end

function Recipes.GetSkillUpItemIDs()
	local seen = {}
	local ids = {}
	local function add(itemID)
		if itemID and not seen[itemID] then
			seen[itemID] = true
			ids[#ids + 1] = itemID
		end
	end
	local learned = Recipes.GetLearned()
	for i = 1, #learned do
		local recipe = learned[i]
		if recipe.chance and recipe.chance > 0 and not recipe.isGrey then
			for r = 1, #(recipe.reagents or {}) do
				add(recipe.reagents[r].itemID)
			end
			if not recipe.isEnchant then
				add(recipe.outputItemID)
			end
		end
	end
	return ids
end
