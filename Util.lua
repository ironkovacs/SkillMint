local _, SkillMint = ...

local Util = {}
SkillMint.Util = Util

function Util.ItemIDFromLink(link)
	if type(link) ~= "string" then
		return nil
	end
	if C_Item and C_Item.GetItemInfoInstant then
		local itemID = C_Item.GetItemInfoInstant(link)
		if type(itemID) == "number" then
			return itemID
		end
	end
	return tonumber(link:match("item:(%d+)"))
end

function Util.RequestItem(itemID)
	if C_Item and C_Item.RequestLoadItemDataByID then
		C_Item.RequestLoadItemDataByID(itemID)
	end
end

-- Returns the item name, or nil after asking the client to load it.
function Util.ItemName(itemID)
	if not itemID then
		return nil
	end
	if C_Item and C_Item.GetItemNameByID then
		local name = C_Item.GetItemNameByID(itemID)
		if type(name) == "string" and name ~= "" then
			return name
		end
	end
	local getInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
	if getInfo then
		local info = getInfo(itemID)
		if type(info) == "table" then
			info = info.itemName
		end
		if type(info) == "string" and info ~= "" then
			return info
		end
	end
	Util.RequestItem(itemID)
	return nil
end

function Util.NamesMatch(left, right)
	return type(left) == "string" and type(right) == "string" and left:lower() == right:lower()
end

-- True when either profession name contains the other, ignoring case.
function Util.SameProfession(rowProfession, openProfession)
	if not rowProfession or not openProfession then
		return false
	end
	local row = rowProfession:lower()
	local open = openProfession:lower()
	return open:find(row, 1, true) ~= nil or row:find(open, 1, true) ~= nil
end
