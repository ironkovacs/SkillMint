local _, SkillMint = ...

local UI = SkillMint.UI

local sourceFilter = "all"
local lockFilter = "all"

local function Tooltip(recipe)
	UI.ItemTooltip(recipe.itemID, recipe.name or "Recipe")
	GameTooltip:AddLine(" ")
	GameTooltip:AddLine("Source: " .. (recipe.sourceLabel or "Unknown"), 1, 0.82, 0)
	if recipe.location then
		GameTooltip:AddLine(recipe.location, 0.8, 0.8, 0.8, true)
	end
	if recipe.reputation then
		GameTooltip:AddLine(recipe.reputation, 1, 0.4, 0.4, true)
	end
	if recipe.faction then
		GameTooltip:AddLine(recipe.faction .. " only", 1, 0.8, 0.4)
	end
	if recipe.skillRequired then
		GameTooltip:AddLine("Requires skill " .. math.min(recipe.skillRequired, SkillMint.MAX_SKILL), 1, 0.82, 0)
	end
	if recipe.vendorPrice then
		GameTooltip:AddLine("Vendor: " .. UI.Money(recipe.vendorPrice), 1, 1, 1)
	elseif recipe.source == "vendor" then
		GameTooltip:AddLine("Vendor price was not recorded.", 0.7, 0.7, 0.7)
	end
	if recipe.noneListed then
		GameTooltip:AddLine("Auction: none listed" .. UI.Age(recipe.when), 0.8, 0.8, 0.8)
	elseif recipe.ahPrice then
		GameTooltip:AddLine("Auction: " .. UI.Money(recipe.ahPrice) .. UI.Age(recipe.when), 1, 1, 1)
		UI.ListedWarning(recipe.listed, 1)
	end
end

local function SourceLabel(source)
	if not source or source == "" or source == "unknown" then
		return "Unknown"
	end
	return source:sub(1, 1):upper() .. source:sub(2)
end

local function Present(text)
	return text ~= nil and text ~= ""
end

local function Row(row, index)
	local required = row.itemID and SkillMint.Recipes.GetPatternRequiredSkill(row.itemID)
	if not UI.PassesSkillFilter(required) or (UI.MySkillOnly() and row.isGrey) then
		return nil
	end
	if sourceFilter ~= "all" and (row.source or "unknown") ~= sourceFilter then
		return nil
	end
	local locks = {}
	if Present(row.faction) then
		locks[#locks + 1] = row.faction
	end
	if Present(row.reputation) then
		locks[#locks + 1] = row.reputation
	end
	if (lockFilter == "locked" and #locks == 0) or (lockFilter == "open" and #locks > 0) then
		return nil
	end
	local location = row.place
	if row.place and row.npc then
		location = row.place .. " (" .. row.npc .. ")"
	elseif row.npc then
		location = row.npc
	end
	local vendorPrice = row.price
	if not vendorPrice and row.itemID then
		vendorPrice = SkillMint.Prices.GetVendorBuyPrice(row.itemID)
	end
	local quote = row.itemID and SkillMint.Prices.GetQuote(row.itemID) or {}
	local lock = #locks > 0 and table.concat(locks, ", ") or nil
	local name = row.patternName or row.name
	local auction = quote.none and "none" or (quote.price and UI.Money(quote.price) or UI.DASH)
	local shownSkill = required and math.min(required, SkillMint.MAX_SKILL)
	return {
		id = row.spell or row.name or index,
		name = name,
		itemID = row.itemID,
		source = row.source,
		sourceLabel = SourceLabel(row.source),
		location = location,
		skillRequired = shownSkill,
		vendorPrice = vendorPrice,
		ahPrice = quote.price,
		noneListed = quote.none or false,
		when = quote.when,
		listed = quote.quantity,
		faction = row.faction,
		reputation = row.reputation,
		values = {
			name or "",
			UI.ValueOrDash(shownSkill),
			SourceLabel(row.source),
			vendorPrice and UI.Money(vendorPrice) or UI.DASH,
			auction,
			lock or UI.DASH,
		},
	}
end

local function Scan()
	local profession = SkillMint.Recipes.GetProfessionName()
	local catalog = SkillMint.Recipes.GetSourceCatalog()
	local patterns = {}
	for i = 1, #catalog do
		local row = catalog[i]
		local query = row.patternName
		if not Present(query) then
			query = SkillMint.Recipes.PatternLabel(row.name, profession)
		end
		patterns[#patterns + 1] = { name = row.name, profession = profession, query = query, itemID = row.itemID }
	end
	local ok, reason = SkillMint.Prices.StartPatternScan(patterns)
	UI.ReportScan(ok, reason, {
		unsupported = "This auction house cannot search pattern names.",
		empty = "No recipe items matched for a scan yet.",
	})
end

UI.AddTab({
	key = "recipes",
	label = "Recipes",
	order = 3,
	columns = {
		{ key = "name", label = "Recipe", width = 230, firstAsc = true },
		{ key = "skillRequired", label = "Skill", width = 48, firstAsc = true },
		{ key = "sourceLabel", label = "Source", width = 72, nosort = true },
		{ key = "vendorPrice", label = "Vendor", width = 100 },
		{ key = "ahPrice", label = "AH", width = 100 },
		{ key = "lock", label = "Lock", width = 78, nosort = true },
	},
	sortKey = "skillRequired",
	sortAsc = true,
	scanLabel = "Scan recipes",
	scan = Scan,
	build = function(panel, scanButton)
		local source = UI.FilterMenu(130, "Source", {
			{ value = "all", label = "All" },
			{ value = "vendor", label = "Vendor" },
			{ value = "drop", label = "Drop" },
			{ value = "dungeon", label = "Dungeon" },
			{ value = "unknown", label = "Unknown" },
		}, function()
			return sourceFilter
		end, function(value)
			sourceFilter = value
		end)
		local lock = UI.FilterMenu(118, "Lock", {
			{ value = "all", label = "All" },
			{ value = "open", label = "Open" },
			{ value = "locked", label = "Locked" },
		}, function()
			return lockFilter
		end, function(value)
			lockFilter = value
		end)
		lock:SetPoint("RIGHT", scanButton, "LEFT", -8, 0)
		source:SetPoint("RIGHT", lock, "LEFT", -6, 0)
		return { source, lock }
	end,
	tooltip = Tooltip,
	update = function()
		local catalog = SkillMint.Recipes.GetSourceCatalog()
		local rows = {}
		for i = 1, #catalog do
			rows[#rows + 1] = Row(catalog[i], i)
		end
		return rows, "Unlearned recipes, with source and price. Filter by source and lock.", "No recipes in this skill range."
	end,
})
