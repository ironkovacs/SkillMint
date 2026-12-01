local _, SkillMint = ...

local UI = SkillMint.UI

local nextRecipe
local pinned = false
local showGrey
local greyLabel
local backgroundCheck
local backgroundLabel
local searchButton
local nextText

local function Tooltip(recipe)
	if recipe.hyperlink and not recipe.isEnchant and recipe.hyperlink:find("item:", 1, true) then
		GameTooltip:SetHyperlink(recipe.hyperlink)
		GameTooltip:AddLine(" ")
	else
		GameTooltip:SetText(recipe.name or "Recipe", 1, 1, 1)
	end
	if recipe.chance then
		local percent = math.floor((recipe.chance * 100) + 0.5)
		local skill = string.format("Skill-up: %d%% (%s)", percent, recipe.difficultyLabel or "")
		if recipe.chanceApprox then
			skill = skill .. " approx"
		end
		GameTooltip:AddLine(skill, 1, 0.82, 0)
	else
		GameTooltip:AddLine("Skill-up chance is unknown", 1, 0.82, 0)
	end
	if recipe.goldPerSkill then
		GameTooltip:AddLine("Gold/skill: " .. UI.Money(recipe.goldPerSkill), 1, 0.82, 0)
	end
	if recipe.chanceApprox then
		GameTooltip:AddLine("Approximate. The client does not provide the yellow skill threshold.", 0.8, 0.8, 0.8, true)
	end
	local grey = recipe.maxTrivialLevel
	if grey and grey > SkillMint.MAX_SKILL then
		GameTooltip:AddLine("Does not turn grey by skill " .. SkillMint.MAX_SKILL, 0.7, 0.7, 0.7)
	elseif grey then
		GameTooltip:AddLine("Grey at skill " .. grey, 0.7, 0.7, 0.7)
	end
	if recipe.numSkillUps and recipe.numSkillUps > 1 then
		GameTooltip:AddLine("Client reports up to " .. recipe.numSkillUps .. " skill points", 0.7, 0.7, 0.7)
	end
	if recipe.isEnchant then
		GameTooltip:AddLine("Enchant: no item to sell", 0.8, 0.8, 0.8)
	elseif recipe.outputAveraged then
		GameTooltip:AddLine(string.format("Output %s–%s, priced at the average %s", tostring(recipe.quantityMin), tostring(recipe.quantityMax), tostring(recipe.outputCount)), 0.8, 0.8, 0.8, true)
	end
	GameTooltip:AddLine(" ")
	GameTooltip:AddLine("Reagents in bags", 1, 1, 1)
	if #(recipe.reagents or {}) == 0 then
		GameTooltip:AddLine("None", 0.7, 0.7, 0.7)
	end
	for _, reagent in ipairs(recipe.reagents or {}) do
		local name = reagent.name or ("item " .. reagent.itemID)
		local line = string.format("%s  %d/%d", name, reagent.bagCount or 0, reagent.quantityRequired or 0)
		if (reagent.bagCount or 0) < (reagent.quantityRequired or 0) then
			GameTooltip:AddLine(line, 1, 0.35, 0.35)
		else
			GameTooltip:AddLine(line, 0.45, 0.9, 0.45)
		end
		local prices = SkillMint.Prices
		local unit = prices and prices.GetReagentUnitPrice(reagent.itemID)
		local quote = prices and prices.GetQuote and reagent.itemID and prices.GetQuote(reagent.itemID)
		local needed = reagent.quantityRequired or 1
		if quote and quote.none and not unit then
			GameTooltip:AddLine("  none listed" .. UI.Age(quote.when), 0.8, 0.8, 0.8)
		elseif unit then
			local vendor = prices.GetVendorBuyPrice and prices.GetVendorBuyPrice(reagent.itemID)
			local fromVendor = vendor and unit == vendor and (not quote or not quote.price or vendor < quote.price)
			local age = (not fromVendor and quote and UI.Age(quote.when)) or (fromVendor and " · vendor") or ""
			local text = "  " .. UI.Money(unit) .. " each" .. age
			if not fromVendor and needed > 1 and prices.GetReagentCost then
				local cost = prices.GetReagentCost(reagent.itemID, needed)
				local flat = math.floor((unit * needed) + 0.5)
				if cost and cost ~= flat then
					text = "  " .. UI.Money(unit) .. " each, " .. UI.Money(cost) .. " for " .. needed .. age
				end
			end
			GameTooltip:AddLine(text, 0.75, 0.75, 0.75)
			if quote and not fromVendor then
				UI.ListedWarning(quote.quantity, needed)
			end
		end
	end
	if #(recipe.shortages or {}) > 0 then
		local parts = {}
		for _, shortage in ipairs(recipe.shortages) do
			local name = shortage.name or ("item " .. shortage.itemID)
			parts[#parts + 1] = string.format("%d %s", (shortage.need or 0) - (shortage.have or 0), name)
		end
		GameTooltip:AddLine("Short: " .. table.concat(parts, ", "), 1, 0.4, 0.4, true)
	elseif recipe.craftable then
		GameTooltip:AddLine("Reagents are in your bags", 0.45, 0.9, 0.45)
	end
	if recipe.priceUnknown then
		local missing = recipe.missingNames or {}
		if #missing > 0 then
			GameTooltip:AddLine("Missing price or insufficient auction depth for: " .. table.concat(missing, ", "), 1, 0.55, 0.2, true)
		else
			GameTooltip:AddLine("No price yet. Open the auction house and use Scan materials.", 1, 0.55, 0.2, true)
		end
	end

end

local function SelectedRecipe()
	for i = 1, #UI.visible do
		if UI.visible[i].id == UI.state.selected then
			return UI.visible[i]
		end
	end
end

local function SearchMissing()
	local recipe = SelectedRecipe()
	local ids = {}
	for _, shortage in ipairs(recipe and recipe.shortages or {}) do
		ids[#ids + 1] = shortage.itemID
	end
	if SkillMint.Prices.IsAuctionHouseOpen() and #ids == 0 then
		SkillMint.Print("The selected recipe has no missing reagents.")
		return
	end
	local ok, reason = SkillMint.Prices.StartScan(ids)
	UI.ReportScan(ok, reason, {
		closed = "Open the auction house, then search.",
		empty = "The selected recipe has no missing reagents.",
	})
end

local function Row(recipe)
	local name = recipe.coloredName or recipe.name or ""
	if recipe.outputAveraged then
		name = name .. " |cffaaaaaa~|r"
	end
	if recipe.priceUnknown then
		name = name .. " " .. UI.UNKNOWN
	end
	local sale = UI.DASH
	if not recipe.noSale then
		sale = UI.Money(recipe.sale)
	end
	recipe.id = recipe.recipeID
	recipe.texture = recipe.icon
	recipe.alpha = recipe.craftable and 1 or 0.55
	recipe.values = {
		name,
		UI.Money(not recipe.priceUnknown and recipe.cost or nil),
		sale,
		UI.Money(not recipe.priceUnknown and recipe.profit or nil),
	}
	return recipe
end

UI.AddTab({
	key = "crafts",
	label = "Crafts",
	order = 1,
	columns = {
		{ key = "name", label = "Recipe", width = 250, nosort = true },
		{ key = "cost", label = "Cost", width = 100, firstAsc = true },
		{ key = "sale", label = "Sale", width = 108, nosort = true },
		{ key = "profit", label = "Profit", width = 108 },
	},
	sortKey = "profit",
	sortAsc = false,
	scanLabel = "Scan materials",
	scanRight = -142,
	scan = function()
		local ok, reason = SkillMint.Prices.StartScan(SkillMint.Recipes.GetSkillUpItemIDs())
		UI.ReportScan(ok, reason, { empty = "No skill-up materials to scan." })
	end,
	build = function(panel)
		showGrey = UI.Check(panel, "Show grey", function(on)
			SkillMint.GetDB().showGrey = on
			pinned = false
		end)
		showGrey:SetPoint("TOPLEFT", 14, -70)
		greyLabel = showGrey.caption
		backgroundCheck = UI.Check(panel, "Background scan", function(on)
			SkillMint.GetDB().backgroundScan = on
		end)
		backgroundCheck:SetPoint("LEFT", greyLabel, "RIGHT", 8, 0)
		backgroundCheck:SetChecked(SkillMint.GetDB().backgroundScan ~= false)
		backgroundLabel = backgroundCheck.caption

		nextText = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		nextText:SetPoint("TOPLEFT", 292, -72)
		nextText:SetPoint("RIGHT", panel, "RIGHT", -280, 0)
		nextText:SetJustifyH("LEFT")
		nextText:SetWordWrap(false)
		nextText:EnableMouse(true)
		nextText:SetScript("OnEnter", function(self)
			if nextRecipe then
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				Tooltip(nextRecipe)
				GameTooltip:Show()
			end
		end)
		nextText:SetScript("OnLeave", function()
			GameTooltip:Hide()
		end)

		searchButton = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
		searchButton:SetSize(120, 22)
		searchButton:SetPoint("TOPRIGHT", -16, -70)
		searchButton:SetText("Search missing")
		searchButton:SetScript("OnClick", SearchMissing)
		return { showGrey, greyLabel, backgroundCheck, backgroundLabel, nextText, searchButton }
	end,
	select = function()
		pinned = true
	end,
	tooltip = Tooltip,
	update = function()
		local priced = UI.LearnedRecipes()
		nextRecipe = SkillMint.Profit.PickNext(priced)
		local grey = SkillMint.GetDB().showGrey and true or false
		showGrey:SetChecked(grey)
		local rows = {}
		local found = {}
		for i = 1, #priced do
			if grey or not priced[i].isGrey then
				rows[#rows + 1] = Row(priced[i])
				found[priced[i].recipeID] = true
			end
		end
		local state = UI.state
		if state.selected and not found[state.selected] then
			pinned = false
			state.selected = nil
		end
		if nextRecipe and not pinned then
			state.selected = nextRecipe.recipeID
		end
		if nextRecipe then
			nextText:SetText("Next: " .. (nextRecipe.coloredName or nextRecipe.name))
		else
			nextText:SetText("Next: nothing craftable")
		end
		return rows, "Craftable items, with the profit each one should make.", "No learned recipes to show."
	end,
})
