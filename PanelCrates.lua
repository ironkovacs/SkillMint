local _, SkillMint = ...

local UI = SkillMint.UI

local rankFilter = "all"
local hasCrateOnly = false
local hasMaterialsOnly = false

local function Tooltip(recipe)
	UI.ItemTooltip(recipe.itemID, recipe.name or "Crate")
	GameTooltip:AddLine(" ")
	GameTooltip:AddLine(string.format("%s, opens at level %d", recipe.rank or "Crate", recipe.level or 0), 1, 0.82, 0)
	local reward = (recipe.favor or 0) .. " Merchant's Favor"
	if recipe.silver then
		reward = reward .. " and " .. UI.Money(recipe.silver)
	end
	GameTooltip:AddLine("Turn-in: " .. reward, 1, 0.82, 0)
	if recipe.hasCrate then
		GameTooltip:AddLine("This crate is in your bags", 0.45, 0.9, 0.45)
	end
	if recipe.cratePrice then
		GameTooltip:AddLine("Empty crate: " .. UI.Money(recipe.cratePrice), 1, 0.82, 0)
	elseif recipe.crateNone then
		GameTooltip:AddLine("Empty crate: none listed", 0.8, 0.8, 0.8)
	else
		GameTooltip:AddLine("Empty crate has no auction price yet. Scan crates at the auction house.", 1, 0.55, 0.2, true)
	end
	if recipe.totalCost then
		GameTooltip:AddLine("Total: " .. UI.Money(recipe.totalCost) .. " for " .. (recipe.favor or 0) .. " Favor", 1, 0.82, 0)
	end
	GameTooltip:AddLine("Total is the empty crate plus the cheapest fill. Cost/Favor divides it by the Favor paid.", 0.7, 0.7, 0.7, true)
	GameTooltip:AddLine(" ")
	GameTooltip:AddLine("One of these fills it", 1, 1, 1)
	for _, fill in ipairs(recipe.fills or {}) do
		local line = string.format("%d %s", fill.quantity or 0, fill.name or "item")
		if fill.inBags then
			line = line .. " (in bags)"
		end
		local quote = fill.quote
		local price = "  no price yet"
		local priceR, priceG, priceB = 1, 0.55, 0.2
		if fill.cost then
			price = "  " .. UI.Money(fill.cost) .. ((quote and not quote.none and UI.Age(quote.when)) or "")
			priceR, priceG, priceB = 0.75, 0.75, 0.75
		elseif fill.short then
			price = "  not enough listed"
		elseif quote and quote.none then
			price = "  none listed" .. UI.Age(quote.when)
			priceR, priceG, priceB = 0.8, 0.8, 0.8
		end
		if fill.cheapest then
			GameTooltip:AddLine(line .. "  cheapest", 1, 0.86, 0.2)
			GameTooltip:AddLine(price, 1, 0.86, 0.2)
		elseif fill.inBags then
			GameTooltip:AddLine(line, 0.45, 0.9, 0.45)
			GameTooltip:AddLine(price, priceR, priceG, priceB)
		else
			GameTooltip:AddLine(line, 1, 1, 1)
			GameTooltip:AddLine(price, priceR, priceG, priceB)
		end
		if fill.cheapest and fill.vendor and fill.cost and fill.vendor < fill.cost then
			GameTooltip:AddLine("  vendor " .. UI.Money(fill.vendor), 0.7, 0.7, 0.7)
		end
		if quote and fill.cost and not quote.none then
			UI.ListedWarning(quote.quantity, fill.quantity)
		end
	end
end

local function Row(row)
	if rankFilter ~= "all" and row.rankKey ~= rankFilter then
		return nil
	end
	if (hasCrateOnly and not row.hasCrate) or (hasMaterialsOnly and not row.hasMaterials) then
		return nil
	end
	local fillName, fillQty = row.fillName, row.fillQty
	local inBags = row.fillInBags
	-- With no priced fill, show one that is already in the bags.
	if not fillName and row.hasMaterials then
		for i = 1, #row.fills do
			if row.fills[i].inBags then
				fillName, fillQty, inBags = row.fills[i].name, row.fills[i].quantity, true
				break
			end
		end
	end
	local material = fillName and string.format("%d %s", fillQty or 0, fillName) or UI.DASH
	local price = row.fillCost and UI.Money(row.fillCost) or (fillName and "none" or UI.DASH)
	-- Green marks the fill shown only when that fill is in the bags.
	if inBags then
		material = UI.Green(material)
		if row.fillCost then
			price = UI.Green(price)
		end
	end
	row.id = row.name
	row.fillName = fillName
	row.values = {
		row.hasCrate and UI.Green(row.name) or row.name,
		UI.ValueOrDash(row.favor),
		material,
		price,
		row.cratePrice and UI.Money(row.cratePrice) or (row.crateNone and "none" or UI.DASH),
		row.totalCost and UI.Money(row.totalCost) or UI.DASH,
		row.goldPerFavor and UI.Money(row.goldPerFavor) or UI.DASH,
	}
	return row
end

UI.AddTab({
	key = "crates",
	label = "Crates",
	order = 4,
	columns = {
		{ key = "name", label = "Crate", width = 150, firstAsc = true },
		{ key = "favor", label = "Favor", width = 40, firstAsc = true },
		{ key = "fillName", label = "Material", width = 140, justify = "LEFT", firstAsc = true },
		{ key = "fillCost", label = "Mats", width = 92, firstAsc = true },
		{ key = "cratePrice", label = "Crate AH", width = 92, firstAsc = true },
		{ key = "totalCost", label = "Total", width = 92, firstAsc = true },
		{ key = "goldPerFavor", label = "Cost/Favor", width = 90, firstAsc = true },
	},
	sortKey = "goldPerFavor",
	sortAsc = true,
	needsProfession = false,
	scanLabel = "Scan crates",
	scan = function()
		local ok, reason = SkillMint.Prices.StartPatternScan(SkillMint.Commerce.ScanEntries())
		UI.ReportScan(ok, reason, {
			unsupported = "This auction house cannot search crate names.",
			empty = "No crate materials to scan.",
		})
	end,
	build = function(panel, scanButton)
		local rank = UI.FilterMenu(156, "Rank", {
			{ value = "all", label = "All" },
			{ value = "apprentice", label = "Apprentice" },
			{ value = "journeyman", label = "Journeyman" },
			{ value = "expert", label = "Expert" },
			{ value = "artisan", label = "Artisan" },
		}, function()
			return rankFilter
		end, function(value)
			rankFilter = value
		end)
		rank:SetPoint("RIGHT", scanButton, "LEFT", -8, 0)
		local crate = UI.Check(panel, "Has crate", function(on)
			hasCrateOnly = on
		end)
		crate:SetPoint("TOPLEFT", 8, -68)
		local mats = UI.Check(panel, "Has materials", function(on)
			hasMaterialsOnly = on
		end)
		mats:SetPoint("LEFT", crate.caption, "RIGHT", 10, 0)
		return { rank, crate, crate.caption, mats, mats.caption }
	end,
	tooltip = Tooltip,
	update = function()
		local all = SkillMint.Commerce.CrateRows()
		local rows = {}
		for i = 1, #all do
			rows[#rows + 1] = Row(all[i])
		end
		return rows,
			"Cost/Favor is the empty crate plus the cheapest fill, per Favor. The first Shipping Label is 50 Merchant's Favor, once per character.",
			"No crates for this filter."
	end,
})
