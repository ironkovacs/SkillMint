local _, SkillMint = ...

local Plan = {}
SkillMint.Plan = Plan

local POINTS = 10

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

local function Remaining(recipe, skill)
	if recipe.maxTrivialLevel and skill and recipe.maxTrivialLevel > skill then
		return recipe.maxTrivialLevel - skill
	end
	return POINTS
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

local function Route(pool, skill, key, wantLow)
	local used = {}
	local left = POINTS
	local steps = {}
	local cost = 0
	local sale = 0
	local guard = 0
	while left > 0 and guard < 30 do
		guard = guard + 1
		local recipe = Pick(pool, used, key, wantLow)
		if not recipe then
			break
		end
		used[recipe.recipeID] = true
		local per = PerCraft(recipe)
		local room = Remaining(recipe, skill)
		if per > 0 and room > 0 and recipe.cost then
			local points = math.min(left, room)
			local crafts = math.ceil(points / per)
			local stepCost = recipe.cost * crafts
			local stepSale = (recipe.sale or 0) * crafts
			if recipe.noSale then
				stepSale = 0
			end
			steps[#steps + 1] = {
				recipe = recipe,
				name = recipe.name,
				points = points,
				crafts = crafts,
				cost = stepCost,
				sale = stepSale,
				profit = stepSale - stepCost,
			}
			cost = cost + stepCost
			sale = sale + stepSale
			left = left - points
		end
	end
	return {
		steps = steps,
		materials = Materials(steps),
		points = POINTS - left,
		cost = cost,
		sale = sale,
		profit = sale - cost,
	}
end

function Plan.Build(recipes)
	local skill = SkillMint.Recipes and SkillMint.Recipes.GetSkillLevel and SkillMint.Recipes.GetSkillLevel()
	local pool = {}
	local skipped = 0
	for i = 1, #(recipes or {}) do
		local recipe = recipes[i]
		local per = PerCraft(recipe)
		if recipe.chance and recipe.chance > 0 and not recipe.isGrey and per > 0 then
			if recipe.cost then
				recipe.costPerSkill = recipe.cost / per
				pool[#pool + 1] = recipe
			else
				skipped = skipped + 1
			end
		end
	end
	return {
		skill = skill,
		target = skill and (skill + POINTS) or nil,
		skipped = skipped,
		cheap = Route(pool, skill, "costPerSkill", true),
		sell = Route(pool, skill, "goldPerSkill", false),
	}
end
