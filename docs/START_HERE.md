# START HERE - Game-P1

## Attribution
- This game is based on Godot tutorial learning materials from YouTube.
- The implementation keeps the tutorial-author style elements: jump platforming, pickups, hazards, camera follow, and reset loop.

## Quick play test
1. Open `scenes/main.tscn`.
2. Press **F6** to run current scene.
3. Controls:
   - Move: Left / Right
   - Jump: Space

## Expected behavior after fixes
- Player lands reliably on platform surfaces.
- Falling below the map triggers level reset (out-of-bounds protection).
- Invisible world walls stop side escape.
- Coin pickup updates HUD + sound.
- Slime collision resets level.
- Background music and SFX are active.

## Smoke checklist
- [ ] Move and jump feels responsive
- [ ] No random floor fall-through
- [ ] Cannot walk outside left/right map edges
- [ ] Falling off map resets level
- [ ] Hazard contact resets level
- [ ] Coin count reaches full when all are collected
