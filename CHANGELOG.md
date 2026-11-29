# Changelog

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
