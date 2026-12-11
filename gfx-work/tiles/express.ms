// express.ms: tile set for the "express" theme (The Christmas Express): a
// night-time railway platform of dark oak planks, walls that are the sides
// of ornate train carriages (deep green lacquer with riveted panels, gold
// pinstripes, a brass roof rail, and a row of warm lit windows along the
// front face), stacked luggage as breakable walls, red sliding carriage
// doors with brass handles, a station stairway as the exit, and a railway
// turntable as the teleporter pad.
//
// Run from the project folder:  ./raylib-miniscript gfx-work/tiles/express.ms

env.MS_IMPORT_PATH = env.MS_IMPORT_PATH + ":" + file.child(file.curdir, "gfx-work") + ":" + file.child(file.curdir, "assets")
import "util"
import "sprites"
import "tilekit"
tk = tilekit

// palette
plank = [58, 48, 46, 255]
plankGap = [26, 21, 24, 255]
nail = [92, 86, 90, 255]
green = [26, 92, 58, 255]
greenDark = [12, 46, 30, 255]
gold = [222, 176, 62, 255]
goldDark = [150, 108, 34, 255]
goldLight = [255, 232, 150, 255]
glass = [255, 206, 110, 255]
glassHi = [255, 240, 190, 255]
red = [152, 30, 38, 255]
steel = [150, 156, 170, 255]
shadowCol = [5, 5, 20, 120]

tk.begin "express"

//----------------------------------------------------------------------
// Floor: platform planks running east-west, 8 px wide, butt joints
// staggered row to row.  Plank layout and shading are the same in all four
// variants; only small touches inside the tile differ.

joints = [11, 27, 3, 19]   // one butt joint per plank row: planks are 32 px long

floorColor = function(x, y)
	r = floor(y / 8)
	ly = y % 8
	if ly == 7 then return plankGap
	j = joints[r]
	if x == j then return plankGap
	f = 0.94 + 0.1 * tk.hash(r, 0, 7)
	// grain: faint streaks along the plank
	g = tk.hash(floor((x + 32 - j) % 32 / 6), y, 3)
	if g > 0.82 then f *= 0.92
	if g < 0.1 then f *= 1.06
	if ly == 6 then f *= 1.12        // lit lower edge
	if ly == 0 then f *= 0.85        // shaded upper edge
	c = tk.shade(plank, f)
	// nails beside each joint
	if (ly == 2 or ly == 4) and (x == (j + 2) % 32 or x == (j + 30) % 32) then c = nail
	return c
end function

for v in range(0, 3)
	tk.cell v, 0
	tk.fillWith @floorColor
end for
tk.cell 1, 0      // a knot in the wood
tk.rect 23, 11, 3, 2, tk.shade(plank, 0.7)
tk.pixel 24, 11, tk.shade(plank, 1.25)
tk.cell 2, 0      // a faint oil stain
tk.rect 10, 17, 6, 3, tk.shade(plank, 0.8)
tk.rect 11, 20, 4, 1, tk.shade(plank, 0.85)
tk.cell 3, 0      // scuffed paint flecks
tk.pixel 7, 26, tk.shade(plank, 1.4)
tk.pixel 20, 3, tk.shade(plank, 1.35)
tk.pixel 27, 19, tk.shade(plank, 1.3)

//----------------------------------------------------------------------
// Walls: carriage sides.  The top is lacquered green panels, 16 px square,
// each with an inset gold pinstripe and brass rivets; the front face is
// the carriage side with a row of lit windows; a brass rail runs along
// the north edge.

carriage = new tk.SimpleMaterial
carriage.base = green
carriage.drawTop = function
	tk.fillWith function(x, y)
		px = x % 16
		py = y % 16
		if px == 0 or py == 0 then return greenDark           // panel seam
		if px == 1 or py == 15 then return tk.shade(green, 1.22) // lit lower-left bevel
		if px == 15 or py == 1 then return tk.shade(green, 0.72)
		if (px == 3 or px == 13) and (py == 3 or py == 13) then return tk.shade(gold, 0.85)  // rivets
		if ((px == 5 or px == 11) and py >= 5 and py <= 11) or ((py == 5 or py == 11) and px >= 5 and px <= 11) then
			if px == 5 or py == 11 then return tk.shade(gold, 0.85)
			return tk.shade(goldDark, 0.8)
		end if
		f = 1 + 0.05 * ((x + y) % 7 == 0)
		return tk.shade(green, f)
	end function
end function
carriage.face = function(x, y)
	sx = x % 16
	if y == 0 then return tk.shade(green, 1.4)
	if y == 1 then return gold
	if y == 6 then return goldDark
	if y == 7 then return greenDark
	// windows, rows 2-5
	if sx >= 4 and sx <= 11 then
		if sx == 4 or sx == 11 then return tk.shade(gold, 0.75)   // frame
		if y == 2 then return glassHi
		if sx == 7 or sx == 8 then return tk.shade(glass, 0.8)    // mullion
		return glass
	end if
	if sx == 0 then return greenDark
	return tk.shade(green, 0.7)
end function
carriage.leftSide = function(x, y)
	if x == 1 then return tk.shade(gold, 0.85)
	if y % 16 == 0 then return greenDark
	return tk.shade(green, 0.95)
end function
carriage.rightSide = function(x, y)
	if x == 1 then return goldDark
	if y % 16 == 0 then return [6, 22, 14, 255]
	return tk.shade(green, 0.45)
end function
carriage.drawCap = function
	for h in [0, 16]
		tk.rect h, 0, 16, 1, goldDark
		tk.rect h, 1, 16, 1, goldLight
		tk.rect h, 2, 16, 1, gold
		tk.rect h, 3, 16, 1, tk.shade(goldDark, 0.6)
		tk.rect h + 3, 3, 2, 1, gold     // rail posts
		tk.rect h + 11, 3, 2, 1, gold
	end for
end function
tk.wallPieces tk.WALL_ROW, carriage

//----------------------------------------------------------------------
// Breakable walls: stacked luggage.  Suitcases 16 x 8, in a running bond,
// in assorted leathers, with straps and brass clasps; the face shows their
// ends with handles.

cases = [[176, 128, 74, 255], [118, 70, 42, 255], [130, 44, 40, 255], [196, 176, 130, 255], [150, 100, 58, 255], [96, 62, 46, 255]]
caseColor = function(k, row)
	return cases[floor(tk.hash(k, row, 21) * cases.len)]
end function

luggage = new tk.SimpleMaterial
luggage.drawTop = function
	tk.rect 0, 0, 32, 32, [22, 16, 14, 255]
	for row in range(0, 3)
		y = row * 8
		off = (row % 2) * 8
		for k in range(0, 1)
			x0 = off + k * 16
			c = caseColor(k, row)
			for xx in range(x0 + 1, x0 + 15)
				px = xx % 32
				lx = xx - x0
				tk.rect px, y + 1, 1, 6, c
				tk.pixel px, y + 6, tk.shade(c, 1.2)    // lit lower edge
				tk.pixel px, y + 1, tk.shade(c, 0.75)
				if lx == 4 or lx == 11 then tk.rect px, y + 1, 1, 6, tk.shade(c, 0.6)   // straps
			end for
			tk.pixel (x0 + 1) % 32, y + 3, tk.shade(c, 1.15)
			// clasp
			tk.rect (x0 + 7) % 32, y + 1, 2, 1, gold
			tk.pixel (x0 + 7) % 32, y + 2, goldDark
		end for
	end for
	// a split seam and a scuff, to look worn and breakable
	tk.line 20, 9, 23, 12, [30, 20, 16, 255]
	tk.line 3, 26, 6, 28, [30, 20, 16, 255]
end function
luggage.face = function(x, y)
	sx = x % 16
	c = caseColor(floor(x / 16), 9)
	if sx == 0 or y == 7 then return [22, 16, 14, 255]
	if y == 0 then return tk.shade(c, 1.15)
	if y == 2 and sx >= 6 and sx <= 9 then return gold      // handle
	if y == 3 and (sx == 6 or sx == 9) then return goldDark
	if sx == 3 or sx == 12 then return tk.shade(c, 0.45)    // straps
	if y == 1 then return tk.shade(c, 0.85)
	return tk.shade(c, 0.65)
end function
luggage.leftSide = function(x, y)
	if y % 8 == 0 then return [22, 16, 14, 255]
	return tk.shade(caseColor(0, floor(y / 8)), 0.9)
end function
luggage.rightSide = function(x, y)
	if y % 8 == 0 then return [14, 10, 10, 255]
	return tk.shade(caseColor(1, floor(y / 8)), 0.45)
end function
luggage.drawCap = function
end function
tk.wallPieces tk.BREAKABLE_ROW, luggage

tk.shadows shadowCol

//----------------------------------------------------------------------
// Doors: red sliding carriage doors with gold trim and brass handles.

tk.cell tk.TILE_COLS.doorH, 0
tk.clearCell
tk.rect 0, 7, 32, 4, shadowCol
tk.rect 0, 11, 32, 7, tk.shade(red, 1.1)
tk.rect 0, 11, 32, 1, tk.shade(red, 1.5)
tk.rect 0, 13, 32, 1, gold
tk.rect 0, 16, 32, 1, goldDark
for x in [0, 16]
	tk.rect x, 12, 1, 6, tk.shade(red, 0.6)   // door panel seams
end for
tk.rect 0, 18, 32, 4, tk.shade(red, 0.72)
tk.rect 0, 18, 32, 1, tk.shade(red, 0.9)
for x in [6, 22]
	tk.rect x, 19, 4, 2, gold      // brass handles
	tk.pixel x, 19, goldLight
end for
tk.pixel 14, 20, [20, 10, 10, 255]    // keyholes
tk.pixel 30, 20, [20, 10, 10, 255]

tk.cell tk.TILE_COLS.doorV, 0
tk.clearCell
tk.rect 19, 0, 4, 32, shadowCol
tk.rect 12, 0, 2, 32, tk.shade(red, 0.8)
tk.rect 14, 0, 5, 32, tk.shade(red, 1.1)
tk.rect 14, 0, 1, 32, tk.shade(red, 1.5)
tk.rect 15, 0, 1, 32, gold
tk.rect 18, 0, 1, 32, goldDark
for y in [0, 16]
	tk.rect 14, y, 5, 1, tk.shade(red, 0.6)
end for
for y in [6, 22]
	tk.rect 12, y, 2, 4, gold
	tk.pixel 12, y, goldLight
end for

//----------------------------------------------------------------------
// Exit: a station stairway down, with brass handrails, a yellow safety
// edge, and warm light from below.

tk.cell tk.TILE_COLS.exit, 0
tk.fillWith @floorColor
frame = [96, 98, 112, 255]
tk.rect 1, 1, 30, 30, tk.shade(frame, 0.6)
tk.rect 2, 2, 28, 28, frame
tk.rect 2, 2, 1, 28, tk.shade(frame, 1.2)
stepCols = [[14, 12, 20, 255], [36, 28, 34, 255], [66, 48, 44, 255], [104, 76, 54, 255], [150, 110, 66, 255], [200, 156, 84, 255]]
for i in range(0, 5)
	y = 4 + i * 4
	c = stepCols[i]
	tk.rect 6, y, 20, 4, c
	if i > 0 then tk.rect 6, y, 20, 1, tk.shade(c, 1.3)
end for
// handrails
tk.rect 4, 4, 2, 24, goldDark
tk.rect 4, 4, 1, 24, gold
tk.rect 26, 4, 2, 24, goldDark
tk.rect 26, 4, 1, 24, gold
// yellow-and-black safety edge at the top of the stairs (nearest us)
for x in range(2, 29)
	if floor(x / 2) % 2 == 0 then c = [240, 200, 40, 255] else c = [30, 26, 20, 255]
	tk.rect x, 28, 1, 2, c
end for
// arrow down the stairs
tk.tri [12, 18], [20, 18], [16, 11], [255, 236, 160, 255]
tk.rect 15, 18, 2, 6, [255, 236, 160, 255]

//----------------------------------------------------------------------
// Teleporter: a railway turntable: a round pit with a circular rail, a
// bridge with a short length of track, and a magic glow at the pivot.

tk.cell tk.TILE_COLS.teleporter, 0
tk.fillWith @floorColor
tk.circle 16, 16, 15, [18, 16, 26, 255]
tk.circle 16, 16, 14, [40, 46, 70, 255]
tk.ring 16, 16, 13, steel
tk.ring 16, 16, 12, [90, 160, 230, 255]
tk.circle 16, 16, 11, [30, 34, 56, 255]
// bridge deck with ties
tk.rect 3, 11, 26, 10, [74, 56, 44, 255]
for x in range(4, 27, 4)
	tk.rect x, 12, 2, 8, [100, 76, 56, 255]
end for
tk.rect 3, 13, 26, 1, steel
tk.rect 3, 18, 26, 1, steel
tk.rect 3, 12, 26, 1, tk.shade(steel, 0.6)
tk.rect 3, 17, 26, 1, tk.shade(steel, 0.6)
// glowing pivot
tk.circle 16, 16, 5, [60, 130, 220, 255]
tk.circle 16, 16, 3, [150, 220, 255, 255]
tk.circle 16, 16, 1, [245, 252, 255, 255]
for p in [[16, 3], [16, 29], [5, 7], [27, 25]]
	tk.pixel p[0], p[1], [200, 240, 255, 255]
end for

tk.standardWeb

tk.save
exit
