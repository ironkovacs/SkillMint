local _, SkillMint = ...

-- Profession rank upgrades. Apprentice (cap 75) is the starting rank.
-- cap: new maximum skill. skill: skill needed. level: character level needed (nil when there is none).
-- via: where the upgrade comes from.
local function Rank(cap, skill, level, via)
	return { cap = cap, skill = skill, level = level, via = via or "trainer" }
end

local CRAFTING = { Rank(150, 50, 10), Rank(225, 125, 20), Rank(300, 200, 35) }
local GATHERING = { Rank(150, 50), Rank(225, 125), Rank(300, 200) }
local BOOK_AND_QUEST = { Rank(150, 50), Rank(225, 125, nil, "book"), Rank(300, 225, 35, "quest") }

local NAMES = { [150] = "Journeyman", [225] = "Expert", [300] = "Artisan" }

local BY_LINE = {
	[129] = BOOK_AND_QUEST, -- First Aid
	[164] = CRAFTING, -- Blacksmithing
	[165] = CRAFTING, -- Leatherworking
	[171] = CRAFTING, -- Alchemy
	[185] = BOOK_AND_QUEST, -- Cooking
	[186] = GATHERING, -- Mining
	[197] = CRAFTING, -- Tailoring
	[202] = CRAFTING, -- Engineering
	[333] = CRAFTING, -- Enchanting
}

local Ranks = {}
SkillMint.Ranks = Ranks

-- The next rank to train for a profession whose current maximum is maxSkill, or nil at the top rank.
function Ranks.Next(skillLine, maxSkill)
	if type(maxSkill) ~= "number" then
		return nil
	end
	local list = BY_LINE[skillLine] or CRAFTING
	for i = 1, #list do
		-- A racial bonus raises maxSkill by a few points, never by a whole rank.
		if list[i].cap > maxSkill then
			local rank = list[i]
			return { name = NAMES[rank.cap], cap = rank.cap, skill = rank.skill, level = rank.level, via = rank.via }
		end
	end
	return nil
end
