# A Very Gauntlet Christmas

This is a Christmas-themed Gauntlet clone, to be played by the family on Christmas day.

## Health, Death, & Lives

- There is a shared pool of lives, initially 12 lives, regardless of number of players.
- When a new player joins, they take one of those lives, and start with full health.
- Health slowly decays over time, and can be consumed by damage from enemies or environmental hazards.
- When health reaches 0, if any lives are still available, that player gets a "Continue?" prompt, and has 10 seconds to choose "Yes" or they are out of the game.
  - If they choose Yes, the consume a shared life, and continue with full health and their previous score.
  - The prompt appears 3 seconds after death (`CONTINUE_DELAY`), so a player still pounding the fire button doesn't continue by accident.
  - A continuing player comes back next to a living teammate, or, if none is alive, where they died.
- Tab pauses and unpauses the game (Esc still ends it).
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
| Gremlin | tangled Christmas lights (`M`; monster `m`) | fast, darts erratically. The tangled lights spawn them in bursts of 2 or 3, with a crackle of sparks, then rest about 5 s. Their bulbs blink, and fewer stay lit as they take damage |
| Gingerbread man | gingerbread house | fast, weak |
| Grinch | Grinch cave | slower, 2 HP per level, hits hard |
| Nutcracker | toy chest | slow, 3 HP per level, armor absorbs 1 damage per hit |
| Snow Goon | snow pile (`S`; monster `s`) | lobber: keeps its distance, backs away from players who get close, and lobs snowballs that arc over walls and splash where the player was standing |
| Toy Soldier | toy fort (`B`; monster `y`) | straight shooter: when lined up with a player (in one of the 8 directions), it stops, aims, and fires a musket ball. Walls stop musket balls. Also fights hand-to-hand |
| Mutant Snow Goon | mutant snow pile (`U`; monster `u`) | two heads, three arms. A swarmer: tough (2 HP per level) and fast. 10% of the time (`MUTANT_PILE_CHANCE`), one that dies leaves a new mutant snow pile (level 1) on its tile, if the tile is bare floor that no one is standing on |
| Exploding Snow Goon | hazard snow pile (`E`; monster `e`), which spawns slowly | very fat, in an orange safety vest. Waddles toward the nearest player; when it gets close, it lights its fuse, swells and flashes for 0.6 s, then explodes, hurting every player (50 at level 1, +50% per level) and monster (3 HP per level) within 56 px. It explodes when killed too, so shoot it from a distance; whoever killed it gets the points for monsters the blast kills, and a blast sets off other exploding goons |
| Christmas Spider | spider nest (`W`; monster `w`) | a quick swarmer that spins a web on the tile it stands on every few seconds (bare floor only; at most `MAX_WEBS` per level). Spiders walk through webs; other monsters treat them as walls; shots (players' and monsters') fly through. A player whose center steps into a webbed tile is stuck: they can turn but not move, and pressing fire tears at the web instead of shooting, doing their shot damage every `WEB_TEAR_DELAY` (0.25 s). `WEB_HP` (8) damage clears it and frees them: about 0.5 s for the Warrior, 1.75 s for the Elf |
| Jack Frost | none: placed in the map (`j`) | Gauntlet's Death. An icy imp who floats toward the nearest player. Shots, melee and blasts glance off him; he drains one player at a time, staying on his victim until they break away even if another player is just as close. Through a translucent ice beam that widens and fades away from him, he drains `FROST_DRAIN_RATE` (50) health per second, ignoring armor, and after `FROST_DRAIN_TOTAL` (200) he melts away. Magic of any power destroys him, scoring 1000, 2000, 1000, 4000, 2000, 6000, 8000 for successive kills, then repeating (`FROST_POINTS`; our best guess at the arcade's cycle). Has no levels |

## Traps (done)

A trap is a pressure plate (`^` in a level map) that makes every trap wall (`=`) vanish, in a puff of dust, when a player steps on it. It works once: all of a trap's plates disappear when it's sprung. A level can have more trap groups, each with its own pair of characters, set with a line like `;trap ! opens ~`. Monsters don't spring traps. Trap walls look and act like plain walls until then. `tools/check_levels.ms` counts a trap as sprung as soon as the team can reach one of its plates.

## "It" (done)

From Gauntlet II. A lump of coal (`c` in a level map) drifts slowly and aimlessly about the open floor (`COAL_SPEED`; it turns every `COAL_TURN_MIN`–`COAL_TURN_MAX` seconds or when it meets a wall, door, generator or exit). Shots pass through it and monsters ignore it. A hero who touches it becomes "It", and the coal vanishes (it floats on past a hero who is already It). While a hero is It, every monster goes after them alone and ignores the others; "IT" and a small triangle hover over the hero's head, and the hero's status box shows an IT badge. It passes to a teammate the It hero touches (within 10 px, `TAG_GAP`), but not straight back: the two must get clear of each other first. It ends when the hero dies or the level ends. Sound `tagged`, voice line `nowIt` ("{hero} is now It!").

## Mistletoe (done)

Mistletoe (`V` in a level map) hangs from the ceiling over its tile: a 48 px sprite drawn over everything but effects, dangling into the tile below and swaying a little, with a faint shadow on the floor of that tile. Two heroes who meet there face to face kiss: both within `KISS_REACH` (40 px) of the middle of the tile below the mistletoe, touching (as for passing It), and each facing the other (within `KISS_FACING`, a cosine of 0.8, so about 37°). The kiss plays sound `kiss` and voice line `kiss`, floats a red heart up over them for `KISS_HEART_TIME` (4 s), and adds one shared life. Each hero can kiss only once per level, so with four heroes two pairs can kiss for two lives. Monsters and shots ignore mistletoe. It's on levels 2, 6 and 10.

## Planned features (definitely in)

None left right now. A new one needs a map character, a stand-in sprite, and a sound.


## Decisions (2026-12-11)

- **Destructible walls:** `%` in a map is a breakable wall, shown as a cracked ice block. Only players' shots damage it: not melee, and not magic. It flashes when hit and falls after `WALL_HITS` shots (3), one block at a time, leaving floor. Monsters can't pass it until then. A wall can hide something, revealed when it falls: a `;define` line such as `;define & = Treasure 1 hidden` makes `&` (or any character you choose) a breakable wall with a treasure inside. This works for any kind, including monsters and generators. We couldn't confirm the arcade's exact hit count, so it's a tunable guess.
- **Teleport pads:** digits `0`–`9` in a map are teleporter pads, up to 10 per level. Link lines above the map say where each goes: `3 -> 7` (one way) or `3 <-> 7` (both ways). A pad with no link sends you to the nearest other pad, as in Gauntlet. Stepping on one, a player vanishes in a puff of snow (`TELEPORT_OUT_TIME`) and reappears at the other pad as the snow gathers back (`TELEPORT_IN_TIME`), safe from harm in between. You must step off the pad you arrive on before it will send you anywhere. If someone is standing on the destination pad, you appear beside it. With teammates, a pad works only if the whole team would still fit on one screen afterward, since players can't leave the screen; otherwise it does nothing until the team gathers closer. Monsters and shots ignore pads. Open question: should monsters use them too?
- **Start position:** `@` marks where the players start; they're placed on free tiles around it. (Digits were the starts once, but are now the pads.)
- **Art:** sprite sheets. Stand-in sheets are drawn from simple shapes by `gfx-work/make_standin_art.ms`; the game code assumes sheets only. Walls, doors and floor shadows have a slight 3-D look, as in Gauntlet II (seen from a little south of overhead, lit from the lower left). Layout: `notes/art-spec.md`.
- **Controls:** four USB gamepads (SNES-style: A, B and Y fire, X is magic, L and R are unused). The pads can't be told apart (same name and GUID, and raylib numbers them by plug-in order), so no pad belongs to a hero in advance. Keyboard controls, each set tied to one hero, are also on for testing (`config.KEYBOARD_CONTROLS`).
- **Joining:** on the title screen, pressing a button on any pad gives it a cursor (a colored frame) on a free hero, starting on the hero that pad played last. Left/right moves it among the free heroes (with several people joining at once, each can spot their cursor by moving it), fire claims the hero, and magic drops the cursor, or un-claims a hero already claimed. Once someone has claimed a hero and no one is still choosing, "Game starts in: 10" counts down, starting over at each new claim; the game starts when it reaches zero, or at once when all four heroes are claimed. Mid-game, the same cursor shows in the status panel, and fire joins at once (taking a life). A pad stays bound to its hero until the players go back to the title screen, or the pad is unplugged.
- **Display:** HDTV; the game draws to a 1920×1080 canvas scaled to fit the window. F11 or Alt+Enter toggles full screen.
- **Camera:** classic Gauntlet. The view centers on the group of living players, and players can't walk off the screen.
- **Attacks and stats:** as in Gauntlet (see below).
- **Maps:** hand-made ASCII files in `assets/levels/` (format in `assets/dungeon.ms`).
- **Audio:** sound effects, dungeon-master voice clips and music. Spec: `notes/audio-spec.md`.

## Prototype implementation (all numbers are tunable)

Attacks, as in Gauntlet:
- **Fire:** hold to shoot in the facing direction. You stand still while firing, and the stick aims. At most 2 shots in flight per player; shots vanish at the screen edge.
- **Melee:** walking into a monster fights it automatically.
- **Magic:** uses a potion to knock levels off every monster and generator on screen, ignoring armor. How much depends on the hero's magic power (`MAGIC_MONSTER_LEVELS` and `MAGIC_GENERATOR_LEVELS` in config.ms):

  | Power | Hero | Monsters lose | Generators lose |
  |---|---|---|---|
  | 1 | Warrior | 1 level | nothing |
  | 2 | Valkyrie | 2 levels (most die) | 1 level |
  | 3 | Elf | all killed | 2 levels |
  | 4 | Wizard | all killed | all destroyed |

  Magic of power 2 or more (`MAGIC_WEB_POWER`) also clears every spiderweb on screen, freeing anyone stuck in one.

  Shooting a potion sets it off two power levels lower, but at least power 1. This table is modeled on fan descriptions of the arcade game; we couldn't find the original's exact numbers.
- Shooting food destroys it.


Movement and collision follow Gauntlet's grid algorithm (Ed Logg, GDC 2012 postmortem):
- The map is a grid of 32×32 cells, and walls are part of it.
- Every player and monster has a 24×24 collision box. It claims each cell the box overlaps (1 to 4 cells).
- To move, every cell the box would cover must be a non-wall cell that nobody else holds. Cells are released as the box leaves them.
- A blocked diagonal move slides along the free axis.
- Character sprites are 48×48, so crowds pack in and overlap a little, as in the arcade.
- Players who are nearly lined up with an opening get nudged into it, so they don't snag on corners.
- Monsters walk straight toward the nearest player in 8 directions, with no pathfinding. If that direction is blocked, they try the two neighboring compass directions, the one closer to the true angle first, so crowds spread around obstacles instead of queuing in lines. Getting stuck behind walls is part of the game. Monsters attack when they're adjacent to a player: within 6 px of the player's box, or right beside them on the grid (since nobody may enter a cell another's box touches, grid neighbors can be stopped up to nearly a cell apart).

Keys and doors work as in Gauntlet: a key opens a whole connected door and is used up. Level design rule: whatever doors the team spends its keys on, some exit must stay reachable (`tools/check_levels.ms` checks this). Extra doors are fine when they guard optional rooms. As a safety valve, every door opens after 4 minutes on a level, and every wall becomes an exit after 8 (`DOORS_OPEN_TIME`, `WALLS_EXIT_TIME` in config.ms).

Players damage generators hand-to-hand by pushing against them, as well as by shooting them.

Monsters and generators have levels 1–3. Hit points = level × hpPerLevel, and wounding something lowers its level. Generators spawn monsters of their current level, but only while on screen. Each level a hit removes scores the target's `points`, so a monster or generator is worth the same however it's worn down. A monster's level shows in the color of one feature, not in its overall shade: snow goon hat (black, green, red), mutant goon scarves (none, green, red), exploding goon vest (none, yellow, orange with reflective stripes), spider spot (none, green, red), gingerbread frosting (white, green, red), Grinch eyes (white, yellow, red), nutcracker coat (blue, green, red), toy soldier plume (white, green, red), gremlin ear insides (pink, green, red), bug shell spots (none, yellow, red). A generator's level shows as in Gauntlet, in its size and detail: a level-1 generator is a small, plain version (about 70% size), and a level-3 one is full size with extras (a bigger snow pile, a fort with towers, more loops and bulbs in the tangled lights, and so on).


Health starts at 700 and drains 1 per second. Cookies & milk give +100, and presents give 100 points.

Difficulty is tuned for the team to lose about one of its 12 shared lives per level on average, whatever the number of players (more players clear levels more easily, so they get no extra lives). Every monster hit is multiplied by `ENEMY_DAMAGE_SCALE` (2.5), plus `DAMAGE_RAMP` (8%) more per level after the first, so level 12 hits 1.88 times as hard as level 1. Generators also spawn `SPAWN_RAMP` (5%) faster per level. Food is scarce: 3–6 cookies per level (49 in all, plus a few hidden in walls). With `DIFFICULTY_LOG` on, the end of each level prints a line of health totals (damage taken, food eaten, health drained, deaths, kisses, lives and health left), and appends it to `assets/difficulty-log.txt`, for tuning.

Gauntlet II's force fields are strands of Christmas lights (`*` in a level map), drawn small with thin wires so they don't look like they block movement. Every strand blinks together: dark (safe to cross) for 2 s, flickering in the last half second of that as a warning, then lit for 1.5 s. A player whose center is on a lit strand loses 60 health per second (armor doesn't help). Monsters ignore the lights.

Invisible walls, from Gauntlet II: a `?` in a level map is a single invisible wall, and `;walls: invisible` hides every wall on a level (breakable and trap walls included; doors and generators stay visible). An invisible wall looks like floor and casts no shadow, but it blocks everyone and everything as a wall does. When a player bumps into one or a shot hits one, it shimmers into view as a pale, icy ghost of a wall and fades out over 0.8 s.

## Still to do / open questions

- High-score entry (initials). For now, scores are saved under the hero's name in `assets/highscores.txt`.
- Webs: should other monsters get stuck in them instead of being blocked? (For now they're blocked.)
- Other Gauntlet II extras (special potions, amulets, stun tiles, movable walls) are undecided.
- The 12 levels are designed (see `notes/level-themes.md`), but none has been playtested yet.
- Real art, sounds, voice clips and music.
