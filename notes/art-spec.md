# Art Spec: Sprite Sheets

All game graphics come from PNG sprite sheets in `assets/sprites/`. The
stand-in sheets there now are drawn by `gfx-work/make_standin_art.ms` (tile
sheets: one script per level theme in `gfx-work/tiles/`); replace any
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
| `bug.png`, `gremlin.png`, `gingerbread.png`, `grinch.png`, `nutcracker.png`, `snowgoon.png`, `toysoldier.png`, `mutantgoon.png` (Mutant Snow Goon: two hatless heads, three arms), `boomgoon.png` (Exploding Snow Goon: very fat, orange safety vest), `spider.png` (Christmas Spider), `jackfrost.png` (Jack Frost: an icy imp who floats, spiky frost for hair; he has no levels, so only the first 3 columns are used, and the game draws him slightly translucent, shimmering) | 432 × 384 (48 px cells) | 8 rows (directions) × 9 columns: 3 walk frames for monster level 1, then 3 for level 2, then 3 for level 3 |
| `generators.png` | 96 × 320 | one row per generator: trash pile, gingerbread house, Grinch cave, toy chest, snow pile, toy fort, mutant snow pile, hazard snow pile (spawns Exploding Snow Goons), spider nest (a silk cocoon with eggs bulging out), tangled lights (a knot of Christmas-light wire plugged into an outlet; draw its bulbs unlit, at the spots listed in `sprites.LIGHT_BULBS`, because the game lights them and makes them blink); columns are levels 1, 2, 3 |
| `items.png` | 160 × 32 | food (cookies & milk), treasure (present), key (candy cane), potion, coal ("It": a lump of coal with glowing embers; the game bobs it and adds a faint glow) |
| `shots.png` | 128 × 192 | rows 0–3: one per hero (Warrior, Valkyrie, Wizard, Elf); row 4: Toy Soldier's musket ball; row 5: Snow Goon's snowball. 4 frames of spin animation each |
| `tiles_THEME.png` (one per level theme: `village`, `candyLane`, `forest`, `snowmen`, `workshop`, `gingerbread`, `iceCaves`, `grinchLair`, `attic`, `express`, `aurora`, `northPole`) | 320 × 128 each | row 0: floor variants 0–3, east-west door, north-south door, exit, teleporter pad, spiderweb (transparent between its threads: it's drawn over the floor, under the players and monsters, at 1.25× size so it spills a little past its tile, and fades as it's torn), trap plate (drawn over the floor, so transparent around the plate; noticeable but not loud; a theme script that leaves this cell empty gets the standard translucent plate from `tilekit.standardTrap`); row 1: 5 wall pieces; row 2: 5 breakable-wall pieces; row 3: floor shadows, columns 1–7 (see below) |
| `mistletoe.png` | 48 × 48 | one cell: a sprig of mistletoe (pale green paddle-shaped leaves, white berries) hanging from a red bow. The game hangs it from the middle of the cell's top edge, 4 px below the top of its map tile, so it dangles about 12 px into the tile below; it sways a little, and is drawn over the players and monsters |
| `effects.png` | 128 × 128 | row 0: "poof" (hit/death), 4 frames; row 1: magic sparkle, 4 frames; row 2: snow burst (teleporter departure; played backward for an arrival, and drawn at 1.75× scale), 4 frames; row 3: explosion (an Exploding Snow Goon; drawn scaled up to the blast size, 3.5×), 4 frames |

### Monster levels

As in Gauntlet, monsters and generators come in levels 1–3. A wounded
level-3 monster drops to level 2, and its sprite should change to match, so
each level needs to be recognizably different (color is fine; the stand-ins
just get darker).

### Walls, shadows and doors

The map is drawn with a slight 3-D look, as in Gauntlet: we see it from a
little south of straight overhead, and the light comes from the lower left.

- **Walls** show their top, their front (south) face where the tile below
  isn't a wall (the bottom 8 pixels of the tile), and a sliver (3 pixels) of
  each side where the tile beside them isn't a wall: the left side lit, the
  right side in shade. Everything stays inside the wall's own tile.
- **Wall pieces.** The game builds each wall tile out of four 16 × 16
  quarters. Each quarter is taken from one of five pieces, according to its two
  neighbors on that side and the diagonal between them. So draw each piece as
  a whole tile in this situation:
  0. a lone pillar (no walls around it)
  1. the middle of a north-south wall (walls north and south only)
  2. the middle of an east-west wall (walls east and west only)
  3. walls on all four sides but not on the diagonals: four inside corners,
     each with a little bit of front face at the bottom corners, where the
     neighbors' faces meet
  4. walls all around (just the top)

  The quarters of different pieces get mixed, so the top surface must be
  identical in all five pieces, and each face must stay within its quarter's
  own situation (for example, the front face in the bottom quarters depends
  only on the tile to the south).
- **Shadows** fall up and to the right, 8 pixels, with the ends cut at 45°.
  Row 3 holds them as translucent black, one per combination of walls to the
  west (1), southwest (2) and south (4) of a floor tile; the column is the sum,
  and column 0 is left empty. They're drawn over every tile that isn't a wall.
- **Doors** fill their tile for movement, but are drawn as a thin slab across
  the middle of the tile, over the floor (keep the rest of the cell
  transparent). An east-west door shows its top and front face; a north-south
  door shows its top and a sliver of its left side. Each casts its own small
  shadow up and to the right. The game picks east-west if the door has a wall
  or another door to the east or west.

The floor variants are scattered in a fixed pattern to break up repetition.
