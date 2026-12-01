local _, SkillMint = ...

local Recipes = {}
SkillMint.Recipes = Recipes

local Util = SkillMint.Util
local schematicByID = {}
local cacheKey
local recipeList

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

-- Every recipe the open profession lists, read once until the client reports a change.
local function AllRecipes()
	if recipeList then
		return recipeList
	end
	if not Recipes.IsReady() or not C_TradeSkillUI.GetAllRecipeIDs or not C_TradeSkillUI.GetRecipeInfo then
		return {}
	end
	local ids = C_TradeSkillUI.GetAllRecipeIDs()
	if type(ids) ~= "table" then
		return {}
	end
	local list = {}
	local seen = {}
	for _, recipeID in ipairs(ids) do
		if recipeID and not seen[recipeID] then
			seen[recipeID] = true
			local info = C_TradeSkillUI.GetRecipeInfo(recipeID)
			if type(info) == "table" then
				list[#list + 1] = { id = recipeID, info = info }
			end
		end
	end
	if #list > 0 then
		recipeList = list
	end
	return list
end

local function Craftable(info)
	return not info.isDummyRecipe and not info.isGatheringRecipe and not info.isRecraft
end

function Recipes.Invalidate()
	recipeList = nil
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
		outputItemID = Util.ItemIDFromLink(info.hyperlink)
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
	if not Recipes.IsReady() then
		return {}
	end
	local key = ProfessionKey()
	if key ~= cacheKey then
		schematicByID = {}
		cacheKey = key
		recipeList = nil
	end

	local recipes = {}
	for _, entry in ipairs(AllRecipes()) do
			local recipeID, info = entry.id, entry.info
			if info.learned ~= false and Craftable(info) then
				local chance, approx, isGrey, label, color = Recipes.GetSkillUpChance(info)
				local static = ReadSchematic(recipeID, info)
				local reagents = {}
				local shortages = {}
				local craftable = not static.blocked and not static.schematicFailed
				for _, reagent in ipairs(static.reagents or {}) do
					local bagCount = Recipes.GetBagCount(reagent.itemID)
					local name = Util.ItemName(reagent.itemID)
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
					Util.ItemName(static.outputItemID)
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
	return recipes
end

function Recipes.GetItemName(itemID)
	return Util.ItemName(itemID)
end

local function KnownSets()
	local spells = {}
	local names = {}
	for _, entry in ipairs(AllRecipes()) do
		if entry.info.learned ~= false then
			spells[entry.id] = true
			if entry.info.name then
				names[entry.info.name:lower()] = true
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

local function PatternKey(name, profession)
	return (profession or "") .. "|" .. name:lower()
end

local function PatternDB()
	return SkillMint.GetDB().patternItems
end

local function SavedPatternItem(name, profession)
	if not name or name == "" then
		return nil
	end
	local saved = PatternDB()[PatternKey(name, profession)]
	if type(saved) == "number" and saved > 0 then
		return saved
	end
	return nil
end

local function SavePatternItem(name, profession, itemID)
	if not name or name == "" or type(itemID) ~= "number" or itemID <= 0 then
		return
	end
	recipeItemCache[(profession or "") .. "\0" .. name] = itemID
	PatternDB()[PatternKey(name, profession)] = itemID
	Util.RequestItem(itemID)
end

local KNOWN_PREFIXES = { "Pattern: ", "Plans: ", "Recipe: ", "Schematic: ", "Formula: ", "Manual: " }

local function PatternPrefixes(profession)
	local prefixes = RECIPE_PREFIXES[profession]
	if prefixes then
		return prefixes
	end
	return KNOWN_PREFIXES
end

local function HasPatternPrefix(name)
	if type(name) ~= "string" then
		return false
	end
	local lower = name:lower()
	for i = 1, #KNOWN_PREFIXES do
		local prefix = KNOWN_PREFIXES[i]:lower()
		if lower:sub(1, #prefix) == prefix then
			return true
		end
	end
	return false
end

local function LookupExactItem(itemName)
	if GetItemInfo then
		local name, link = GetItemInfo(itemName)
		if Util.NamesMatch(name, itemName) then
			local itemID = Util.ItemIDFromLink(link)
			if itemID then
				return itemID
			end
		end
	end
	if C_Item and C_Item.GetItemInfoInstant then
		local ok, itemID, _, _, _, _, classID = pcall(C_Item.GetItemInfoInstant, itemName)
		if ok and type(itemID) == "number" and itemID > 0 then
			local resolved = Util.ItemName(itemID)
			if resolved and not Util.NamesMatch(resolved, itemName) then
				return false
			end
			local recipeClass = Enum and Enum.ItemClass and Enum.ItemClass.Recipe or 9
			if Util.NamesMatch(resolved, itemName) or classID == recipeClass then
				return itemID
			end
			if not resolved then
				return nil
			end
		end
	end
	if GetItemInfo then
		local name = GetItemInfo(itemName)
		if name == nil or Util.NamesMatch(name, itemName) then
			return nil
		end
		return false
	end
	return nil
end

function Recipes.FindRecipeItemID(name, profession)
	if not name or name == "" then
		return nil
	end
	local key = (profession or "") .. "\0" .. name
	local cached = recipeItemCache[key]
	if type(cached) == "number" then
		return cached
	end
	if cached == false then
		return nil
	end
	local saved = SavedPatternItem(name, profession)
	if saved then
		recipeItemCache[key] = saved
		Util.RequestItem(saved)
		return saved
	end
	local queries
	if HasPatternPrefix(name) then
		queries = { name }
	else
		local prefixes = PatternPrefixes(profession)
		queries = {}
		for i = 1, #prefixes do
			queries[i] = prefixes[i] .. name
		end
	end
	local pending = false
	for i = 1, #queries do
		local itemID = LookupExactItem(queries[i])
		if type(itemID) == "number" then
			SavePatternItem(name, profession, itemID)
			return itemID
		end
		if itemID == nil then
			pending = true
		end
	end
	if not pending then
		recipeItemCache[key] = false
	end
	return nil
end

function Recipes.RememberPatternItem(name, profession, itemID)
	SavePatternItem(name, profession, itemID)
end

function Recipes.PatternLabel(name, profession)
	if not name or name == "" then
		return "Pattern"
	end
	if HasPatternPrefix(name) then
		return name
	end
	local prefixes = PatternPrefixes(profession)
	return prefixes[1] .. name
end

local patternTip
local patternSkillCache = {}

function Recipes.GetPatternRequiredSkill(itemID)
	if not itemID then
		return nil
	end
	local cached = patternSkillCache[itemID]
	if cached ~= nil then
		if cached == false then
			return nil
		end
		return cached
	end
	if not patternTip then
		patternTip = CreateFrame("GameTooltip", "SkillMintPatternTip", nil, "GameTooltipTemplate")
		patternTip:SetOwner(UIParent, "ANCHOR_NONE")
	end
	patternTip:ClearLines()
	local ok = pcall(patternTip.SetItemByID, patternTip, itemID)
	if not ok then
		return nil
	end
	local found
	local sawLine = false
	for i = 1, patternTip:NumLines() do
		local left = _G["SkillMintPatternTipTextLeft" .. i]
		local text = left and left:GetText()
		if type(text) == "string" and text ~= "" then
			sawLine = true
			local skill = text:match("[Rr]equires%s+.-%((%d+)%)")
			if skill then
				found = tonumber(skill)
				break
			end
		end
	end
	if found then
		patternSkillCache[itemID] = found
		return found
	end
	if sawLine then
		patternSkillCache[itemID] = false
	else
		Util.RequestItem(itemID)
	end
	return nil
end

local function AssignPatternItem(row, profession)
	row.itemID = Recipes.FindRecipeItemID(row.name, profession)
	row.patternName = Recipes.PatternLabel(row.name, profession)
	if row.itemID then
		local resolved = Util.ItemName(row.itemID)
		if resolved then
			row.patternName = resolved
		end
	end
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
	for _, entry in ipairs(AllRecipes()) do
		local info = entry.info
		if info.learned == false and Craftable(info) then
			local required, skillSort = RecipeSkillNumbers(info)
			local _, _, isGrey = Recipes.GetSkillUpChance(info)
			list[#list + 1] = {
				spell = entry.id,
				name = info.name or ("Recipe " .. entry.id),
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
		if row and SkillMint.Commerce and SkillMint.Commerce.IsRecipe and SkillMint.Commerce.IsRecipe(row.name) then
			row = nil
		end
		if row and not learned then
			local known = row.name and clientByName[row.name:lower()]
			if known then
				row.skillRequired = row.skillRequired or known.skillRequired
				row.skillSort = row.skillSort or known.skillSort
				row.relativeDifficulty = row.relativeDifficulty or known.relativeDifficulty
				row.isGrey = known.isGrey and true or false
				row.spell = row.spell or known.spell
			end
			row.itemID = nil
			AssignPatternItem(row, profession)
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
		local commerce = SkillMint.Commerce and SkillMint.Commerce.IsRecipe and SkillMint.Commerce.IsRecipe(row.name)
		if not commerce and not seen[row.spell] and not (key and seen[key]) then
			row.itemID = nil
			AssignPatternItem(row, profession)
			rows[#rows + 1] = row
		end
	end
	table.sort(rows, function(a, b)
		return (a.name or "") < (b.name or "")
	end)
	return rows
end

local function TrainerRecipes()
	return SkillMint.TrainerData and SkillMint.TrainerData.recipes or {}
end

-- The profession's skill line ID. Matching recipe IDs works in every client language.
function Recipes.GetSkillLine()
	local data = TrainerRecipes()
	local listed = AllRecipes()
	local best, bestCount = nil, 0
	for line, recipes in pairs(data) do
		local count = 0
		for i = 1, #listed do
			if recipes[listed[i].id] then
				count = count + 1
			end
		end
		if count > bestCount then
			best, bestCount = line, count
		end
	end
	if best then
		return best
	end
	local key = ProfessionKey()
	return data[key] and key or nil
end

local function SpellName(spellID)
	if C_Spell and C_Spell.GetSpellName then
		return C_Spell.GetSpellName(spellID)
	end
	return GetSpellInfo and GetSpellInfo(spellID) or nil
end

-- The next skill at which the trainer teaches a recipe, and the next rank upgrade.
function Recipes.GetNextTrainerGoal()
	local skill, maxSkill = Recipes.GetSkillLevel()
	if not skill then
		return nil
	end
	local line = Recipes.GetSkillLine()
	local known = {}
	for _, entry in ipairs(AllRecipes()) do
		known[entry.id] = entry.info
	end
	local nextAt
	local names = {}
	local ready = false
	for spellID, required in pairs(line and TrainerRecipes()[line] or {}) do
		local info = known[spellID]
		if not info or info.learned == false then
			if required > skill and required <= SkillMint.MAX_SKILL then
				if not nextAt or required < nextAt then
					nextAt = required
					names = {}
				end
				if required == nextAt then
					names[#names + 1] = (info and info.name) or SpellName(spellID) or ("Recipe " .. spellID)
				end
			elseif required <= skill and info and not info.disabled then
				ready = true
			end
		end
	end
	table.sort(names)
	local rank = SkillMint.Ranks and SkillMint.Ranks.Next(line, maxSkill)
	return {
		skill = skill,
		maxSkill = maxSkill,
		cap = math.min(maxSkill or SkillMint.MAX_SKILL, SkillMint.MAX_SKILL),
		skillLine = line,
		threshold = nextAt,
		names = names,
		ready = ready,
		rank = rank,
		rankReady = rank and skill >= rank.skill or false,
	}
end

function Recipes.GetPriceItems(mode, skillOnly)
	if mode == "skillup" then
		mode = "materials"
		skillOnly = true
	end
	local products = mode == "both"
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
		local canSkill = recipe.chance and recipe.chance > 0 and not recipe.isGrey
		if not skillOnly or canSkill then
			for r = 1, #(recipe.reagents or {}) do
				add(recipe.reagents[r].itemID)
			end
			if products and not recipe.isEnchant then
				add(recipe.outputItemID)
			end
		end
	end
	return ids
end

function Recipes.GetSkillUpItemIDs()
	return Recipes.GetPriceItems("skillup")
end

local watcher = CreateFrame("Frame")
watcher:RegisterEvent("TRADE_SKILL_SHOW")
watcher:RegisterEvent("TRADE_SKILL_CLOSE")
watcher:RegisterEvent("TRADE_SKILL_LIST_UPDATE")
watcher:RegisterEvent("TRADE_SKILL_DATA_SOURCE_CHANGED")
watcher:RegisterEvent("NEW_RECIPE_LEARNED")
watcher:RegisterEvent("SKILL_LINES_CHANGED")
watcher:SetScript("OnEvent", Recipes.Invalidate)
