local _, SkillMint = ...

local Panel = {}
SkillMint.Panel = Panel

local ROW_HEIGHT = 22
local ROW_POOL = 24
local COLUMNS = {
	{ key = "name", label = "Recipe", width = 250 },
	{ key = "cost", label = "Cost", width = 100, sort = true, firstAsc = true },
	{ key = "sale", label = "Sale", width = 108 },
	{ key = "profit", label = "Profit", width = 108, sort = true },
}

local panel
local rows = {}
local visible = {}
local offset = 0
local sortKey = "profit"
local planScroll
local planChild
local planLines = {}
local planEmpty
local planPage
local planSlider
local settingPlanSlider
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
local recipeSortKey = "skillRequired"
local recipeSortAsc = true
local priceSortKey = "latest"
local priceSortAsc = false
local recipeMySkill = true
local recipeFromBox
local recipeToBox
local recipeSkillCheck
local recipeSkillLabel
local recipeSourceButton
local recipeLockButton
local recipeSourceFilter = "all"
local recipeLockFilter = "all"
local priceFilter = "both"
local priceFilterButton
local priceSkillOnly = false
local priceSkillCheck
local openFilterMenu

local RECIPE_COLUMNS = {
	{ key = "name", label = "Recipe", width = 230 },
	{ key = "skillRequired", label = "Skill", width = 48 },
	{ key = "sourceLabel", label = "Source", width = 72 },
	{ key = "vendorPrice", label = "Vendor", width = 100 },
	{ key = "ahPrice", label = "AH", width = 100 },
	{ key = "lock", label = "Lock", width = 78 },
}

local PRICE_COLUMNS = {
	{ key = "name", label = "Item", width = 250 },
	{ key = "latest", label = "Latest", width = 100 },
	{ key = "when", label = "When", width = 108 },
}

local PLAN_COLUMNS = {
	{ key = "name", label = "Recipe", width = 210 },
	{ key = "points", label = "Points", width = 48 },
	{ key = "crafts", label = "Crafts", width = 48 },
	{ key = "cost", label = "Cost", width = 100 },
	{ key = "ah", label = "AH sale", width = 110 },
	{ key = "vendor", label = "Vendor", width = 100 },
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

local GOLD_ICON = "|TInterface\\MoneyFrame\\UI-GoldIcon:12:12:2:0|t"
local SILVER_ICON = "|TInterface\\MoneyFrame\\UI-SilverIcon:12:12:2:0|t"
local COPPER_ICON = "|TInterface\\MoneyFrame\\UI-CopperIcon:12:12:2:0|t"

local function FormatMoney(copper)
	if copper == nil then
		return "|cffff8800*|r"
	end
	local rounded = RoundCopper(copper)
	local remaining = math.abs(rounded)
	local gold = math.floor(remaining / 10000)
	local silver = math.floor((remaining % 10000) / 100)
	local copperPart = remaining % 100
	local parts = {}
	if gold > 0 then
		parts[#parts + 1] = gold .. GOLD_ICON
	end
	if silver > 0 then
		parts[#parts + 1] = silver .. SILVER_ICON
	end
	if copperPart > 0 or #parts == 0 then
		parts[#parts + 1] = copperPart .. COPPER_ICON
	end
	local text = table.concat(parts, " ")
	if rounded < 0 then
		return "|cffff5555-|r" .. text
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
		recipe.ahSale = nil
		recipe.vendorSale = nil
		recipe.noSale = recipe.isEnchant and true or false
		recipe.profit = nil
		recipe.goldPerSkill = nil
		recipe.priceUnknown = true
		recipe.missingNames = {}
		return recipe
	end
	recipe.cost = economics.cost
	recipe.sale = economics.sale
	recipe.ahSale = economics.ahSale
	recipe.vendorSale = economics.vendorSale
	recipe.noSale = economics.noSale and true or false
	recipe.profit = economics.profit
	recipe.goldPerSkill = economics.goldPerSkill
	recipe.priceUnknown = economics.priceUnknown and true or false
	recipe.missingNames = economics.missingNames or {}
	if recipe.isEnchant then
		recipe.noSale = true
		recipe.sale = nil
		recipe.ahSale = nil
		recipe.vendorSale = nil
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
		local shown = false
		if recipe.itemID and GameTooltip.SetItemByID then
			shown = pcall(GameTooltip.SetItemByID, GameTooltip, recipe.itemID)
		end
		if not shown then
			GameTooltip:SetText(recipe.name or "Recipe", 1, 1, 1)
		end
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
			GameTooltip:AddLine("Requires skill " .. recipe.skillRequired, 1, 0.82, 0)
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
		local summary = recipe.summary
		if not summary or not summary.count or summary.count == 0 then
			GameTooltip:AddLine("No scan in the last 2 weeks.", 0.8, 0.8, 0.8)
		else
			local trend = "Flat"
			if summary.trend == "up" then
				trend = "Up"
			elseif summary.trend == "down" then
				trend = "Down"
			end
			GameTooltip:AddLine("Trend: " .. trend .. "  " .. FormatMoney(summary.delta or 0), 1, 0.82, 0)
			GameTooltip:AddLine("Highest: " .. FormatMoney(summary.max), 1, 1, 1)
			GameTooltip:AddLine("Lowest: " .. FormatMoney(summary.min), 1, 1, 1)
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
	if recipe.goldPerSkill then
		GameTooltip:AddLine("Gold/skill: " .. FormatMoney(recipe.goldPerSkill), 1, 0.82, 0)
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

local function ItemIcon(itemID)
	if not itemID then
		return nil
	end
	if C_Item and C_Item.GetItemIconByID then
		local icon = C_Item.GetItemIconByID(itemID)
		if icon and icon ~= "" then
			return icon
		end
	end
	if GetItemIcon then
		return GetItemIcon(itemID)
	end
	return nil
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
			if row.stripe then
				if (offset + index) % 2 == 0 then
					row.stripe:SetVertexColor(0.14, 0.12, 0.09, 1)
				else
					row.stripe:SetVertexColor(0.07, 0.06, 0.05, 1)
				end
			end
			if recipe.kind == "source" or recipe.kind == "price" or recipe.kind == "section" or recipe.kind == "step" or recipe.kind == "mat" then
				local columns = PRICE_COLUMNS
				if recipe.kind == "source" then
					columns = RECIPE_COLUMNS
				elseif recipe.kind ~= "price" then
					columns = PLAN_COLUMNS
				end
				local values
				if recipe.values then
					values = recipe.values
				elseif recipe.kind == "source" then
					values = {
						recipe.name or "",
						recipe.skillRequired and tostring(recipe.skillRequired) or "|cff808080—|r",
						recipe.sourceLabel or "Unknown",
						recipe.vendorPrice and FormatMoney(recipe.vendorPrice) or "|cff808080—|r",
						recipe.ahPrice and FormatMoney(recipe.ahPrice) or "|cff808080—|r",
						recipe.lock or "|cff808080—|r",
					}
				else
					values = {
						recipe.name or "",
						recipe.latest and FormatMoney(recipe.latest) or "|cffff8800*|r",
						(recipe.when and date and date("%m/%d %H:%M", recipe.when)) or "|cff808080—|r",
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
						cell:Hide()
					end
				end
				local icon = ItemIcon(recipe.itemID)
				if icon then
					row.icon:SetTexture(icon)
					row.icon:Show()
					row.name:ClearAllPoints()
					row.name:SetPoint("LEFT", row.icon, "RIGHT", 4, 0)
					row.name:SetWidth((columns[1].width or 150) - 28)
				else
					row.icon:Hide()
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
				row.name:Show()
				row.gold:Hide()
				row.chance:Hide()
				local craftCells = { row.cost, row.sale, row.profit }
				for cellIndex, cell in ipairs(craftCells) do
					local column = COLUMNS[cellIndex + 1]
					cell:ClearAllPoints()
					cell:SetPoint("LEFT", row, "LEFT", ColumnX(cellIndex + 1), 0)
					cell:SetWidth(column.width - 6)
					cell:SetJustifyH("RIGHT")
					cell:Show()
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
				else
					row.profit:SetText(FormatMoney(recipe.profit))
				end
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
	ShowIf(recipeSourceButton, recipes)
	ShowIf(recipeLockButton, recipes)
	ShowIf(priceFilterButton, prices)
	ShowIf(priceSkillCheck, prices)
	ShowIf(priceSkillCheck and priceSkillCheck.caption, prices)
	if not recipes and not prices and openFilterMenu then
		openFilterMenu:Hide()
		openFilterMenu = nil
	end
	ShowIf(scroll, true)
	ShowIf(slider, true)
	ShowIf(panel and panel.tableHeader, true)
	if planPage then
		planPage:Hide()
	end
	if planSlider then
		planSlider:Hide()
	end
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
	elseif activeTab == "plan" then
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
	if panel and panel.realTabs and PanelTemplates_SetTab then
		local index = 1
		if activeTab == "plan" then
			index = 2
		elseif activeTab == "recipes" then
			index = 3
		elseif activeTab == "prices" then
			index = 4
		end
		pcall(PanelTemplates_SetTab, panel, index)
	elseif panel then
		for _, button in pairs(tabButtons) do
			if button.tabName == activeTab then
				button:LockHighlight()
			else
				button:UnlockHighlight()
			end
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

local function LayoutPlan(lines)
	if not planChild or not planScroll then
		return
	end
	local width = 0
	if planPage and planPage:GetWidth() then
		width = planPage:GetWidth() - 16
	end
	if not width or width < 80 then
		width = (panel:GetWidth() or 620) - 48
	end
	planChild:SetWidth(width)
	local titleFont = QuestTitleFont or GameFontNormalLarge or GameFontNormal
	local bodyFont = QuestFont or GameFontHighlight
	local y = -16
	local used = 0
	for i = 1, #lines do
		local line = lines[i]
		local fs = planLines[i]
		if not fs then
			fs = planChild:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
			fs:SetJustifyH("LEFT")
			fs:SetJustifyV("TOP")
			fs:SetWordWrap(true)
			planLines[i] = fs
		end
		local font = line.title and titleFont or bodyFont
		fs:SetFontObject(font)
		if line.title then
			fs:SetTextColor(0.25, 0.08, 0)
		else
			fs:SetTextColor(0.12, 0.06, 0.02)
		end
		fs:ClearAllPoints()
		local indent = line.indent or 0
		fs:SetPoint("TOPLEFT", planChild, "TOPLEFT", 16 + indent, y)
		fs:SetWidth(math.max(40, width - 36 - indent))
		fs:SetText(line.text or " ")
		fs:Show()
		local height = fs:GetStringHeight()
		if not height or height < 8 then
			height = line.title and 22 or 14
		end
		y = y - height - (line.gap or 3)
		used = i
	end
	for i = used + 1, #planLines do
		planLines[i]:Hide()
	end
	local view = planScroll:GetHeight() or 0
	planChild:SetHeight(math.max(view, -y + 24))
	if planSlider then
		local maxScroll = math.max(0, planChild:GetHeight() - view)
		settingPlanSlider = true
		planSlider:SetMinMaxValues(0, math.max(maxScroll, 1))
		planSlider:SetValue(planScroll:GetVerticalScroll() or 0)
		settingPlanSlider = false
		if maxScroll > 1 and planPage and planPage:IsShown() then
			planSlider:Show()
		else
			planSlider:Hide()
		end
	end
end

local function MoneyOrDash(value)
	if not value or value == 0 then
		return "|cff808080—|r"
	end
	return FormatMoney(value)
end

local function RenderPlan()
	local profession = SkillMint.Recipes and SkillMint.Recipes.GetProfessionLabel and SkillMint.Recipes.GetProfessionLabel()
	if profession then
		titleText:SetText("SkillMint — " .. profession)
	else
		titleText:SetText("SkillMint")
	end
	local progress = ProgressText()
	if progress then
		hintText:SetText(progress)
	else
		hintText:SetText("Next 10 skill. Vendor sale is what a merchant pays, with no auction to watch.")
	end
	if not SkillMint.Recipes or not SkillMint.Recipes.IsReady() then
		LayoutPlan({})
		if planEmpty then
			planEmpty:Show()
			planEmpty:SetText("Open a profession.")
		end
		return
	end
	local learned = SkillMint.Recipes.GetLearned() or {}
	local priced = {}
	for i = 1, #learned do
		priced[#priced + 1] = Decorate(learned[i])
	end
	local built = SkillMint.Plan and SkillMint.Plan.Build and SkillMint.Plan.Build(priced)
	if not built then
		LayoutPlan({})
		if planEmpty then
			planEmpty:Show()
			planEmpty:SetText("No skill-up recipes to plan.")
		end
		return
	end
	local lines = {}
	local function AddLine(text, indent, title, gap)
		lines[#lines + 1] = { text = text, indent = indent, title = title, gap = gap }
	end
	local function AddRoute(title, route)
		AddLine(title, 0, true, 6)
		local steps = route and route.steps or {}
		if #steps == 0 then
			AddLine("No priced skill-up for this stretch.", 16, false, 4)
		end
		for s = 1, #steps do
			local step = steps[s]
			AddLine(s .. ". " .. (step.name or "Recipe"), 12, false, 1)
			AddLine(string.format("%d points, %d crafts", step.points or 0, step.crafts or 0), 32, false, 1)
			AddLine("Cost " .. FormatMoney(step.cost), 32, false, 1)
			AddLine("AH sale " .. MoneyOrDash(step.ahSale), 32, false, 1)
			AddLine("Vendor sale " .. MoneyOrDash(step.vendorSale), 32, false, 4)
		end
		AddLine("Materials", 12, true, 4)
		local materials = route and route.materials or {}
		if #materials == 0 then
			AddLine("No materials.", 28, false, 8)
		end
		for m = 1, #materials do
			local mat = materials[m]
			AddLine(mat.name or ("item " .. (mat.itemID or m)), 28, false, 1)
			AddLine(string.format("need %d, have %d, buy %d", mat.need or 0, mat.have or 0, mat.short or 0), 44, false, 1)
			local each = mat.unit and FormatMoney(mat.unit) or "|cff808080—|r"
			local total = mat.total and FormatMoney(mat.total) or "|cff808080—|r"
			AddLine("each " .. each .. "    total " .. total, 44, false, 4)
		end
		AddLine(" ", 0, false, 10)
	end
	local cheap = built.cheap
	local sell = built.sell
	local vendor = built.vendor
	AddRoute(string.format("Cheapest to buy — %d points — %s", cheap.points or 0, FormatMoney(cheap.cost or 0)), cheap)
	AddRoute(string.format("Best to sell — %d points — %s", sell.points or 0, FormatMoney(sell.ahProfit or 0)), sell)
	AddRoute(string.format("Vendor out — %d points — %s", vendor.points or 0, FormatMoney(vendor.vendorProfit or 0)), vendor)
	if planEmpty then
		planEmpty:Hide()
	end
	LayoutPlan(lines)
end

local function RefreshNow()
	if not panel or not panel:IsShown() then
		return
	end
	ApplyTabChrome()
	local planGoalText
	if activeTab == "plan" or activeTab == "recipes" or activeTab == "prices" then
		visible = {}
		if activeTab == "plan" then
			local function MoneyOrDash(value)
				if not value or value == 0 then
					return "|cff808080—|r"
				end
				return FormatMoney(value)
			end
			local function AddSection(id, values)
				visible[#visible + 1] = {
					kind = "section",
					name = values[1],
					recipeID = id,
					values = values,
				}
			end
			local function AddRoute(label, route, highlight)
				local points = route and route.points or 0
				local cost = route and route.cost or 0
				local ah = ""
				local vendor = ""
				if highlight == "ah" then
					ah = FormatMoney(route and route.ahProfit or 0)
				elseif highlight == "vendor" then
					vendor = FormatMoney(route and route.vendorProfit or 0)
				end
				AddSection(label, {
					"|cffffd100" .. label .. "|r",
					tostring(points),
					"",
					FormatMoney(cost),
					ah,
					vendor,
				})
				local steps = route and route.steps or {}
				if #steps == 0 then
					visible[#visible + 1] = {
						kind = "section",
						name = "No priced skill-up for this stretch.",
						recipeID = label .. "-empty",
						values = { "No priced skill-up for this stretch.", "", "", "", "", "" },
					}
				end
				for s = 1, #steps do
					local step = steps[s]
					visible[#visible + 1] = {
						kind = "step",
						recipeID = label .. (step.recipe and step.recipe.recipeID or s),
						name = step.name,
						recipe = step.recipe,
						itemID = step.recipe and step.recipe.outputItemID,
						values = {
							step.name or "",
							tostring(step.points or 0),
							tostring(step.crafts or 0),
							FormatMoney(step.cost),
							MoneyOrDash(step.ahSale),
							MoneyOrDash(step.vendorSale),
						},
					}
				end
				AddSection(label .. "-mats", {
					"|cffffd100Materials|r",
					"need",
					"have",
					"buy",
					"each",
					"total",
				})
				local materials = route and route.materials or {}
				if #materials == 0 then
					visible[#visible + 1] = {
						kind = "section",
						name = "No materials.",
						recipeID = label .. "-no-mats",
						values = { "No materials.", "", "", "", "", "" },
					}
				end
				for m = 1, #materials do
					local mat = materials[m]
					visible[#visible + 1] = {
						kind = "mat",
						recipeID = label .. "-item-" .. (mat.itemID or m),
						name = mat.name or ("item " .. (mat.itemID or m)),
						itemID = mat.itemID,
						unit = mat.unit,
						pointsText = tostring(mat.need),
						craftsText = tostring(mat.have),
						costText = tostring(mat.short),
						values = {
							mat.name or ("item " .. (mat.itemID or m)),
							tostring(mat.need or 0),
							tostring(mat.have or 0),
							tostring(mat.short or 0),
							mat.unit and FormatMoney(mat.unit) or "|cff808080—|r",
							mat.total and FormatMoney(mat.total) or "|cff808080—|r",
						},
					}
				end
			end
			if SkillMint.Recipes and SkillMint.Recipes.IsReady and SkillMint.Recipes.IsReady() then
				local learned = SkillMint.Recipes.GetLearned() or {}
				local priced = {}
				for i = 1, #learned do
					priced[#priced + 1] = Decorate(learned[i])
				end
				local built = SkillMint.Plan and SkillMint.Plan.Build and SkillMint.Plan.Build(priced)
				if built then
					if built.threshold and built.points and built.points > 0 then
						local label = built.fromRanks and "Next trainer rank" or "Next trainer recipes"
						AddSection("trainer-goal", {
							"|cffffd100" .. label .. " at " .. built.threshold .. "|r",
							tostring(built.points),
							"",
							"",
							"",
							"",
						})
						if built.fromRanks then
							planGoalText = string.format("%d points to %d, the next trainer rank.", built.points, built.threshold)
						else
							planGoalText = string.format("%d points to %d, when the trainer teaches the next recipes.", built.points, built.threshold)
						end
						if built.routePoints and built.routePoints < built.points then
							planGoalText = planGoalText .. string.format(" This plan covers %d.", built.routePoints)
						end
					elseif built.ready then
						AddSection("trainer-goal", {
							"|cffffd100The trainer can teach new recipes now.|r",
							"0",
							"",
							"",
							"",
							"",
						})
						planGoalText = "The trainer can teach new recipes now."
					else
						planGoalText = "No later trainer skill was found. Showing the next 10 points."
					end
					if built.routePoints and built.routePoints > 0 then
						local cheap = built.cheap
						local sell = built.sell
						local vendor = built.vendor
						AddRoute("Cheapest to buy", cheap, "cost")
						AddRoute("Best to sell", sell, "ah")
						AddRoute("Vendor out", vendor, "vendor")
					end
				end
			end
		elseif activeTab == "recipes" then
			local catalog = SkillMint.Recipes and SkillMint.Recipes.GetSourceCatalog and SkillMint.Recipes.GetSourceCatalog() or {}
			local currentSkill = SkillMint.Recipes and SkillMint.Recipes.GetSkillLevel and SkillMint.Recipes.GetSkillLevel()
			local fromSkill = recipeFromBox and tonumber(recipeFromBox:GetText() or "")
			local toSkill = recipeToBox and tonumber(recipeToBox:GetText() or "")
			for i = 1, #catalog do
				local row = catalog[i]
				local req
				if row.itemID and SkillMint.Recipes.GetPatternRequiredSkill then
					req = SkillMint.Recipes.GetPatternRequiredSkill(row.itemID)
				end
				if recipeMySkill and req and currentSkill and req > currentSkill then
					row = nil
				end
				if row and recipeMySkill and row.isGrey then
					row = nil
				end
				if row and fromSkill and (not req or req < fromSkill) then
					row = nil
				end
				if row and toSkill and (not req or req > toSkill) then
					row = nil
				end
				if row and recipeSourceFilter ~= "all" and (row.source or "unknown") ~= recipeSourceFilter then
					row = nil
				end
				if row and recipeLockFilter ~= "all" then
					local locked = (row.faction and row.faction ~= "") or (row.reputation and row.reputation ~= "")
					if recipeLockFilter == "locked" and not locked then
						row = nil
					elseif recipeLockFilter == "open" and locked then
						row = nil
					end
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
					if not vendorPrice and row.itemID and SkillMint.Prices and SkillMint.Prices.GetVendorBuyPrice then
						vendorPrice = SkillMint.Prices.GetVendorBuyPrice(row.itemID)
					end
					local ahPrice
					if row.itemID and SkillMint.Prices and SkillMint.Prices.GetAuctionUnitPrice then
						ahPrice = SkillMint.Prices.GetAuctionUnitPrice(row.itemID)
					end
					visible[#visible + 1] = {
						kind = "source",
						recipeID = row.spell or row.name or i,
						name = row.patternName or row.name,
						itemID = row.itemID,
						source = row.source,
						sourceLabel = SourceLabel(row.source),
						location = location,
						skillRequired = req,
						skillSort = row.skillSort,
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
			local ids = SkillMint.Recipes and SkillMint.Recipes.GetPriceItems and SkillMint.Recipes.GetPriceItems(priceFilter, priceSkillOnly) or {}
			for i = 1, #ids do
				local itemID = ids[i]
				local summary = SkillMint.Prices and SkillMint.Prices.Summarize and SkillMint.Prices.Summarize(itemID) or {}
				local latestCopper = summary.latest
				if latestCopper == nil and SkillMint.Prices and SkillMint.Prices.GetAuctionUnitPrice then
					latestCopper = SkillMint.Prices.GetAuctionUnitPrice(itemID)
				end
				visible[#visible + 1] = {
					kind = "price",
					recipeID = itemID,
					itemID = itemID,
					name = (SkillMint.Recipes.GetItemName and SkillMint.Recipes.GetItemName(itemID)) or ("item " .. itemID),
					latest = latestCopper,
					when = summary.when,
					summary = summary,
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
			hintText:SetText("Material and finished-item prices. Hover a row for the trend.")
		elseif activeTab == "plan" then
			hintText:SetText(planGoalText or "No later trainer skill was found. Showing the next 10 points.")
		elseif activeTab == "recipes" then
			hintText:SetText("Unlearned recipes, with source and price. Filter by source and lock.")
		else
			hintText:SetText("Craftable items, with the profit each one should make.")
		end
		if not SkillMint.Recipes or not SkillMint.Recipes.IsReady() then
			emptyText:Show()
			emptyText:SetText("Open a profession.")
		elseif #visible == 0 then
			emptyText:Show()
			if activeTab == "prices" then
				emptyText:SetText("No items for this filter.")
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
		hintText:SetText("Craftable items, with the profit each one should make.")
		emptyText:Show()
		emptyText:SetText("No learned recipes to show.")
	else
		emptyText:Hide()
		hintText:SetText("Craftable items, with the profit each one should make.")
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

local function CreateFilterMenu(width, title, choices, getValue, setValue)
	local button = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
	button:SetSize(width, 22)
	local menu = CreateFrame("Frame", nil, panel, "BackdropTemplate")
	menu:SetFrameStrata("DIALOG")
	menu:SetFrameLevel(200)
	menu:SetPoint("TOPLEFT", button, "BOTTOMLEFT", 0, -2)
	menu:SetWidth(width)
	menu:SetBackdrop({
		bgFile = "Interface\\Buttons\\WHITE8X8",
		edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
		tile = true,
		tileSize = 8,
		edgeSize = 12,
		insets = { left = 3, right = 3, top = 3, bottom = 3 },
	})
	menu:SetBackdropColor(0.08, 0.06, 0.04, 1)
	menu:EnableMouse(true)
	menu:Hide()
	local function RefreshText()
		local current = getValue()
		local label = title
		for i = 1, #choices do
			if choices[i].value == current then
				label = title .. ": " .. choices[i].label
			end
		end
		button:SetText(label)
	end
	local rows = {}
	for i = 1, #choices do
		local choice = choices[i]
		local row = CreateFrame("Button", nil, menu)
		row:SetHeight(18)
		row:SetPoint("TOPLEFT", 6, -6 - (i - 1) * 18)
		row:SetPoint("TOPRIGHT", -6, -6 - (i - 1) * 18)
		row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		row.text:SetAllPoints()
		row.text:SetJustifyH("LEFT")
		row.text:SetText(choice.label)
		row:SetScript("OnClick", function()
			setValue(choice.value)
			menu:Hide()
			if openFilterMenu == menu then
				openFilterMenu = nil
			end
			RefreshText()
			offset = 0
			RequestRefresh()
		end)
		row:SetScript("OnEnter", function()
			row.text:SetTextColor(1, 0.82, 0)
		end)
		row:SetScript("OnLeave", function()
			if choice.value == getValue() then
				row.text:SetTextColor(1, 0.82, 0)
			else
				row.text:SetTextColor(1, 1, 1)
			end
		end)
		rows[i] = row
	end
	menu:SetHeight(12 + #choices * 18)
	button:SetScript("OnClick", function()
		if menu:IsShown() then
			menu:Hide()
			openFilterMenu = nil
			return
		end
		if openFilterMenu and openFilterMenu ~= menu then
			openFilterMenu:Hide()
		end
		local current = getValue()
		for i = 1, #choices do
			if choices[i].value == current then
				rows[i].text:SetTextColor(1, 0.82, 0)
			else
				rows[i].text:SetTextColor(1, 1, 1)
			end
		end
		menu:Show()
		openFilterMenu = menu
	end)
	button:SetScript("OnHide", function()
		menu:Hide()
		if openFilterMenu == menu then
			openFilterMenu = nil
		end
	end)
	RefreshText()
	button:Hide()
	return button
end

local function EnsurePanel()
	if panel then
		return
	end
	panel = CreateFrame("Frame", "SkillMintFrame", UIParent, "BackdropTemplate")
	panel:SetSize(740, 460)
	panel:SetFrameStrata("HIGH")
	panel:SetClampedToScreen(true)
	panel:EnableMouse(true)
	if panel.SetPropagateMouseClicks then
		panel:SetPropagateMouseClicks(false)
	end
	panel:SetBackdrop({
		bgFile = "Interface\\Buttons\\WHITE8X8",
		edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
		tile = true,
		tileSize = 8,
		edgeSize = 32,
		insets = { left = 11, right = 12, top = 12, bottom = 11 },
	})
	panel:SetBackdropColor(0.04, 0.03, 0.02, 1)
	panel:SetBackdropBorderColor(0.7, 0.6, 0.35, 1)
	panel:Hide()

	titleText = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	titleText:SetPoint("TOPLEFT", 18, -14)
	titleText:SetPoint("RIGHT", panel, "RIGHT", -36, 0)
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
	panel.realTabs = true
	panel.numTabs = 4
	local previousTab
	for index, tabName in ipairs(tabNames) do
		local button
		local created = false
		if CreateFrame then
			local ok, frame = pcall(CreateFrame, "Button", "SkillMintFrameTab" .. index, panel, "PanelTabButtonTemplate")
			if ok and frame then
				button = frame
				created = true
			end
		end
		if not button then
			button = CreateFrame("Button", "SkillMintFrameTab" .. index, panel, "UIPanelButtonTemplate")
			button:SetSize(84, 22)
			panel.realTabs = false
		end
		button:SetID(index)
		button.tabName = tabName
		button:SetText(tabLabels[tabName])
		if created and PanelTemplates_TabResize then
			pcall(PanelTemplates_TabResize, button, 8)
		end
		button:ClearAllPoints()
		if previousTab then
			button:SetPoint("LEFT", previousTab, "RIGHT", 0, 0)
		else
			button:SetPoint("TOPLEFT", panel, "TOPLEFT", 12, -34)
		end
		button:SetScript("OnClick", function(self)
			activeTab = self.tabName
			offset = 0
			if planScroll then
				planScroll:SetVerticalScroll(0)
			end
			if PanelTemplates_SetTab and panel.realTabs then
				pcall(PanelTemplates_SetTab, panel, self:GetID())
			end
			RequestRefresh()
		end)
		previousTab = button
		tabButtons[tabName] = button
	end
	if panel.realTabs and PanelTemplates_SetNumTabs then
		PanelTemplates_SetNumTabs(panel, 4)
	end
	if panel.realTabs and PanelTemplates_SetTab then
		pcall(PanelTemplates_SetTab, panel, 1)
	end

	scanButton = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
	scanButton:SetSize(120, 22)
	scanButton:SetPoint("TOPRIGHT", -142, -70)
	scanButton:SetText("Scan materials")
	scanButton:SetScript("OnClick", function()
		if not SkillMint.Prices or not SkillMint.Prices.IsAuctionHouseOpen() then
			SkillMint.Print("Open the auction house, then scan.")
			return
		end
		local started = false
		if activeTab == "recipes" then
			local catalog = SkillMint.Recipes and SkillMint.Recipes.GetSourceCatalog and SkillMint.Recipes.GetSourceCatalog() or {}
			local profession = SkillMint.Recipes and SkillMint.Recipes.GetProfessionName and SkillMint.Recipes.GetProfessionName()
			local patterns = {}
			for i = 1, #catalog do
				local row = catalog[i]
				local query = row.patternName
				if (not query or query == "") and SkillMint.Recipes.PatternLabel then
					query = SkillMint.Recipes.PatternLabel(row.name, profession)
				end
				if query and query ~= "" then
					patterns[#patterns + 1] = {
						name = row.name,
						profession = profession,
						query = query,
					}
				end
			end
			local ok, reason = SkillMint.Prices.StartPatternScan(patterns)
			if ok then
				started = true
			elseif reason == "closed" then
				SkillMint.Print("Open the auction house, then scan.")
			elseif reason == "unsupported" then
				SkillMint.Print("This auction house cannot search pattern names.")
			else
				SkillMint.Print("No recipe items matched for a scan yet.")
			end
		else
			local ids = {}
			if activeTab == "prices" and SkillMint.Recipes and SkillMint.Recipes.GetPriceItems then
				ids = SkillMint.Recipes.GetPriceItems(priceFilter, priceSkillOnly)
			elseif SkillMint.Recipes and SkillMint.Recipes.GetSkillUpItemIDs then
				ids = SkillMint.Recipes.GetSkillUpItemIDs()
			end
			local ok, reason = SkillMint.Prices.StartScan(ids)
			if ok then
				started = true
			elseif reason == "closed" then
				SkillMint.Print("Open the auction house, then scan.")
			else
				SkillMint.Print("No skill-up materials to scan.")
			end
		end
		if started then
			RequestRefresh()
		end
	end)

	searchBox = CreateFrame("EditBox", nil, panel, "InputBoxTemplate")
	searchBox:SetSize(110, 20)
	searchBox:SetPoint("TOPLEFT", 24, -72)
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
	recipeSkillCheck:SetPoint("TOPLEFT", 8, -68)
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

	recipeSourceButton = CreateFilterMenu(130, "Source", {
		{ value = "all", label = "All" },
		{ value = "vendor", label = "Vendor" },
		{ value = "drop", label = "Drop" },
		{ value = "dungeon", label = "Dungeon" },
		{ value = "unknown", label = "Unknown" },
	}, function()
		return recipeSourceFilter
	end, function(value)
		recipeSourceFilter = value
	end)
	recipeLockButton = CreateFilterMenu(118, "Lock", {
		{ value = "all", label = "All" },
		{ value = "open", label = "Open" },
		{ value = "locked", label = "Locked" },
	}, function()
		return recipeLockFilter
	end, function(value)
		recipeLockFilter = value
	end)
	recipeLockButton:SetPoint("RIGHT", scanButton, "LEFT", -8, 0)
	recipeSourceButton:SetPoint("RIGHT", recipeLockButton, "LEFT", -6, 0)
	priceFilterButton = CreateFilterMenu(156, "Show", {
		{ value = "materials", label = "Materials" },
		{ value = "both", label = "Materials and items" },
	}, function()
		return priceFilter
	end, function(value)
		priceFilter = value
	end)
	priceFilterButton:SetPoint("RIGHT", scanButton, "LEFT", -8, 0)
	priceSkillCheck = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
	priceSkillCheck:SetSize(24, 24)
	priceSkillCheck:SetPoint("RIGHT", priceFilterButton, "LEFT", -2, 0)
	priceSkillCheck:SetChecked(false)
	priceSkillCheck:SetScript("OnClick", function(self)
		priceSkillOnly = self:GetChecked() and true or false
		offset = 0
		RequestRefresh()
	end)
	priceSkillCheck.caption = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	priceSkillCheck.caption:SetPoint("RIGHT", priceSkillCheck, "LEFT", -2, 0)
	priceSkillCheck.caption:SetText("Skill-up")
	priceSkillCheck:Hide()
	priceSkillCheck.caption:Hide()

	showGrey = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
	showGrey:SetSize(24, 24)
	showGrey:SetPoint("TOPLEFT", 14, -70)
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
	nextText:SetPoint("TOPLEFT", 130, -72)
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
	searchButton:SetPoint("TOPRIGHT", -16, -70)
	searchButton:SetText("Search missing")
	searchButton:SetScript("OnClick", SearchMissing)

	hintText = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	hintText:SetPoint("TOPLEFT", 18, -98)
	hintText:SetPoint("RIGHT", panel, "RIGHT", -18, 0)
	hintText:SetJustifyH("LEFT")
	hintText:SetTextColor(1, 0.55, 0.2)
	hintText:SetText("")

	local header = CreateFrame("Frame", nil, panel)
	header:SetPoint("TOPLEFT", 16, -116)
	header:SetPoint("TOPRIGHT", -28, -116)
	header:SetHeight(20)
	panel.tableHeader = header
	local headerBg = header:CreateTexture(nil, "BACKGROUND")
	headerBg:SetAllPoints()
	headerBg:SetTexture("Interface\\Buttons\\WHITE8X8")
	headerBg:SetVertexColor(0.18, 0.14, 0.08, 1)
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
					recipeSortAsc = self.sortKey == "name" or self.sortKey == "skillRequired"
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
	scroll:SetPoint("TOPLEFT", 16, -138)
	scroll:SetPoint("BOTTOMRIGHT", -28, 16)
	scroll:EnableMouse(true)
	scroll:EnableMouseWheel(true)
	scroll:SetScript("OnMouseWheel", function(_, delta)
		local step = delta > 0 and -3 or 3
		offset = offset + step
		Paint()
	end)

	slider = CreateFrame("Slider", nil, panel)
	slider:SetOrientation("VERTICAL")
	slider:SetWidth(12)
	slider:SetPoint("TOPRIGHT", -14, -138)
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
		row.stripe = row:CreateTexture(nil, "BACKGROUND", nil, -8)
		row.stripe:SetAllPoints()
		row.stripe:SetTexture("Interface\\Buttons\\WHITE8X8")
		row.stripe:SetVertexColor(0.07, 0.06, 0.05, 1)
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
			cell:SetJustifyH("RIGHT")
			cell:SetWordWrap(false)
			if column then
				cell:SetPoint("LEFT", row, "LEFT", ColumnX(cellIndex + 1), 0)
				cell:SetWidth(column.width - 6)
			end
		end
		row:SetScript("OnClick", function(self)
			local recipe = self.recipe
			if not recipe then
				return
			end
			selectedID = recipe.recipeID
			pinned = true
			Paint()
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
