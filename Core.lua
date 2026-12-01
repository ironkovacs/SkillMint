local _, SkillMint = ...

SkillMint.CALLER_ID = "SkillMint"
SkillMint.AH_CUT = 0.95
SkillMint.MAX_SKILL = 300

-- Price data differs between auction houses, so it is stored per realm and faction.
local MARKET_TABLES = {
	"vendor",
	"auction",
	"history",
	"manualAuction",
	"manualVendor",
	"auctionSeen",
	"auctionNone",
	"auctionQty",
	"auctionBook",
}

local listeners = {}
local marketCache
local marketRoot
local unsavedMarket

function SkillMint.RegisterUpdate(callback)
	if type(callback) == "function" then
		listeners[#listeners + 1] = callback
	end
end

function SkillMint.NotifyPricesChanged()
	for i = 1, #listeners do
		listeners[i]()
	end
end

function SkillMint.Print(message)
	print("|cff33ddffSkillMint|r: " .. tostring(message))
end

local function EnsureTables(target, names)
	for i = 1, #names do
		if type(target[names[i]]) ~= "table" then
			target[names[i]] = {}
		end
	end
	return target
end

-- Account-wide settings and item ID lookups.
function SkillMint.GetDB()
	if type(SkillMintDB) ~= "table" then
		SkillMintDB = {}
	end
	return EnsureTables(SkillMintDB, { "markets", "patternItems", "crateItems" })
end

function SkillMint.GetMarketKey()
	local realm = GetRealmName and GetRealmName()
	local faction = UnitFactionGroup and UnitFactionGroup("player")
	if type(realm) ~= "string" or realm == "" or type(faction) ~= "string" or faction == "" then
		return nil
	end
	return realm .. " - " .. faction
end

-- Prices saved before 1.1.1 were shared by every character. They move to the first market that loads.
local function MoveLegacyPrices(db, market)
	for i = 1, #MARKET_TABLES do
		local name = MARKET_TABLES[i]
		if type(db[name]) == "table" then
			if type(market[name]) ~= "table" or next(market[name]) == nil then
				market[name] = db[name]
			end
			db[name] = nil
		end
	end
end

-- Prices for the current realm and faction.
function SkillMint.GetMarket()
	local db = SkillMint.GetDB()
	if marketCache and marketRoot == db then
		return marketCache
	end
	local key = SkillMint.GetMarketKey()
	if not key then
		-- The character is not known yet. Nothing read or written here is saved.
		unsavedMarket = unsavedMarket or EnsureTables({}, MARKET_TABLES)
		return unsavedMarket
	end
	local market = db.markets[key]
	if type(market) ~= "table" then
		market = {}
		db.markets[key] = market
	end
	MoveLegacyPrices(db, market)
	marketCache = EnsureTables(market, MARKET_TABLES)
	marketRoot = db
	return marketCache
end

_G.SkillMint = SkillMint

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(_, event, name)
	if event == "ADDON_LOADED" and name ~= "SkillMint" then
		return
	end
	SkillMint.GetDB()
	if event == "PLAYER_LOGIN" then
		SkillMint.GetMarket()
	end
end)

SLASH_SKILLMINT1 = "/skillmint"
SlashCmdList.SKILLMINT = function()
	if SkillMint.Panel and SkillMint.Panel.Toggle then
		SkillMint.Panel.Toggle()
		return
	end
	SkillMint.Print("Open a profession window.")
end
