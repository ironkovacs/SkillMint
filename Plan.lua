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

local function Remaining(recipe, skill, budget)
	if recipe.maxTrivialLevel and skill and recipe.maxTrivialLevel > skill then
		return recipe.maxTrivialLevel - skill
	end
	return budget
end

local function Pick(pool, used, key, wantLow)
	local best
	local bestValue
	for i = 1, #pool do
		local recipe = pool[i]
		if not used[recipe.recipeID] then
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
		local unit = SkillMint.Prices and SkillMint.Prices.GetReagentUnitPrice(row.itemID)
		row.unit = unit
		if unit and row.short > 0 then
			row.total = unit * row.short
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

local function Route(pool, skill, key, wantLow, budget)
	local used = {}
	local left = budget
	local steps = {}
	local cost = 0
	local ahSale = 0
	local vendorSale = 0
	local guard = 0
	local guardMax = math.max(budget, 30)
	while left > 0 and guard < guardMax do
		guard = guard + 1
		local recipe = Pick(pool, used, key, wantLow)
		if not recipe then
			break
		end
		used[recipe.recipeID] = true
		local per = PerCraft(recipe)
		local room = Remaining(recipe, skill, budget)
		if per > 0 and room > 0 and recipe.cost then
			local points = math.min(left, room)
			local crafts = math.ceil(points / per)
			local stepCost = recipe.cost * crafts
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
				cost = stepCost,
				ahSale = stepAh,
				vendorSale = stepVendor,
			}
			cost = cost + stepCost
			ahSale = ahSale + (stepAh or 0)
			vendorSale = vendorSale + (stepVendor or 0)
			left = left - points
		end
	end
	return {
		steps = steps,
		materials = Materials(steps),
		points = budget - left,
		cost = cost,
		ahSale = ahSale,
		vendorSale = vendorSale,
		ahProfit = ahSale - cost,
		vendorProfit = vendorSale - cost,
	}
end

function Plan.Build(recipes)
	local skill = SkillMint.Recipes and SkillMint.Recipes.GetSkillLevel and SkillMint.Recipes.GetSkillLevel()
	local goal = SkillMint.Recipes and SkillMint.Recipes.GetNextTrainerGoal and SkillMint.Recipes.GetNextTrainerGoal()
	local points = goal and goal.points or POINTS
	if type(points) ~= "number" or points < 1 then
		points = goal and goal.ready and 0 or POINTS
	end
	local routePoints = points
	if routePoints > ROUTE_CAP then
		routePoints = ROUTE_CAP
	end
	local pool = {}
	local skipped = 0
	for i = 1, #(recipes or {}) do
		local recipe = recipes[i]
		local per = PerCraft(recipe)
		if recipe.chance and recipe.chance > 0 and not recipe.isGrey and per > 0 then
			if recipe.cost then
				recipe.costPerSkill = recipe.cost / per
				if recipe.ahSale then
					recipe.ahGoldPerSkill = (recipe.ahSale - recipe.cost) / per
				end
				if recipe.vendorSale then
					recipe.vendorGoldPerSkill = (recipe.vendorSale - recipe.cost) / per
				end
				pool[#pool + 1] = recipe
			else
				skipped = skipped + 1
			end
		end
	end
	local cheap, sell, vendor
	if routePoints > 0 then
		cheap = Route(pool, skill, "costPerSkill", true, routePoints)
		sell = Route(pool, skill, "ahGoldPerSkill", false, routePoints)
		vendor = Route(pool, skill, "vendorGoldPerSkill", false, routePoints)
	end
	return {
		skill = skill,
		threshold = goal and goal.threshold,
		points = points,
		routePoints = routePoints,
		ready = goal and goal.ready or false,
		fallback = goal and goal.fallback or false,
		fromRanks = goal and goal.fromRanks or false,
		names = goal and goal.names or {},
		target = skill and goal and goal.threshold or (skill and (skill + points)),
		skipped = skipped,
		cheap = cheap,
		sell = sell,
		vendor = vendor,
	}
end
