local _, SkillMint = ...

local UI = SkillMint.UI

local function Tooltip(recipe)
	if not UI.ItemTooltip(recipe.itemID, recipe.patternName or recipe.name or "Recipe") then
		GameTooltip:AddLine("Binds on pickup", 1, 0.8, 0.4)
		if recipe.skill then
			GameTooltip:AddLine("Requires skill " .. recipe.skill, 1, 0.82, 0)
		end
	end
	GameTooltip:AddLine(" ")
	GameTooltip:AddLine((recipe.favor or 0) .. " Merchant's Favor", 1, 0.82, 0)
	if recipe.reputation then
		GameTooltip:AddLine(recipe.reputation .. " with the camp", 1, 0.4, 0.4)
	else
		GameTooltip:AddLine("No reputation required", 0.8, 0.8, 0.8)
	end
	GameTooltip:AddLine("Reputation comes from Craftsman's Writs.", 0.7, 0.7, 0.7, true)
end

UI.AddTab({
	key = "merchant",
	label = "Merchant",
	order = 5,
	columns = {
		{ key = "name", label = "Recipe", width = 360, firstAsc = true },
		{ key = "skill", label = "Skill", width = 64, firstAsc = true },
		{ key = "favor", label = "Favor", width = 72, firstAsc = true },
		{ key = "repOrder", label = "Rep", width = 110, firstAsc = true },
	},
	sortKey = "skill",
	sortAsc = true,
	tooltip = Tooltip,
	update = function()
		local recipes = SkillMint.Recipes
		local profession = recipes.GetProfessionName()
		local catalog = SkillMint.Commerce.RecipesFor(profession)
		local learned = {}
		local known = recipes.GetLearned()
		for i = 1, #known do
			learned[known[i].name:lower()] = true
		end
		local rows = {}
		for i = 1, #catalog do
			local row = catalog[i]
			if not learned[row.name:lower()] and UI.PassesSkillFilter(row.skill) then
				local itemID = row.itemID
				if itemID then
					recipes.RememberPatternItem(row.name, profession, itemID)
				else
					itemID = recipes.FindRecipeItemID(row.name, profession)
				end
				local label = recipes.PatternLabel(row.name, profession)
				rows[#rows + 1] = {
					id = row.name,
					name = row.name,
					patternName = label,
					itemID = itemID,
					skill = row.skill,
					favor = row.favor,
					reputation = row.reputation,
					repOrder = row.repOrder,
					values = { label, UI.ValueOrDash(row.skill), UI.ValueOrDash(row.favor), row.reputation or UI.DASH },
				}
			end
		end
		return rows,
			"Bind on pickup. These are bought with Merchant's Favor. Reputation comes from Craftsman's Writs.",
			"No merchant recipes for this profession."
	end,
})
