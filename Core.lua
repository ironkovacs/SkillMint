local _, SkillMint = ...

SkillMint.CALLER_ID = "SkillMint"
SkillMint.AH_CUT = 0.95

local listeners = {}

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

function SkillMint.GetDB()
	if type(SkillMintDB) ~= "table" then
		SkillMintDB = {}
	end
	if type(SkillMintDB.vendor) ~= "table" then
		SkillMintDB.vendor = {}
	end
	if type(SkillMintDB.auction) ~= "table" then
		SkillMintDB.auction = {}
	end
	if type(SkillMintDB.history) ~= "table" then
		SkillMintDB.history = {}
	end
	if type(SkillMintDB.manualAuction) ~= "table" then
		SkillMintDB.manualAuction = {}
	end
	if type(SkillMintDB.manualVendor) ~= "table" then
		SkillMintDB.manualVendor = {}
	end
	return SkillMintDB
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
end)

SLASH_SKILLMINT1 = "/skillmint"
SlashCmdList.SKILLMINT = function()
	if SkillMint.Panel and SkillMint.Panel.Toggle then
		SkillMint.Panel.Toggle()
		return
	end
	SkillMint.Print("Open a profession window.")
end
