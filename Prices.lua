local _, SkillMint = ...

local Prices = {}
SkillMint.Prices = Prices
local Util = SkillMint.Util

local queue = {}
local queueHead = 1
local queueTail = 0
local queued = {}
local queuedItems = {}
local searched = {}
local pending
local activeSeq = 0
local auctionatorHooked
local scanLeft = {}
local scanTotal = 0
local scanDone = 0
local scanActive = false
local scanPaused = false
local statPriced = 0
local statNone = 0
local statFailed = 0
local notifyQueued = false

local HISTORY_WINDOW = 14 * 24 * 60 * 60
local HISTORY_CAP = 400
local HISTORY_GAP = 30 * 60
local STALE_AFTER = 4 * 60 * 60
local SEARCH_TIMEOUT = 4.5
local BATCH_SIZE = 50
local NOTIFY_INTERVAL = 0.75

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

local function ModernAuctionHouse()
	return C_AuctionHouse and type(C_AuctionHouse.SendSearchQuery) == "function"
end

local function LegacyAuctionHouse()
	if AuctionHouseFrame and AuctionHouseFrame:IsShown() then
		return false
	end
	return AuctionFrame and AuctionFrame:IsShown() and true or false
end

local function Now()
	return time and time() or 0
end

local function TimestampFromEntry(entry)
	if type(entry) ~= "table" then
		return nil
	end
	local candidates = { entry[3], entry.t, entry.time, entry.timestamp, entry.seen }
	for i = 1, #candidates do
		local value = candidates[i]
		if type(value) == "number" and value > 1000000000 and value < 4000000000 then
			return value
		end
	end
	return nil
end

local function AuctionatorRecord(itemID)
	local database = Auctionator and Auctionator.Database
	if not database then
		return nil
	end
	local realm = database.realm
	if type(database.GetRealm) == "function" then
		local ok, value = pcall(database.GetRealm, database)
		if ok and type(value) == "string" then
			realm = value
		end
	end
	local root = database.db or AUCTIONATOR_PRICE_DATABASE
	local data = type(root) == "table" and realm and root[realm]
	if type(data) ~= "table" then
		return nil
	end
	local key = tostring(itemID)
	local entry = data[key] or data["i:" .. key] or data[itemID]
	if type(entry) == "table" or type(entry) == "number" then
		return entry
	end
	return nil
end

local function AuctionatorAuctionPrice(itemID)
	local api = AuctionatorAPI()
	local price
	if api and type(api.GetAuctionPriceByItemID) == "function" then
		local ok, value = pcall(api.GetAuctionPriceByItemID, SkillMint.CALLER_ID, itemID)
		if ok and type(value) == "number" and value > 0 then
			price = value
		end
	end
	local entry = AuctionatorRecord(itemID)
	local when = TimestampFromEntry(entry)
	if not price and type(entry) == "number" and entry > 0 then
		price = entry
	elseif not price and type(entry) == "table" then
		local stored = entry.price or entry.m or entry[1]
		if type(stored) == "number" and stored > 0 then
			price = stored
		end
	end
	if price then
		return price, when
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

local function IsFresh(itemID)
	local db = SkillMint.GetMarket()
	if db.manualAuction[itemID] then
		return true
	end
	local quote = Prices.GetQuote(itemID)
	if quote.none then
		return type(quote.when) == "number" and (Now() - quote.when) <= STALE_AFTER
	end
	return quote.price ~= nil and not quote.stale
end

function Prices.GetQuote(itemID)
	local quote = {
		price = nil,
		when = nil,
		none = false,
		quantity = nil,
		stale = false,
		manual = false,
		source = nil,
	}
	if not itemID then
		return quote
	end
	local db = SkillMint.GetMarket()
	local mine = db.auction[itemID]
	if type(mine) ~= "number" or mine <= 0 then
		mine = nil
	end
	local mineWhen = db.auctionSeen[itemID]
	local noneWhen = db.auctionNone[itemID]
	if type(noneWhen) ~= "number" then
		noneWhen = nil
	end
	if db.manualAuction[itemID] and mine then
		quote.price = mine
		quote.when = mineWhen
		quote.manual = true
		quote.source = "manual"
		quote.quantity = db.auctionQty[itemID]
		return quote
	end
	local theirs, theirWhen = AuctionatorAuctionPrice(itemID)
	local function Newer(leftWhen, rightWhen)
		if type(leftWhen) ~= "number" then
			return false
		end
		if type(rightWhen) ~= "number" then
			return true
		end
		return leftWhen > rightWhen
	end
	local useTheirs = theirs and Newer(theirWhen, mineWhen) and Newer(theirWhen, noneWhen)
	if useTheirs then
		quote.price = theirs
		quote.when = theirWhen
		quote.source = "auctionator"
	elseif mine and (not noneWhen or not mineWhen or mineWhen >= noneWhen) then
		quote.price = mine
		quote.when = mineWhen
		quote.quantity = db.auctionQty[itemID]
		quote.source = "skillmint"
	elseif noneWhen and not Newer(theirWhen, noneWhen) then
		quote.none = true
		quote.when = noneWhen
		quote.quantity = 0
		quote.source = "skillmint"
	elseif theirs then
		quote.price = theirs
		quote.when = theirWhen
		quote.source = "auctionator"
	end
	if quote.price and type(quote.when) == "number" and (Now() - quote.when) > STALE_AFTER then
		quote.stale = true
	elseif quote.price and type(quote.when) ~= "number" and quote.source ~= "manual" then
		quote.stale = true
	end
	return quote
end

function Prices.GetAuctionUnitPrice(itemID)
	if not itemID then
		return nil
	end
	return Prices.GetQuote(itemID).price
end

function Prices.GetVendorBuyPrice(itemID)
	if not itemID then
		return nil
	end
	local db = SkillMint.GetMarket()
	local cached = db.vendor[itemID]
	if type(cached) ~= "number" or cached <= 0 then
		cached = nil
	end
	if db.manualVendor[itemID] then
		return cached
	end
	return AuctionatorVendorPrice(itemID) or cached
end

local function BookCost(itemID, quantity, vendor)
	local book = SkillMint.GetMarket().auctionBook[itemID]
	if type(book) ~= "table" or #book == 0 then
		return nil
	end
	local need = quantity
	local spent = 0
	for i = 1, #book do
		local row = book[i]
		local take = row.n or 0
		if take > need then
			take = need
		end
		if take > 0 and type(row.u) == "number" then
			spent = spent + (take * (vendor and math.min(vendor, row.u) or row.u))
			need = need - take
		end
		if need <= 0 then
			break
		end
	end
	if need > 0 then
		return nil
	end
	return math.floor(spent + 0.5)
end

function Prices.GetAuctionCost(itemID, quantity)
	if not itemID then
		return nil
	end
	quantity = quantity or 1
	if quantity < 1 then
		quantity = 1
	end
	local quote = Prices.GetQuote(itemID)
	if not quote.price then
		return nil
	end
	if quote.source == "skillmint" then
		local cost = BookCost(itemID, quantity)
		-- Without enough recorded listings the total is unknown. One unit can use the lowest price.
		if cost or quantity > 1 then
			return cost
		end
	end
	return math.floor((quote.price * quantity) + 0.5)
end

function Prices.GetReagentCost(itemID, quantity)
	if not itemID then
		return nil
	end
	quantity = quantity or 1
	if quantity < 1 then
		quantity = 1
	end
	local vendor = Prices.GetVendorBuyPrice(itemID)
	local quote = Prices.GetQuote(itemID)
	local auctionCost
	if quote.price and quote.source == "skillmint" then
		auctionCost = BookCost(itemID, quantity, vendor)
		if not auctionCost and quantity == 1 then
			auctionCost = math.floor(quote.price + 0.5)
		end
		if not auctionCost and quantity > 1 and (not vendor or vendor > quote.price) then
			return nil
		end
	elseif quote.price then
		auctionCost = math.floor((quote.price * quantity) + 0.5)
	end
	local vendorCost = vendor and math.floor((vendor * quantity) + 0.5)
	if vendorCost and auctionCost then
		if vendorCost <= auctionCost then
			return vendorCost
		end
		return auctionCost
	end
	return vendorCost or auctionCost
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
	local getInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
	if getInfo then
		local first = getInfo(itemID)
		local sell
		if type(first) == "table" then
			sell = first.sellPrice or first[11]
		else
			sell = select(11, getInfo(itemID))
		end
		if type(sell) == "number" and sell > 0 then
			return sell
		end
	end
	Util.RequestItem(itemID)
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

local function PriceSorts()
	local sorts = {}
	local priceOrder = Enum and Enum.AuctionHouseSortOrder and Enum.AuctionHouseSortOrder.Price
	if priceOrder then
		sorts[1] = { sortOrder = priceOrder, reverseSort = false }
	end
	return sorts
end

local function ReadSearchBook(itemID)
	local rows = {}
	local total = 0
	local quantityKnown = false
	if C_AuctionHouse.GetNumCommoditySearchResults and C_AuctionHouse.GetCommoditySearchResultInfo then
		local count = C_AuctionHouse.GetNumCommoditySearchResults(itemID) or 0
		if count > 0 then
			quantityKnown = count <= 40 and C_AuctionHouse.HasFullCommoditySearchResults and C_AuctionHouse.HasFullCommoditySearchResults(itemID)
		end
		local limit = count
		if limit > 40 then
			limit = 40
		end
		for index = 1, limit do
			local info = C_AuctionHouse.GetCommoditySearchResultInfo(itemID, index)
			local unit = info and info.unitPrice
			local qty = info and info.quantity or 0
			if type(unit) == "number" and unit > 0 and qty > 0 then
				total = total + qty
				rows[#rows + 1] = { u = unit, n = qty }
			end
		end
	end
	if #rows == 0 and C_AuctionHouse.GetNumItemSearchResults and C_AuctionHouse.GetItemSearchResultInfo then
		local key = ItemKey(itemID)
		local count = C_AuctionHouse.GetNumItemSearchResults(key) or 0
		quantityKnown = count <= 40 and C_AuctionHouse.HasFullItemSearchResults and C_AuctionHouse.HasFullItemSearchResults(key)
		local limit = count
		if limit > 40 then
			limit = 40
		end
		for index = 1, limit do
			local info = C_AuctionHouse.GetItemSearchResultInfo(key, index)
			local buyout = info and info.buyoutAmount
			local qty = info and info.quantity or 1
			if qty < 1 then
				qty = 1
			end
			if type(buyout) == "number" and buyout > 0 then
				total = total + qty
				rows[#rows + 1] = { u = buyout / qty, n = qty }
			end
		end
	end
	if #rows == 0 then
		return nil
	end
	table.sort(rows, function(a, b)
		return a.u < b.u
	end)
	local book = {}
	local limit = #rows
	for index = 1, limit do
		book[index] = {
			u = math.floor(rows[index].u + 0.5),
			n = rows[index].n,
		}
	end
	return book[1].u, quantityKnown and total or nil, book
end

local function Notify(immediate)
	if not immediate and scanActive then
		if notifyQueued then
			return
		end
		notifyQueued = true
		if C_Timer and C_Timer.After then
			C_Timer.After(NOTIFY_INTERVAL, function()
				notifyQueued = false
				SkillMint.NotifyPricesChanged()
			end)
			return
		end
		notifyQueued = false
	end
	notifyQueued = false
	SkillMint.NotifyPricesChanged()
end

local function NoteScan(key)
	if not key or not scanLeft[key] then
		return
	end
	scanLeft[key] = nil
	scanDone = scanDone + 1
end

local function TrackedWorkLeft()
	if pending and pending.track then
		return true
	end
	for i = queueHead, queueTail do
		if queue[i].track then
			return true
		end
	end
	return false
end

local function FinishScanIfDone()
	if not scanActive or TrackedWorkLeft() then
		return
	end
	scanActive = false
	scanPaused = false
	SkillMint.Print(string.format("%d/%d priced, %d none listed, %d failed.", statPriced, scanTotal, statNone, statFailed))
	Notify(true)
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
	local db = SkillMint.GetMarket()
	local list = db.history[itemID]
	if type(list) ~= "table" then
		list = {}
		db.history[itemID] = list
	end
	local now = Now()
	PruneHistory(list, now)
	local last = list[#list]
	if last and last.c == copper and last.t and (now - last.t) < HISTORY_GAP then
		return
	end
	list[#list + 1] = { t = now, c = copper }
	PruneHistory(list, now)
end

local function StorePrice(itemID, copper, quantity, book)
	local db = SkillMint.GetMarket()
	if db.manualAuction[itemID] then
		db.auctionSeen[itemID] = Now()
		return
	end
	db.auction[itemID] = copper
	db.manualAuction[itemID] = nil
	db.auctionSeen[itemID] = Now()
	db.auctionNone[itemID] = nil
	db.auctionQty[itemID] = quantity
	db.auctionBook[itemID] = book
	RecordHistory(itemID, copper)
end

local function StoreNone(itemID)
	local db = SkillMint.GetMarket()
	if db.manualAuction[itemID] then
		db.auctionSeen[itemID] = Now()
		return false
	end
	db.auction[itemID] = nil
	db.auctionSeen[itemID] = Now()
	db.auctionNone[itemID] = Now()
	db.auctionQty[itemID] = 0
	db.auctionBook[itemID] = nil
	return true
end

local function CountOutcome(kind)
	if kind == "priced" then
		statPriced = statPriced + 1
	elseif kind == "none" then
		statNone = statNone + 1
	else
		statFailed = statFailed + 1
	end
end

local function CompleteTracked(key, outcome)
	searched[key] = true
	if scanLeft[key] then
		CountOutcome(outcome)
		NoteScan(key)
	end
end

local function Done(itemID, track, outcome)
	if track then
		CompleteTracked(itemID, outcome)
	else
		searched[itemID] = true
	end
end

local function ApplySearchedItem(itemID, track)
	local price, quantity, book = ReadSearchBook(itemID)
	local outcome = "none"
	if type(price) == "number" and price > 0 then
		StorePrice(itemID, price, quantity, book)
		outcome = "priced"
	elseif not StoreNone(itemID) then
		outcome = "priced"
	end
	Done(itemID, track, outcome)
end

local function FailItem(itemID, track)
	searched[itemID] = true
	if track then
		CompleteTracked(itemID, "failed")
	end
end

local function ClearQueued(job)
	if job.itemID then
		queued[job.itemID] = nil
		queuedItems[job.itemID] = nil
	end
	if job.key then
		queued[job.key] = nil
	end
	local ids = job.ids
	if type(ids) == "table" then
		for i = 1, #ids do
			queued[ids[i]] = nil
		end
	end
end

local function MarkQueued(job)
	if job.itemID then
		queued[job.itemID] = true
		queuedItems[job.itemID] = job
	end
	if job.key then
		queued[job.key] = true
	end
	local ids = job.ids
	if type(ids) == "table" then
		for i = 1, #ids do
			queued[ids[i]] = true
		end
	end
end

local function PushFront(job)
	MarkQueued(job)
	queueHead = queueHead - 1
	queue[queueHead] = job
end

local function PushBack(job)
	MarkQueued(job)
	queueTail = queueTail + 1
	queue[queueTail] = job
end

local function ItemJob(itemID, track, force)
	return {
		kind = "item",
		itemID = itemID,
		track = track,
		force = force,
		attempt = 1,
	}
end

local function SplitBatch(job)
	for i = #job.ids, 1, -1 do
		PushFront(ItemJob(job.ids[i], job.track, job.force))
	end
end

local function ArmTimer(job)
	local seq = activeSeq
	if not C_Timer or not C_Timer.After then
		return
	end
	C_Timer.After(SEARCH_TIMEOUT, function()
		if pending == job and seq == activeSeq then
			Prices.Timeout(job)
		end
	end)
end

local function ThrottleReady()
	if not Prices.IsAuctionHouseOpen() or not ModernAuctionHouse() then
		return false
	end
	if C_AuctionHouse.IsThrottledMessageSystemReady and not C_AuctionHouse.IsThrottledMessageSystemReady() then
		return false
	end
	return true
end

local function BrowseReady(force)
	if not C_AuctionHouse or not C_AuctionHouse.GetBrowseResults then
		return false
	end
	if force then
		return true
	end
	if C_AuctionHouse.HasFullBrowseResults and not C_AuctionHouse.HasFullBrowseResults() then
		return false
	end
	return true
end

local function BrowseResultName(result)
	local itemKey = result and result.itemKey
	local itemID = itemKey and itemKey.itemID
	if not itemID then
		return nil
	end
	local name = Util.ItemName(itemID)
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

local function ReadPatternBrowse(query)
	if not C_AuctionHouse or not C_AuctionHouse.GetBrowseResults then
		return nil
	end
	local results = C_AuctionHouse.GetBrowseResults()
	if type(results) ~= "table" then
		return nil
	end
	local matchID
	local matchPrice
	local waiting = false
	for i = 1, #results do
		local result = results[i]
		local name, itemID = BrowseResultName(result)
		if itemID then
			if name and Util.NamesMatch(name, query) then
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
	if waiting then
		return nil, nil, true
	end
	return nil
end

local function ReadBatchBrowse(ids)
	local results = C_AuctionHouse.GetBrowseResults()
	if type(results) ~= "table" then
		return nil, 0
	end
	local wanted = {}
	for i = 1, #ids do
		wanted[ids[i]] = true
	end
	local found = {}
	local seenKey = {}
	local matched = 0
	for i = 1, #results do
		local result = results[i]
		local itemKey = result.itemKey
		local itemID = itemKey and itemKey.itemID
		if itemID and wanted[itemID] then
			local row = found[itemID]
			if not row then
				row = { price = nil, quantity = 0 }
				found[itemID] = row
				matched = matched + 1
			end
			if type(result.minPrice) == "number" and result.minPrice > 0 and (not row.price or result.minPrice < row.price) then
				row.price = result.minPrice
			end
			local token = itemID
			if itemKey then
				token = table.concat({
					tostring(itemKey.itemID or 0),
					tostring(itemKey.itemLevel or 0),
					tostring(itemKey.itemSuffix or 0),
					tostring(itemKey.battlePetSpeciesID or 0),
				}, ":")
			end
			if not seenKey[token] and type(result.totalQuantity) == "number" and result.totalQuantity > 0 then
				seenKey[token] = true
				row.quantity = row.quantity + result.totalQuantity
			end
		end
	end
	return found, matched
end

local function StoreBrowsePrice(itemID, price, quantity)
	if type(price) ~= "number" or price <= 0 then
		return false
	end
	local copper = math.floor(price + 0.5)
	local qty = quantity
	if type(qty) ~= "number" or qty <= 0 then
		qty = nil
	end
	StorePrice(itemID, copper, qty, nil)
	return true
end

local function RecipeClassFilters()
	local classID = 9
	if Enum and Enum.ItemClass and Enum.ItemClass.Recipe then
		classID = Enum.ItemClass.Recipe
	elseif LE_ITEM_CLASS_RECIPE then
		classID = LE_ITEM_CLASS_RECIPE
	end
	return {
		{ classID = classID },
	}
end

local function SendJob(job)
	activeSeq = activeSeq + 1
	pending = job
	if job.kind == "item" then
		job.awaitingPage = false
		job.resultKind = nil
		job.lastPageCount = nil
		local ok = pcall(C_AuctionHouse.SendSearchQuery, ItemKey(job.itemID), PriceSorts(), false)
		if not ok then
			pending = nil
			FailItem(job.itemID, job.track)
			Notify(false)
			return false
		end
		ArmTimer(job)
		return true
	end
	if job.kind == "batch" then
		local keys = {}
		for i = 1, #job.ids do
			keys[i] = ItemKey(job.ids[i])
		end
		local ok = pcall(C_AuctionHouse.SearchForItemKeys, keys, PriceSorts())
		if not ok then
			pending = nil
			SplitBatch(job)
			return false
		end
		ArmTimer(job)
		return true
	end
	local query = {
		searchString = job.entry.query,
		sorts = {},
		filters = {},
		itemClassFilters = job.entry.crate and {} or RecipeClassFilters(),
	}
	local ok = pcall(C_AuctionHouse.SendBrowseQuery, query)
	if not ok then
		pending = nil
		if job.track then
			CompleteTracked(job.key, "failed")
		end
		SkillMint.Print("This auction house cannot search pattern names.")
		Notify(true)
		return false
	end
	ArmTimer(job)
	return true
end

local function Pump()
	if pending or scanPaused or not ThrottleReady() then
		return
	end
	while queueHead <= queueTail do
		local job = queue[queueHead]
		queue[queueHead] = nil
		queueHead = queueHead + 1
		if queueHead > queueTail then
			queueHead = 1
			queueTail = 0
		end
		ClearQueued(job)
		if job.kind == "pattern" then
			if SendJob(job) then
				return
			end
		else
			local ids = job.ids or { job.itemID }
			local keep = {}
			for i = 1, #ids do
				local itemID = ids[i]
				if job.force or not IsFresh(itemID) then
					keep[#keep + 1] = itemID
				elseif job.track then
					local quote = Prices.GetQuote(itemID)
					if quote.price then
						CompleteTracked(itemID, "priced")
					else
						CompleteTracked(itemID, "none")
					end
				end
			end
			if #keep > 0 then
				if job.kind == "batch" then
					job.ids = keep
				else
					job.itemID = keep[1]
				end
				if not job.track and not TrackedWorkLeft() then
					FinishScanIfDone()
				end
				if SendJob(job) then
					return
				end
			end
		end
		if pending or not ThrottleReady() then
			return
		end
	end
	FinishScanIfDone()
	Notify(false)
end

-- A confirmed batch covers every wanted item. An unconfirmed one only settles the items it found.
local function ApplyBatch(job, found, confirmed)
	local missing = {}
	for i = 1, #job.ids do
		local itemID = job.ids[i]
		local row = found[itemID]
		if row and StoreBrowsePrice(itemID, row.price, row.quantity) then
			Done(itemID, job.track, "priced")
		elseif confirmed then
			Done(itemID, job.track, StoreNone(itemID) and "none" or "priced")
		else
			missing[#missing + 1] = itemID
		end
	end
	for i = #missing, 1, -1 do
		PushFront(ItemJob(missing[i], job.track, true))
	end
end

function Prices.FinishBatch(force)
	local job = pending
	if not job or job.kind ~= "batch" then
		return
	end
	local hasFull = C_AuctionHouse and C_AuctionHouse.HasFullBrowseResults
	local confirmed = hasFull and C_AuctionHouse.HasFullBrowseResults()
	if not force and hasFull and not confirmed then
		return
	end
	local found, matched = ReadBatchBrowse(job.ids)
	if not found or matched == 0 then
		if not force and not confirmed then
			return
		end
		pending = nil
		if (job.attempt or 1) < 2 then
			job.attempt = (job.attempt or 1) + 1
			PushFront(job)
		else
			SplitBatch(job)
		end
		Notify(false)
		Pump()
		return
	end
	pending = nil
	ApplyBatch(job, found, confirmed)
	Notify(false)
	Pump()
end

function Prices.FinishSearch(itemID, resultKind, allowPartial)
	local job = pending
	if not job or job.kind ~= "item" or job.itemID ~= itemID then
		return
	end
	if resultKind then
		job.resultKind = resultKind
	end
	if not allowPartial and job.resultKind then
		local commodity = job.resultKind == "commodity"
		local key = commodity and itemID or ItemKey(itemID)
		local countResults, hasFull, requestMore
		if commodity then
			countResults = C_AuctionHouse.GetNumCommoditySearchResults
			hasFull = C_AuctionHouse.HasFullCommoditySearchResults
			requestMore = C_AuctionHouse.RequestMoreCommoditySearchResults
		else
			countResults = C_AuctionHouse.GetNumItemSearchResults
			hasFull = C_AuctionHouse.HasFullItemSearchResults
			requestMore = C_AuctionHouse.RequestMoreItemSearchResults
		end
		local count = countResults and countResults(key) or 0
		if hasFull and not hasFull(key) and count == 0 then
			return
		end
		if countResults and hasFull and requestMore and count > 0 and count < 40 and not hasFull(key) then
			if job.lastPageCount and count <= job.lastPageCount then
				SkillMint.Print("Auction results stopped loading for item " .. itemID .. ".")
				Prices.FinishSearch(itemID, nil, true)
				return
			end
			job.lastPageCount = count
			job.awaitingPage = true
			activeSeq = activeSeq + 1
			local seq = activeSeq
			local ok, complete = pcall(requestMore, key)
			if pending ~= job or seq ~= activeSeq then
				return
			end
			if ok and not complete then
				ArmTimer(job)
				return
			elseif not ok then
				SkillMint.Print("Could not load more auction results for item " .. itemID .. ".")
			end
			job.awaitingPage = false
		end
	end
	pending = nil
	ApplySearchedItem(itemID, job.track)
	Notify(false)
	Pump()
end

local function RememberPattern(job, itemID, price)
	if job.entry and job.entry.crate and SkillMint.Commerce and SkillMint.Commerce.RememberCrate then
		SkillMint.Commerce.RememberCrate(job.entry.query or job.entry.name, itemID)
	elseif SkillMint.Recipes and SkillMint.Recipes.RememberPatternItem then
		SkillMint.Recipes.RememberPatternItem(job.entry.name, job.entry.profession, itemID)
	end
	local outcome = "none"
	if StoreBrowsePrice(itemID, price, nil) then
		outcome = "priced"
	else
		local cleared = StoreNone(itemID)
		if not cleared then
			outcome = "priced"
		end
	end
	if job.track then
		CompleteTracked(job.key, outcome)
	end
end

function Prices.FinishPatternSearch(force)
	local job = pending
	if not job or job.kind ~= "pattern" then
		return
	end
	if not force and not BrowseReady(false) then
		return
	end
	local itemID, price, waiting = ReadPatternBrowse(job.entry.query)
	if not itemID and not force then
		if waiting or not BrowseReady(false) then
			return
		end
	end
	if not itemID and force and waiting then
		return
	end
	pending = nil
	if itemID then
		RememberPattern(job, itemID, price)
	elseif job.track then
		CompleteTracked(job.key, "none")
	end
	Notify(false)
	Pump()
end

function Prices.Timeout(job)
	if pending ~= job then
		return
	end
	if job.kind == "pattern" then
		local itemID, price = ReadPatternBrowse(job.entry.query)
		if itemID then
			Prices.FinishPatternSearch(true)
			return
		end
	elseif job.kind == "batch" and BrowseReady(true) then
		local found, matched = ReadBatchBrowse(job.ids)
		if found and matched > 0 then
			Prices.FinishBatch(true)
			return
		end
	elseif job.kind == "item" then
		local price = C_AuctionHouse and select(1, ReadSearchBook(job.itemID))
		if type(price) == "number" and price > 0 then
			Prices.FinishSearch(job.itemID, nil, true)
			return
		end
	end
	pending = nil
	if (job.attempt or 1) < 2 then
		job.attempt = (job.attempt or 1) + 1
		PushFront(job)
		Pump()
		return
	end
	if job.kind == "batch" then
		SplitBatch(job)
	elseif job.kind == "item" then
		FailItem(job.itemID, job.track)
	elseif job.track then
		CompleteTracked(job.key, "failed")
	end
	Notify(false)
	Pump()
end

function Prices.GetHistory(itemID)
	local list = SkillMint.GetMarket().history[itemID]
	if type(list) ~= "table" then
		return {}
	end
	PruneHistory(list, Now())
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
	local db = SkillMint.GetMarket()
	if type(copper) ~= "number" or copper <= 0 then
		db.auction[itemID] = nil
		db.manualAuction[itemID] = nil
		db.auctionSeen[itemID] = nil
		db.auctionBook[itemID] = nil
		db.auctionQty[itemID] = nil
	else
		copper = math.floor(copper + 0.5)
		db.auction[itemID] = copper
		db.manualAuction[itemID] = true
		db.auctionSeen[itemID] = Now()
		db.auctionNone[itemID] = nil
		db.auctionBook[itemID] = nil
		db.auctionQty[itemID] = nil
		RecordHistory(itemID, copper)
	end
	Notify(true)
end

function Prices.SetManualVendor(itemID, copper)
	if not itemID then
		return
	end
	local db = SkillMint.GetMarket()
	if type(copper) ~= "number" or copper <= 0 then
		db.vendor[itemID] = nil
		db.manualVendor[itemID] = nil
	else
		db.vendor[itemID] = math.floor(copper + 0.5)
		db.manualVendor[itemID] = true
	end
	Notify(true)
end

function Prices.GetManualPrices()
	local db = SkillMint.GetMarket()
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

function Prices.IsScanActive()
	return scanActive
end

function Prices.IsScanPaused()
	return scanActive and scanPaused or false
end

function Prices.CancelScan()
	activeSeq = activeSeq + 1
	pending = nil
	queue = {}
	queueHead = 1
	queueTail = 0
	for key in pairs(queued) do
		queued[key] = nil
	end
	for key in pairs(queuedItems) do
		queuedItems[key] = nil
	end
	scanLeft = {}
	scanActive = false
	scanPaused = false
	SkillMint.Print("Scan cancelled.")
	Notify(true)
end

local function EnsureScan()
	if scanActive then
		return
	end
	scanLeft = {}
	scanTotal = 0
	scanDone = 0
	statPriced = 0
	statNone = 0
	statFailed = 0
	scanActive = true
	scanPaused = false
end

local function CanTrack(key)
	if scanLeft[key] or queued[key] then
		return false
	end
	if pending and (pending.itemID == key or pending.key == key) then
		return false
	end
	if pending and type(pending.ids) == "table" then
		for i = 1, #pending.ids do
			if pending.ids[i] == key then
				return false
			end
		end
	end
	return true
end

local function AdoptItem(itemID)
	local job = pending
	if not job or job.kind ~= "item" or job.itemID ~= itemID then
		job = queuedItems[itemID]
	end
	if not job or job.track then
		return false
	end
	EnsureScan()
	scanLeft[itemID] = true
	scanTotal = scanTotal + 1
	job.track = true
	job.force = true
	return true
end

local function EnqueueItems(itemIDs, force, track, detail)
	local list = {}
	local unique = {}
	local adopted = 0
	for i = 1, #(itemIDs or {}) do
		local itemID = itemIDs[i]
		if itemID and not unique[itemID] then
			unique[itemID] = true
			if track and not CanTrack(itemID) then
				if not scanLeft[itemID] and AdoptItem(itemID) then
					adopted = adopted + 1
				end
			else
				list[#list + 1] = itemID
				if track then
					EnsureScan()
					scanLeft[itemID] = true
					scanTotal = scanTotal + 1
				end
				searched[itemID] = nil
			end
		end
	end
	if #list == 0 then
		return adopted
	end
	-- A batch search returns minimum prices only, so items that need price depth are searched one by one.
	local batched = {}
	local single = {}
	local canBatch = track and force and not detail and C_AuctionHouse and type(C_AuctionHouse.SearchForItemKeys) == "function"
	local books = SkillMint.GetMarket().auctionBook
	for i = 1, #list do
		if canBatch and not books[list[i]] then
			batched[#batched + 1] = list[i]
		else
			single[#single + 1] = list[i]
		end
	end
	if #batched < 8 then
		for i = 1, #batched do
			single[#single + 1] = batched[i]
		end
		batched = {}
	end
	for index = 1, #batched, BATCH_SIZE do
		local ids = {}
		for cursor = index, math.min(index + BATCH_SIZE - 1, #batched) do
			ids[#ids + 1] = batched[cursor]
		end
		PushBack({
			kind = "batch",
			ids = ids,
			track = track,
			force = force,
			attempt = 1,
		})
	end
	for i = 1, #single do
		PushBack(ItemJob(single[i], track, force))
	end
	return #list + adopted
end

local function EnqueuePattern(entry)
	local key = "p:" .. entry.query
	if not CanTrack(key) then
		return false
	end
	EnsureScan()
	scanLeft[key] = true
	scanTotal = scanTotal + 1
	local job = {
		kind = "pattern",
		key = key,
		entry = entry,
		track = true,
		attempt = 1,
	}
	PushBack(job)
	return true
end

local function RejectClosed()
	if not Prices.IsAuctionHouseOpen() then
		return false, "closed"
	end
	if LegacyAuctionHouse() or not ModernAuctionHouse() then
		return false, "legacy"
	end
	return true
end

function Prices.StartScan(itemIDs)
	local ok, reason = RejectClosed()
	if not ok then
		return false, reason
	end
	local count = EnqueueItems(itemIDs, true, true, true)
	if count == 0 then
		FinishScanIfDone()
		return false, "empty"
	end
	Pump()
	Notify(true)
	return true
end

function Prices.StartPatternScan(entries)
	local ok, reason = RejectClosed()
	if not ok then
		return false, reason
	end
	local ids = {}
	local depthIds = {}
	local names = {}
	local seen = {}
	for i = 1, #(entries or {}) do
		local entry = entries[i]
		local itemID = entry and entry.itemID
		local query = entry and entry.query
		if type(itemID) == "number" and itemID > 0 then
			local target = entry.depth and depthIds or ids
			target[#target + 1] = itemID
		elseif type(query) == "string" and query ~= "" and not seen[query] then
			seen[query] = true
			names[#names + 1] = {
				name = entry.name,
				profession = entry.profession,
				query = query,
				crate = entry.crate and true or false,
			}
		end
	end
	if #names > 0 and (not C_AuctionHouse or type(C_AuctionHouse.SendBrowseQuery) ~= "function") and #ids == 0 and #depthIds == 0 then
		return false, "unsupported"
	end
	local queuedCount = EnqueueItems(depthIds, true, true, true) + EnqueueItems(ids, true, true)
	local canBrowse = C_AuctionHouse and type(C_AuctionHouse.SendBrowseQuery) == "function"
	local queuedNames = 0
	if canBrowse then
		for i = 1, #names do
			if EnqueuePattern(names[i]) then
				queuedNames = queuedNames + 1
			end
		end
	elseif #names > 0 and queuedCount > 0 then
		SkillMint.Print("Pattern names cannot be searched here. Scanning known recipe items only.")
	end
	if queuedCount + queuedNames == 0 then
		FinishScanIfDone()
		return false, "empty"
	end
	Pump()
	Notify(true)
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
	local ok, reason = RejectClosed()
	if not ok then
		return nil, reason
	end
	local itemID = Util.ItemIDFromLink(text) or tonumber(text)
	if not itemID and C_Item and C_Item.GetItemInfoInstant then
		local instant = C_Item.GetItemInfoInstant(text)
		if type(instant) == "number" then
			itemID = instant
		end
	end
	if not itemID and GetItemInfo then
		itemID = Util.ItemIDFromLink(select(2, GetItemInfo(text)))
	end
	if not itemID then
		return nil, "unknown"
	end
	if not CanTrack(itemID) then
		Pump()
		return itemID
	end
	searched[itemID] = nil
	PushFront(ItemJob(itemID, false, true))
	Pump()
	return itemID
end

function Prices.Consider(itemID)
	if SkillMint.GetDB().backgroundScan == false then
		return
	end
	if not itemID or searched[itemID] or queued[itemID] or not CanTrack(itemID) then
		return
	end
	if not Prices.IsAuctionHouseOpen() or not ModernAuctionHouse() then
		return
	end
	if IsFresh(itemID) then
		return
	end
	PushBack(ItemJob(itemID, false, false))
	Pump()
end

local function PauseScan()
	activeSeq = activeSeq + 1
	if pending then
		local job = pending
		pending = nil
		job.attempt = job.attempt or 1
		PushFront(job)
	end
	if scanActive then
		scanPaused = true
	end
	Notify(true)
end

local function CaptureMerchant()
	if not GetMerchantNumItems then
		return
	end
	local db = SkillMint.GetMarket()
	local changed = false
	local count = GetMerchantNumItems() or 0
	for index = 1, count do
		local itemID = GetMerchantItemLink and Util.ItemIDFromLink(GetMerchantItemLink(index))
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
		Notify(true)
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
		Notify(true)
	end)
	if ok then
		auctionatorHooked = true
	end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("MERCHANT_SHOW")
frame:RegisterEvent("AUCTION_HOUSE_SHOW")
frame:RegisterEvent("AUCTION_HOUSE_CLOSED")
frame:RegisterEvent("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
frame:RegisterEvent("COMMODITY_SEARCH_RESULTS_UPDATED")
frame:RegisterEvent("COMMODITY_SEARCH_RESULTS_ADDED")
frame:RegisterEvent("ITEM_SEARCH_RESULTS_UPDATED")
frame:RegisterEvent("ITEM_SEARCH_RESULTS_ADDED")
frame:RegisterEvent("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
frame:RegisterEvent("AUCTION_HOUSE_BROWSE_RESULTS_ADDED")
frame:RegisterEvent("ITEM_KEY_ITEM_INFO_RECEIVED")
frame:RegisterEvent("GET_ITEM_INFO_RECEIVED")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(_, event, arg1)
	if event == "MERCHANT_SHOW" then
		CaptureMerchant()
	elseif event == "AUCTION_HOUSE_CLOSED" then
		-- Prices may be stale by the next visit, so background checks start over.
		for itemID in pairs(searched) do
			searched[itemID] = nil
		end
		PauseScan()
	elseif event == "AUCTION_HOUSE_SHOW" or event == "AUCTION_HOUSE_THROTTLED_SYSTEM_READY" then
		if Prices.IsAuctionHouseOpen() then
			scanPaused = false
		end
		Pump()
	elseif event == "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED" or event == "AUCTION_HOUSE_BROWSE_RESULTS_ADDED" then
		local final = event == "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED"
		if C_AuctionHouse and C_AuctionHouse.HasFullBrowseResults then
			final = C_AuctionHouse.HasFullBrowseResults()
		end
		if final and pending and pending.kind == "batch" then
			Prices.FinishBatch(false)
		elseif final and pending and pending.kind == "pattern" then
			Prices.FinishPatternSearch(false)
		end
	elseif event == "ITEM_KEY_ITEM_INFO_RECEIVED" or event == "GET_ITEM_INFO_RECEIVED" then
		if pending and pending.kind == "pattern" then
			Prices.FinishPatternSearch(false)
		end
	elseif event == "COMMODITY_SEARCH_RESULTS_UPDATED" or event == "COMMODITY_SEARCH_RESULTS_ADDED" then
		if pending and pending.kind == "item" and arg1 == pending.itemID then
			if event == "COMMODITY_SEARCH_RESULTS_ADDED" or not pending.awaitingPage then
				pending.awaitingPage = false
				Prices.FinishSearch(arg1, "commodity")
			end
		end
	elseif event == "ITEM_SEARCH_RESULTS_UPDATED" or event == "ITEM_SEARCH_RESULTS_ADDED" then
		local itemID = type(arg1) == "table" and arg1.itemID or arg1
		if pending and pending.kind == "item" and itemID == pending.itemID then
			if event == "ITEM_SEARCH_RESULTS_ADDED" or not pending.awaitingPage then
				pending.awaitingPage = false
				Prices.FinishSearch(itemID, "item")
			end
		end
	elseif event == "ADDON_LOADED" or event == "PLAYER_LOGIN" then
		HookAuctionator()
	end
end)
