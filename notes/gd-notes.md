# A Very Gauntlet Christmas

This is a Christmas-themed Gauntlet clone, to be played by the family on Christmas day.

## Health, Death, & Lives

- There is a shared pool of lives, initially 12 lives, regardless of number of players.
- When a new player joins, they take one of those lives, and start with full health.
- Health slowly decays over time, and can be consumed by damage from enemies or environmental hazards.
- When health reaches 0, if any lives are still available, that player gets a "Continue?" prompt, and has 10 seconds to choose "Yes" or they are out of the game.
  - If they choose Yes, the consume a shared life, and continue with full health and their previous score.
  - If they choose No (or time out, or no life was available), then they are out of the game, and may get a high-score entry.

## Heroes (Players)

| Hero | Speed | Armor | Shot | Melee | Magic |
|------|-------|-------|------|-------|-------|
| Warrior | slowest (95) | 20% | 3 | 3 | 1 |
| Valkyrie | 110 | 30% | 2 | 2 | 2 |
| Wizard | 110 | 0% | 2 | 1 | 4 |
| Elf | fastest (135) | 10% | 1 (fastest shots) | 1 | 3 |

## Enemies

| Monster | Spawned by | Notes |
|---------|-----------|-------|
| Bug | trash pile | slow, weak |
| Gremlin | (none yet; placed directly) | fast, darts erratically |
| Gingerbread man | gingerbread house | fast, weak |
| Grinch | Grinch cave | slower, 2 HP per level, hits hard |
| Nutcracker | toy chest | slow, 3 HP per level, armor absorbs 1 damage per hit |
| Snow Goon | snow pile | TBD |
| Mutant Snow Goon | snow pile | TBD |
| Exploding Snow Goon | snow pile | explodes when close to the player; AoE damage |
| Christmas Spider | spider nest | occasionally drops sticky web which immobilizes player for a while |

## Decisions (2026-12-11)

- **Art:** sprite sheets. Stand-in sheets are drawn from simple shapes by `tools/make_standin_art.ms`; the game code assumes sheets only. Layout: `notes/art-spec.md`.
- **Controls:** four USB gamepads, each tied to one hero (gamepad 1 = Warrior, 2 = Valkyrie, 3 = Wizard, 4 = Elf; change in `config.HERO_GAMEPAD`). Keyboard controls are also on for testing (`config.KEYBOARD_CONTROLS`).
- **Display:** HDTV; the game draws to a 1920×1080 canvas scaled to fit the window. F11 or Alt+Enter toggles full screen.
- **Camera:** classic Gauntlet. The view centers on the group of living players, and players can't walk off the screen.
- **Attacks and stats:** as in Gauntlet (see below).
- **Maps:** hand-made ASCII files in `assets/levels/` (format in `assets/dungeon.ms`).
- **Audio:** sound effects, dungeon-master voice clips and music. Spec: `notes/audio-spec.md`.

## Prototype implementation (all numbers are tunable)

Attacks, as in Gauntlet:
- **Fire:** hold to shoot in the facing direction. You stand still while firing, and the stick aims. At most 2 shots in flight per player; shots vanish at the screen edge.
- **Melee:** walking into a monster fights it automatically.
- **Magic:** uses a potion to damage every monster and generator on screen. Shooting a potion sets it off at half strength. Shooting food destroys it.


Movement and collision follow Gauntlet's grid algorithm (Ed Logg, GDC 2012 postmortem):
- The map is a grid of 32×32 cells, and walls are part of it.
- Every player and monster has a 24×24 collision box. It claims each cell the box overlaps (1 to 4 cells).
- To move, every cell the box would cover must be a non-wall cell that nobody else holds. Cells are released as the box leaves them.
- A blocked diagonal move slides along the free axis.
- Character sprites are 48×48, so crowds pack in and overlap a little, as in the arcade.
- Players who are nearly lined up with an opening get nudged into it, so they don't snag on corners.
- Monsters walk straight toward the nearest player in 8 directions, with no pathfinding. If that direction is blocked, they try the two neighboring compass directions, the one closer to the true angle first, so crowds spread around obstacles instead of queuing in lines. Getting stuck behind walls is part of the game. Monsters attack when they're adjacent to a player.

Monsters and generators have levels 1–3. Hit points = level × hpPerLevel, and wounding something lowers its level. Generators spawn monsters of their current level, but only while on screen.


Health starts at 700 and drains 1 per second. Cookies & milk give +100, and presents give 100 points.

## Still to do / open questions

- High-score entry (initials). For now, scores are saved under the hero's name in `assets/highscores.txt`.
- Christmas Spiders (webs) and Snow goons are not implemented yet; the gremlin spawner is undecided.
- Gauntlet II extras (special potions, amulets, force fields, stun tiles, traps, movable or destructible walls) are not included.
- Map gamepads to heroes by controller name instead of plug-in order, once the colored gamepads arrive.
- Real art, sounds, voice clips and music.
