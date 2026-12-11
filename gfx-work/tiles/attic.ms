// attic.ms: tile set for the "attic" theme (The Haunted Christmas Attic):
// old, dark, dusty floorboards running north-south; walls of grimy lath and
// plaster held up by dark timber studs, with a heavy beam along their north
// edge and cobwebs in the corners of the face; breakable walls as stacks of
// sagging cardboard boxes (one left open, full of dusty old ornaments);
// creaky plank doors with iron straps and a brass padlock; an open trapdoor
// with a ladder going down as the exit; a faded braided rug with a ghostly
// glow as the teleporter; and grey, dusty cobwebs.
//
// Run from the project folder:  ./raylib-miniscript gfx-work/tiles/attic.ms

env.MS_IMPORT_PATH = env.MS_IMPORT_PATH + ":" + file.child(file.curdir, "gfx-work") + ":" + file.child(file.curdir, "assets")
import "util"
import "sprites"
import "tilekit"
tk = tilekit

// palette
plank = [84, 78, 76, 255]       // old grey-brown boards
gap = [20, 17, 21, 255]
dust = [96, 92, 94, 255]
nail = [104, 100, 106, 255]
plaster = [102, 94, 90, 255]
crack = [66, 60, 60, 255]
stain = [96, 86, 74, 255]
timber = [62, 44, 34, 255]
timberLit = [92, 68, 50, 255]
timberTop = [74, 54, 40, 255]
lath = [104, 80, 58, 255]
cobweb = [176, 176, 184, 255]
card = [132, 102, 70, 255]      // dusty cardboard
cardDark = [84, 62, 44, 255]
tape = [160, 140, 100, 255]
label = [176, 170, 150, 255]
door = [118, 90, 64, 255]
iron = [36, 34, 40, 255]
brass = [206, 164, 72, 255]
shadowCol = [6, 4, 12, 140]

tk.begin "attic"

//----------------------------------------------------------------------
// Floor: boards 8 px wide running north-south, each with one butt joint
// per tile (staggered), the same in every variant so they all join up.
// Grain and tone are fixed per board; the variants differ only in small
// touches inside the tile (a knot, a dust drift, a split board).

jointY = [5, 21, 13, 28]
tone = [1.0, 0.95, 1.04, 0.97]
grainLv = [0.95, 1.0, 1.0, 1.04]

floorColor = function(x, y)
	c = floor(x / 8)
	lx = x % 8
	if lx == 0 then return gap
	j = jointY[c]
	if y == j then return gap
	f = tone[c]
	// grain: short vertical streaks, offset column by column
	band = floor((y + floor(tk.hash(x, 0, 7) * 32)) / 5)
	f *= grainLv[floor(tk.hash(x, band % 7, 3) * 4)]
	if lx == 1 then f *= 1.05       // lit left edge
	if lx == 7 then f *= 0.9       // shaded right edge
	if y == j + 1 or (j == 31 and y == 0) then f *= 1.08
	if y == j - 1 then f *= 0.85
	col = tk.shade(plank, f)
	// nails near each joint
	if (y == j - 2 or y == j + 2) and lx == 4 then col = tk.mix(col, nail, 0.35)
	// dust settled in the cracks: lighter where boards meet
	if lx == 7 and tk.hash(x, y, 9) < 0.15 then col = tk.mix(col, dust, 0.2)
	return col
end function

floorCache = []
for y in range(0, 31)
	row = []
	for x in range(0, 31)
		row.push floorColor(x, y)
	end for
	floorCache.push row
end for

drawFloor = function
	for y in range(0, 31)
		for x in range(0, 31)
			tk.pixel x, y, floorCache[y][x]
		end for
	end for
end function

dustPatch = function(cx, cy, rx, ry, amt)
	for y in range(cy - ry, cy + ry)
		for x in range(cx - rx, cx + rx)
			dx = (x - cx) / rx
			dy = (y - cy) / ry
			d = dx * dx + dy * dy
			if d > 1 then continue
			if tk.hash(x, y, 21) > 1.2 - d then
				c = tk.getPixel(x, y)
				tk.pixel x, y, tk.mix(c, dust, amt * (1 - d * 0.6))
			end if
		end for
	end for
end function

for v in range(0, 3)
	tk.cell v, 0
	drawFloor
end for
tk.cell 1, 0     // a knot in a board
tk.rect 19, 10, 3, 2, tk.shade(plank, 0.7)
tk.pixel 20, 10, tk.shade(plank, 0.5)
tk.pixel 18, 11, tk.shade(plank, 1.12)
tk.cell 2, 0     // a drift of dust
dustPatch 12, 18, 6, 4, 0.35
tk.cell 3, 0     // a split board and a stray nail
tk.line 27, 8, 27, 14, tk.shade(gap, 1.3)
tk.pixel 26, 15, tk.shade(plank, 0.8)
tk.pixel 10, 24, nail
tk.pixel 11, 24, tk.shade(nail, 0.7)
dustPatch 6, 7, 3, 2, 0.25

//----------------------------------------------------------------------
// Walls: grimy plaster on top (mottled, cracked, water-stained), a heavy
// timber beam along the north edge, and a front face of plaster and lath
// between dark timber studs, with cobwebs in its corners.

wall = new tk.SimpleMaterial
wall.base = timber
// Heavy old beams lying east-west, 8 px each, with butt joints and iron
// bolts; the top repeats every 32 px both ways.
beamJoint = [9, 25, 3, 17]
wall.drawTop = function
	tk.fillWith function(x, y)
		r = floor(y / 8)
		ly = y % 8
		if ly == 7 then return tk.shade(timber, 0.45)        // gap between beams
		j = beamJoint[r]
		if x == j then return tk.shade(timber, 0.45)
		f = 1.0 + 0.08 * (r % 2)
		if ly == 0 then f *= 1.35                            // lit upper edge
		if ly == 6 then f *= 0.75
		if x == (j + 1) % 32 then f *= 1.2
		if x == (j + 31) % 32 then f *= 0.8
		// grain: long horizontal streaks
		g = tk.hash(floor((x + r * 11) / 6), y, 13)
		if ly > 0 and ly < 6 then
			if g < 0.2 then f *= 0.86
			if g > 0.88 then f *= 1.1
		end if
		c = tk.shade(timberTop, f)
		if ly == 0 and tk.hash(x, r, 4) < 0.3 then c = tk.mix(c, dust, 0.35)   // dust on the edges
		return c
	end function
	for r in range(0, 3)
		j = beamJoint[r]
		for bx in [(j + 3) % 32, (j + 29) % 32]
			tk.pixel bx, r * 8 + 3, iron
			tk.pixel bx, r * 8 + 2, tk.shade(nail, 0.9)
		end for
	end for
end function
wall.face = function(x, y)
	sx = x % 16
	if y == 0 then return tk.shade(timberTop, 1.25)
	if sx < 3 then                       // upright post
		if sx == 0 then return tk.shade(timber, 1.1)
		if sx == 2 then return tk.shade(timber, 0.55)
		return tk.shade(timber, 0.8)
	end if
	// a sagging cobweb thread hung from each post
	if sx >= 3 and sx <= 11 and y == 1 + floor((sx - 3) * (11 - sx) / 6) then return tk.mix(tk.shade(timber, 0.7), cobweb, 0.45)
	if sx >= 3 and sx <= 6 and y == 1 + floor((sx - 3) * (11 - sx) / 3) then return tk.mix(tk.shade(timber, 0.7), cobweb, 0.3)
	// two rough planks between the posts
	if y == 4 then return tk.shade(timber, 0.4)
	if y == 7 then return tk.shade(timber, 0.35)
	f = 0.7
	if y == 1 or y == 5 then f = 0.8
	if tk.hash(floor(x / 5), y, 17) < 0.2 then f *= 0.88
	return tk.shade(timber, f)
end function
wall.leftSide = function(x, y)
	if y % 8 == 7 then return tk.shade(timber, 0.6)
	if x == 0 then return tk.shade(timberTop, 1.15)
	return tk.shade(timberTop, 0.95)
end function
wall.rightSide = function(x, y)
	if y % 8 == 7 then return tk.shade(timber, 0.3)
	return tk.shade(timber, 0.5)
end function
wall.drawCap = function
	// thick dust and a draped cobweb along the north edge
	for h in [0, 16]
		tk.rect h, 0, 16, 2, tk.shade(dust, 1.15)
		tk.rect h, 2, 16, 1, dust
		tk.rect h + 3, 2, 5, 1, tk.shade(dust, 1.15)
		tk.pixel h + 5, 3, dust
		tk.line h + 9, 2, h + 12, 5, tk.mix(timberTop, cobweb, 0.5)
		tk.line h + 12, 5, h + 15, 3, tk.mix(timberTop, cobweb, 0.5)
	end for
end function
tk.wallPieces tk.WALL_ROW, wall

//----------------------------------------------------------------------
// Breakable walls: stacks of old cardboard boxes, 16 px each from above,
// creased and taped, one of them open and full of dusty ornaments.

boxes = new tk.SimpleMaterial
boxes.base = card
boxes.drawTop = function
	for by in [0, 16]
		for bx in [0, 16]
			f = 0.92 + 0.14 * tk.hash(bx, by, 41)
			c = tk.shade(card, f)
			tk.rect bx, by, 16, 16, tk.shade(cardDark, 0.7)
			tk.rect bx + 1, by + 1, 14, 14, c
			tk.rect bx + 1, by + 14, 14, 1, tk.shade(c, 0.8)   // shaded lower lip
			tk.rect bx + 14, by + 1, 1, 14, tk.shade(c, 0.85)
			tk.rect bx + 1, by + 1, 1, 13, tk.shade(c, 1.1)
			if bx == 16 and by == 0 then
				// open box: flaps folded out, ornaments inside
				tk.rect bx + 3, by + 3, 10, 10, tk.shade(cardDark, 0.5)
				orn = [[150, 40, 44, 255], [60, 110, 70, 255], [180, 150, 70, 255], [80, 90, 150, 255]]
				pos = [[5, 5], [9, 5], [5, 9], [9, 9]]
				for i in range(0, 3)
					p = pos[i]
					o = tk.mix(orn[i], dust, 0.25)
					tk.rect bx + p[0], by + p[1], 3, 3, o
					tk.pixel bx + p[0], by + p[1] + 2, tk.shade(o, 1.35)
					tk.pixel bx + p[0] + 2, by + p[1], tk.shade(o, 0.6)
				end for
				tk.pixel bx + 6, by + 4, tape
				continue
			end if
			// flaps meeting in a crease, with a strip of old tape
			if (bx + by) % 32 == 0 then
				tk.rect bx + 7, by + 2, 2, 12, tape
				tk.rect bx + 8, by + 2, 1, 12, tk.shade(tape, 0.85)
				tk.rect bx + 8, by + 9, 1, 3, tk.shade(cardDark, 0.9)   // torn
			else
				tk.rect bx + 2, by + 7, 12, 1, tk.shade(c, 0.7)
				tk.rect bx + 2, by + 8, 12, 1, tk.shade(c, 1.08)
				tk.rect bx + 3, by + 3, 4, 2, label   // a faded label
				tk.rect bx + 4, by + 3, 2, 1, tk.shade(label, 0.7)
			end if
			// a crumpled corner
			tk.pixel bx + 13, by + 13, tk.shade(cardDark, 0.8)
			tk.pixel bx + 12, by + 13, tk.shade(c, 0.75)
		end for
	end for
end function
boxes.face = function(x, y)
	sx = x % 16
	if sx == 0 or sx == 15 then return tk.shade(cardDark, 0.6)
	if y == 0 then return tk.shade(card, 1.15)
	if y == 7 then return tk.shade(cardDark, 0.55)
	if sx >= 5 and sx <= 10 and y >= 2 and y <= 4 then   // label, scrawled
		if y == 3 and sx % 2 == 0 and sx < 10 then return tk.shade(cardDark, 0.7)
		return tk.shade(label, 0.85)
	end if
	if y == 5 and (sx < 4 or sx > 11) then return tk.shade(card, 0.55)   // dent
	return tk.shade(card, 0.68)
end function
boxes.leftSide = function(x, y)
	if y % 16 == 0 or y % 16 == 15 then return tk.shade(cardDark, 0.6)
	return tk.shade(card, 0.88)
end function
boxes.rightSide = function(x, y)
	if y % 16 == 0 or y % 16 == 15 then return tk.shade(cardDark, 0.4)
	return tk.shade(card, 0.45)
end function
tk.wallPieces tk.BREAKABLE_ROW, boxes

tk.shadows shadowCol

//----------------------------------------------------------------------
// Doors: creaky planks held by black iron straps, with a brass padlock.

tk.cell tk.TILE_COLS.doorH, 0
tk.clearCell
tk.rect 0, 7, 32, 4, shadowCol
tk.rect 0, 11, 32, 7, tk.shade(door, 1.1)
tk.rect 0, 11, 32, 1, tk.shade(door, 1.4)
for x in [0, 8, 16, 24]
	tk.rect x, 12, 1, 6, tk.shade(door, 0.65)   // plank joints
	tk.pixel x + 4, 13 + x % 3, tk.shade(door, 0.85)   // grain
end for
tk.rect 0, 14, 32, 2, iron
tk.rect 0, 14, 32, 1, tk.shade(iron, 1.8)
tk.rect 0, 18, 32, 4, tk.shade(door, 0.72)
tk.rect 0, 18, 32, 1, tk.shade(door, 0.9)
for x in [0, 8, 16, 24]
	tk.rect x, 18, 1, 4, tk.shade(door, 0.5)
end for
for x in [4, 28]
	tk.pixel x, 14, [150, 150, 160, 255]   // rivets
end for
// padlock hanging on the face
tk.rect 14, 16, 5, 1, tk.shade(brass, 0.7)    // shackle
tk.rect 14, 16, 1, 3, tk.shade(brass, 0.7)
tk.rect 18, 16, 1, 3, tk.shade(brass, 0.7)
tk.rect 13, 18, 7, 5, brass
tk.rect 13, 18, 7, 1, tk.shade(brass, 1.2)
tk.rect 13, 22, 7, 1, tk.shade(brass, 0.65)
tk.pixel 16, 20, [40, 28, 20, 255]

tk.cell tk.TILE_COLS.doorV, 0
tk.clearCell
tk.rect 19, 0, 4, 32, shadowCol
tk.rect 12, 0, 2, 32, tk.shade(door, 0.85)
tk.rect 14, 0, 5, 32, tk.shade(door, 1.1)
tk.rect 14, 0, 1, 32, tk.shade(door, 1.4)
tk.rect 18, 0, 1, 32, tk.shade(door, 0.75)
for y in [0, 8, 16, 24]
	tk.rect 12, y, 7, 1, tk.shade(door, 0.6)
end for
tk.rect 16, 0, 2, 32, iron
tk.rect 16, 0, 1, 32, tk.shade(iron, 1.8)
for y in [4, 28]
	tk.pixel 16, y, [150, 150, 160, 255]
end for
// padlock on the left side
tk.rect 11, 13, 1, 6, tk.shade(brass, 0.7)
tk.rect 10, 14, 4, 5, brass
tk.rect 10, 14, 1, 5, tk.shade(brass, 1.2)
tk.rect 10, 18, 4, 1, tk.shade(brass, 0.65)
tk.pixel 11, 16, [40, 28, 20, 255]

//----------------------------------------------------------------------
// Exit: an open trapdoor in the floor, the lid flung back, a ladder going
// down into warm candlelight below.

tk.cell tk.TILE_COLS.exit, 0
drawFloor
// lid lying open on the north side
tk.rect 4, 1, 24, 5, tk.shade(door, 0.9)
tk.rect 4, 1, 24, 1, tk.shade(door, 1.2)
for x in [10, 16, 22]
	tk.rect x, 2, 1, 4, tk.shade(door, 0.6)
end for
tk.rect 6, 3, 20, 1, iron
// the opening
tk.rect 3, 6, 26, 24, timber
tk.rect 3, 29, 26, 1, timberLit
tk.rect 3, 6, 1, 24, timberLit
glow = [[16, 10, 14, 255], [36, 22, 20, 255], [70, 42, 28, 255], [118, 74, 38, 255], [170, 112, 52, 255], [214, 160, 80, 255]]
for i in range(0, 5)
	tk.rect 5, 7 + i * 4, 22, 4, glow[i]
end for
// ladder: rails and rungs
rail = [70, 50, 36, 255]
tk.rect 9, 7, 2, 22, rail
tk.rect 21, 7, 2, 22, rail
for i in range(0, 4)
	y = 10 + i * 4 + floor(i / 2)
	c = tk.shade(lath, 0.6 + i * 0.25)
	tk.rect 11, y, 10, 2, c
	tk.rect 11, y, 10, 1, tk.shade(c, 1.25)
end for
tk.rect 9, 26, 2, 3, tk.shade(lath, 1.3)
tk.rect 21, 26, 2, 3, tk.shade(lath, 1.3)
tk.rect 9, 26, 1, 3, tk.shade(lath, 1.6)
tk.rect 21, 26, 1, 3, tk.shade(lath, 1.6)

//----------------------------------------------------------------------
// Teleporter: a faded braided rag rug, with a ghostly glow at its heart.

tk.cell tk.TILE_COLS.teleporter, 0
drawFloor
braid = [[120, 48, 50, 255], [62, 96, 70, 255], [150, 132, 96, 255]]
tk.circle 16, 16, 14, tk.shade(gap, 1.2)
for r in [13, 11, 9, 7]
	k = (13 - r) / 2
	tk.circle 16, 16, r, braid[k % 3]
	tk.circle 16, 16, r - 1, tk.shade(braid[k % 3], 0.8)
end for
// braid stitches around each ring
for r in [12, 8]
	for a in range(0, 15)
		t = a * pi / 8 + r
		tk.pixel 16 + cos(t) * r, 16 + sin(t) * r, tk.shade(braid[2], 1.2)
	end for
end for
tk.circle 16, 16, 5, [60, 140, 130, 255]
tk.circle 16, 16, 4, [110, 210, 190, 255]
tk.circle 16, 16, 2, [200, 255, 240, 255]
for p in [[16, 9], [16, 23], [9, 16], [23, 16]]   // wisps
	tk.pixel p[0], p[1], [170, 240, 220, 255]
end for

//----------------------------------------------------------------------
// Web: grey, dusty cobweb threads, mostly see-through.

tk.cell tk.TILE_COLS.web, 0
tk.clearCell
thread = [176, 174, 182, 150]
cx = 15
cy = 14
ends = [[13, 0], [31, 2], [31, 15], [29, 31], [17, 31], [0, 29], [0, 15], [2, 0]]
for e in ends
	tk.line cx, cy, e[0], e[1], thread
end for
// sagging spiral rings, a little uneven
for t in [0.22, 0.45, 0.68, 0.88]
	for i in range(0, 7)
		a = ends[i]
		b = ends[(i + 1) % 8]
		ta = t * (0.94 + 0.12 * tk.hash(i, t * 100, 3))
		tb = t * (0.94 + 0.12 * tk.hash((i + 1) % 8, t * 100, 3)) * 0.92
		tk.line cx + (a[0] - cx) * ta, cy + (a[1] - cy) * ta, cx + (b[0] - cx) * tb, cy + (b[1] - cy) * tb, thread
	end for
end for
// clumps of dust caught in the web
for p in [[21, 8], [7, 21], [24, 23]]
	tk.pixel p[0], p[1], [200, 196, 190, 200]
	tk.pixel p[0] + 1, p[1], [160, 156, 152, 160]
	tk.pixel p[0], p[1] + 1, [160, 156, 152, 160]
end for
tk.pixel cx, cy, [210, 208, 204, 210]

tk.save
exit
