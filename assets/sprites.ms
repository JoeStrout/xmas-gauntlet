// sprites.ms: sprite sheet layout, loading, and drawing.
//
// This module is the single source of truth for how sprite sheets are laid
// out; both the game and gfx-work/make_standin_art.ms use it.  See
// notes/art-spec.md for the same information written for artists.
//
// Map tiles, items, generators, shots, and effects use 32x32 cells (one map
// tile).  Characters (heroes and monsters) use 48x48 cells: they are drawn
// bigger than the grid they move on, so crowds overlap a bit, as in Gauntlet.
// Sheets that have a facing direction use one row per direction, in the
// order of DIR_NAMES.

CELL = 32
CHAR_CELL = 48
CHAR_FOOT_OFFSET = 7   // characters are drawn this far above their position

DIR_NAMES = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
dirVectors = [[0, -1], [0.7071, -0.7071], [1, 0], [0.7071, 0.7071],
              [0, 1], [-0.7071, 0.7071], [-1, 0], [-0.7071, -0.7071]]

// Direction index (0-7, as above) closest to the vector (dx, dy).
dirIndex = function(dx, dy)
	if dx == 0 and dy == 0 then return 4
	return (round(atan(dy, dx) / (pi / 4)) + 10) % 8
end function

HERO_NAMES = ["warrior", "valkyrie", "wizard", "elf"]
ENEMY_NAMES = ["bug", "gremlin", "gingerbread", "grinch", "nutcracker", "snowgoon", "toysoldier", "mutantgoon", "boomgoon", "spider", "jackfrost"]
GENERATOR_NAMES = ["trashPile", "gingerbreadHouse", "grinchCave", "toyChest", "snowPile", "toyFort", "mutantSnowPile", "hazardSnowPile", "spiderNest", "tangledLights"]

// Bulbs on the tangled-lights generator: [x, y] within its 32x32 cell, and
// the color when lit.  The sheet shows them unlit; the game lights them.
LIGHT_BULBS = [[7, 11, [255, 60, 60, 255]], [23, 8, [80, 220, 90, 255]],
  [15, 5, [255, 210, 60, 255]], [26, 18, [80, 150, 255, 255]],
  [11, 21, [255, 140, 40, 255]], [19, 15, [230, 90, 230, 255]]]
ITEM_NAMES = ["food", "treasure", "key", "potion", "coal"]

HERO_WALK_FRAMES = 3     // columns 0-2: walk cycle; column 3: attack pose
HERO_ATTACK_COL = 3
ENEMY_WALK_FRAMES = 3    // per monster level; levels 1-3 side by side
SHOT_FRAMES = 4
EFFECT_FRAMES = 4

// Tile sheets: each level theme has its own, sprites/tiles_<theme>.png, all
// with the same layout.  Theme names are used in level files (";theme:").
THEME_NAMES = ["village", "candyLane", "forest", "snowmen", "workshop", "gingerbread",
  "iceCaves", "grinchLair", "attic", "express", "aurora", "northPole"]
DEFAULT_THEME = "village"

// Row 0 holds single tiles (TILE_COLS).  Doors and the trap plate are
// drawn over the floor, so they're transparent around the door or plate.
TILE_COLS = {"floor0":0, "floor1":1, "floor2":2, "floor3":3, "doorH":4, "doorV":5, "exit":6, "teleporter":7, "web":8, "trap":9}

// Rows 1 (walls) and 2 (breakable walls) hold 5 wall pieces each.
// The game builds every wall tile out of quarters (16x16): each quarter
// comes from the piece that matches its two neighbors on that side and the
// diagonal between them.  So each piece only has to look right as a whole
// tile in its own situation:
//   0 = lone pillar (no wall neighbors)
//   1 = middle of a north-south wall
//   2 = middle of an east-west wall
//   3 = walls on all four sides, but none on the diagonals (inside corners)
//   4 = walls all around
WALL_ROW = 1
BREAKABLE_ROW = 2
WALL_PIECES = 5

// Row 3: shadows that walls cast on the floor (the light comes from the lower
// left, so shadows fall up and to the right).  Drawn over any non-wall tile;
// the column is a mask of which neighbors are walls:
// 1 = west, 2 = southwest, 4 = south.  Column 0 is never drawn.
SHADOW_ROW = 3

EFFECT_ROWS = {"poof":0, "magic":1, "snow":2, "boom":3}

// Shots sheet: rows 0-3 are the heroes' shots (HERO_NAMES order); monsters'
// missiles follow.
ENEMY_SHOT_ROWS = {"musketBall":4, "snowball":5}

// Each sheet: file (relative to the assets folder), columns, rows, and
// cell size in pixels.
sheets = {}
for name in HERO_NAMES
	sheets[name] = {"file":"sprites/" + name + ".png", "cols":4, "rows":8, "cell":CHAR_CELL}
end for
for name in ENEMY_NAMES
	sheets[name] = {"file":"sprites/" + name + ".png", "cols":ENEMY_WALK_FRAMES * 3, "rows":8, "cell":CHAR_CELL}
end for
// generators: one row per generator type, one column per level (1-3)
sheets.generators = {"file":"sprites/generators.png", "cols":3, "rows":GENERATOR_NAMES.len}
// items: one cell each, in ITEM_NAMES order
sheets.items = {"file":"sprites/items.png", "cols":ITEM_NAMES.len, "rows":1}
// shots: one row per hero (HERO_NAMES order), SHOT_FRAMES of spin animation
sheets.shots = {"file":"sprites/shots.png", "cols":SHOT_FRAMES, "rows":HERO_NAMES.len + ENEMY_SHOT_ROWS.len}
for theme in THEME_NAMES
	sheets["tiles_" + theme] = {"file":"sprites/tiles_" + theme + ".png", "cols":10, "rows":4}
end for
sheets.effects = {"file":"sprites/effects.png", "cols":EFFECT_FRAMES, "rows":EFFECT_ROWS.len}
// mistletoe: one 48x48 cell, hanging from a ribbon at the top center
sheets.mistletoe = {"file":"sprites/mistletoe.png", "cols":1, "rows":1, "cell":CHAR_CELL}
for sh in sheets.values
	if not sh.hasIndex("cell") then sh.cell = CELL
end for

//----------------------------------------------------------------------
// Loading and drawing (game only)

textures = {}

loadAll = function(assetsDir)
	for name in sheets.indexes
		path = file.child(assetsDir, sheets[name].file)
		tex = raylib.LoadTexture(path)
		if tex == null then
			print "Missing sprite sheet: " + path + " (run gfx-work/make_standin_art.ms)"
		end if
		textures[name] = tex
	end for
end function

// Name of the tile sheet to use for a theme (the default theme's sheet if
// that one is missing).
tileSheet = function(theme)
	name = "tiles_" + theme
	if textures.hasIndex(name) and textures[name] != null then return name
	return "tiles_" + DEFAULT_THEME
end function

// Draw one cell, centered on (x, y).
draw = function(sheet, col, row, x, y, tint=null)
	tex = textures[sheet]
	if tex == null then return
	if tint == null then tint = raylib.WHITE
	c = sheets[sheet].cell
	raylib.DrawTextureRec tex, [col * c, row * c, c, c],
	  [round(x) - c / 2, round(y) - c / 2], tint
end function

// Draw one cell with its top-left corner at (x, y).
drawAt = function(sheet, col, row, x, y, tint=null)
	tex = textures[sheet]
	if tex == null then return
	if tint == null then tint = raylib.WHITE
	c = sheets[sheet].cell
	raylib.DrawTextureRec tex, [col * c, row * c, c, c], [x, y], tint
end function

// Draw one quarter of a cell: qx, qy (0 or 1) pick which quarter, and
// (x, y) is the top-left corner of the whole cell.
drawQuarter = function(sheet, col, row, qx, qy, x, y, tint=null)
	tex = textures[sheet]
	if tex == null then return
	if tint == null then tint = raylib.WHITE
	c = sheets[sheet].cell
	h = c / 2
	raylib.DrawTextureRec tex, [col * c + qx * h, row * c + qy * h, h, h],
	  [x + qx * h, y + qy * h], tint
end function

// Draw one cell centered at (x, y), scaled (used by the HUD).
drawScaled = function(sheet, col, row, x, y, scale, tint=null)
	tex = textures[sheet]
	if tex == null then return
	if tint == null then tint = raylib.WHITE
	c = sheets[sheet].cell
	size = c * scale
	raylib.DrawTexturePro tex, [col * c, row * c, c, c],
	  [x - size / 2, y - size / 2, size, size], [0, 0], 0, tint
end function

// Draw one cell centered at (x, y), scaled and rotated (degrees) about its center.
drawRotated = function(sheet, col, row, x, y, scale, degrees, tint=null)
	tex = textures[sheet]
	if tex == null then return
	if tint == null then tint = raylib.WHITE
	c = sheets[sheet].cell
	size = c * scale
	raylib.DrawTexturePro tex, [col * c, row * c, c, c],
	  [x, y, size, size], [size / 2, size / 2], degrees, tint
end function

// Draw one cell hanging from (x, y), the middle of its top edge, swung
// (degrees) about that point.
drawHanging = function(sheet, col, row, x, y, degrees=0, tint=null)
	tex = textures[sheet]
	if tex == null then return
	if tint == null then tint = raylib.WHITE
	c = sheets[sheet].cell
	raylib.DrawTexturePro tex, [col * c, row * c, c, c],
	  [x, y, c, c], [c / 2, 0], degrees, tint
end function
