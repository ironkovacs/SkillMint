# SkillMint

**Profession Planning, Waylaid Crates & Auction House Tracker for WoW: Forever**

**SkillMint** helps you streamline profession leveling, track Auction House (AH) material prices, and optimize **Merchant's Favor** efficiency on **WoW: Forever**.

## Support

If you find my addon useful, [buy me a coffee on Ko-fi](https://ko-fi.com/ironkovacs)!

## Features

* **Crafts:** Lists all of your craftable items along with current Auction House material costs.

* **Plan:** Generates two crafting paths—**Best to Buy** and **Best to Sell**—to help you reach your next trainer recipe or gain up to 20 skill levels *(known issue: some skill-level gaps are currently miscalculated and are being actively fixed)*.

* **Recipes:** Displays a list of all missing patterns and recipes, showing vendor sources (when available) and current AH listing prices.

* **Crates:** Scans Auction House prices for **Waylaid Crates** and their required filling materials to calculate the best gold-per-**Merchant's Favor** ratio. Automatically highlights crates you already have in your backpack or crates for which you already hold all required materials.

* **Merchant:** Lists Bind-on-Pickup (BoP) profession recipes available from merchants along with their prices *(upcoming: automatic filtering for already-purchased/learned recipes)*.

* **Materials:** Lists all crafting materials required for your known recipes (with a filter for skill-up items only) and includes a 14-day price history tooltip with price trend indicators.

## Manual Installation

1. Go to the **Releases** page (or click the green **Code** button at the top of this repository and select **Download ZIP**).

2. Extract the downloaded `.zip` archive.

3. Ensure the extracted folder is named **`SkillMint`** (if downloaded from GitHub's source ZIP, rename `SkillMint-main` to `SkillMint`).

4. Move the **`SkillMint`** folder into your WoW: Forever `AddOns` directory:

   ```
   <WoW: Forever Folder>\_forever_\Interface\AddOns\SkillMint
   
   ```

   *(Note: Depending on your client setup, your folder path may be `Interface\AddOns\SkillMint` inside your main WoW: Forever game directory.)*

5. Restart World of Warcraft (or type `/reload` in-game if you are already logged in).

6. Verify that **SkillMint** is enabled in the **AddOns** menu on the character selection screen.

## Planned Features, Bug Fixes & QoL Updates

* **Standalone AH & Crate Access:** Allow crate calculations and Auction House lookups to function without requiring the profession crafting window to remain open.

* **UI & Styling Overhaul:** Interface layout refinements, clearer tooltips/descriptions, and profession icon tabs styled to match WoW: Forever.

* **Improved AH Scanning:** Faster and more reliable Auction House scan handling.

* **Vendor Material Pricing:** Option to factor in vendor prices for vendor-sold materials, including tooltips specifying which type of vendor sells the item—or exact locations for unique vendors.

* **SkillMintDB Price Heatmap Companion:** Future expansion of the underlying `SkillMintDB` database into a companion addon that visualizes price fluctuations and market trends via a heatmap.

## Feedback & Contributions

Improvement ideas, feature requests, bug reports, and code reviews are always welcome! Feel free to open an **Issue** or submit a **Pull Request** on GitHub.
