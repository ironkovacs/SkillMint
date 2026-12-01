local _, SkillMint = ...

SkillMint.VERSION = "1.1.1"

SkillMint.Changelog = {
	{
		version = "1.1.1",
		lines = {
			"Scan crates and Scan recipes no longer erase the listings saved for materials. Crate materials are searched one by one, so a crate scan takes longer.",
			"A crate fill is priced only when enough listings were seen. Crates shows the total of the empty crate and the cheapest fill, and that total per Merchant's Favor.",
			"Plan follows your skill upward, so a recipe only covers the points left before it turns grey.",
			"Plan aims for the next trainer recipe and shows the next rank upgrade for every crafting profession. Skill never goes past 300 on screen.",
			"Cheapest to buy picks by material cost, and shows what vendor sales give back and the net cost.",
			"Prices are saved per realm and faction. Older prices move to the first character that logs in.",
			"Item tooltips and bag changes are lighter on the game.",
			"The Info tab has a link to the SkillMint GitHub page that you can copy.",
		},
	},
	{
		version = "1.1.0",
		lines = {
			"Crates lists Waylaid Crates, the Favor they pay, the cheapest auction fill, and the cost per Favor.",
			"A crate in your bags highlights the name. A full fill in your bags highlights the cost. Filter by rank, Has crate, and Has materials.",
			"Merchant lists Azeroth Commerce Authority patterns for the open profession, with Favor cost and reputation.",
			"Those patterns are bind on pickup, so they stay off Recipes.",
			"A scanned pattern keeps its item in SkillMintDB, so the auction price is still there after a reload.",
			"The first Shipping Label is 50 Merchant's Favor, once per character. Reputation still comes from Craftsman's Writs.",
		},
	},
	{
		version = "1.0.2",
		lines = {
			"Material scans load up to 40 auction price rows per item, so scans can take longer.",
			"Reagent and plan costs use available price depth and show unknown when it is insufficient instead of guessing.",
			"Vendor prices can be combined with cheaper auction listings. Manual and Auctionator prices remain estimates.",
			"Scan progress now includes matching background searches already queued or in progress.",
			"The scan queue avoids shifting every remaining job. Known recipe items can still be scanned in batches.",
		},
	},
	{
		version = "1.0.1",
		lines = {
			"Auction scans wait longer, retry once, and say how many prices failed.",
			"Closing the auction house pauses a scan. The scan button cancels it.",
			"Material and recipe scans share one queue, so the progress count stays in step.",
			"Search missing uses SkillMint only, and no longer starts an Auctionator search as well.",
			"A recipe search has to match the name exactly. A known pattern is priced by its item.",
			"Prices older than 4 hours can be scanned again. The tooltip shows the age, and an empty result shows none listed.",
			"Reagent cost adds the cheapest listings until the quantity you need is covered, and warns when few are listed.",
			"Gold per skill counts recipes that give more than one skill point.",
			"A Background scan checkbox on Crafts turns off price checks while you are buying.",
			"This Info tab shows the version and the changelog.",
		},
	},
	{
		version = "1.0",
		lines = {
			"Typing a price by hand stays in the separate SkillMint Devtools addon (/skillmintdev). The main addon no longer has a Dev checkbox.",
			"On Recipes, Source and Lock open a dropdown. Pick All, Vendor, Drop, Dungeon, or Unknown, and All, Open, or Locked.",
		},
	},
	{
		version = "0.3",
		lines = {
			"The panel is opaque and blocks clicks on the game world behind it. Crafts, Plan, Recipes, and Prices are tabs.",
			"Plan reads like a quest page and lists auction sale and vendor sale on each craft. Vendor out is the route that sells to a merchant.",
			"Crafts, Recipes, and Prices use a dark auction-house table. Money uses coin icons.",
			"Crafts no longer shows Gold/skill or Chance. Both stay on the row tooltip.",
			"Prices keeps two weeks of scans. The row tooltip shows the trend, the highest price, and the lowest price.",
			"SkillMint Devtools (/skillmintdev) can set an auction price or a vendor buy price by hand. Leave that addon out of a normal install.",
		},
	},
	{
		version = "0.2",
		lines = {
			"Recipes shows the vendor list price and the auction price of a pattern. Scan recipes fills the auction column.",
			"The recipe list can be limited to your current skill and to a skill range, and sorted by skill or price.",
			"The Plan tab lays out the next 10 skill points two ways: cheapest reagents to buy, and best expected sale from auction prices.",
			"Each plan lists the crafts, the expected number of attempts, and the materials still missing from your bags.",
		},
	},
	{
		version = "0.1",
		lines = {
			"Ranks learned recipes by gold per skill while a profession is still leveling.",
			"Shows cost, sale, profit, and skill-up chance in a panel beside the profession window.",
			"A SkillMint button on the profession window opens and closes the panel. /skillmint does the same.",
			"Closing the panel keeps it closed until the profession window is closed or it is opened again.",
			"The panel sits 64 pixels clear of the profession window.",
			"Crafts, Recipes, and Prices tabs.",
			"Recipes lists unlearned vendor, world-drop, and dungeon patterns, with place and any faction or reputation lock.",
			"Prices come from SkillMint's own auction-house scan. Auctionator is only used when an item has never been scanned.",
			"Price history is kept in SkillMintDB and written to SavedVariables on logout or /reload.",
		},
	},
}
