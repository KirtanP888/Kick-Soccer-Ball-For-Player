# Kick For Players

Roblox game: kick a soccer ball down the pitch, a parody footballer runs to it and joins your squad, and your squad earns cash for upgrades.

## Run it
1. `rojo serve` in this folder.
2. In Studio, connect the Rojo plugin, then press Play.

## Where things are
- `src/shared/Roster.luau`: every player (name, rarity, rating, kit, looks). Add or rename players here.
- `src/shared/Config.luau`: rarities, zones and odds, upgrade costs, income. All balancing is here.
- `src/shared/Rig.luau`: the blocky footballer models.
- `src/server/MapBuilder.luau`: the stadium, built when the server starts.
- `src/server/Main.server.luau`: kicking, catching, runners, income, upgrades, selling, saving.
- `src/client/Main.client.luau`: HUD, shot bar, ball flight, camera, reveal popups, upgrades and index menus.

Saving uses DataStores. It only works after the place is published with "Enable Studio Access to API Services" turned on.
