# Power Kick

Roblox game: kick a soccer ball down the pitch, a parody footballer runs to it and joins your squad, and your squad earns cash for upgrades.

## Run it
1. `rojo serve` in this folder.
2. In Studio, connect the Rojo plugin, then press Play.

## Make "In this town" videos
The whole video kit (sets, characters, font and sizes, one-command editing) is in [`ad-studio/`](ad-studio/README.md).

## Where things are
- `src/shared/Roster.luau`: every player (name, rarity, rating, kit, looks). Add or rename players here.
- `src/shared/Config.luau`: rarities, zones and odds, upgrade costs, income. All balancing is here.
- `src/shared/Rig.luau`: the blocky footballer models.
- `src/server/MapBuilder.luau`: the stadium, built when the server starts.
- `src/shared/Cosmetics.luau`: ball skins, trails, celebrations, name tags and plot themes, with prices.
- `src/server/Main.server.luau`: kicking, catching, runners, income, upgrades, selling, saving, Coins, cosmetics, matches and ranked trophies.
- `src/server/Shop.luau`: Robux game passes and developer product receipts.
- `src/server/Rivals.luau`: finds real players from other servers to face in ranked (by trophies and team OVR, played by their saved squad).
- `src/server/Leaderboards.luau`: global leaderboards (OrderedDataStores) and the boards behind the plots.
- `src/client/Main.client.luau`: HUD, shot bar, ball flight, camera, reveal popups, upgrades, squad, index, settings, daily reward and hints.
- `src/client/TrainingUi.luau` + `src/shared/Training.luau`: the training ground (penalties and free kicks for cash; rewards, ball refill and shot odds are in the shared file).
- `src/client/QuestsUi.luau`: the Quests page (claim daily and weekly quests and lifetime milestones; the sets are `Config.QuestSets`, the tracks `Config.Lifetime`).
- `src/client/Mystery.luau`: the catch reveal (silhouette grows and shakes harder for rarer players, cracks open, then the player knee-slides in).
- `src/client/LeaveScreen.luau`: the rainbow reminder behind the Escape menu.
- `src/client/Shop.luau`: the Shop panel. `src/client/MatchUi.luau`: matches, ranked and the leaderboard tab.

Saving uses DataStores (`KickForPlayers_v3`). It only works after the place is published with "Enable Studio Access to API Services" turned on.

## Turning on Robux purchases
Every pass and product id in `Config.Monetization` (in `src/shared/Config.luau`) starts at `0`, which shows "Coming soon" in the Shop.
1. Publish the place. On https://create.roblox.com/dashboard/creations open the experience, then Monetization.
2. Create the 4 game passes (2x Cash, Lucky Boots, VIP, Auto-Kick) and paste each ID into `Config.Monetization.Passes`.
3. Create the developer products (3 Cash packs, 3 Coin packs, Luck Potion and 7 premium cosmetics) and paste each ID into `Config.Monetization.Products`.
4. Republish. Prices are read from Roblox, so set them on the website. Suggested prices are in the comments next to each id.
