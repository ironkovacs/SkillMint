local _, SkillMint = ...

local Plan = {}
SkillMint.Plan = Plan

local POINTS = 10
local ROUTE_CAP = 20

local function PerCraft(recipe)
	local ups = recipe.numSkillUps or 1
	if type(ups) ~= "number" or ups < 1 then
		ups = 1
	end
	local chance = recipe.chance or 0
	if chance <= 0 then
		return 0
	end
	return ups * chance
end

-- Cheapest or most profitable recipe that still gives skill at the given level.
local function Pick(pool, used, key, wantLow, at)
	local best
	local bestValue
	for i = 1, #pool do
		local recipe = pool[i]
		local grey = recipe.maxTrivialLevel
		if not used[recipe.recipeID] and (not grey or grey <= 0 or grey > at) then
			local value = recipe[key]
			if value ~= nil and (not best or (wantLow and value < bestValue) or ((not wantLow) and value > bestValue)) then
				best = recipe
				bestValue = value
			end
		end
	end
	return best
end

local function Materials(steps)
	local totals = {}
	local order = {}
	for i = 1, #steps do
		local step = steps[i]
		local reagents = step.recipe.reagents or {}
		for r = 1, #reagents do
			local reagent = reagents[r]
			local itemID = reagent.itemID
			if itemID then
				if not totals[itemID] then
					totals[itemID] = {
						itemID = itemID,
						name = reagent.name,
						need = 0,
						have = reagent.bagCount or 0,
					}
					order[#order + 1] = itemID
				end
				totals[itemID].need = totals[itemID].need + ((reagent.quantityRequired or 1) * step.crafts)
			end
		end
	end
	local list = {}
	for i = 1, #order do
		local row = totals[order[i]]
		row.short = row.need - row.have
		if row.short < 0 then
			row.short = 0
		end
		local prices = SkillMint.Prices
		local unit = prices and prices.GetReagentUnitPrice(row.itemID)
		row.unit = unit
		if unit and row.short > 0 then
			row.total = prices.GetReagentCost(row.itemID, row.short)
		elseif unit then
			row.total = 0
		end
		list[#list + 1] = row
	end
	table.sort(list, function(a, b)
		return (a.name or "") < (b.name or "")
	end)
	return list
end

local function StepCost(recipe, crafts)
	local prices = SkillMint.Prices
	local total = 0
	for _, reagent in ipairs(recipe.reagents or {}) do
		local amount = prices and prices.GetReagentCost(reagent.itemID, (reagent.quantityRequired or 1) * crafts)
		if not amount then
			return nil
		end
		total = total + amount
	end
	return total
end

-- Walks the skill upward, so each recipe only covers the points left before it turns grey.
local function Route(pool, skill, key, wantLow, budget)
	local used = {}
	local reached = 0
	local steps = {}
	local ahSale = 0
	local vendorSale = 0
	while reached < budget do
		local at = (skill or 0) + reached
		local recipe = Pick(pool, used, key, wantLow, at)
		if not recipe then
			break
		end
		used[recipe.recipeID] = true
		local points = budget - reached
		local grey = recipe.maxTrivialLevel
		if skill and grey and grey > 0 then
			points = math.min(points, grey - at)
		end
		local crafts = math.ceil(points / PerCraft(recipe))
		local stepAh
		local stepVendor
		if not recipe.noSale and recipe.ahSale then
			stepAh = recipe.ahSale * crafts
		end
		if not recipe.noSale and recipe.vendorSale then
			stepVendor = recipe.vendorSale * crafts
		end
		steps[#steps + 1] = {
			recipe = recipe,
			name = recipe.name,
			points = points,
			crafts = crafts,
			cost = StepCost(recipe, crafts),
			ahSale = stepAh,
			vendorSale = stepVendor,
		}
		ahSale = ahSale + (stepAh or 0)
		vendorSale = vendorSale + (stepVendor or 0)
		reached = reached + points
	end
	local materials = Materials(steps)
	-- An empty route has no cost, which is not the same as free.
	local cost = #steps > 0 and 0 or nil
	for i = 1, #materials do
		local prices = SkillMint.Prices
		local amount = prices and prices.GetReagentCost(materials[i].itemID, materials[i].need)
		if not amount or not cost then
			cost = nil
			break
		end
		cost = cost + amount
	end
	return {
		steps = steps,
		materials = materials,
		points = reached,
		cost = cost,
		ahSale = ahSale,
		vendorSale = vendorSale,
		ahProfit = cost and ahSale - cost or nil,
		-- What the materials cost after selling the crafts to a vendor.
		netCost = cost and cost - vendorSale or nil,
	}
end

function Plan.Build(recipes)
	local recipesApi = SkillMint.Recipes
	local skill = recipesApi and recipesApi.GetSkillLevel and recipesApi.GetSkillLevel()
	local goal = recipesApi and recipesApi.GetNextTrainerGoal and recipesApi.GetNextTrainerGoal() or {}
	-- Aim for the next trainer recipe, but never past the current rank cap.
	local cap = goal.cap or SkillMint.MAX_SKILL or 300
	local points = POINTS
	if skill then
		local target = goal.threshold or (skill + POINTS)
		points = math.max(0, math.min(target, cap) - skill)
	end
	local routePoints = math.min(points, ROUTE_CAP)
	local pool = {}
	local skipped = 0
	for i = 1, #(recipes or {}) do
		local recipe = recipes[i]
		local per = PerCraft(recipe)
		if per > 0 and not recipe.isGrey then
			if recipe.cost then
				recipe.costPerSkill = recipe.cost / per
				recipe.ahGoldPerSkill = recipe.ahSale and (recipe.ahSale - recipe.cost) / per or nil
				pool[#pool + 1] = recipe
			else
				skipped = skipped + 1
			end
		end
	end
	local cheap, sell
	if routePoints > 0 then
		cheap = Route(pool, skill, "costPerSkill", true, routePoints)
		sell = Route(pool, skill, "ahGoldPerSkill", false, routePoints)
	end
	return {
		skill = skill,
		goal = goal,
		points = points,
		routePoints = routePoints,
		skipped = skipped,
		cheap = cheap,
		sell = sell,
	}
end
