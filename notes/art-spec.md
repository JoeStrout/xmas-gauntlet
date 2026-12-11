# Art Spec: Sprite Sheets

All game graphics come from PNG sprite sheets in `assets/sprites/`. The
stand-in sheets there now are drawn by `gfx-work/make_standin_art.ms`; replace any
sheet with real art (same file name, same layout) and the game picks it up.

The layout is defined in code in `assets/sprites.ms`; this file describes the
same thing for artists. If the two disagree, `sprites.ms` wins.

## General rules

- All backgrounds are transparent.
- **Characters (heroes and monsters) use 48 × 48 cells**; everything else
  (tiles, items, generators, shots, effects) uses **32 × 32** cells, one map
  tile.
- Characters are bigger than the 32 × 32 grid they move on, as in Gauntlet,
  so crowds pack together and overlap a little. Center the character in the
  cell with its feet near the bottom; the game draws the cell's center
  7 pixels above the character's position on the map.
- Keep every frame (shadow included) inside its own cell. Anything past the
  edge shows up in the game as a stray sliver at the edge of the neighboring
  frame. (The stand-in art tool trims each character cell to its edges, and
  says how much it trimmed.)
- The game draws at 2× zoom on a 1920×1080 screen, so one map tile is
  64 screen pixels, and the view shows about 22 × 17 tiles.
- Sheets with a facing direction have **one row per direction**, in this order:
  `N, NE, E, SE, S, SW, W, NW` (row 0 = facing up/north; row 4 = facing the
  viewer/south).

## The sheets

| File | Size | Layout |
|------|------|--------|
| `warrior.png`, `valkyrie.png`, `wizard.png`, `elf.png` | 192 × 384 (48 px cells) | 8 rows (directions) × 4 columns: walk frames 0–2, then an attack pose |
| `bug.png`, `gremlin.png`, `gingerbread.png`, `grinch.png`, `nutcracker.png`, `snowgoon.png`, `toysoldier.png`, `mutantgoon.png` (Mutant Snow Goon: two hatless heads, three arms), `boomgoon.png` (Exploding Snow Goon: very fat, orange safety vest), `spider.png` (Christmas Spider) | 432 × 384 (48 px cells) | 8 rows (directions) × 9 columns: 3 walk frames for monster level 1, then 3 for level 2, then 3 for level 3 |
| `generators.png` | 96 × 320 | one row per generator: trash pile, gingerbread house, Grinch cave, toy chest, snow pile, toy fort, mutant snow pile, hazard snow pile (spawns Exploding Snow Goons), spider nest (a silk cocoon with eggs bulging out), tangled lights (a knot of Christmas-light wire plugged into an outlet; draw its bulbs unlit, at the spots listed in `sprites.LIGHT_BULBS`, because the game lights them and makes them blink); columns are levels 1, 2, 3 |
| `items.png` | 128 × 32 | food (cookies & milk), treasure (present), key (candy cane), potion |
| `shots.png` | 128 × 192 | rows 0–3: one per hero (Warrior, Valkyrie, Wizard, Elf); row 4: Toy Soldier's musket ball; row 5: Snow Goon's snowball. 4 frames of spin animation each |
| `tiles.png` | 512 × 64 | row 0: floor variants 0–3, door, exit, breakable wall (shown as a cracked ice block), teleporter pad, spiderweb (transparent between its threads: it's drawn over the floor, under the players and monsters, at 1.25× size so it spills a little past its tile, and fades as it's torn); row 1: 16 wall pieces (see below) |
| `effects.png` | 128 × 128 | row 0: "poof" (hit/death), 4 frames; row 1: magic sparkle, 4 frames; row 2: snow burst (teleporter departure; played backward for an arrival, and drawn at 1.75× scale), 4 frames; row 3: explosion (an Exploding Snow Goon; drawn scaled up to the blast size, 3.5×), 4 frames |

### Monster levels

As in Gauntlet, monsters and generators come in levels 1–3. A wounded
level-3 monster drops to level 2, and its sprite should change to match, so
each level needs to be recognizably different (color is fine; the stand-ins
just get darker).

### Wall pieces

Row 1 of `tiles.png` has 16 wall pieces. Each wall tile uses the piece numbered
by which of its neighbors are also walls: add **1** for a wall to the north,
**2** east, **4** south, **8** west. So piece 0 is a lone pillar; piece 15 is
surrounded by walls; piece 5 (north + south) is the middle of a vertical wall,
and piece 10 (east + west) is the middle of a horizontal wall.

The floor variants are scattered in a fixed pattern to break up repetition.
