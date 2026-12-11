// workshop.ms: tile set for the "workshop" theme (Santa's Workshop): a dark,
// varnished basket-weave parquet floor; workshop walls with green-painted
// board tops, a brass rail along their north edge, and a red wainscot front
// trimmed in gold; stacked pine toy crates (slatted, nailed, cracked) as
// breakable walls; heavy oak doors with iron straps and brass studs; a
// trapdoor with a ladder down as the exit; and a brass gear-shaped machine
// pad with a glowing core and colored lamps as the teleporter.
//
// Run from the project folder:  ./raylib-miniscript gfx-work/tiles/workshop.ms

env.MS_IMPORT_PATH = env.MS_IMPORT_PATH + ":" + file.child(file.curdir, "gfx-work") + ":" + file.child(file.curdir, "assets")
import "util"
import "sprites"
import "tilekit"
tk = tilekit

// palette
oakFloor = [78, 50, 36, 255]
seam = [56, 35, 27, 255]
paint = [36, 92, 58, 255]       // green wall boards
groove = [20, 54, 36, 255]
red = [156, 34, 38, 255]
gold = [232, 186, 64, 255]
goldDark = [150, 108, 34, 255]
pine = [190, 142, 84, 255]
pineDark = [118, 80, 42, 255]
crateGap = [52, 32, 22, 255]
nail = [70, 70, 80, 255]
oak = [150, 88, 42, 255]
iron = [48, 46, 54, 255]
shadowCol = [8, 4, 12, 120]

tk.begin "workshop"

//----------------------------------------------------------------------
// Floor: basket-weave parquet in 16 px blocks of four 4 px slats, the
// blocks alternating horizontal and vertical.  Slat tones and grain are
// the same in every variant (every slat touches a tile edge); the variants
// differ only in a few small interior touches.

floorColor = function(x, y)
	bx = floor(x / 16)
	by = floor(y / 16)
	horiz = (bx + by) % 2 == 0
	if horiz then
		along = x % 16
		k = floor((y % 16) / 4)
		across = y % 4
	else
		along = y % 16
		k = floor((x % 16) / 4)
		across = x % 4
	end if
	if across == 3 or along == 15 then return seam
	f = 0.9 + 0.16 * tk.hash(bx * 7 + k, by, 2)
	c = tk.shade(oakFloor, f)
	// grain: a few darker streaks along the slat
	if tk.hash(along + bx * 31 + by * 17, k + across * 5, 9) < 0.06 then c = tk.shade(c, 0.88)
	if across == 0 and along > 0 and along < 14 and tk.hash(along, k, bx + by * 3) < 0.25 then c = tk.shade(c, 1.07)
	return c
end function

for v in range(0, 3)
	tk.cell v, 0
	tk.fillWith @floorColor
end for
// variant touches, small and inside the tile
tk.cell 1, 0      // a wood knot
tk.rect 21, 6, 3, 2, tk.shade(oakFloor, 0.72)
tk.pixel 22, 6, tk.shade(oakFloor, 0.6)
tk.cell 2, 0      // two nail heads
tk.pixel 6, 20, tk.shade(nail, 1.2)
tk.pixel 6, 25, tk.shade(nail, 1.2)
tk.cell 3, 0      // a curl of sawdust
tk.pixel 24, 22, [150, 110, 70, 255]
tk.pixel 25, 21, [150, 110, 70, 255]
tk.pixel 26, 22, [130, 94, 60, 255]
tk.pixel 9, 9, [130, 94, 60, 255]

//----------------------------------------------------------------------
// Walls: tops of green-painted boards running north-south, with nails;
// a brass rail where open to the north; front face a red wainscot with
// raised panels under a gold trim strip.

wall = new tk.SimpleMaterial
wall.base = paint
wall.drawTop = function
	for x in range(0, 31)
		bx = x % 8
		f = 1.0
		if bx == 7 then
			c = groove
		else
			f = 0.94 + 0.1 * tk.hash(floor(x / 8), 0, 4)
			if bx == 0 then f *= 1.15     // lit edge of the board
			c = tk.shade(paint, f)
		end if
		tk.rect x, 0, 1, 32, c
	end for
	// board ends (butt joints), staggered, and nail heads
	for b in range(0, 3)
		y = (b * 11 + 5) % 32
		tk.rect b * 8, y, 7, 1, groove
		tk.pixel b * 8 + 1, (y + 2) % 32, tk.shade(nail, 1.3)
		tk.pixel b * 8 + 5, (y + 2) % 32, tk.shade(nail, 1.3)
		tk.pixel b * 8 + 1, (y + 30) % 32, tk.shade(nail, 1.3)
		tk.pixel b * 8 + 5, (y + 30) % 32, tk.shade(nail, 1.3)
	end for
end function
wall.face = function(x, y)
	if y == 0 then return [255, 226, 120, 255]
	if y == 1 then return gold
	if y == 2 then return goldDark
	if y == 7 then return tk.shade(red, 0.45)
	px = x % 16
	// raised panels, 16 px wide
	if px == 0 then return tk.shade(red, 0.5)
	if y == 3 or px == 1 then return tk.shade(red, 0.55)
	if y == 6 or px == 15 then return tk.shade(red, 0.9)
	if px == 2 or y == 4 then return tk.shade(red, 0.62)
	return tk.shade(red, 0.75)
end function
wall.leftSide = function(x, y)
	if x == 0 then return tk.shade(paint, 1.1)
	return tk.shade(paint, 0.85)
end function
wall.rightSide = function(x, y)
	if x == 0 then return tk.shade(groove, 0.7)
	return tk.shade(paint, 0.45)
end function
wall.drawCap = function
	tk.rect 0, 0, 32, 1, [255, 226, 120, 255]
	tk.rect 0, 1, 32, 1, gold
	tk.rect 0, 2, 32, 1, goldDark
	for x in [4, 12, 20, 28]
		tk.pixel x, 1, [255, 246, 200, 255]
	end for
end function
tk.wallPieces tk.WALL_ROW, wall

//----------------------------------------------------------------------
// Breakable walls: stacked toy crates of pale pine, 16 px each, slatted
// with dark gaps, nailed at the corners, some cracked, a few stencilled
// with a colored star.

crateTone = function(cx, cy)
	return tk.shade(pine, 0.88 + 0.2 * tk.hash(cx, cy, 21))
end function

crates = new tk.SimpleMaterial
crates.drawTop = function
	tk.rect 0, 0, 32, 32, crateGap
	for cy in range(0, 1)
		for cx in range(0, 1)
			x0 = cx * 16
			y0 = cy * 16
			c = crateTone(cx, cy)
			// frame
			tk.rect x0 + 1, y0 + 1, 14, 14, tk.shade(c, 0.8)
			// three slats with gaps
			for s in range(0, 2)
				tk.rect x0 + 2, y0 + 2 + s * 4, 12, 3, c
				tk.rect x0 + 2, y0 + 2 + s * 4, 12, 1, tk.shade(c, 0.88)
				tk.rect x0 + 2, y0 + 4 + s * 4, 12, 1, tk.shade(c, 1.12)
			end for
			tk.rect x0 + 2, y0 + 14, 12, 1, tk.shade(c, 1.12)
			// corner posts with nails
			for p in [[1, 1], [13, 1], [1, 13], [13, 13]]
				tk.rect x0 + p[0], y0 + p[1], 2, 2, tk.shade(c, 0.7)
				tk.pixel x0 + p[0] + 1, y0 + p[1], nail
			end for
		end for
	end for
	// cracks
	tk.line 4, 3, 8, 7, crateGap
	tk.pixel 9, 8, crateGap
	tk.line 26, 19, 23, 24, crateGap
	tk.pixel 22, 25, crateGap
	// stencilled stars on two crates
	for p in [[24, 9, [210, 40, 44, 255]], [8, 23, [40, 110, 200, 255]]]
		tk.rect p[0] - 1, p[1] - 1, 3, 3, p[2]
		tk.pixel p[0], p[1] - 2, p[2]
		tk.pixel p[0], p[1] + 2, p[2]
		tk.pixel p[0] - 2, p[1], p[2]
		tk.pixel p[0] + 2, p[1], p[2]
	end for
end function
crates.face = function(x, y)
	px = x % 16
	c = crateTone(floor(x / 16) % 2, 1)
	if px == 0 or px == 15 then return crateGap
	if y == 0 then return tk.shade(c, 1.15)
	if px == 1 or px == 14 then return tk.shade(c, 0.6)
	if y == 3 or y == 7 then return tk.shade(crateGap, 1.2)
	if (px + y) % 9 == 0 then return tk.shade(c, 0.55)   // diagonal brace hint
	return tk.shade(c, 0.72)
end function
crates.leftSide = function(x, y)
	if y % 16 == 0 or y % 16 == 15 then return crateGap
	return tk.shade(pine, 0.85)
end function
crates.rightSide = function(x, y)
	if y % 16 == 0 or y % 16 == 15 then return crateGap
	return tk.shade(pine, 0.45)
end function
crates.drawCap = function
end function
tk.wallPieces tk.BREAKABLE_ROW, crates

tk.shadows shadowCol

//----------------------------------------------------------------------
// Doors: heavy oak planks with black iron straps and brass studs.

tk.cell tk.TILE_COLS.doorH, 0
tk.clearCell
tk.rect 0, 7, 32, 4, shadowCol
tk.rect 0, 11, 32, 7, tk.shade(oak, 1.15)
tk.rect 0, 11, 32, 1, tk.shade(oak, 1.5)
for x in [7, 15, 23, 31]
	tk.rect x, 12, 1, 6, tk.shade(oak, 0.75)    // plank joints
end for
tk.rect 0, 14, 32, 2, iron                      // iron strap
tk.rect 0, 14, 32, 1, tk.shade(iron, 1.6)
tk.rect 0, 18, 32, 4, tk.shade(oak, 0.75)
tk.rect 0, 18, 32, 1, tk.shade(oak, 0.95)
for x in [3, 11, 19, 27]
	tk.rect x, 19, 2, 2, gold
	tk.pixel x, 19, [255, 245, 190, 255]
	tk.pixel x + 1, 14, gold                    // rivets on the strap
end for

tk.cell tk.TILE_COLS.doorV, 0
tk.clearCell
tk.rect 19, 0, 4, 32, shadowCol
tk.rect 12, 0, 2, 32, tk.shade(oak, 0.95)
tk.rect 14, 0, 5, 32, tk.shade(oak, 1.15)
tk.rect 14, 0, 1, 32, tk.shade(oak, 1.5)
for y in [7, 15, 23, 31]
	tk.rect 14, y, 5, 1, tk.shade(oak, 0.75)
end for
tk.rect 16, 0, 2, 32, iron
tk.rect 16, 0, 1, 32, tk.shade(iron, 1.6)
for y in [3, 11, 19, 27]
	tk.rect 12, y, 2, 2, gold
	tk.pixel 12, y, [255, 245, 190, 255]
	tk.pixel 16, y + 1, gold
end for

//----------------------------------------------------------------------
// Exit: an open trapdoor in the parquet, a ladder going down into warm
// light, the lid swung open to the north.

tk.cell tk.TILE_COLS.exit, 0
tk.fillWith @floorColor
// the hole: dark at the top (far end), lamplight glowing at the bottom
tk.rect 4, 6, 24, 23, [12, 8, 10, 255]
glowCols = [[12, 8, 10, 255], [30, 18, 16, 255], [60, 36, 22, 255], [100, 64, 30, 255], [150, 100, 44, 255], [200, 146, 64, 255]]
for i in range(0, 5)
	tk.rect 5, 7 + i * 3 + 3, 22, 3, glowCols[i]
end for
// brass frame
tk.rect 3, 5, 26, 1, goldDark
tk.rect 3, 5, 1, 25, gold
tk.rect 28, 5, 1, 25, goldDark
tk.rect 3, 29, 26, 1, [255, 226, 120, 255]
// ladder: rails and rungs, nearer rungs brighter
tk.rect 10, 7, 2, 22, pineDark
tk.rect 20, 7, 2, 22, pineDark
for i in range(0, 4)
	y = 9 + i * 4
	tk.rect 10, y, 12, 2, tk.shade(pine, 0.5 + i * 0.15)
end for
tk.rect 10, 7, 1, 22, tk.shade(pine, 0.8)
tk.rect 20, 7, 1, 22, tk.shade(pine, 0.8)
// open lid leaning back along the top edge
tk.rect 4, 1, 24, 4, tk.shade(oak, 1.1)
tk.rect 4, 1, 24, 1, tk.shade(oak, 1.4)
tk.rect 4, 3, 24, 1, iron
tk.pixel 15, 3, gold
tk.pixel 16, 3, gold

//----------------------------------------------------------------------
// Teleporter: a brass gear-shaped machine pad set in the floor, with a
// glowing blue core and red/green/yellow lamps around it.

tk.cell tk.TILE_COLS.teleporter, 0
tk.fillWith @floorColor
for k in range(0, 9)   // gear teeth
	a = k * pi / 5
	tk.circle 16 + cos(a) * 13, 16 + sin(a) * 13, 2, goldDark
	tk.circle 16 + cos(a) * 12.5, 16 + sin(a) * 12.5, 1, gold
end for
tk.circle 16, 16, 12, goldDark
tk.circle 16, 16, 11, gold
tk.circle 15, 17, 10, tk.mix(gold, [255, 240, 180, 255], 0.3)   // lit lower left
tk.circle 16, 16, 9, [70, 50, 40, 255]
tk.circle 16, 16, 8, [40, 80, 170, 255]
tk.circle 16, 16, 6, [90, 170, 240, 255]
tk.circle 16, 16, 3, [190, 235, 255, 255]
tk.circle 16, 16, 1, [255, 255, 255, 255]
lamps = [[255, 60, 60, 255], [80, 230, 90, 255], [255, 220, 60, 255], [255, 60, 60, 255], [80, 230, 90, 255], [255, 220, 60, 255]]
for k in range(0, 5)
	a = k * pi / 3 + pi / 6
	x = round(16 + cos(a) * 10.5)
	y = round(16 + sin(a) * 10.5)
	tk.rect x - 1, y - 1, 2, 2, lamps[k]
	tk.pixel x - 1, y - 1, [255, 255, 230, 255]
end for

tk.standardWeb

tk.save
exit
