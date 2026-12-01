local _, SkillMint = ...

local UI = SkillMint.UI

local function StepTooltip(recipe)
	UI.ItemTooltip(recipe.itemID, recipe.name or "Item")
	GameTooltip:AddLine(" ")
	local cost = recipe.stepCost
	if cost then
		local crafts = recipe.stepCrafts or 1
		if crafts > 1 then
			GameTooltip:AddLine(string.format("Cost for %d crafts: %s", crafts, UI.Money(cost)), 1, 0.82, 0)
		else
			GameTooltip:AddLine("Cost: " .. UI.Money(cost), 1, 0.82, 0)
		end
	end
	local function SaleLine(label, sale)
		if not cost then
			return
		end
		if not sale then
			GameTooltip:AddLine(label .. ": no price", 0.8, 0.8, 0.8)
			return
		end
		local profit = sale - cost
		GameTooltip:AddLine(label .. " sale: " .. UI.Money(sale), 1, 1, 1)
		if profit >= 0 then
			GameTooltip:AddLine(label .. " profit: " .. UI.Money(profit), 0.45, 0.9, 0.45)
		else
			GameTooltip:AddLine(label .. " loss: " .. UI.Money(-profit), 1, 0.35, 0.35)
		end
	end
	SaleLine("Auction", recipe.stepAh)
	SaleLine("Vendor", recipe.stepVendor)
end

local function Tooltip(recipe)
	if recipe.kind == "step" then
		StepTooltip(recipe)
	elseif recipe.kind == "mat" then
		local mat = recipe.material
		GameTooltip:SetText(recipe.name, 1, 1, 1)
		GameTooltip:AddLine(string.format("Need %d, have %d, buy %d", mat.need or 0, mat.have or 0, mat.short or 0), 1, 0.82, 0)
		if mat.unit then
			GameTooltip:AddLine("Each: " .. UI.Money(mat.unit), 1, 1, 1)
		end
	elseif recipe.detail then
		GameTooltip:SetText(recipe.name, 1, 1, 1)
		for i = 1, #recipe.detail do
			GameTooltip:AddLine(recipe.detail[i], 1, 0.82, 0, true)
		end
	else
		return false
	end
end

local function Gold(text)
	return "|cffffd100" .. text .. "|r"
end

local function Add(rows, id, values, extra)
	local row = extra or { kind = "section" }
	row.id = id
	row.name = row.name or values[1]
	row.values = values
	rows[#rows + 1] = row
end

local function Money(value)
	return value and UI.Money(value) or UI.DASH
end

local function AddRoute(rows, label, route, bestToSell)
	local detail
	if not bestToSell then
		detail = {
			"Picked by the lowest material cost. Vendor sales do not affect the choice.",
			"Materials: " .. Money(route.cost),
			"Back from a vendor: " .. Money(route.vendorSale),
			"Net cost: " .. Money(route.netCost),
		}
	end
	Add(rows, label, {
		Gold(label),
		tostring(route.points or 0),
		"",
		Money(route.cost),
		bestToSell and Money(route.ahProfit) or "",
		bestToSell and "" or UI.MoneyOrDash(route.vendorSale),
	}, { kind = "section", name = label, detail = detail })
	if not bestToSell and route.netCost then
		Add(rows, label .. "-net", { "Net cost after vendor sales", "", "", Money(route.netCost), "", "" })
	end
	if #route.steps == 0 then
		Add(rows, label .. "-empty", { "No priced skill-up for this stretch.", "", "", "", "", "" })
	end
	for s = 1, #route.steps do
		local step = route.steps[s]
		Add(rows, label .. step.recipe.recipeID, {
			step.name or "",
			tostring(step.points or 0),
			tostring(step.crafts or 0),
			Money(step.cost),
			UI.MoneyOrDash(step.ahSale),
			UI.MoneyOrDash(step.vendorSale),
		}, {
			kind = "step",
			name = step.name,
			itemID = step.recipe.outputItemID,
			stepCost = step.cost,
			stepCrafts = step.crafts,
			stepAh = step.ahSale,
			stepVendor = step.vendorSale,
		})
	end
	Add(rows, label .. "-mats", { Gold("Materials"), "need", "have", "buy", "each", "total" })
	if #route.materials == 0 then
		Add(rows, label .. "-no-mats", { "No materials.", "", "", "", "", "" })
	end
	for m = 1, #route.materials do
		local mat = route.materials[m]
		local name = mat.name or SkillMint.Recipes.GetItemName(mat.itemID) or ("item " .. mat.itemID)
		Add(rows, label .. "-item-" .. mat.itemID, {
			name,
			tostring(mat.need or 0),
			tostring(mat.have or 0),
			tostring(mat.short or 0),
			Money(mat.unit),
			Money(mat.total),
		}, { kind = "mat", name = name, itemID = mat.itemID, material = mat })
	end
end

local function RankText(rank)
	local from = { book = "from a book", quest = "from a quest", trainer = "at a trainer" }
	local text = string.format("%s (up to %d) %s at skill %d", rank.name, rank.cap, from[rank.via], rank.skill)
	if rank.level then
		text = text .. ", character level " .. rank.level
	end
	return text
end

-- The rows and the hint that describe the next trainer goal.
local function AddGoal(rows, built)
	local goal = built.goal
	local skill = built.skill
	local hint
	if goal.threshold then
		Add(rows, "trainer-goal", { Gold("Next trainer recipes at " .. goal.threshold), tostring(goal.threshold - skill), "", "", "", "" },
			{ kind = "section", name = "Next trainer recipes", detail = goal.names })
		hint = string.format("%d points to %d, when the trainer teaches the next recipes.", goal.threshold - skill, goal.threshold)
	end
	if goal.rank then
		Add(rows, "rank-goal", { Gold("Next rank: " .. goal.rank.name .. " at " .. goal.rank.skill), "", "", "", "", "" },
			{ kind = "section", name = "Next rank", detail = { RankText(goal.rank) } })
		if built.points == 0 then
			hint = "Skill is at its cap. Train " .. RankText(goal.rank) .. "."
		elseif goal.rankReady then
			hint = "You can train " .. goal.rank.name .. " now. " .. (hint or "")
		end
	end
	if goal.ready then
		Add(rows, "ready", { Gold("The trainer can teach new recipes now."), "", "", "", "", "" })
		hint = hint or "The trainer can teach new recipes now."
	end
	if skill and skill >= SkillMint.MAX_SKILL then
		return "Maximum skill reached."
	end
	if hint and built.routePoints > 0 and built.routePoints < built.points then
		hint = hint .. string.format(" This plan covers %d.", built.routePoints)
	end
	return hint or string.format("Showing the next %d points.", built.routePoints)
end

UI.AddTab({
	key = "plan",
	label = "Plan",
	order = 2,
	columns = {
		{ key = "name", label = "Recipe", width = 210, nosort = true },
		{ key = "points", label = "Points", width = 48, nosort = true },
		{ key = "crafts", label = "Crafts", width = 48, nosort = true },
		{ key = "cost", label = "Cost", width = 100, nosort = true },
		{ key = "ah", label = "AH sale", width = 110, nosort = true },
		{ key = "vendor", label = "Vendor", width = 100, nosort = true },
	},
	tooltip = Tooltip,
	update = function()
		local built = SkillMint.Plan.Build(UI.LearnedRecipes())
		local rows = {}
		local hint = AddGoal(rows, built)
		if built.routePoints > 0 then
			AddRoute(rows, "Cheapest to buy", built.cheap, false)
			AddRoute(rows, "Best to sell", built.sell, true)
		end
		return rows, hint, "No skill-up recipes to plan."
	end,
})
