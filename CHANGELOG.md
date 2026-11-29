# Changelog

## v1.0-alpha

Crafts

- Lists the crafts you can make, with cost, sale, and predicted profit.
- The panel is opaque and does not click through to the world. Crafts, Plan, Recipes, and Prices are tabs.
- Money uses coin icons. Gold per skill and skill-up chance stay on the row tooltip.

Plan

- Three routes for the points you still need: cheapest materials, best auction sale, and vendor sale.
- The length is the gap to the next trainer recipes when the client reports that skill. Otherwise it uses the next trainer rank: 50, 125, 200, 275, or 350.
- Each route lists the crafts, the attempts, and the materials still missing from your bags.

Recipes

- Unlearned patterns, not the finished item. The row shows the pattern name, the skill the pattern requires, source, vendor price, auction price, and lock.
- Filter by your skill, a skill range, source, and lock. Source and Lock are dropdowns.
- Scan recipes searches the auction house by pattern name.

Prices

- Search and list crafting materials and finished items.
- Show is Materials, or Materials and items. Skill-up is a checkbox for recipes that can still raise your skill.
- Hover a row for the trend, highest, and lowest price from the last two weeks.

Prices and install

- SkillMint scans the auction house itself. Auctionator is used only when an item has never been scanned.
- Typing a price by hand stays in the separate SkillMint Devtools addon. Leave that addon out of a normal install.

## v0.3

- The panel is opaque and blocks clicks on the game world behind it. Crafts, Plan, Recipes, and Prices are tabs.
- Plan reads like a quest page and lists auction sale and vendor sale on each craft. Vendor out is the route that sells to a merchant.
- Crafts, Recipes, and Prices use a dark auction-house table. Money uses coin icons.
- Crafts no longer shows Gold/skill or Chance. Both stay on the row tooltip.
- Prices keeps two weeks of scans. The row tooltip shows the trend, the highest price, and the lowest price.
- SkillMint Devtools (`/skillmintdev`) can set an auction price or a vendor buy price by hand. Leave that addon out of a normal install.

## v0.2

- Recipes shows the vendor list price and the auction price of a pattern. Scan recipes fills the auction column.
- The recipe list can be limited to your current skill and to a skill range, and sorted by skill or price.
- The Plan tab lays out the next 10 skill points two ways: cheapest reagents to buy, and best expected sale from auction prices.
- Each plan lists the crafts, the expected number of attempts, and the materials still missing from your bags.

## v0.1

- Ranks learned recipes by gold per skill while a profession is still leveling.
- Shows cost, sale, profit, and skill-up chance in a panel beside the profession window.
- A SkillMint button on the profession window opens and closes the panel. `/skillmint` does the same.
- Closing the panel keeps it closed until the profession window is closed or it is opened again.
- The panel sits 64 pixels clear of the profession window.
- Crafts, Recipes, and Prices tabs.
- Recipes lists unlearned vendor, world-drop, and dungeon patterns, with place and any faction or reputation lock.
- Prices come from SkillMint's own auction-house scan. Auctionator is only used when an item has never been scanned.
- Price history is kept in SkillMintDB and written to SavedVariables on logout or `/reload`.
