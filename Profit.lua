local _, SkillMint = ...

local Profit = {}
SkillMint.Profit = Profit

local function MissingName(recipe, itemID, name)
	if name and name ~= "" then
		return name
	end
	if recipe and recipe.name and not itemID then
		return recipe.name
	end
	if itemID then
		return "item " .. itemID
	end
	return "item"
end

function Profit.Evaluate(recipe)
	local result = {
		cost = 0,
		sale = nil,
		ahSale = nil,
		vendorSale = nil,
		noSale = false,
		profit = nil,
		goldPerSkill = nil,
		priceUnknown = false,
		missingNames = {},
	}
	if type(recipe) ~= "table" then
		result.cost = nil
		result.priceUnknown = true
		return result
	end

	local prices = SkillMint.Prices
	if recipe.isEnchant then
		result.noSale = true
	end
	if recipe.schematicFailed or recipe.blocked or not prices then
		result.cost = nil
		result.priceUnknown = true
		result.missingNames[1] = recipe.name or "recipe"
		return result
	end

	local cost = 0
	local costKnown = true
	for _, reagent in ipairs(recipe.reagents or {}) do
		prices.Consider(reagent.itemID)
		local quantity = reagent.quantityRequired or 1
		local lineCost = prices.GetReagentCost(reagent.itemID, quantity)
		if not lineCost then
			costKnown = false
			result.missingNames[#result.missingNames + 1] = MissingName(recipe, reagent.itemID, reagent.name)
		else
			cost = cost + lineCost
		end
	end
	if costKnown then
		result.cost = math.floor(cost + 0.5)
	else
		result.cost = nil
		result.priceUnknown = true
	end

	if recipe.isEnchant then
		result.noSale = true
		result.sale = nil
	else
		local itemID = recipe.outputItemID
		if not itemID then
			result.priceUnknown = true
			result.missingNames[#result.missingNames + 1] = MissingName(recipe, nil, recipe.name)
		else
			prices.Consider(itemID)
			local auction = prices.GetAuctionUnitPrice(itemID)
			local vendorSell = prices.GetVendorSellPrice(itemID)
			local count = recipe.outputCount or 1
			if count <= 0 then
				count = 1
			end
			local unit
			if auction and auction > 0 then
				unit = auction * (SkillMint.AH_CUT or 0.95)
				result.ahSale = unit * count
			end
			if vendorSell and vendorSell > 0 then
				result.vendorSale = vendorSell * count
				if unit == nil or vendorSell > unit then
					unit = vendorSell
				end
			elseif vendorSell and unit == nil then
				unit = vendorSell
			end
			if unit ~= nil then
				result.sale = unit * count
			elseif vendorSell == nil and not auction then
				result.priceUnknown = true
				result.missingNames[#result.missingNames + 1] = MissingName(recipe, itemID, recipe.name)
			else
				result.sale = 0
			end
		end
	end

	if result.priceUnknown or result.cost == nil then
		return result
	end

	local saleValue = result.sale or 0
	if result.noSale then
		saleValue = 0
	end
	result.profit = saleValue - result.cost
	local skillUps = recipe.numSkillUps
	if type(skillUps) ~= "number" or skillUps < 1 then
		skillUps = 1
	end
	if recipe.chance and recipe.chance > 0 then
		result.goldPerSkill = result.profit / (recipe.chance * skillUps)
	end
	return result
end

function Profit.PickNext(recipes)
	local best
	for i = 1, #(recipes or {}) do
		local recipe = recipes[i]
		local value = recipe.goldPerSkill
		if not recipe.isGrey and recipe.craftable and not recipe.priceUnknown and recipe.chance and recipe.chance > 0 and value ~= nil then
			if not best or value > best.goldPerSkill or (value == best.goldPerSkill and (recipe.name or "") < (best.name or "")) then
				best = recipe
			end
		end
	end
	return best
end
