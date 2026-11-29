local _, SkillMint = ...

local Panel = {}
SkillMint.Panel = Panel

local ROW_HEIGHT = 22
local ROW_POOL = 24
local COLUMNS = {
	{ key = "name", label = "Recipe", width = 176 },
	{ key = "cost", label = "Cost", width = 76, sort = true, firstAsc = true },
	{ key = "sale", label = "Sale", width = 76 },
	{ key = "profit", label = "Profit", width = 80, sort = true },
	{ key = "goldPerSkill", label = "Gold/skill", width = 88, sort = true },
	{ key = "chance", label = "Chance", width = 84, sort = true },
}

local panel
local rows = {}
local visible = {}
local offset = 0
local sortKey = "goldPerSkill"
local sortAsc = false
local selectedID
local pinned = false
local nextRecipe
local refreshQueued
local settingSlider
local slider
local scroll
local titleText
local nextText
local hintText
local emptyText
local showGrey
local searchButton
local headerButtons = {}
local HookProfessionFrame
local dismissed = false
local activeTab = "crafts"
local tabButtons = {}
local scanButton
local searchBox
local searchGo
local closeButton
local greyLabel
local recipeSortKey = "skillSort"
local recipeSortAsc = true
local priceSortKey = "latest"
local priceSortAsc = false
local recipeMySkill = true
local recipeFromBox
local recipeToBox
local recipeSkillCheck
local recipeSkillLabel

local RECIPE_COLUMNS = {
	{ key = "name", label = "Recipe", width = 150 },
	{ key = "skillSort", label = "Skill", width = 52 },
	{ key = "sourceLabel", label = "Source", width = 68 },
	{ key = "vendorPrice", label = "Vendor", width = 84 },
	{ key = "ahPrice", label = "AH", width = 84 },
	{ key = "lock", label = "Lock", width = 110 },
}

local PLAN_COLUMNS = {
	{ key = "name", label = "Recipe", width = 180 },
	{ key = "points", label = "Points", width = 58 },
	{ key = "crafts", label = "Crafts", width = 58 },
	{ key = "cost", label = "Cost", width = 90 },
	{ key = "sale", label = "Sale", width = 90 },
	{ key = "profit", label = "Profit", width = 90 },
}

local PRICE_COLUMNS = {
	{ key = "name", label = "Item", width = 190 },
	{ key = "latest", label = "Latest", width = 120 },
	{ key = "change", label = "Change", width = 120 },
	{ key = "when", label = "When", width = 130 },
}

local function Database()
	local db = SkillMint.GetDB()
	return db
end

local function RoundCopper(value)
	if value >= 0 then
		return math.floor(value + 0.5)
	end
	return math.ceil(value - 0.5)
end

local function FormatMoney(copper)
	if copper == nil then
		return "|cffff8800*|r"
	end
	local rounded = RoundCopper(copper)
	local text
	if GetCoinTextureString then
		text = GetCoinTextureString(math.abs(rounded))
	else
		local remaining = math.abs(rounded)
		local gold = math.floor(remaining / 10000)
		local silver = math.floor((remaining % 10000) / 100)
		local copperPart = remaining % 100
		text = string.format("%d|cffffd700g|r %d|cffc7c7cfs|r %d|cffeda55fc|r", gold, silver, copperPart)
	end
	if rounded < 0 then
		return "|cffff5555-|r" .. text
	end
	if rounded > 0 then
		return "|cff55ff55" .. text .. "|r"
	end
	return text
end

local function FormatChance(recipe)
	if not recipe.chance then
		return "?"
	end
	local percent = math.floor((recipe.chance * 100) + 0.5)
	if recipe.chanceApprox then
		return percent .. "% approx"
	end
	return percent .. "%"
end

local function ColumnX(index, columns)
	columns = columns or COLUMNS
	local x = 8
	for i = 1, index - 1 do
		x = x + columns[i].width
	end
	return x
end

local function VisibleCount()
	if not scroll then
		return 8
	end
	local height = scroll:GetHeight() or 0
	if height < ROW_HEIGHT then
		return 8
	end
	return math.max(1, math.floor(height / ROW_HEIGHT))
end

local function SelectedRecipe()
	for i = 1, #visible do
		if visible[i].recipeID == selectedID then
			return visible[i]
		end
	end
end

local function SortVisible()
	table.sort(visible, function(a, b)
		local av = a[sortKey]
		local bv = b[sortKey]
		if av == nil and bv ~= nil then
			return false
		end
		if av ~= nil and bv == nil then
			return true
		end
		if av ~= nil and bv ~= nil and av ~= bv then
			if sortAsc then
				return av < bv
			end
			return av > bv
		end
		if (a.name or "") ~= (b.name or "") then
			return (a.name or "") < (b.name or "")
		end
		return (a.recipeID or 0) < (b.recipeID or 0)
	end)
end

local function Contains(recipeID)
	for i = 1, #visible do
		if visible[i].recipeID == recipeID then
			return true
		end
	end
	return false
end

local function Decorate(recipe)
	local economics = SkillMint.Profit and SkillMint.Profit.Evaluate(recipe)
	if type(economics) ~= "table" then
		recipe.cost = nil
		recipe.sale = nil
		recipe.noSale = recipe.isEnchant and true or false
		recipe.profit = nil
		recipe.goldPerSkill = nil
		recipe.priceUnknown = true
		recipe.missingNames = {}
		return recipe
	end
	recipe.cost = economics.cost
	recipe.sale = economics.sale
	recipe.noSale = economics.noSale and true or false
	recipe.profit = economics.profit
	recipe.goldPerSkill = economics.goldPerSkill
	recipe.priceUnknown = economics.priceUnknown and true or false
	recipe.missingNames = economics.missingNames or {}
	if recipe.isEnchant then
		recipe.noSale = true
		recipe.sale = nil
	end
	return recipe
end

local function AnyUnknown()
	for i = 1, #visible do
		if visible[i].priceUnknown then
			return true
		end
	end
	return false
end

local function ShowTooltip(owner, recipe)
	if not recipe then
		return
	end
	GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
	if recipe.kind == "section" then
		GameTooltip:Hide()
		return
	end
	if recipe.kind == "step" and recipe.recipe then
		ShowTooltip(owner, recipe.recipe)
		return
	end
	if recipe.kind == "mat" then
		GameTooltip:SetText(recipe.name or "Material", 1, 1, 1)
		GameTooltip:AddLine(string.format("Need %s, have %s, buy %s", recipe.pointsText or "0", recipe.craftsText or "0", recipe.costText or "0"), 1, 0.82, 0)
		if recipe.unit then
			GameTooltip:AddLine("Each: " .. FormatMoney(recipe.unit), 1, 1, 1)
		end
		GameTooltip:Show()
		return
	end
	if recipe.kind == "source" then
		GameTooltip:SetText(recipe.name or "Recipe", 1, 1, 1)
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
			GameTooltip:AddLine("Requires skill " .. recipe.skillRequired, 1, 0.82, 0)
		elseif recipe.skillSort then
			GameTooltip:AddLine("Grey at skill " .. recipe.skillSort, 0.8, 0.8, 0.8)
		end
		if recipe.vendorPrice then
			GameTooltip:AddLine("Vendor: " .. FormatMoney(recipe.vendorPrice), 1, 1, 1)
		elseif recipe.source == "vendor" then
			GameTooltip:AddLine("Vendor price was not recorded.", 0.7, 0.7, 0.7)
		end
		if recipe.ahPrice then
			GameTooltip:AddLine("Auction: " .. FormatMoney(recipe.ahPrice), 1, 1, 1)
		end
		if recipe.location then
			GameTooltip:AddLine(recipe.location, 0.8, 0.8, 0.8, true)
		end
		GameTooltip:Show()
		return
	end
	if recipe.kind == "price" then
		GameTooltip:SetText(recipe.name or "Item", 1, 1, 1)
		local history = recipe.history or {}
		if #history == 0 then
			GameTooltip:AddLine("No scan saved yet.", 0.8, 0.8, 0.8)
		end
		local startAt = #history - 11
		if startAt < 1 then
			startAt = 1
		end
		for i = startAt, #history do
			local point = history[i]
			local when = point.t and date and date("%m/%d %H:%M", point.t) or ""
			GameTooltip:AddLine(when .. "  " .. FormatMoney(point.c), 1, 1, 1)
		end
		GameTooltip:Show()
		return
	end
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
	if recipe.chanceApprox then
		GameTooltip:AddLine("Approximate. The client does not provide the yellow skill threshold.", 0.8, 0.8, 0.8, true)
	end
	if recipe.maxTrivialLevel then
		GameTooltip:AddLine("Grey at skill " .. recipe.maxTrivialLevel, 0.7, 0.7, 0.7)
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
		local unit = SkillMint.Prices and SkillMint.Prices.GetReagentUnitPrice(reagent.itemID)
		if unit then
			GameTooltip:AddLine("  " .. FormatMoney(unit) .. " each", 0.75, 0.75, 0.75)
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
			GameTooltip:AddLine("No price for: " .. table.concat(missing, ", "), 1, 0.55, 0.2, true)
		else
			GameTooltip:AddLine("No price yet. Open the auction house and use Scan materials.", 1, 0.55, 0.2, true)
		end
	end
	GameTooltip:Show()
end

local function UpdateSlider(maxOffset)
	if not slider then
		return
	end
	settingSlider = true
	slider:SetMinMaxValues(0, maxOffset)
	slider:SetValue(offset)
	if maxOffset <= 0 then
		slider:Hide()
	else
		slider:Show()
	end
	settingSlider = false
end

local function Paint()
	if not panel then
		return
	end
	local shown = VisibleCount()
	local maxOffset = math.max(0, #visible - shown)
	if offset > maxOffset then
		offset = maxOffset
	end
	if offset < 0 then
		offset = 0
	end
	UpdateSlider(maxOffset)
	for index = 1, #rows do
		local row = rows[index]
		local recipe = visible[offset + index]
		if index <= shown and recipe then
			row.recipe = recipe
			row:Show()
			if recipe.kind == "source" or recipe.kind == "price" or recipe.kind == "section" or recipe.kind == "step" or recipe.kind == "mat" then
				row.icon:Hide()
				local columns = PRICE_COLUMNS
				if recipe.kind == "source" then
					columns = RECIPE_COLUMNS
				elseif recipe.kind ~= "price" then
					columns = PLAN_COLUMNS
				end
				local values
				if recipe.kind == "source" then
					values = {
						recipe.name or "",
						recipe.skillSort and tostring(recipe.skillSort) or "|cff808080—|r",
						recipe.sourceLabel or "Unknown",
						recipe.vendorPrice and FormatMoney(recipe.vendorPrice) or "|cff808080—|r",
						recipe.ahPrice and FormatMoney(recipe.ahPrice) or "|cff808080—|r",
						recipe.lock or "|cff808080—|r",
					}
				elseif recipe.kind == "section" then
					values = { recipe.name or "", "", "", "", "", "" }
				elseif recipe.kind == "step" or recipe.kind == "mat" then
					values = {
						recipe.name or "",
						recipe.pointsText or "|cff808080—|r",
						recipe.craftsText or "|cff808080—|r",
						recipe.costText or "|cff808080—|r",
						recipe.saleText or "|cff808080—|r",
						recipe.profitText or "|cff808080—|r",
					}
				else
					values = {
						recipe.name or "",
						recipe.latest and FormatMoney(recipe.latest) or "|cffff8800*|r",
						recipe.change and FormatMoney(recipe.change) or "|cff808080—|r",
						(recipe.when and date and date("%m/%d %H:%M", recipe.when)) or (recipe.when and tostring(recipe.when)) or "|cff808080—|r",
						"",
					}
				end
				local cells = { row.name, row.cost, row.sale, row.profit, row.gold, row.chance }
				for cellIndex, cell in ipairs(cells) do
					local column = columns[cellIndex]
					cell:ClearAllPoints()
					if column then
						cell:SetPoint("LEFT", row, "LEFT", ColumnX(cellIndex, columns), 0)
						cell:SetWidth(column.width - 6)
						cell:SetJustifyH(cellIndex == 1 and "LEFT" or "RIGHT")
						cell:SetText(values[cellIndex] or "")
						cell:Show()
					else
						cell:SetText("")
					end
				end
				row.name:SetAlpha(1)
				if recipe.recipeID == selectedID then
					row.highlight:Show()
				else
					row.highlight:Hide()
				end
			else
			row.name:ClearAllPoints()
			row.name:SetPoint("LEFT", row.icon, "RIGHT", 4, 0)
			row.name:SetWidth(COLUMNS[1].width - 28)
			row.name:SetJustifyH("LEFT")
			local craftCells = { row.cost, row.sale, row.profit, row.gold, row.chance }
			for cellIndex, cell in ipairs(craftCells) do
				local column = COLUMNS[cellIndex + 1]
				cell:ClearAllPoints()
				cell:SetPoint("LEFT", row, "LEFT", ColumnX(cellIndex + 1), 0)
				cell:SetWidth(column.width - 6)
				cell:SetJustifyH("RIGHT")
			end
			if recipe.icon then
				row.icon:SetTexture(recipe.icon)
				row.icon:Show()
			else
				row.icon:Hide()
			end
			local name = recipe.coloredName or recipe.name or ""
			if recipe.outputAveraged then
				name = name .. " |cffaaaaaa~|r"
			end
			if recipe.priceUnknown then
				name = name .. " |cffff8800*|r"
			end
			row.name:SetText(name)
			if recipe.craftable then
				row.name:SetAlpha(1)
			else
				row.name:SetAlpha(0.55)
			end
			if recipe.priceUnknown or recipe.cost == nil then
				row.cost:SetText("|cffff8800*|r")
			else
				row.cost:SetText(FormatMoney(recipe.cost))
			end
			if recipe.noSale then
				row.sale:SetText("|cff808080—|r")
			elseif recipe.sale == nil then
				row.sale:SetText("|cffff8800*|r")
			else
				row.sale:SetText(FormatMoney(recipe.sale))
			end
			if recipe.priceUnknown or recipe.profit == nil then
				row.profit:SetText("|cffff8800*|r")
				row.gold:SetText("|cffff8800*|r")
			else
				row.profit:SetText(FormatMoney(recipe.profit))
				if recipe.goldPerSkill == nil then
					row.gold:SetText("|cff808080—|r")
				else
					row.gold:SetText(FormatMoney(recipe.goldPerSkill))
				end
			end
			row.chance:SetText(FormatChance(recipe))
			if recipe.recipeID == selectedID then
				row.highlight:Show()
			else
				row.highlight:Hide()
			end
			end
		else
			row.recipe = nil
			row:Hide()
		end
	end
end

local function UpdateHeaders()
	for _, button in pairs(headerButtons) do
		if button.column then
			local label = button.column.label
			if button.column.key == sortKey then
				label = label .. (sortAsc and " |TInterface\\ChatFrame\\UI-ChatIcon-ScrollUp-Up:12:12:0:0|t" or " |TInterface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up:12:12:0:0|t")
			end
			button:SetText(label)
		end
	end
end

local function ApplyTabChrome()
	local crafts = activeTab == "crafts"
	local prices = activeTab == "prices"
	local recipes = activeTab == "recipes"
	local plan = activeTab == "plan"
	local function ShowIf(widget, on)
		if not widget then
			return
		end
		if on then
			widget:Show()
		else
			widget:Hide()
		end
	end
	ShowIf(showGrey, crafts)
	ShowIf(greyLabel, crafts)
	ShowIf(nextText, crafts)
	ShowIf(searchButton, crafts)
	ShowIf(scanButton, crafts or prices or recipes)
	ShowIf(searchBox, prices)
	ShowIf(searchGo, prices)
	ShowIf(recipeSkillCheck, recipes)
	ShowIf(recipeSkillLabel, recipes)
	ShowIf(recipeFromBox, recipes)
	ShowIf(recipeToBox, recipes)
	ShowIf(panel and panel.recipeFromLabel, recipes)
	ShowIf(panel and panel.recipeToLabel, recipes)
	if scanButton then
		if recipes then
			scanButton:SetText("Scan recipes")
		else
			scanButton:SetText("Scan materials")
		end
	end
	for _, button in pairs(headerButtons) do
		ShowIf(button, crafts)
	end
	local columns = nil
	if activeTab == "recipes" then
		columns = RECIPE_COLUMNS
	elseif activeTab == "prices" then
		columns = PRICE_COLUMNS
	elseif plan then
		columns = PLAN_COLUMNS
	end
	local labels = panel and panel.altLabels or {}
	for i = 1, #labels do
		local label = labels[i]
		local column = columns and columns[i]
		if column then
			label:Show()
			label:ClearAllPoints()
			label:SetPoint("LEFT", label:GetParent(), "LEFT", ColumnX(i, columns), 0)
			label:SetWidth(column.width - 4)
			label.sortKey = column.key
			local text = column.label
			local activeKey = activeTab == "recipes" and recipeSortKey or activeTab == "prices" and priceSortKey
			local activeAsc = activeTab == "recipes" and recipeSortAsc or priceSortAsc
			if activeKey and column.key == activeKey then
				text = text .. (activeAsc and " |TInterface\\ChatFrame\\UI-ChatIcon-ScrollUp-Up:10:10:0:0|t" or " |TInterface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up:10:10:0:0|t")
			end
			label:SetText(text)
			local font = label.GetFontString and label:GetFontString()
			if font then
				font:SetJustifyH(i == 1 and "LEFT" or "RIGHT")
			elseif label.SetJustifyH then
				label:SetJustifyH(i == 1 and "LEFT" or "RIGHT")
			end
		else
			label:Hide()
		end
	end
	for _, button in pairs(tabButtons) do
		if button.tabName == activeTab then
			button:LockHighlight()
		else
			button:UnlockHighlight()
		end
	end
end

local function SortRows(key, ascending)
	table.sort(visible, function(a, b)
		local av = a[key]
		local bv = b[key]
		if av == nil and bv ~= nil then
			return false
		end
		if av ~= nil and bv == nil then
			return true
		end
		if av ~= nil and bv ~= nil and av ~= bv then
			if ascending then
				return av < bv
			end
			return av > bv
		end
		return (a.name or "") < (b.name or "")
	end)
end

local function SourceLabel(source)
	if not source or source == "" or source == "unknown" then
		return "Unknown"
	end
	return source:sub(1, 1):upper() .. source:sub(2)
end

local function FormatWhen(stamp)
	if not stamp then
		return "|cff808080—|r"
	end
	if date then
		return date("%m/%d %H:%M", stamp)
	end
	return tostring(stamp)
end

local function ProgressText()
	if not SkillMint.Prices or not SkillMint.Prices.GetScanProgress then
		return nil
	end
	local done, total = SkillMint.Prices.GetScanProgress()
	if done and total then
		return string.format("Scanning auction house %d/%d", done, total)
	end
	return nil
end

local function RefreshNow()
	if not panel or not panel:IsShown() then
		return
	end
	ApplyTabChrome()
	if activeTab == "recipes" or activeTab == "prices" or activeTab == "plan" then
		visible = {}
		if activeTab == "plan" then
			local learned = {}
			if SkillMint.Recipes and SkillMint.Recipes.IsReady and SkillMint.Recipes.IsReady() then
				learned = SkillMint.Recipes.GetLearned()
			end
			local priced = {}
			for i = 1, #learned do
				priced[#priced + 1] = Decorate(learned[i])
			end
			local built = SkillMint.Plan and SkillMint.Plan.Build and SkillMint.Plan.Build(priced)
			local function AddRoute(title, route)
				visible[#visible + 1] = {
					kind = "section",
					name = "|cffffd100" .. title .. "|r",
					recipeID = title,
				}
				local steps = route and route.steps or {}
				if #steps == 0 then
					visible[#visible + 1] = {
						kind = "section",
						name = "No priced skill-up for this stretch.",
						recipeID = title .. "-empty",
					}
				end
				for s = 1, #steps do
					local step = steps[s]
					visible[#visible + 1] = {
						kind = "step",
						recipeID = title .. (step.recipe and step.recipe.recipeID or s),
						name = step.name,
						recipe = step.recipe,
						pointsText = tostring(step.points),
						craftsText = tostring(step.crafts),
						costText = FormatMoney(step.cost),
						saleText = FormatMoney(step.sale),
						profitText = FormatMoney(step.profit),
					}
				end
				visible[#visible + 1] = {
					kind = "section",
					name = "|cffffd100Materials|r  need, have, buy, each, total",
					recipeID = title .. "-mats",
				}
				local materials = route and route.materials or {}
				if #materials == 0 then
					visible[#visible + 1] = {
						kind = "section",
						name = "No materials.",
						recipeID = title .. "-no-mats",
					}
				end
				for m = 1, #materials do
					local mat = materials[m]
					visible[#visible + 1] = {
						kind = "mat",
						recipeID = title .. "-item-" .. (mat.itemID or m),
						name = mat.name or ("item " .. (mat.itemID or m)),
						itemID = mat.itemID,
						unit = mat.unit,
						pointsText = tostring(mat.need),
						craftsText = tostring(mat.have),
						costText = tostring(mat.short),
						saleText = mat.unit and FormatMoney(mat.unit) or "|cff808080—|r",
						profitText = mat.total and FormatMoney(mat.total) or "|cff808080—|r",
					}
				end
			end
			if built then
				local cheap = built.cheap
				local sell = built.sell
				AddRoute(string.format("Cheapest to buy  ·  %d points  ·  %s", cheap.points or 0, FormatMoney(cheap.cost or 0)), cheap)
				AddRoute(string.format("Best to sell  ·  %d points  ·  %s", sell.points or 0, FormatMoney(sell.profit or 0)), sell)
			end
		elseif activeTab == "recipes" then
			local catalog = SkillMint.Recipes and SkillMint.Recipes.GetSourceCatalog and SkillMint.Recipes.GetSourceCatalog() or {}
			local currentSkill = SkillMint.Recipes and SkillMint.Recipes.GetSkillLevel and SkillMint.Recipes.GetSkillLevel()
			local fromSkill = recipeFromBox and tonumber(recipeFromBox:GetText() or "")
			local toSkill = recipeToBox and tonumber(recipeToBox:GetText() or "")
			for i = 1, #catalog do
				local row = catalog[i]
				local skill = row.skillSort
				if recipeMySkill and row.skillRequired and currentSkill and row.skillRequired > currentSkill then
					row = nil
				end
				if row and recipeMySkill and row.isGrey then
					row = nil
				end
				if row and fromSkill and (not skill or skill < fromSkill) then
					row = nil
				end
				if row and toSkill and (not skill or skill > toSkill) then
					row = nil
				end
				if row then
					local lockParts = {}
					if row.faction and row.faction ~= "" then
						lockParts[#lockParts + 1] = row.faction
					end
					if row.reputation and row.reputation ~= "" then
						lockParts[#lockParts + 1] = row.reputation
					end
					local location = row.place
					if row.place and row.npc then
						location = row.place .. " (" .. row.npc .. ")"
					elseif row.npc then
						location = row.npc
					end
					local vendorPrice = row.price
					if not vendorPrice and row.source == "vendor" and row.itemID and SkillMint.Prices and SkillMint.Prices.GetVendorBuyPrice then
						vendorPrice = SkillMint.Prices.GetVendorBuyPrice(row.itemID)
					end
					local ahPrice
					if row.itemID and SkillMint.Prices and SkillMint.Prices.GetAuctionUnitPrice then
						ahPrice = SkillMint.Prices.GetAuctionUnitPrice(row.itemID)
					end
					visible[#visible + 1] = {
						kind = "source",
						recipeID = row.spell or row.name or i,
						name = row.name,
						itemID = row.itemID,
						source = row.source,
						sourceLabel = SourceLabel(row.source),
						location = location,
						skillRequired = row.skillRequired,
						skillSort = skill,
						vendorPrice = vendorPrice,
						ahPrice = ahPrice,
						lock = #lockParts > 0 and table.concat(lockParts, ", ") or nil,
						place = row.place,
						npc = row.npc,
						faction = row.faction,
						reputation = row.reputation,
					}
				end
			end
			SortRows(recipeSortKey, recipeSortAsc)
		else
			local ids = SkillMint.Recipes and SkillMint.Recipes.GetSkillUpItemIDs and SkillMint.Recipes.GetSkillUpItemIDs() or {}
			for i = 1, #ids do
				local itemID = ids[i]
				local history = SkillMint.Prices and SkillMint.Prices.GetHistory and SkillMint.Prices.GetHistory(itemID) or {}
				local latest = history[#history]
				local previous = history[#history - 1]
				local latestCopper = latest and latest.c
				if latestCopper == nil and SkillMint.Prices and SkillMint.Prices.GetAuctionUnitPrice then
					latestCopper = SkillMint.Prices.GetAuctionUnitPrice(itemID)
				end
				visible[#visible + 1] = {
					kind = "price",
					recipeID = itemID,
					itemID = itemID,
					name = (SkillMint.Recipes.GetItemName and SkillMint.Recipes.GetItemName(itemID)) or ("item " .. itemID),
					latest = latestCopper,
					change = (latest and previous) and (latest.c - previous.c) or nil,
					when = latest and latest.t or nil,
					history = history,
				}
			end
			SortRows(priceSortKey, priceSortAsc)
		end
		local profession = SkillMint.Recipes and SkillMint.Recipes.GetProfessionLabel and SkillMint.Recipes.GetProfessionLabel()
		if profession then
			titleText:SetText("SkillMint — " .. profession)
		else
			titleText:SetText("SkillMint")
		end
		local progress = ProgressText()
		if progress then
			hintText:SetText(progress)
		elseif activeTab == "prices" then
			hintText:SetText("History is kept in SkillMintDB and saved on logout or /reload.")
		elseif activeTab == "plan" then
			hintText:SetText("Two ways across the next 10 skill. Materials are what you still need to buy.")
		elseif activeTab == "recipes" then
			hintText:SetText("Vendor is the list price. AH appears after Scan recipes.")
		else
			hintText:SetText("")
		end
		if not SkillMint.Recipes or not SkillMint.Recipes.IsReady() then
			emptyText:Show()
			emptyText:SetText("Open a profession.")
		elseif #visible == 0 then
			emptyText:Show()
			if activeTab == "prices" then
				emptyText:SetText("No skill-up materials to log.")
			elseif activeTab == "plan" then
				emptyText:SetText("No skill-up recipes to plan.")
			else
				emptyText:SetText("No recipes in this skill range.")
			end
		else
			emptyText:Hide()
		end
		Paint()
		return
	end
	local learned = {}
	if SkillMint.Recipes and SkillMint.Recipes.IsReady and SkillMint.Recipes.IsReady() then
		learned = SkillMint.Recipes.GetLearned()
	end
	local priced = {}
	for i = 1, #learned do
		priced[#priced + 1] = Decorate(learned[i])
	end
	if SkillMint.Profit and SkillMint.Profit.PickNext then
		nextRecipe = SkillMint.Profit.PickNext(priced)
	else
		nextRecipe = nil
	end
	local grey = Database().showGrey and true or false
	if showGrey then
		showGrey:SetChecked(grey)
	end
	visible = {}
	for i = 1, #priced do
		if grey or not priced[i].isGrey then
			visible[#visible + 1] = priced[i]
		end
	end
	SortVisible()
	if nextRecipe and not pinned then
		selectedID = nextRecipe.recipeID
	end
	if selectedID and not Contains(selectedID) then
		pinned = false
		if nextRecipe then
			selectedID = nextRecipe.recipeID
		elseif visible[1] then
			selectedID = visible[1].recipeID
		else
			selectedID = nil
		end
	end
	if not selectedID and visible[1] then
		selectedID = visible[1].recipeID
	end

	local profession = SkillMint.Recipes and SkillMint.Recipes.GetProfessionLabel and SkillMint.Recipes.GetProfessionLabel()
	if profession then
		titleText:SetText("SkillMint — " .. profession)
	else
		titleText:SetText("SkillMint")
	end
	if nextRecipe then
		nextText:SetText("Next: " .. (nextRecipe.coloredName or nextRecipe.name))
	else
		nextText:SetText("Next: nothing craftable")
	end
	if not SkillMint.Recipes or not SkillMint.Recipes.IsReady() then
		hintText:SetText("Open a profession.")
		emptyText:Show()
		emptyText:SetText("Open a profession.")
	elseif #visible == 0 then
		hintText:SetText("")
		emptyText:Show()
		emptyText:SetText("No learned recipes to show.")
	else
		emptyText:Hide()
		if AnyUnknown() then
			hintText:SetText("Open the auction house and use Scan materials.")
		else
			hintText:SetText("")
		end
	end
	local progress = ProgressText()
	if progress then
		hintText:SetText(progress)
	end
	UpdateHeaders()
	Paint()
end

local function RequestRefresh()
	if refreshQueued then
		return
	end
	refreshQueued = true
	if C_Timer and C_Timer.After then
		C_Timer.After(0.1, function()
			refreshQueued = false
			RefreshNow()
		end)
	else
		refreshQueued = false
		RefreshNow()
	end
end

local function SearchTerms(recipe)
	local terms = {}
	local seen = {}
	for _, shortage in ipairs(recipe and recipe.shortages or {}) do
		local name = shortage.name
		if type(name) == "string" then
			name = name:gsub('["%;]', "")
			if name ~= "" and not seen[name] then
				seen[name] = true
				terms[#terms + 1] = name
			end
		end
	end
	return terms
end

local function SearchMissing()
	if not SkillMint.Prices or not SkillMint.Prices.IsAuctionHouseOpen() then
		SkillMint.Print("Open the auction house, then search.")
		return
	end
	local recipe = SelectedRecipe()
	local ids = {}
	for _, shortage in ipairs(recipe and recipe.shortages or {}) do
		if shortage.itemID then
			ids[#ids + 1] = shortage.itemID
		end
	end
	if SkillMint.Prices.StartScan and #ids > 0 then
		SkillMint.Prices.StartScan(ids)
	end
	local api = Auctionator and Auctionator.API and Auctionator.API.v1
	if not api or type(api.MultiSearch) ~= "function" then
		if #ids == 0 then
			SkillMint.Print("The selected recipe has no missing reagents.")
		end
		return
	end
	local terms = SearchTerms(recipe)
	local unnamed = false
	for _, shortage in ipairs(recipe and recipe.shortages or {}) do
		if not shortage.name or shortage.name == "" then
			unnamed = true
		end
	end
	if #terms == 0 then
		if unnamed then
			SkillMint.Print("Reagent names are still loading. Try again.")
		else
			SkillMint.Print("The selected recipe has no missing reagents.")
		end
		return
	end
	api.MultiSearch(SkillMint.CALLER_ID, terms)
end

local function Anchor()
	panel:ClearAllPoints()
	local frame = ProfessionsFrame
	if frame and frame:IsShown() then
		local screenWidth = GetScreenWidth and GetScreenWidth() or 0
		local right = frame:GetRight()
		local left = frame:GetLeft()
		local width = panel:GetWidth() or 620
		local roomRight = (right and screenWidth > 0) and (screenWidth - right) or width
		local roomLeft = left or 0
		if roomRight >= width + 24 or roomRight >= roomLeft then
			panel:SetPoint("TOPLEFT", frame, "TOPRIGHT", 64, 0)
		else
			panel:SetPoint("TOPRIGHT", frame, "TOPLEFT", -64, 0)
		end
		local height = frame:GetHeight()
		if height and height > 240 then
			panel:SetHeight(height)
		end
		if frame.GetFrameLevel then
			panel:SetFrameLevel(frame:GetFrameLevel() + 20)
		end
	else
		panel:SetPoint("CENTER", UIParent, "CENTER", 280, 0)
		panel:SetHeight(460)
	end
end

local function LoadProfessions()
	if C_AddOns and C_AddOns.LoadAddOn then
		C_AddOns.LoadAddOn("Blizzard_Professions")
	elseif LoadAddOn then
		LoadAddOn("Blizzard_Professions")
	end
end

local function EnsurePanel()
	if panel then
		return
	end
	panel = CreateFrame("Frame", "SkillMintFrame", UIParent, "BackdropTemplate")
	panel:SetSize(620, 460)
	panel:SetFrameStrata("HIGH")
	panel:SetClampedToScreen(true)
	panel:SetBackdrop({
		bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
		edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
		tile = true,
		tileSize = 32,
		edgeSize = 32,
		insets = { left = 11, right = 12, top = 12, bottom = 11 },
	})
	panel:Hide()

	titleText = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	titleText:SetPoint("TOPLEFT", 18, -16)
	titleText:SetPoint("RIGHT", panel, "RIGHT", -310, 0)
	titleText:SetJustifyH("LEFT")
	titleText:SetWordWrap(false)
	titleText:SetText("SkillMint")

	closeButton = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
	closeButton:SetPoint("TOPRIGHT", 2, 2)
	closeButton:SetScript("OnClick", function()
		dismissed = true
		panel:Hide()
	end)

	local tabNames = { "crafts", "plan", "recipes", "prices" }
	local tabLabels = { crafts = "Crafts", plan = "Plan", recipes = "Recipes", prices = "Prices" }
	for index, tabName in ipairs(tabNames) do
		local button = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
		button:SetSize(68, 20)
		button:SetPoint("TOPRIGHT", -48 - ((4 - index) * 72), -34)
		button:SetText(tabLabels[tabName])
		button.tabName = tabName
		button:SetScript("OnClick", function()
			activeTab = tabName
			offset = 0
			RequestRefresh()
		end)
		tabButtons[tabName] = button
	end

	scanButton = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
	scanButton:SetSize(120, 22)
	scanButton:SetPoint("TOPRIGHT", -142, -58)
	scanButton:SetText("Scan materials")
	scanButton:SetScript("OnClick", function()
		if not SkillMint.Prices or not SkillMint.Prices.IsAuctionHouseOpen() then
			SkillMint.Print("Open the auction house, then scan.")
			return
		end
		local ids = {}
		if activeTab == "recipes" then
			local catalog = SkillMint.Recipes and SkillMint.Recipes.GetSourceCatalog and SkillMint.Recipes.GetSourceCatalog() or {}
			for i = 1, #catalog do
				if catalog[i].itemID then
					ids[#ids + 1] = catalog[i].itemID
				end
			end
		else
			ids = SkillMint.Recipes and SkillMint.Recipes.GetSkillUpItemIDs and SkillMint.Recipes.GetSkillUpItemIDs() or {}
		end
		local ok, reason = SkillMint.Prices.StartScan(ids)
		if not ok and reason == "empty" then
			if activeTab == "recipes" then
				SkillMint.Print("No recipe items matched for a scan yet.")
			else
				SkillMint.Print("No skill-up materials to scan.")
			end
		elseif not ok and reason == "closed" then
			SkillMint.Print("Open the auction house, then scan.")
		end
		RequestRefresh()
	end)

	searchBox = CreateFrame("EditBox", nil, panel, "InputBoxTemplate")
	searchBox:SetSize(180, 20)
	searchBox:SetPoint("TOPLEFT", 24, -60)
	searchBox:SetAutoFocus(false)
	searchBox:SetScript("OnEnterPressed", function(self)
		self:ClearFocus()
		if searchGo then
			searchGo:Click()
		end
	end)
	searchBox:SetScript("OnEscapePressed", function(self)
		self:ClearFocus()
	end)
	searchBox:Hide()

	searchGo = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
	searchGo:SetSize(70, 22)
	searchGo:SetPoint("LEFT", searchBox, "RIGHT", 6, 0)
	searchGo:SetText("Search")
	searchGo:SetScript("OnClick", function()
		local itemID, reason = SkillMint.Prices.QueueSearch(searchBox:GetText() or "")
		if reason == "closed" then
			SkillMint.Print("Open the auction house, then search.")
		elseif not itemID then
			SkillMint.Print("Could not find that item. Paste an item link or type its exact name.")
		else
			local name = SkillMint.Recipes.GetItemName and SkillMint.Recipes.GetItemName(itemID) or ("item " .. itemID)
			SkillMint.Print("Queued " .. name .. ".")
		end
		RequestRefresh()
	end)
	searchGo:Hide()

	recipeSkillCheck = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
	recipeSkillCheck:SetSize(24, 24)
	recipeSkillCheck:SetPoint("TOPLEFT", 8, -56)
	recipeSkillCheck:SetChecked(true)
	recipeSkillCheck:SetScript("OnClick", function(self)
		recipeMySkill = self:GetChecked() and true or false
		offset = 0
		RequestRefresh()
	end)
	recipeSkillLabel = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	recipeSkillLabel:SetPoint("LEFT", recipeSkillCheck, "RIGHT", 0, 0)
	recipeSkillLabel:SetText("My skill")
	recipeFromBox = CreateFrame("EditBox", nil, panel, "InputBoxTemplate")
	recipeFromBox:SetSize(40, 18)
	recipeFromBox:SetPoint("LEFT", recipeSkillLabel, "RIGHT", 52, 0)
	recipeFromBox:SetAutoFocus(false)
	recipeFromBox:SetNumeric(true)
	recipeFromBox:SetMaxLetters(3)
	recipeFromBox:SetScript("OnEnterPressed", function(self)
		self:ClearFocus()
	end)
	recipeFromBox:SetScript("OnTextChanged", function()
		offset = 0
		RequestRefresh()
	end)
	local fromLabel = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	fromLabel:SetPoint("RIGHT", recipeFromBox, "LEFT", -8, 0)
	fromLabel:SetText("From")
	panel.recipeFromLabel = fromLabel
	fromLabel:Hide()
	recipeToBox = CreateFrame("EditBox", nil, panel, "InputBoxTemplate")
	recipeToBox:SetSize(40, 18)
	recipeToBox:SetPoint("LEFT", recipeFromBox, "RIGHT", 40, 0)
	recipeToBox:SetAutoFocus(false)
	recipeToBox:SetNumeric(true)
	recipeToBox:SetMaxLetters(3)
	recipeToBox:SetScript("OnEnterPressed", function(self)
		self:ClearFocus()
	end)
	recipeToBox:SetScript("OnTextChanged", function()
		offset = 0
		RequestRefresh()
	end)
	local toLabel = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	toLabel:SetPoint("RIGHT", recipeToBox, "LEFT", -6, 0)
	toLabel:SetText("To")
	panel.recipeToLabel = toLabel
	toLabel:Hide()
	recipeSkillCheck:Hide()
	recipeSkillLabel:Hide()
	recipeFromBox:Hide()
	recipeToBox:Hide()

	showGrey = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
	showGrey:SetSize(24, 24)
	showGrey:SetPoint("TOPLEFT", 14, -58)
	showGrey:SetChecked(Database().showGrey and true or false)
	showGrey:SetScript("OnClick", function(self)
		Database().showGrey = self:GetChecked() and true or false
		pinned = false
		RequestRefresh()
	end)
	greyLabel = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	greyLabel:SetPoint("LEFT", showGrey, "RIGHT", 0, 0)
	greyLabel:SetText("Show grey")

	nextText = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	nextText:SetPoint("TOPLEFT", 18, -36)
	nextText:SetPoint("RIGHT", panel, "RIGHT", -280, 0)
	nextText:SetJustifyH("LEFT")
	nextText:SetWordWrap(false)
	nextText:SetText("Next: nothing craftable")
	nextText:EnableMouse(true)
	nextText:SetScript("OnEnter", function(self)
		ShowTooltip(self, nextRecipe)
	end)
	nextText:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)

	searchButton = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
	searchButton:SetSize(120, 22)
	searchButton:SetPoint("TOPRIGHT", -16, -58)
	searchButton:SetText("Search missing")
	searchButton:SetScript("OnClick", SearchMissing)

	hintText = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	hintText:SetPoint("TOPLEFT", 18, -82)
	hintText:SetPoint("RIGHT", panel, "RIGHT", -18, 0)
	hintText:SetJustifyH("LEFT")
	hintText:SetTextColor(1, 0.55, 0.2)
	hintText:SetText("")

	local header = CreateFrame("Frame", nil, panel)
	header:SetPoint("TOPLEFT", 16, -100)
	header:SetPoint("TOPRIGHT", -28, -100)
	header:SetHeight(18)
	for index, column in ipairs(COLUMNS) do
		if column.sort then
			local button = CreateFrame("Button", nil, header)
			button.column = column
			button:SetSize(column.width, 18)
			button:SetPoint("LEFT", header, "LEFT", ColumnX(index), 0)
			button:SetNormalFontObject(GameFontNormalSmall)
			button:SetHighlightFontObject(GameFontHighlightSmall)
			button:SetText(column.label)
			button:SetScript("OnClick", function()
				if sortKey == column.key then
					sortAsc = not sortAsc
				else
					sortKey = column.key
					sortAsc = column.firstAsc and true or false
				end
				SortVisible()
				offset = 0
				UpdateHeaders()
				Paint()
			end)
			headerButtons[column.key] = button
		else
			local label = header:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
			label:SetSize(column.width, 18)
			label:SetPoint("LEFT", header, "LEFT", ColumnX(index), 0)
			label:SetJustifyH(index == 1 and "LEFT" or "RIGHT")
			label:SetText(column.label)
			label.craftHeader = true
			headerButtons["label" .. index] = label
		end
	end

	panel.altLabels = {}
	for i = 1, 6 do
		local label = CreateFrame("Button", nil, header)
		label:SetHeight(18)
		label:SetNormalFontObject(GameFontNormalSmall)
		label:SetHighlightFontObject(GameFontHighlightSmall)
		label:SetScript("OnClick", function(self)
			if not self.sortKey or self.sortKey == "lock" or self.sortKey == "sourceLabel" then
				return
			end
			if activeTab == "recipes" then
				if recipeSortKey == self.sortKey then
					recipeSortAsc = not recipeSortAsc
				else
					recipeSortKey = self.sortKey
					recipeSortAsc = self.sortKey == "name" or self.sortKey == "skillSort"
				end
			elseif activeTab == "prices" then
				if priceSortKey == self.sortKey then
					priceSortAsc = not priceSortAsc
				else
					priceSortKey = self.sortKey
					priceSortAsc = self.sortKey == "name"
				end
			else
				return
			end
			offset = 0
			RequestRefresh()
		end)
		label:Hide()
		panel.altLabels[i] = label
	end

	scroll = CreateFrame("Frame", nil, panel)
	scroll:SetPoint("TOPLEFT", 16, -120)
	scroll:SetPoint("BOTTOMRIGHT", -28, 16)
	scroll:EnableMouseWheel(true)
	scroll:SetScript("OnMouseWheel", function(_, delta)
		local step = delta > 0 and -3 or 3
		offset = offset + step
		Paint()
	end)

	slider = CreateFrame("Slider", nil, panel)
	slider:SetOrientation("VERTICAL")
	slider:SetWidth(12)
	slider:SetPoint("TOPRIGHT", -14, -120)
	slider:SetPoint("BOTTOMRIGHT", -14, 16)
	slider:SetValueStep(1)
	if slider.SetObeyStepOnDrag then
		slider:SetObeyStepOnDrag(true)
	end
	slider:SetMinMaxValues(0, 0)
	slider:SetValue(0)
	local thumb = slider:CreateTexture(nil, "OVERLAY")
	thumb:SetTexture("Interface\\Buttons\\WHITE8X8")
	thumb:SetVertexColor(0.75, 0.75, 0.75, 0.9)
	thumb:SetSize(12, 28)
	slider:SetThumbTexture(thumb)
	slider:SetScript("OnValueChanged", function(_, value)
		if settingSlider then
			return
		end
		offset = math.floor(value + 0.5)
		Paint()
	end)

	emptyText = scroll:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	emptyText:SetPoint("CENTER")
	emptyText:SetText("Open a profession.")
	emptyText:Hide()

	for index = 1, ROW_POOL do
		local row = CreateFrame("Button", nil, scroll)
		row:SetHeight(ROW_HEIGHT)
		row:SetPoint("TOPLEFT", scroll, "TOPLEFT", 0, -((index - 1) * ROW_HEIGHT))
		row:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", 0, -((index - 1) * ROW_HEIGHT))
		row.highlight = row:CreateTexture(nil, "BACKGROUND")
		row.highlight:SetAllPoints()
		row.highlight:SetTexture("Interface\\Buttons\\WHITE8X8")
		row.highlight:SetVertexColor(1, 0.82, 0.3, 0.18)
		row.highlight:Hide()
		row.icon = row:CreateTexture(nil, "ARTWORK")
		row.icon:SetSize(16, 16)
		row.icon:SetPoint("LEFT", 4, 0)
		row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		row.name:SetPoint("LEFT", row.icon, "RIGHT", 4, 0)
		row.name:SetWidth(COLUMNS[1].width - 28)
		row.name:SetJustifyH("LEFT")
		row.name:SetWordWrap(false)
		row.cost = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		row.sale = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		row.profit = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		row.gold = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		row.chance = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		local cells = { row.cost, row.sale, row.profit, row.gold, row.chance }
		for cellIndex, cell in ipairs(cells) do
			local column = COLUMNS[cellIndex + 1]
			cell:SetPoint("LEFT", row, "LEFT", ColumnX(cellIndex + 1), 0)
			cell:SetWidth(column.width - 6)
			cell:SetJustifyH("RIGHT")
			cell:SetWordWrap(false)
		end
		row:SetScript("OnClick", function(self)
			if self.recipe then
				selectedID = self.recipe.recipeID
				pinned = true
				Paint()
			end
		end)
		row:SetScript("OnEnter", function(self)
			ShowTooltip(self, self.recipe)
		end)
		row:SetScript("OnLeave", function()
			GameTooltip:Hide()
		end)
		row:Hide()
		rows[index] = row
	end
	UpdateHeaders()
end

local function ShowPanel()
	if dismissed then
		return
	end
	LoadProfessions()
	HookProfessionFrame()
	EnsurePanel()
	panel:Show()
	Anchor()
	RequestRefresh()
	if C_Timer and C_Timer.After then
		C_Timer.After(0, function()
			if panel:IsShown() then
				HookProfessionFrame()
				Anchor()
				RequestRefresh()
			end
		end)
	end
end

function Panel.Toggle()
	EnsurePanel()
	if panel:IsShown() then
		dismissed = true
		panel:Hide()
		return
	end
	dismissed = false
	ShowPanel()
end

function Panel.Refresh()
	RequestRefresh()
end

local watcher = CreateFrame("Frame")
watcher:RegisterEvent("TRADE_SKILL_SHOW")
watcher:RegisterEvent("TRADE_SKILL_CLOSE")
watcher:RegisterEvent("TRADE_SKILL_LIST_UPDATE")
watcher:RegisterEvent("BAG_UPDATE")
watcher:RegisterEvent("GET_ITEM_INFO_RECEIVED")
watcher:SetScript("OnEvent", function(_, event)
	if event == "TRADE_SKILL_SHOW" then
		ShowPanel()
		return
	end
	if event == "TRADE_SKILL_CLOSE" then
		dismissed = false
		if panel then
			panel:Hide()
		end
		return
	end
	if panel and panel:IsShown() then
		RequestRefresh()
	end
end)

local function EnsureOpenButton()
	local frame = ProfessionsFrame
	if not frame or frame.skillMintButton then
		return
	end
	local button = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	button:SetSize(88, 22)
	button:SetPoint("TOPLEFT", frame, "TOPLEFT", 58, -6)
	button:SetText("SkillMint")
	button:SetFrameStrata("HIGH")
	if frame.GetFrameLevel then
		button:SetFrameLevel(frame:GetFrameLevel() + 30)
	end
	button:SetScript("OnClick", function()
		Panel.Toggle()
	end)
	button:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText("SkillMint", 1, 1, 1)
		GameTooltip:AddLine("Show or hide the panel. /skillmint does the same.", 1, 0.82, 0, true)
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)
	frame.skillMintButton = button
end

HookProfessionFrame = function()
	if not ProfessionsFrame then
		return
	end
	EnsureOpenButton()
	if ProfessionsFrame.skillMintHooked then
		return
	end
	ProfessionsFrame.skillMintHooked = true
	ProfessionsFrame:HookScript("OnShow", function()
		EnsureOpenButton()
		ShowPanel()
	end)
	ProfessionsFrame:HookScript("OnHide", function()
		dismissed = false
		if panel then
			panel:Hide()
		end
	end)
end

SkillMint.RegisterUpdate(RequestRefresh)
