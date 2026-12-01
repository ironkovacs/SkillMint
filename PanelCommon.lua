local _, SkillMint = ...

local UI = { tabs = {}, state = { offset = 0 }, visible = {} }
SkillMint.UI = UI

UI.DASH = "|cff808080—|r"
UI.UNKNOWN = "|cffff8800*|r"

local function RoundCopper(value)
	if value >= 0 then
		return math.floor(value + 0.5)
	end
	return math.ceil(value - 0.5)
end

local GOLD_ICON = "|TInterface\\MoneyFrame\\UI-GoldIcon:12:12:2:0|t"
local SILVER_ICON = "|TInterface\\MoneyFrame\\UI-SilverIcon:12:12:2:0|t"
local COPPER_ICON = "|TInterface\\MoneyFrame\\UI-CopperIcon:12:12:2:0|t"

function UI.Money(copper)
	if copper == nil then
		return UI.UNKNOWN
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

function UI.Age(when)
	if type(when) ~= "number" or not time then
		return " · saved earlier"
	end
	local age = time() - when
	if age < 0 then
		age = 0
	end
	if age < 90 then
		return " · just now"
	end
	if age < 3600 then
		return string.format(" · %dm ago", math.floor(age / 60))
	end
	if age < 86400 then
		return string.format(" · %dh ago", math.floor(age / 3600))
	end
	return string.format(" · %dd ago", math.floor(age / 86400))
end

function UI.ListedWarning(quantity, needed)
	if type(quantity) ~= "number" or quantity <= 0 then
		return
	end
	if (needed and quantity < needed) or quantity < 5 then
		GameTooltip:AddLine("  only " .. quantity .. " listed", 1, 0.55, 0.2)
	end
end

function UI.MoneyOrDash(value)
	if not value or value == 0 then
		return UI.DASH
	end
	return UI.Money(value)
end

function UI.ValueOrDash(value)
	return value and tostring(value) or UI.DASH
end

function UI.Green(text)
	return "|cff40bf40" .. text .. "|r"
end

function UI.When(stamp)
	if not stamp then
		return UI.DASH
	end
	return date and date("%m/%d %H:%M", stamp) or tostring(stamp)
end

function UI.ItemIcon(itemID)
	if not itemID then
		return nil
	end
	if C_Item and C_Item.GetItemIconByID then
		local icon = C_Item.GetItemIconByID(itemID)
		if icon and icon ~= "" then
			return icon
		end
	end
	return GetItemIcon and GetItemIcon(itemID) or nil
end

-- Shows the item tooltip when the client has it, otherwise a plain title. Returns true for the item tooltip.
function UI.ItemTooltip(itemID, title)
	if itemID and GameTooltip.SetItemByID and pcall(GameTooltip.SetItemByID, GameTooltip, itemID) then
		return true
	end
	GameTooltip:SetText(title, 1, 1, 1)
	return false
end

-- Sorts rows by one field. Rows without a value go last; ties fall back to the name.
function UI.Sort(list, key, ascending)
	table.sort(list, function(a, b)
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
		if (a.name or "") ~= (b.name or "") then
			return (a.name or "") < (b.name or "")
		end
		return tostring(a.id or "") < tostring(b.id or "")
	end)
end

function UI.Decorate(recipe)
	local economics = SkillMint.Profit.Evaluate(recipe)
	for _, key in ipairs({ "cost", "sale", "ahSale", "vendorSale", "profit", "goldPerSkill" }) do
		recipe[key] = economics[key]
	end
	recipe.noSale = economics.noSale and true or false
	recipe.priceUnknown = economics.priceUnknown and true or false
	recipe.missingNames = economics.missingNames or {}
	return recipe
end

function UI.LearnedRecipes()
	local learned = SkillMint.Recipes.GetLearned()
	for i = 1, #learned do
		UI.Decorate(learned[i])
	end
	return learned
end

local SCAN_ERRORS = {
	closed = "Open the auction house, then scan.",
	legacy = "This auction house uses the old search, which SkillMint cannot scan.",
}

-- Prints why a scan did not start, or refreshes the panel when it did.
function UI.ReportScan(ok, reason, messages)
	if ok then
		UI.Refresh()
		return
	end
	messages = messages or {}
	SkillMint.Print(messages[reason] or SCAN_ERRORS[reason] or messages.empty or "Nothing to scan.")
end
