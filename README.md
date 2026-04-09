# Game-P1

Playable Godot 4.6 platformer rebuilt with Brackeys Platformer Bundle assets.

## Learning reference
- This project is based on learning materials from Godot tutorials on YouTube.
- Core direction follows the original tutorial author's platformer structure: movement, jump physics, pickups, hazards, camera follow, HUD feedback, and restart flow.

## What was fixed
- Ground collision is now generated as merged collision runs (reduces seam/fall-through issues).
- Ground visuals include a stable base floor layer so terrain displays consistently.
- Player movement uses floor snap + coyote time + jump buffer for more reliable landing/jumping.
- Hard world boundaries block left/right escape.
- A killzone resets the level if the player falls out of bounds.
- Level route is redesigned so progression is reachable and intentional.
- Green and purple slime hazards are both used.
- Music, SFX, fonts, tiles, fruit, and world/decor textures are all wired into gameplay.

## Run
1. Open project in Godot 4.6.
2. Run `scenes/main.tscn` (or press F5 from project root).
3. Controls:
   - Move: Left / Right arrows
   - Jump: Space (`ui_accept`)

## Folder map
- `brackeys_platformer_assets/`: imported bundle assets (sprites, sounds, fonts, music)
- `scenes/`: runtime scenes (`main`, `player`, `coin`, `hazard`, `ground`)
- `scripts/`: gameplay logic (`main`, `player`, `coin`, `hazard`)
- `docs/`: quick onboarding notes
- `audio/`, `ui/`: reserved folders for future expansion
