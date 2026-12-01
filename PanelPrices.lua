local _, SkillMint = ...

local UI = SkillMint.UI

local priceFilter = "both"
local skillOnly = false
local searchBox

local function Tooltip(recipe)
	GameTooltip:SetText(recipe.name or "Item", 1, 1, 1)
	local summary = recipe.summary
	if recipe.noneListed then
		GameTooltip:AddLine("None listed" .. UI.Age(recipe.when), 0.8, 0.8, 0.8)
	elseif recipe.when or recipe.latest then
		GameTooltip:AddLine("Auction " .. UI.Money(recipe.latest) .. UI.Age(recipe.when), 1, 0.82, 0)
		UI.ListedWarning(recipe.listed, nil)
	end
	if not summary or not summary.count or summary.count == 0 then
		GameTooltip:AddLine("No scan in the last 2 weeks.", 0.8, 0.8, 0.8)
	else
		local trend = "Flat"
		if summary.trend == "up" then
			trend = "Up"
		elseif summary.trend == "down" then
			trend = "Down"
		end
		GameTooltip:AddLine("Trend: " .. trend .. "  " .. UI.Money(summary.delta or 0), 1, 0.82, 0)
		GameTooltip:AddLine("Highest: " .. UI.Money(summary.max), 1, 1, 1)
		GameTooltip:AddLine("Lowest: " .. UI.Money(summary.min), 1, 1, 1)
	end
end

local function Search()
	local itemID, reason = SkillMint.Prices.QueueSearch(searchBox:GetText() or "")
	if reason == "closed" then
		SkillMint.Print("Open the auction house, then search.")
	elseif reason == "legacy" then
		SkillMint.Print("This auction house uses the old search, which SkillMint cannot scan.")
	elseif not itemID then
		SkillMint.Print("Could not find that item. Paste an item link or type its exact name.")
	else
		SkillMint.Print("Queued " .. (SkillMint.Recipes.GetItemName(itemID) or ("item " .. itemID)) .. ".")
	end
	UI.Refresh()
end

local function Row(itemID)
	local summary = SkillMint.Prices.Summarize(itemID)
	local quote = SkillMint.Prices.GetQuote(itemID)
	local latest = quote.price
	if latest == nil and not quote.none then
		latest = summary.latest
	end
	local when = quote.when or summary.when
	local name = SkillMint.Recipes.GetItemName(itemID) or ("item " .. itemID)
	local price = UI.UNKNOWN
	if quote.none then
		price = "none"
	elseif latest then
		price = UI.Money(latest)
	end
	return {
		id = itemID,
		itemID = itemID,
		name = name,
		latest = latest,
		when = when,
		listed = quote.quantity,
		noneListed = quote.none or false,
		summary = summary,
		values = { name, price, UI.When(when) },
	}
end

UI.AddTab({
	key = "prices",
	label = "Prices",
	order = 6,
	columns = {
		{ key = "name", label = "Item", width = 250, firstAsc = true },
		{ key = "latest", label = "Latest", width = 100 },
		{ key = "when", label = "When", width = 108 },
	},
	sortKey = "latest",
	sortAsc = false,
	scanLabel = "Scan materials",
	scan = function()
		local ok, reason = SkillMint.Prices.StartScan(SkillMint.Recipes.GetPriceItems(priceFilter, skillOnly))
		UI.ReportScan(ok, reason, { empty = "No items to scan for this filter." })
	end,
	build = function(panel, scanButton)
		searchBox = UI.EditBox(panel, 110, 20)
		searchBox:SetPoint("TOPLEFT", 24, -72)
		local go = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
		go:SetSize(70, 22)
		go:SetPoint("LEFT", searchBox, "RIGHT", 6, 0)
		go:SetText("Search")
		go:SetScript("OnClick", Search)
		searchBox:SetScript("OnEnterPressed", function(self)
			self:ClearFocus()
			Search()
		end)
		local filter = UI.FilterMenu(220, "Show", {
			{ value = "materials", label = "Materials" },
			{ value = "both", label = "Materials and items" },
		}, function()
			return priceFilter
		end, function(value)
			priceFilter = value
		end)
		filter:SetPoint("RIGHT", scanButton, "LEFT", -8, 0)
		local skill = UI.Check(panel, "Skill-up", function(on)
			skillOnly = on
		end, true)
		skill:SetPoint("RIGHT", filter, "LEFT", -2, 0)
		return { searchBox, go, filter, skill, skill.caption }
	end,
	tooltip = Tooltip,
	update = function()
		local ids = SkillMint.Recipes.GetPriceItems(priceFilter, skillOnly)
		local rows = {}
		for i = 1, #ids do
			rows[#rows + 1] = Row(ids[i])
		end
		return rows, "Material and finished-item prices. Hover a row for the trend.", "No items for this filter."
	end,
})
