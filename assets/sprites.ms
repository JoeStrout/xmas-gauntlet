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
ENEMY_NAMES = ["bug", "gremlin", "gingerbread", "grinch", "nutcracker", "snowgoon", "toysoldier", "mutantgoon", "boomgoon", "spider"]
GENERATOR_NAMES = ["trashPile", "gingerbreadHouse", "grinchCave", "toyChest", "snowPile", "toyFort", "mutantSnowPile", "hazardSnowPile", "spiderNest", "tangledLights"]

// Bulbs on the tangled-lights generator: [x, y] within its 32x32 cell, and
// the color when lit.  The sheet shows them unlit; the game lights them.
LIGHT_BULBS = [[7, 11, [255, 60, 60, 255]], [23, 8, [80, 220, 90, 255]],
  [15, 5, [255, 210, 60, 255]], [26, 18, [80, 150, 255, 255]],
  [11, 21, [255, 140, 40, 255]], [19, 15, [230, 90, 230, 255]]]
ITEM_NAMES = ["food", "treasure", "key", "potion"]

HERO_WALK_FRAMES = 3     // columns 0-2: walk cycle; column 3: attack pose
HERO_ATTACK_COL = 3
ENEMY_WALK_FRAMES = 3    // per monster level; levels 1-3 side by side
SHOT_FRAMES = 4
EFFECT_FRAMES = 4

// Tiles sheet: row 0 holds single tiles (TILE_COLS); row 1 holds 16 wall
// pieces, indexed by which neighbors are also walls:
// 1 = wall to the north, 2 = east, 4 = south, 8 = west.
TILE_COLS = {"floor0":0, "floor1":1, "floor2":2, "floor3":3, "door":4, "exit":5, "breakable":6, "teleporter":7, "web":8}
WALL_ROW = 1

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
sheets.tiles = {"file":"sprites/tiles.png", "cols":16, "rows":2}
sheets.effects = {"file":"sprites/effects.png", "cols":EFFECT_FRAMES, "rows":EFFECT_ROWS.len}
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
