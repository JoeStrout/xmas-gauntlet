// iceCaves.ms: tile set for the "iceCaves" theme (The Ice Caverns): a dark
// frozen floor with faint cracks and trapped bubbles, walls of deep blue
// crystalline rock (faceted, with glints), breakable walls as stacked pale
// cracked ice blocks, iron-banded frozen doors with a candy-cane stripe,
// a stairway cut down into the ice as the exit, and a hexagonal crystal
// pad as the teleporter.
//
// Run from the project folder:  ./raylib-miniscript gfx-work/tiles/iceCaves.ms

env.MS_IMPORT_PATH = env.MS_IMPORT_PATH + ":" + file.child(file.curdir, "gfx-work") + ":" + file.child(file.curdir, "assets")
import "util"
import "sprites"
import "tilekit"
tk = tilekit

// palette
floorBase = [20, 27, 44, 255]
floorCrack = [29, 39, 62, 255]
floorDeep = [14, 19, 33, 255]
rock = [46, 64, 132, 255]
rockLine = [18, 22, 52, 255]
glint = [220, 240, 255, 255]
iceBlock = [150, 206, 232, 255]
iceGap = [62, 104, 150, 255]
iceCrack = [70, 120, 170, 255]
white = [245, 252, 255, 255]
iron = [92, 100, 120, 255]
red = [210, 36, 44, 255]
shadowCol = [0, 4, 20, 125]

tk.begin "iceCaves"

//----------------------------------------------------------------------
// Floor: dark ice, with a very faint mottling that's the same at every
// tile edge, and small details (cracks, bubbles) inside each variant.

floorColor = function(x, y)
	n = tk.hash(floor(x / 2), floor(y / 2), 7)
	f = 1
	if n > 0.8 then f = 1.07
	if n < 0.15 then f = 0.93
	return tk.shade(floorBase, f)
end function

for v in range(0, 3)
	tk.cell v, 0
	tk.fillWith @floorColor
end for
// variant 1: a thin crack
tk.cell 1, 0
tk.line 8, 10, 13, 14, floorCrack
tk.line 13, 14, 15, 20, floorCrack
tk.line 13, 14, 19, 13, floorCrack
tk.pixel 9, 10, tk.shade(floorCrack, 1.2)
// variant 2: bubbles frozen in the ice
tk.cell 2, 0
for p in [[9, 20], [12, 23], [21, 9], [23, 12], [19, 11]]
	tk.pixel p[0], p[1], floorCrack
	tk.pixel p[0] + 1, p[1], floorDeep
end for
// variant 3: a short hairline crack
tk.cell 3, 0
tk.line 11, 20, 16, 17, floorCrack
tk.line 16, 17, 22, 18, floorCrack
tk.pixel 17, 18, floorDeep
tk.pixel 23, 10, floorCrack

//----------------------------------------------------------------------
// Walls: deep blue crystalline rock.  The top is a pattern of facets
// (Voronoi cells, wrapped so it tiles in both directions), each lit as a
// tilted plane, with dark seams and a few glints.

seeds = [[4, 5], [17, 3], [27, 10], [10, 16], [21, 19], [3, 27], [14, 28], [28, 27]]
normals = []
for i in range(0, seeds.len - 1)
	a = tk.hash(i, 3, 21) * 2 * pi
	normals.push [cos(a), sin(a), tk.hash(i, 5, 22)]
end for

topColors = []
for y in range(0, 31)
	row = []
	for x in range(0, 31)
		d1 = 999; d2 = 999; best = 0
		for i in range(0, seeds.len - 1)
			s = seeds[i]
			dx = abs(x - s[0]); if dx > 16 then dx = 32 - dx
			dy = abs(y - s[1]); if dy > 16 then dy = 32 - dy
			d = sqrt(dx * dx + dy * dy)
			if d < d1 then
				d2 = d1; d1 = d; best = i
			else if d < d2 then
				d2 = d
			end if
		end for
		if d2 - d1 < 1.1 then
			row.push rockLine
			continue
		end if
		s = seeds[best]
		nm = normals[best]
		dx = x - s[0]
		if dx > 16 then dx -= 32
		if dx < -16 then dx += 32
		dy = y - s[1]
		if dy > 16 then dy -= 32
		if dy < -16 then dy += 32
		// each crystal is a low pyramid: four facets split along two axes
		u = dx * nm[0] + dy * nm[1]
		w = -dx * nm[1] + dy * nm[0]
		if abs(u) >= abs(w) then
			n = [nm[0] * sign(u), nm[1] * sign(u)]
		else
			n = [-nm[1] * sign(w), nm[0] * sign(w)]
		end if
		f = 0.95 + 0.2 * nm[2] + 0.38 * (-n[0] * 0.707 + n[1] * 0.707)
		if abs(abs(u) - abs(w)) < 0.6 then f += 0.12   // ridge
		f = max(0.55, min(1.6, f))
		row.push tk.shade(rock, f)
	end for
	topColors.push row
end for
// glints: small crystal sparkles
for p in [[6, 6], [21, 10], [27, 22], [11, 27]]
	topColors[p[1]][p[0]] = glint
	topColors[p[1]][p[0] - 1] = tk.mix(glint, rock, 0.5)
	topColors[p[1] + 1][p[0]] = tk.mix(glint, rock, 0.5)
end for

wall = new tk.SimpleMaterial
wall.drawTop = function
	for y in range(0, 31)
		row = topColors[y]
		for x in range(0, 31)
			tk.pixel x, y, row[x]
		end for
	end for
end function
faceBase = [26, 34, 78, 255]
wall.face = function(x, y)
	if y == 0 then return tk.shade(rock, 1.3)
	// crystal columns: slanted streaks of lighter blue
	sx = (x + y) % 8
	if sx == 0 then return tk.shade(faceBase, 0.65)
	if sx == 1 then return tk.shade(faceBase, 1.45)
	if (x % 16 == 5 and y == 3) or (x % 16 == 12 and y == 5) then return tk.mix(glint, rock, 0.3)
	return tk.shade(faceBase, 1 + 0.12 * (sx < 4))
end function
wall.leftSide = function(x, y)
	if (y + x) % 8 == 0 then return tk.shade(rock, 0.7)
	return tk.shade(rock, 1.05)
end function
wall.rightSide = function(x, y)
	if (y + x) % 8 == 0 then return tk.shade(faceBase, 0.5)
	return tk.shade(faceBase, 0.75)
end function
wall.drawCap = function
	// a rim of frost along the north edge, with little crystal spikes
	frost = [150, 190, 235, 255]
	for h in [0, 16]
		tk.rect h, 0, 16, 1, frost
		tk.rect h + 2, 1, 3, 1, frost
		tk.pixel h + 3, 2, tk.shade(frost, 0.8)
		tk.rect h + 10, 1, 2, 1, frost
		tk.pixel h + 6, 0, glint
	end for
end function
tk.wallPieces tk.WALL_ROW, wall

//----------------------------------------------------------------------
// Breakable walls: stacked blocks of pale, cracked ice.  Courses 8 px
// tall, blocks 16 wide in running bond; each block is lit along its lower
// and left edges, deeper (more translucent-looking) toward the upper
// right, with a white fracture line across it.

blockAt = function(x, y)
	r = floor(y / 8)
	off = (r % 2) * 8
	k = floor(((x - off) % 32 + 32) % 32 / 16)
	lx = ((x - off) % 16 + 16) % 16
	return [r, k, lx, y % 8]
end function

iceTop = []
for y in range(0, 31)
	row = []
	for x in range(0, 31)
		b = blockAt(x, y)
		lx = b[2]; ly = b[3]
		if ly == 7 or lx == 0 then
			row.push iceGap
			continue
		end if
		f = 1.0 - 0.012 * lx + 0.02 * ly + 0.08 * tk.hash(b[0], b[1], 31)
		c = tk.shade(iceBlock, f)
		if ly == 6 or lx == 1 then c = tk.mix(c, white, 0.55)       // lit lower-left rim
		if ly == 0 or lx == 15 then c = tk.shade(c, 0.85)           // upper-right rim
		row.push c
	end for
	iceTop.push row
end for
// cracks: one jagged fracture per block, plus a deep inner flaw
cracks = [[[3, 1], [6, 3], [6, 4], [10, 5]], [[12, 1], [10, 2], [10, 3], [8, 5]], [[2, 5], [5, 4], [6, 2], [8, 1]], [[6, 1], [7, 3], [10, 3], [12, 5]]]
for r in range(0, 3)
	off = (r % 2) * 8
	for k in range(0, 1)
		cr = cracks[(r * 2 + k + r) % 4]
		x0 = off + k * 16
		for i in range(0, cr.len - 2)
			a = cr[i]; b = cr[i + 1]
			steps = max(abs(b[0] - a[0]), abs(b[1] - a[1]))
			for t in range(0, steps)
				px = round(a[0] + (b[0] - a[0]) * t / steps)
				py = round(a[1] + (b[1] - a[1]) * t / steps)
				iceTop[r * 8 + py][(x0 + px) % 32] = iceCrack
			end for
		end for
		// a glassy glint where the crack starts
		iceTop[r * 8 + cr[0][1]][(x0 + cr[0][0] + 1) % 32] = white
	end for
end for

ice = new tk.SimpleMaterial
ice.drawTop = function
	for y in range(0, 31)
		row = iceTop[y]
		for x in range(0, 31)
			tk.pixel x, y, row[x]
		end for
	end for
end function
ice.face = function(x, y)
	if y == 0 then return white
	lx = (x + 4) % 16
	if lx == 0 then return iceGap
	if y == FH - 1 then return tk.shade(iceBlock, 0.55)
	if (lx == 6 and y == 2) or (lx == 7 and y == 3) or (lx == 7 and y == 4) or (lx == 8 and y == 5) then return iceCrack
	if lx == 1 then return tk.shade(iceBlock, 0.95)
	return tk.shade(iceBlock, 0.72 - 0.02 * y)
end function
FH = tk.FACE_H
ice.leftSide = function(x, y)
	if y % 8 == 7 then return iceGap
	if x == 0 then return tk.mix(iceBlock, white, 0.4)
	return tk.shade(iceBlock, 0.92)
end function
ice.rightSide = function(x, y)
	if y % 8 == 7 then return tk.shade(iceGap, 0.7)
	return tk.shade(iceBlock, 0.55)
end function
ice.drawCap = function
	for h in [0, 16]
		tk.rect h, 0, 16, 1, white
		tk.pixel h + 9, 1, white
	end for
end function
tk.wallPieces tk.BREAKABLE_ROW, ice

tk.shadows shadowCol

//----------------------------------------------------------------------
// Doors: iron-banded slabs crusted with frost, with a red-and-white
// candy-cane stripe (the keys are candy canes) and small icicles.

stripe = function(i)
	if floor(i / 3) % 2 == 0 then return red
	return white
end function
frostTop = tk.mix(iron, [200, 225, 250, 255], 0.35)

tk.cell tk.TILE_COLS.doorH, 0
tk.clearCell
tk.rect 0, 7, 32, 4, shadowCol
tk.rect 0, 11, 32, 7, frostTop
tk.rect 0, 11, 32, 1, tk.mix(frostTop, white, 0.6)
for x in range(0, 31)
	tk.pixel x, 14, stripe(x + 1)
	tk.pixel x, 15, stripe(x)
end for
for x in [7, 15, 23, 31]
	tk.rect x, 12, 1, 2, tk.shade(iron, 0.7)
	tk.rect x, 16, 1, 2, tk.shade(iron, 0.7)
end for
tk.rect 0, 18, 32, 4, tk.shade(iron, 0.62)
tk.rect 0, 18, 32, 1, tk.shade(iron, 0.85)
for x in [3, 11, 19, 27]
	tk.rect x, 19, 2, 2, [200, 205, 215, 255]
	tk.pixel x, 19, white
end for
for x in [1, 9, 17, 25]   // icicles
	tk.rect x + 5, 22, 1, 2, [170, 215, 245, 230]
	tk.pixel x + 1, 22, [170, 215, 245, 230]
end for

tk.cell tk.TILE_COLS.doorV, 0
tk.clearCell
tk.rect 19, 0, 4, 32, shadowCol
tk.rect 12, 0, 2, 32, tk.shade(iron, 0.85)
tk.rect 14, 0, 5, 32, frostTop
tk.rect 14, 0, 1, 32, tk.mix(frostTop, white, 0.6)
for y in range(0, 31)
	tk.pixel 16, y, stripe(y + 1)
	tk.pixel 17, y, stripe(y)
end for
for y in [7, 15, 23, 31]
	tk.rect 14, y, 2, 1, tk.shade(iron, 0.7)
	tk.rect 18, y, 1, 1, tk.shade(iron, 0.7)
end for
for y in [3, 11, 19, 27]
	tk.rect 12, y, 2, 2, [200, 205, 215, 255]
	tk.pixel 12, y, white
end for

//----------------------------------------------------------------------
// Exit: a stairway cut down into the ice, framed by crystal rock, glowing
// aqua from below, with an arrow pointing down.

tk.cell tk.TILE_COLS.exit, 0
tk.fillWith @floorColor
tk.rect 2, 2, 28, 28, rockLine
tk.rect 3, 3, 26, 26, tk.shade(rock, 1.2)
tk.rect 3, 28, 26, 1, tk.shade(rock, 1.6)
tk.rect 3, 3, 1, 26, tk.shade(rock, 1.45)
stepCols = [[4, 8, 20, 255], [12, 30, 56, 255], [24, 62, 98, 255], [40, 104, 140, 255], [66, 150, 180, 255], [110, 205, 225, 255]]
for i in range(0, 5)
	y = 5 + i * 4
	c = stepCols[i]
	tk.rect 5, y, 22, 4, c
	if i > 0 then tk.rect 5, y, 22, 1, tk.shade(c, 1.35)
end for
tk.rect 5, 5, 1, 24, rockLine
tk.rect 26, 5, 1, 24, rockLine
arrow = [255, 240, 140, 255]
tk.tri [11, 12], [21, 12], [16, 18], arrow
tk.rect 14, 5, 4, 7, arrow
for p in [[3, 3], [28, 3], [3, 28], [28, 28]]   // crystal studs on the frame
	tk.pixel p[0], p[1], glint
end for

//----------------------------------------------------------------------
// Teleporter: a hexagonal crystal pad set into the floor, its facets lit
// from the lower left, with a glowing core.

tk.cell tk.TILE_COLS.teleporter, 0
tk.fillWith @floorColor
hexPt = function(r, k)
	a = pi / 6 + k * pi / 3
	return [16 + cos(a) * r, 16 + sin(a) * r]
end function
for k in range(0, 5)
	tk.tri [16, 16], hexPt(15, k), hexPt(15, k + 1), rockLine
end for
facetCols = [[120, 170, 235, 255], [150, 200, 245, 255], [110, 150, 220, 255], [70, 100, 180, 255], [60, 86, 160, 255], [90, 130, 210, 255]]
for k in range(0, 5)
	tk.tri [16, 16], hexPt(13, k), hexPt(13, k + 1), facetCols[k]
end for
for k in range(0, 5)
	p = hexPt(13, k)
	tk.line 16, 16, p[0], p[1], tk.shade(facetCols[k], 0.75)
end for
tk.circle 16, 16, 6, [40, 200, 220, 255]
tk.circle 16, 16, 4, [140, 245, 250, 255]
tk.circle 16, 16, 2, white
tk.pixel 9, 21, glint
tk.pixel 22, 9, glint

//----------------------------------------------------------------------
// Web: frosty threads with a few ice beads.

tk.standardWeb [225, 240, 255, 210]
tk.cell tk.TILE_COLS.web, 0
for p in [[12, 12], [21, 20], [16, 7], [7, 16]]
	tk.pixel p[0], p[1], [200, 235, 255, 255]
end for

tk.save
exit
