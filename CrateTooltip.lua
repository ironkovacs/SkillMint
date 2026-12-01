local _, SkillMint = ...

local UI = SkillMint.UI

-- Marks the cheapest fill on a Waylaid Crate item tooltip.
local function HighlightCrateTooltip(tip)
	if not tip or not tip.GetItem or not tip.NumLines then
		return
	end
	local ok, name = pcall(tip.GetItem, tip)
	if not ok or type(name) ~= "string" or name == "" then
		return
	end
	local lookup = SkillMint.Commerce and SkillMint.Commerce.Lookup
	local row = lookup and lookup(name)
	if not row then
		return
	end
	local cheapest
	for i = 1, #(row.fills or {}) do
		if row.fills[i].cheapest then
			cheapest = row.fills[i]
			break
		end
	end
	if not cheapest or not cheapest.name then
		return
	end
	local needle = string.format("%d %s", cheapest.quantity or 0, cheapest.name):lower()
	local prefix = tip.GetName and tip:GetName() or "GameTooltip"
	for i = 1, tip:NumLines() do
		local left = _G[prefix .. "TextLeft" .. i]
		local text = left and left:GetText()
		if type(text) == "string" and text:lower():find(needle, 1, true) and not text:lower():find("cheapest", 1, true) then
			local shown = text
			if cheapest.cost and not text:find("|T", 1, true) then
				shown = text .. "   " .. UI.Money(cheapest.cost)
			end
			left:SetText(shown)
			left:SetTextColor(1, 0.86, 0.2)
			break
		end
	end
end

local function HookCrateTooltip(tip)
	if not tip then
		return
	end
	if tip.HookScript then
		local hooked = pcall(tip.HookScript, tip, "OnTooltipSetItem", HighlightCrateTooltip)
		if hooked then
			return
		end
	end
	if hooksecurefunc and tip.SetBagItem then
		hooksecurefunc(tip, "SetBagItem", function(self)
			HighlightCrateTooltip(self)
		end)
	end
end

HookCrateTooltip(GameTooltip)
