local _, SkillMint = ...

local Prices = {}
SkillMint.Prices = Prices

local queue = {}
local queued = {}
local searched = {}
local forceScan = {}
local pending
local patternPending
local patternQueue = {}
local auctionatorHooked
local scanLeft = {}
local scanTotal = 0
local scanDone = 0
local scanActive = false

local HISTORY_WINDOW = 14 * 24 * 60 * 60
local HISTORY_CAP = 400
local HISTORY_GAP = 30 * 60

local function AuctionatorAPI()
	local auctionator = Auctionator
	return auctionator and auctionator.API and auctionator.API.v1
end

function Prices.IsAuctionHouseOpen()
	if AuctionHouseFrame and AuctionHouseFrame:IsShown() then
		return true
	end
	if AuctionFrame and AuctionFrame:IsShown() then
		return true
	end
	return false
end

local function ItemIDFromLink(link)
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

local function AuctionatorAuctionPrice(itemID)
	local api = AuctionatorAPI()
	if not api or type(api.GetAuctionPriceByItemID) ~= "function" then
		return nil
	end
	local ok, price = pcall(api.GetAuctionPriceByItemID, SkillMint.CALLER_ID, itemID)
	if ok and type(price) == "number" and price > 0 then
		return price
	end
	return nil
end

local function AuctionatorVendorPrice(itemID)
	local api = AuctionatorAPI()
	if not api or type(api.GetVendorPriceByItemID) ~= "function" then
		return nil
	end
	local ok, price = pcall(api.GetVendorPriceByItemID, SkillMint.CALLER_ID, itemID)
	if ok and type(price) == "number" and price > 0 then
		return price
	end
	return nil
end

local function CachedAuctionPrice(itemID)
	local db = SkillMint.GetDB()
	local price = db.auction[itemID]
	if type(price) == "number" and price > 0 then
		return price
	end
	return nil
end

local function CachedVendorPrice(itemID)
	local db = SkillMint.GetDB()
	local price = db.vendor[itemID]
	if type(price) == "number" and price > 0 then
		return price
	end
	return nil
end

function Prices.GetAuctionUnitPrice(itemID)
	if not itemID then
		return nil
	end
	local cached = CachedAuctionPrice(itemID)
	if SkillMint.GetDB().manualAuction[itemID] then
		return cached
	end
	return cached or AuctionatorAuctionPrice(itemID)
end

function Prices.GetVendorBuyPrice(itemID)
	if not itemID then
		return nil
	end
	local cached = CachedVendorPrice(itemID)
	if SkillMint.GetDB().manualVendor[itemID] then
		return cached
	end
	return AuctionatorVendorPrice(itemID) or cached
end

function Prices.GetReagentUnitPrice(itemID)
	local vendor = Prices.GetVendorBuyPrice(itemID)
	local auction = Prices.GetAuctionUnitPrice(itemID)
	if vendor and auction then
		if vendor < auction then
			return vendor
		end
		return auction
	end
	return vendor or auction
end

function Prices.GetVendorSellPrice(itemID)
	if not itemID then
		return nil
	end
	if C_Item and C_Item.GetItemInfo then
		local info = C_Item.GetItemInfo(itemID)
		if type(info) == "table" and type(info.sellPrice) == "number" then
			return info.sellPrice
		end
	end
	if GetItemInfo then
		local sellPrice = select(11, GetItemInfo(itemID))
		if type(sellPrice) == "number" then
			return sellPrice
		end
	end
	if C_Item and C_Item.RequestLoadItemDataByID then
		C_Item.RequestLoadItemDataByID(itemID)
	end
	return nil
end

function Prices.HasAuctionator()
	return AuctionatorAPI() ~= nil
end

local function ItemKey(itemID)
	if C_AuctionHouse and C_AuctionHouse.MakeItemKey then
		return C_AuctionHouse.MakeItemKey(itemID)
	end
	return {
		itemID = itemID,
		itemLevel = 0,
		itemSuffix = 0,
		battlePetSpeciesID = 0,
	}
end

local function LowestUnitPrice(itemID)
	local best
	if C_AuctionHouse.GetNumCommoditySearchResults and C_AuctionHouse.GetCommoditySearchResultInfo then
		local count = C_AuctionHouse.GetNumCommoditySearchResults(itemID) or 0
		local limit = count
		if limit > 20 then
			limit = 20
		end
		for index = 1, limit do
			local info = C_AuctionHouse.GetCommoditySearchResultInfo(itemID, index)
			local unit = info and info.unitPrice
			if type(unit) == "number" and unit > 0 and (not best or unit < best) then
				best = unit
			end
		end
	end
	if C_AuctionHouse.GetNumItemSearchResults and C_AuctionHouse.GetItemSearchResultInfo then
		local key = ItemKey(itemID)
		local count = C_AuctionHouse.GetNumItemSearchResults(key) or 0
		local limit = count
		if limit > 20 then
			limit = 20
		end
		for index = 1, limit do
			local info = C_AuctionHouse.GetItemSearchResultInfo(key, index)
			local buyout = info and info.buyoutAmount
			if type(buyout) == "number" and buyout > 0 then
				local quantity = info.quantity or 1
				if quantity < 1 then
					quantity = 1
				end
				local unit = buyout / quantity
				if not best or unit < best then
					best = unit
				end
			end
		end
	end
	return best
end

local function NoteScan(itemID)
	if not itemID or not scanLeft[itemID] then
		return
	end
	scanLeft[itemID] = nil
	scanDone = scanDone + 1
	if scanTotal > 0 and scanDone >= scanTotal then
		scanActive = false
	end
end

local function PruneHistory(list, now)
	local cutoff = (now or 0) - HISTORY_WINDOW
	local index = 1
	while index <= #list do
		local point = list[index]
		if type(point) ~= "table" or (point.t and point.t < cutoff) then
			table.remove(list, index)
		else
			index = index + 1
		end
	end
	while #list > HISTORY_CAP do
		table.remove(list, 1)
	end
end

local function RecordHistory(itemID, copper)
	local db = SkillMint.GetDB()
	local list = db.history[itemID]
	if type(list) ~= "table" then
		list = {}
		db.history[itemID] = list
	end
	local now = time and time() or 0
	PruneHistory(list, now)
	local last = list[#list]
	if last and last.c == copper and last.t and (now - last.t) < HISTORY_GAP then
		return
	end
	list[#list + 1] = { t = now, c = copper }
	PruneHistory(list, now)
end

local function Pump()
	if pending or patternPending or not Prices.IsAuctionHouseOpen() or not C_AuctionHouse or not C_AuctionHouse.SendSearchQuery then
		return
	end
	if C_AuctionHouse.IsThrottledMessageSystemReady and not C_AuctionHouse.IsThrottledMessageSystemReady() then
		return
	end
	while #queue > 0 do
		local itemID = table.remove(queue, 1)
		queued[itemID] = nil
		local forced = forceScan[itemID]
		forceScan[itemID] = nil
		if itemID and (forced or (not searched[itemID] and not CachedAuctionPrice(itemID))) then
			pending = itemID
			local key = ItemKey(itemID)
			local sorts = {}
			local priceOrder = Enum and Enum.AuctionHouseSortOrder and Enum.AuctionHouseSortOrder.Price
			if priceOrder then
				sorts[1] = { sortOrder = priceOrder, reverseSort = false }
			end
			local ok = pcall(C_AuctionHouse.SendSearchQuery, key, sorts, false)
			if not ok then
				searched[itemID] = true
				pending = nil
				NoteScan(itemID)
				SkillMint.NotifyPricesChanged()
			else
				if C_Timer and C_Timer.After then
					C_Timer.After(1.5, function()
						if pending == itemID then
							Prices.FinishSearch(itemID)
						end
					end)
				end
				return
			end
		else
			NoteScan(itemID)
		end
	end
	if scanActive and not pending then
		scanActive = false
		SkillMint.NotifyPricesChanged()
	end
end

function Prices.FinishSearch(itemID)
	if pending ~= itemID then
		return
	end
	pending = nil
	searched[itemID] = true
	queued[itemID] = nil
	forceScan[itemID] = nil
	local price = C_AuctionHouse and LowestUnitPrice(itemID)
	if type(price) == "number" and price > 0 then
		local db = SkillMint.GetDB()
		local copper = math.floor(price + 0.5)
		db.auction[itemID] = copper
		db.manualAuction[itemID] = nil
		RecordHistory(itemID, copper)
	end
	NoteScan(itemID)
	SkillMint.NotifyPricesChanged()
	Pump()
end

function Prices.GetHistory(itemID)
	local list = SkillMint.GetDB().history[itemID]
	if type(list) ~= "table" then
		return {}
	end
	PruneHistory(list, time and time() or 0)
	return list
end

function Prices.Summarize(itemID)
	local list = Prices.GetHistory(itemID)
	local summary = {
		count = 0,
		min = nil,
		max = nil,
		delta = 0,
		trend = "flat",
		latest = nil,
		when = nil,
	}
	local oldest
	local newest
	for i = 1, #list do
		local point = list[i]
		if type(point) == "table" and type(point.c) == "number" then
			summary.count = summary.count + 1
			if not summary.min or point.c < summary.min then
				summary.min = point.c
			end
			if not summary.max or point.c > summary.max then
				summary.max = point.c
			end
			if not oldest or (point.t or 0) < (oldest.t or 0) then
				oldest = point
			end
			if not newest or (point.t or 0) >= (newest.t or 0) then
				newest = point
			end
		end
	end
	if oldest and newest then
		summary.delta = newest.c - oldest.c
		summary.latest = newest.c
		summary.when = newest.t
		if summary.delta > 0 then
			summary.trend = "up"
		elseif summary.delta < 0 then
			summary.trend = "down"
		end
	end
	return summary
end

function Prices.SetManualAuction(itemID, copper)
	if not itemID then
		return
	end
	local db = SkillMint.GetDB()
	if type(copper) ~= "number" or copper <= 0 then
		db.auction[itemID] = nil
		db.manualAuction[itemID] = nil
	else
		copper = math.floor(copper + 0.5)
		db.auction[itemID] = copper
		db.manualAuction[itemID] = true
		RecordHistory(itemID, copper)
	end
	SkillMint.NotifyPricesChanged()
end

function Prices.SetManualVendor(itemID, copper)
	if not itemID then
		return
	end
	local db = SkillMint.GetDB()
	if type(copper) ~= "number" or copper <= 0 then
		db.vendor[itemID] = nil
		db.manualVendor[itemID] = nil
	else
		db.vendor[itemID] = math.floor(copper + 0.5)
		db.manualVendor[itemID] = true
	end
	SkillMint.NotifyPricesChanged()
end

function Prices.GetManualPrices()
	local db = SkillMint.GetDB()
	local seen = {}
	for itemID in pairs(db.manualAuction) do
		seen[itemID] = true
	end
	for itemID in pairs(db.manualVendor) do
		seen[itemID] = true
	end
	local list = {}
	for itemID in pairs(seen) do
		list[#list + 1] = {
			itemID = itemID,
			auction = db.manualAuction[itemID] and db.auction[itemID] or nil,
			vendor = db.manualVendor[itemID] and db.vendor[itemID] or nil,
		}
	end
	table.sort(list, function(a, b)
		return (a.itemID or 0) < (b.itemID or 0)
	end)
	return list
end

function Prices.GetScanProgress()
	if not scanActive then
		return nil, nil
	end
	return scanDone, scanTotal
end

function Prices.StartScan(itemIDs)
	if not Prices.IsAuctionHouseOpen() then
		return false, "closed"
	end
	local list = {}
	local unique = {}
	for i = 1, #(itemIDs or {}) do
		local itemID = itemIDs[i]
		if itemID and not unique[itemID] then
			unique[itemID] = true
			list[#list + 1] = itemID
		end
	end
	if #list == 0 then
		return false, "empty"
	end
	scanLeft = {}
	scanTotal = #list
	scanDone = 0
	scanActive = true
	for i = 1, #list do
		local itemID = list[i]
		scanLeft[itemID] = true
		searched[itemID] = nil
		forceScan[itemID] = true
		if pending ~= itemID and not queued[itemID] then
			queued[itemID] = true
			queue[#queue + 1] = itemID
		end
	end
	Pump()
	SkillMint.NotifyPricesChanged()
	return true
end

local function NamesMatch(left, right)
	return type(left) == "string" and type(right) == "string" and left:lower() == right:lower()
end

local function ItemNameByID(itemID)
	if not itemID then
		return nil
	end
	if C_Item and C_Item.GetItemNameByID then
		local name = C_Item.GetItemNameByID(itemID)
		if type(name) == "string" and name ~= "" then
			return name
		end
	end
	if C_Item and C_Item.GetItemInfo then
		local ok, name = pcall(C_Item.GetItemInfo, itemID)
		if ok and type(name) == "string" and name ~= "" then
			return name
		end
	end
	if C_Item and C_Item.RequestLoadItemDataByID then
		C_Item.RequestLoadItemDataByID(itemID)
	end
	return nil
end

local function BrowseResultName(result)
	local itemKey = result and result.itemKey
	local itemID = itemKey and itemKey.itemID
	if not itemID then
		return nil
	end
	local name = ItemNameByID(itemID)
	if name then
		return name, itemID
	end
	if C_AuctionHouse and C_AuctionHouse.GetItemKeyInfo then
		local info = C_AuctionHouse.GetItemKeyInfo(itemKey)
		if type(info) == "table" and type(info.itemName) == "string" and info.itemName ~= "" then
			return info.itemName, itemID
		end
	end
	return nil, itemID
end

local function ReadPatternBrowse(query, force)
	if not C_AuctionHouse or not C_AuctionHouse.GetBrowseResults then
		return nil
	end
	if not force and C_AuctionHouse.HasFullBrowseResults and not C_AuctionHouse.HasFullBrowseResults() then
		return nil, nil, true
	end
	local results = C_AuctionHouse.GetBrowseResults()
	if type(results) ~= "table" then
		return nil
	end
	local matchID
	local matchPrice
	local onlyID
	local onlyPrice
	local mixed = false
	local waiting = false
	for i = 1, #results do
		local result = results[i]
		local name, itemID = BrowseResultName(result)
		if itemID then
			if not onlyID then
				onlyID = itemID
				onlyPrice = result.minPrice
			elseif onlyID ~= itemID then
				mixed = true
			elseif type(result.minPrice) == "number" and (type(onlyPrice) ~= "number" or result.minPrice < onlyPrice) then
				onlyPrice = result.minPrice
			end
			if name and NamesMatch(name, query) then
				local price = result.minPrice
				if not matchID or (type(price) == "number" and (type(matchPrice) ~= "number" or price < matchPrice)) then
					matchID = itemID
					matchPrice = price
				end
			elseif not name then
				waiting = true
			end
		end
	end
	if matchID then
		return matchID, matchPrice, false
	end
	if waiting and not force then
		return nil, nil, true
	end
	if not mixed and onlyID then
		return onlyID, onlyPrice, false
	end
	return nil
end

local function StorePatternPrice(itemID, price)
	if type(itemID) ~= "number" or type(price) ~= "number" or price <= 0 then
		return
	end
	local db = SkillMint.GetDB()
	local copper = math.floor(price + 0.5)
	db.auction[itemID] = copper
	db.manualAuction[itemID] = nil
	RecordHistory(itemID, copper)
end

local function PumpPatterns()
	if patternPending or pending or not Prices.IsAuctionHouseOpen() then
		return
	end
	if not C_AuctionHouse or not C_AuctionHouse.SendBrowseQuery then
		patternQueue = {}
		return
	end
	if C_AuctionHouse.IsThrottledMessageSystemReady and not C_AuctionHouse.IsThrottledMessageSystemReady() then
		return
	end
	local entry = table.remove(patternQueue, 1)
	if not entry then
		if scanActive and #queue == 0 and not pending then
			scanActive = false
			SkillMint.NotifyPricesChanged()
		end
		return
	end
	patternPending = entry
	local query = {
		searchString = entry.query,
		sorts = {},
		filters = {},
		itemClassFilters = {},
	}
	local ok = pcall(C_AuctionHouse.SendBrowseQuery, query)
	if not ok then
		patternPending = nil
		patternQueue = {}
		scanActive = false
		SkillMint.Print("This auction house cannot search pattern names.")
		SkillMint.NotifyPricesChanged()
		return
	end
	if C_Timer and C_Timer.After then
		C_Timer.After(1.5, function()
			if patternPending == entry then
				Prices.FinishPatternSearch(true)
			end
		end)
	end
end

function Prices.FinishPatternSearch(force)
	local entry = patternPending
	if not entry then
		return
	end
	local itemID, price, waiting = ReadPatternBrowse(entry.query, force and true or false)
	if not itemID and not force then
		local complete = not C_AuctionHouse.HasFullBrowseResults or C_AuctionHouse.HasFullBrowseResults()
		if waiting or not complete then
			return
		end
	end
	patternPending = nil
	scanDone = scanDone + 1
	if itemID then
		if SkillMint.Recipes and SkillMint.Recipes.RememberPatternItem then
			SkillMint.Recipes.RememberPatternItem(entry.name, entry.profession, itemID)
		end
		StorePatternPrice(itemID, price)
	end
	SkillMint.NotifyPricesChanged()
	PumpPatterns()
end

function Prices.StartPatternScan(entries)
	if not Prices.IsAuctionHouseOpen() then
		return false, "closed"
	end
	if not C_AuctionHouse or not C_AuctionHouse.SendBrowseQuery then
		return false, "unsupported"
	end
	local list = {}
	local seen = {}
	for i = 1, #(entries or {}) do
		local entry = entries[i]
		local query = entry and entry.query
		if type(query) == "string" and query ~= "" and not seen[query] then
			seen[query] = true
			list[#list + 1] = {
				name = entry.name,
				profession = entry.profession,
				query = query,
			}
		end
	end
	if #list == 0 then
		return false, "empty"
	end
	patternQueue = list
	patternPending = nil
	scanLeft = {}
	scanTotal = #list
	scanDone = 0
	scanActive = true
	PumpPatterns()
	SkillMint.NotifyPricesChanged()
	return true
end

function Prices.QueueSearch(text)
	if type(text) ~= "string" then
		return nil, "unknown"
	end
	text = text:gsub("^%s+", ""):gsub("%s+$", "")
	if text == "" then
		return nil, "unknown"
	end
	if not Prices.IsAuctionHouseOpen() then
		return nil, "closed"
	end
	local itemID = ItemIDFromLink(text) or tonumber(text)
	if not itemID and C_Item and C_Item.GetItemInfoInstant then
		local instant = C_Item.GetItemInfoInstant(text)
		if type(instant) == "number" then
			itemID = instant
		end
	end
	if not itemID and GetItemInfo then
		itemID = ItemIDFromLink(select(2, GetItemInfo(text)))
	end
	if not itemID then
		return nil, "unknown"
	end
	searched[itemID] = nil
	forceScan[itemID] = true
	if pending ~= itemID and not queued[itemID] then
		queued[itemID] = true
		table.insert(queue, 1, itemID)
	end
	Pump()
	return itemID
end

function Prices.Consider(itemID)
	if not itemID or searched[itemID] or queued[itemID] or pending == itemID then
		return
	end
	if not Prices.IsAuctionHouseOpen() or not C_AuctionHouse then
		return
	end
	if CachedAuctionPrice(itemID) then
		return
	end
	queued[itemID] = true
	queue[#queue + 1] = itemID
	Pump()
end

local function CaptureMerchant()
	if not GetMerchantNumItems then
		return
	end
	local db = SkillMint.GetDB()
	local changed = false
	local count = GetMerchantNumItems() or 0
	for index = 1, count do
		local itemID = GetMerchantItemLink and ItemIDFromLink(GetMerchantItemLink(index))
		local price, stack
		if itemID and C_MerchantFrame and C_MerchantFrame.GetItemInfo then
			local info = C_MerchantFrame.GetItemInfo(index)
			if type(info) == "table" then
				price = info.price
				stack = info.stackCount
			end
		end
		if itemID and not price and GetMerchantItemInfo then
			local _, _, merchantPrice, merchantStack = GetMerchantItemInfo(index)
			price = merchantPrice
			stack = merchantStack
		end
		stack = stack or 1
		if stack < 1 then
			stack = 1
		end
		if itemID and type(price) == "number" and price > 0 then
			local unit = math.floor((price / stack) + 0.5)
			if unit > 0 and not db.manualVendor[itemID] and db.vendor[itemID] ~= unit then
				db.vendor[itemID] = unit
				changed = true
			end
		end
	end
	if changed then
		SkillMint.NotifyPricesChanged()
	end
end

local function HookAuctionator()
	if auctionatorHooked then
		return
	end
	local api = AuctionatorAPI()
	if not api or type(api.RegisterForDBUpdate) ~= "function" then
		return
	end
	local ok = pcall(api.RegisterForDBUpdate, SkillMint.CALLER_ID, function()
		SkillMint.NotifyPricesChanged()
	end)
	if ok then
		auctionatorHooked = true
	end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("MERCHANT_SHOW")
frame:RegisterEvent("AUCTION_HOUSE_SHOW")
frame:RegisterEvent("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
frame:RegisterEvent("COMMODITY_SEARCH_RESULTS_UPDATED")
frame:RegisterEvent("ITEM_SEARCH_RESULTS_UPDATED")
frame:RegisterEvent("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
frame:RegisterEvent("AUCTION_HOUSE_BROWSE_RESULTS_ADDED")
frame:RegisterEvent("ITEM_KEY_ITEM_INFO_RECEIVED")
frame:RegisterEvent("GET_ITEM_INFO_RECEIVED")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(_, event, arg1)
	if event == "MERCHANT_SHOW" then
		CaptureMerchant()
	elseif event == "AUCTION_HOUSE_SHOW" or event == "AUCTION_HOUSE_THROTTLED_SYSTEM_READY" then
		Pump()
		PumpPatterns()
	elseif event == "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED" or event == "AUCTION_HOUSE_BROWSE_RESULTS_ADDED" or event == "ITEM_KEY_ITEM_INFO_RECEIVED" or event == "GET_ITEM_INFO_RECEIVED" then
		if patternPending then
			Prices.FinishPatternSearch(false)
		end
	elseif event == "COMMODITY_SEARCH_RESULTS_UPDATED" then
		if arg1 == pending then
			Prices.FinishSearch(arg1)
		end
	elseif event == "ITEM_SEARCH_RESULTS_UPDATED" then
		local itemID = type(arg1) == "table" and arg1.itemID or arg1
		if itemID == pending then
			Prices.FinishSearch(itemID)
		end
	elseif event == "ADDON_LOADED" or event == "PLAYER_LOGIN" then
		HookAuctionator()
	end
end)
