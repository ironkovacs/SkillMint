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

function Recipes.GetSkillLevel()
	if not C_TradeSkillUI or not C_TradeSkillUI.GetChildProfessionInfo then
		return nil
	end
	local child = C_TradeSkillUI.GetChildProfessionInfo()
	if type(child) == "table" then
		return child.skillLevel
	end
	return nil
end

function Recipes.GetProfessionName()
	if not C_TradeSkillUI then
		return nil
	end
	local child = C_TradeSkillUI.GetChildProfessionInfo and C_TradeSkillUI.GetChildProfessionInfo()
	local base = C_TradeSkillUI.GetBaseProfessionInfo and C_TradeSkillUI.GetBaseProfessionInfo()
	if type(child) == "table" and child.professionName and child.professionName ~= "" then
		return child.professionName
	end
	if type(base) == "table" and base.professionName and base.professionName ~= "" then
		return base.professionName
	end
	return nil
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
	local child = C_TradeSkillUI.GetChildProfessionInfo and C_TradeSkillUI.GetChildProfessionInfo()
	local base = C_TradeSkillUI.GetBaseProfessionInfo and C_TradeSkillUI.GetBaseProfessionInfo()
	local name = (type(child) == "table" and child.professionName) or (type(base) == "table" and base.professionName) or "Profession"
	local level = type(child) == "table" and child.skillLevel
	local maxLevel = type(child) == "table" and child.maxSkillLevel
	if level and maxLevel then
		return string.format("%s %d/%d", name, level, maxLevel)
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
				list[#list + 1] = {
					spell = recipeID,
					name = info.name or ("Recipe " .. recipeID),
					icon = info.icon,
					source = "unknown",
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
	local playerFaction = UnitFactionGroup and UnitFactionGroup("player")
	for i = 1, #data do
		local row = data[i]
		if row.faction and row.faction ~= "" and playerFaction and row.faction ~= playerFaction then
			row = nil
		end
		local learned = row and ((row.spell and spells[row.spell]) or (row.name and names[row.name:lower()]))
		if row and not learned then
			rows[#rows + 1] = row
			if row.spell then
				seen[row.spell] = true
			end
			if row.name then
				seen[row.name:lower()] = true
			end
		end
	end
	local client = ClientUnlearned()
	for i = 1, #client do
		local row = client[i]
		local key = row.name and row.name:lower()
		if not seen[row.spell] and not (key and seen[key]) then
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
