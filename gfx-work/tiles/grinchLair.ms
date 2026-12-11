// grinchLair.ms: tile set for the "grinchLair" theme (The Grinch's Lair):
// a dark, grimy purple-grey cave floor of uneven flagstones (kept dull, so
// the green Grinches and bugs stand out), walls of lumpy mossy green cave
// rock with a scrap of stolen tinsel snagged on the face,
// heaps of stolen junk and trash (cans, crumpled wrapping paper, planks,
// tinsel) as breakable walls, crude riveted scrap-metal doors, a pit with a
// ladder going down as the exit, and an iron plate with a purple swirl as
// the teleporter.
//
// Run from the project folder:  ./raylib-miniscript gfx-work/tiles/grinchLair.ms

env.MS_IMPORT_PATH = env.MS_IMPORT_PATH + ":" + file.child(file.curdir, "gfx-work") + ":" + file.child(file.curdir, "assets")
import "util"
import "sprites"
import "tilekit"
tk = tilekit

// palette
floorStone = [50, 45, 52, 255]
floorGap = [31, 28, 34, 255]
grime = [40, 40, 34, 255]
rock = [76, 94, 64, 255]
rockGap = [26, 38, 26, 255]
moss = [92, 142, 48, 255]
mossDark = [62, 104, 36, 255]
ornRed = [200, 40, 50, 255]
gold = [230, 190, 70, 255]
silver = [200, 210, 225, 255]
heap = [74, 64, 54, 255]
heapDark = [36, 30, 26, 255]
rust = [134, 74, 40, 255]
iron = [92, 96, 104, 255]
shadowCol = [5, 12, 5, 125]

tk.begin "grinchLair"

//----------------------------------------------------------------------
// Helpers: a 32x32 color grid that wraps at its edges, so shapes drawn
// across an edge come back on the other side and the tile repeats
// seamlessly.

wrap = function(v)
	return ((round(v) % 32) + 32) % 32
end function

newGrid = function(c)
	g = []
	for y in range(0, 31)
		row = []
		for x in range(0, 31)
			row.push c
		end for
		g.push row
	end for
	return g
end function

gput = function(g, x, y, c)
	g[wrap(y)][wrap(x)] = c
end function

grect = function(g, x, y, w, h, c)
	for yy in range(y, y + h - 1, 1)
		for xx in range(x, x + w - 1, 1)
			gput g, xx, yy, c
		end for
	end for
end function

gellipse = function(g, cx, cy, rx, ry, c)
	for yy in range(-ceil(ry), ceil(ry))
		for xx in range(-ceil(rx), ceil(rx))
			if (xx / rx) ^ 2 + (yy / ry) ^ 2 <= 1 then gput g, cx + xx, cy + yy, c
		end for
	end for
end function

gline = function(g, x1, y1, x2, y2, c)
	n = max(abs(x2 - x1), abs(y2 - y1))
	if n == 0 then n = 1
	for i in range(0, n)
		gput g, x1 + (x2 - x1) * i / n, y1 + (y2 - y1) * i / n, c
	end for
end function

blit = function(g)
	for y in range(0, 31)
		for x in range(0, 31)
			tk.pixel x, y, g[y][x]
		end for
	end for
end function

// Periodic Voronoi: [nearest index, distance, second distance, dx, dy]
voronoi = function(pts, x, y)
	b1 = 999; b2 = 999; bi = 0; bdx = 0; bdy = 0
	for i in pts.indexes
		p = pts[i]
		dx = x - p[0]
		dx -= 32 * round(dx / 32)
		dy = y - p[1]
		dy -= 32 * round(dy / 32)
		d = sqrt(dx * dx + dy * dy)
		if d < b1 then
			b2 = b1; b1 = d; bi = i; bdx = dx; bdy = dy
		else if d < b2 then
			b2 = d
		end if
	end for
	return [bi, b1, b2, bdx, bdy]
end function

//----------------------------------------------------------------------
// Floor: dull flagstones with dark cracks between them, a bit of grime.
// The stone layout is the same in every variant; only small touches inside
// the tile differ.

floorPts = [[4, 3], [15, 1], [25, 5], [9, 11], [20, 12], [30, 16], [3, 19], [13, 21], [23, 24], [7, 29], [17, 30], [29, 27]]

isGap = function(x, y)
	v = voronoi(floorPts, x, y)
	return v[2] - v[1] < 1.3
end function

floorGrid = function(variant)
	g = newGrid(floorStone)
	for y in range(0, 31)
		for x in range(0, 31)
			v = voronoi(floorPts, x, y)
			if v[2] - v[1] < 1.3 then
				g[y][x] = floorGap
				continue
			end if
			f = 0.93 + 0.12 * tk.hash(v[0], 7, 3)
			if isGap(x - 1, y + 1) then f *= 1.12       // lit lower-left rim
			if isGap(x + 1, y - 1) then f *= 0.85       // shaded upper-right rim
			c = tk.shade(floorStone, f)
			h = tk.hash(x, y, 40 + variant)
			if h < 0.05 then c = tk.mix(c, grime, 0.6)
			if h > 0.975 then c = tk.shade(c, 1.12)
			g[y][x] = c
		end for
	end for
	return g
end function

for v in range(0, 3)
	tk.cell v, 0
	blit floorGrid(v)
end for
// variant touches, kept small and inside the tile
tk.cell 1, 0       // a crack
tk.line 9, 8, 12, 11, floorGap
tk.pixel 13, 11, floorGap
tk.cell 2, 0       // a grimy puddle
tk.ellipse 20, 14, 4, 2, tk.mix(floorStone, grime, 0.7)
tk.pixel 18, 13, tk.shade(floorStone, 1.15)
tk.cell 3, 0       // a few pebbles
for p in [[9, 21], [12, 23], [24, 8]]
	tk.pixel p[0], p[1], tk.shade(floorStone, 1.3)
	tk.pixel p[0] + 1, p[1], tk.shade(floorStone, 0.75)
end for

//----------------------------------------------------------------------
// Walls: lumpy green cave rock, mossy, lit from the lower left, with a
// scrap of stolen tinsel snagged on the front face.

rockPts = [[6, 6], [20, 4], [28, 18], [14, 17], [4, 26], [21, 28]]

mossAmt = function(x, y)
	a = 2 * pi / 32
	return sin(a * (x + 2 * y)) + sin(a * (3 * x - y) + 1.3) + 0.6 * sin(a * (2 * x + 3 * y) + 2.1)
end function

rockGapAt = function(x, y)
	v = voronoi(rockPts, x, y)
	return v[2] - v[1] < 1.4
end function

wallTop = newGrid(rock)
for y in range(0, 31)
	for x in range(0, 31)
		v = voronoi(rockPts, x, y)
		if v[2] - v[1] < 1.4 then
			wallTop[y][x] = rockGap
			continue
		end if
		// round lumps: a lit rim on the lower left, shade on the upper right,
		// and a gentle lift toward the lower left of each rock
		f = 0.95 + 0.1 * tk.hash(v[0], 1, 9)
		if (-v[3] + v[4]) > 3 then f *= 1.1
		if rockGapAt(x - 1, y + 1) or rockGapAt(x - 2, y + 2) then f *= 1.22
		if rockGapAt(x + 1, y - 1) or rockGapAt(x + 2, y - 2) then f *= 0.72
		c = tk.shade(rock, f)
		m = mossAmt(x, y)
		if m > 1.2 then
			c = tk.shade(moss, f)
		else if m > 0.75 then
			c = tk.shade(mossDark, f)
		end if
		if tk.hash(x, y, 13) < 0.06 then c = tk.shade(c, 0.85)
		wallTop[y][x] = c
	end for
end for

wall = new tk.SimpleMaterial
wall.drawTop = function
	blit wallTop
end function
wall.face = function(x, y)
	// a scrap of tinsel snagged on the rock
	if x >= 17 and x <= 27 then
		ty = 2 + round(1.5 * sin((x - 17) / 10 * pi))
		if y == ty then
			if x % 2 then return silver else return [150, 165, 190, 255]
		end if
		if y == ty + 1 and x % 3 == 0 then return silver
	end if
	// moss hanging over the lip
	drip = floor(3 * tk.hash(x, 0, 77))
	if y == 0 then return tk.shade(moss, 0.95)
	if y <= drip then return mossDark
	if y == 4 and (x % 11) != 3 then return tk.shade(rockGap, 0.9)
	if y < 4 and x % 13 == 5 then return tk.shade(rockGap, 0.9)
	if y > 4 and x % 9 == 1 then return tk.shade(rockGap, 0.9)
	if tk.hash(x, y, 5) < 0.12 then return tk.shade(rock, 0.45)
	return tk.shade(rock, 0.6)
end function
wall.leftSide = function(x, y)
	if x == 0 then return tk.shade(rock, 0.95)
	if (y + 3) % 11 == 0 then return rockGap
	return tk.shade(rock, 0.82)
end function
wall.rightSide = function(x, y)
	if x == 0 then return tk.shade(rock, 0.32)
	if (y + 7) % 11 == 0 then return tk.shade(rockGap, 0.7)
	return tk.shade(rock, 0.42)
end function
wall.drawCap = function
	// a dark rim along the north edge, so the wall's outline reads
	tk.rect 0, 0, 32, 1, rockGap
end function
tk.wallPieces tk.WALL_ROW, wall

//----------------------------------------------------------------------
// Breakable walls: heaps of stolen junk and trash.

junk = newGrid(heap)
// grainy heap of rubbish
for y in range(0, 31)
	for x in range(0, 31)
		h = tk.hash(x, y, 21)
		if h < 0.18 then junk[y][x] = heapDark
		if h > 0.85 then junk[y][x] = tk.shade(heap, 1.25)
	end for
end for
// outlined blob: dark outline, body, lit lower-left
blob = function(cx, cy, rx, ry, c)
	gellipse junk, cx, cy, rx + 1, ry + 1, heapDark
	gellipse junk, cx, cy, rx, ry, tk.shade(c, 0.8)
	gellipse junk, cx - 0.6, cy + 0.6, rx - 0.8, ry - 0.8, c
end function
// planks
gline junk, 1, 3, 13, 9, heapDark
gline junk, 1, 4, 13, 10, heapDark
gline junk, 1, 2, 13, 8, [150, 104, 60, 255]
gline junk, 1, 3, 13, 9, [118, 80, 46, 255]
gline junk, 18, 29, 29, 23, heapDark
gline junk, 18, 28, 29, 22, [140, 96, 56, 255]
// crumpled wrapping paper (dull colors so they don't look like presents)
blob 22, 9, 4, 3, [150, 52, 56, 255]
gput junk, 21, 9, heapDark
gput junk, 23, 8, heapDark
blob 7, 21, 3.5, 3, [64, 82, 140, 255]
gput junk, 8, 21, heapDark
blob 28, 30, 3, 2.5, [176, 150, 70, 255]
// tin cans (seen from above: a ring)
for p in [[13, 16], [3, 11], [25, 18]]
	gellipse junk, p[0], p[1], 3.5, 3.5, heapDark
	gellipse junk, p[0], p[1], 2.6, 2.6, [160, 166, 176, 255]
	gellipse junk, p[0], p[1], 1.6, 1.6, [80, 84, 92, 255]
	gput junk, p[0] - 2, p[1] + 1, [225, 230, 240, 255]
	gput junk, p[0] - 1, p[1] + 2, [225, 230, 240, 255]
end for
// a scrap of tinsel and a broken ornament
gline junk, 14, 25, 20, 20, [210, 175, 70, 255]
gput junk, 15, 25, [255, 235, 140, 255]
gput junk, 18, 21, [255, 235, 140, 255]
gellipse junk, 30, 4, 1.6, 1.6, [70, 120, 180, 255]
gput junk, 29, 3, [180, 210, 240, 255]
gput junk, 31, 5, heapDark

pile = new tk.SimpleMaterial
pile.drawTop = function
	blit junk
end function
pile.face = function(x, y)
	if y == 0 then return tk.shade(heap, 1.1)
	sx = x % 16
	// a can lying on its side
	if sx >= 2 and sx <= 6 and y >= 2 and y <= 6 then
		if sx == 2 or sx == 6 or y == 2 or y == 6 then return heapDark
		if sx == 3 then return [200, 204, 214, 255]
		if y == 4 then return [150, 52, 56, 255]   // the label
		return [120, 124, 134, 255]
	end if
	// a plank end
	if sx >= 9 and sx <= 13 and y >= 4 and y <= 6 then
		if sx == 9 then return [180, 130, 80, 255]
		return [118, 80, 46, 255]
	end if
	h = tk.hash(x, y, 31)
	if h < 0.3 then return heapDark
	if h > 0.85 then return tk.shade(heap, 0.9)
	return tk.shade(heap, 0.6)
end function
pile.leftSide = function(x, y)
	if tk.hash(x, y, 51) < 0.25 then return heapDark
	return tk.shade(heap, 0.9)
end function
pile.rightSide = function(x, y)
	if tk.hash(x, y, 52) < 0.25 then return heapDark
	return tk.shade(heap, 0.45)
end function
pile.drawCap = function
	tk.rect 0, 0, 32, 1, heapDark
end function
tk.wallPieces tk.BREAKABLE_ROW, pile

tk.shadows shadowCol

//----------------------------------------------------------------------
// Doors: crude scrap-metal slabs: rusty corrugated sheet held by an iron
// band with rivets.

tk.cell tk.TILE_COLS.doorH, 0
tk.clearCell
tk.rect 0, 7, 32, 4, shadowCol
for x in range(0, 31)
	if x % 4 == 0 then f = 1.3 else if x % 4 == 2 then f = 0.85 else f = 1.1
	if x >= 16 and x < 24 then f *= 0.8    // a patch of a different sheet
	tk.rect x, 11, 1, 7, tk.shade(rust, f)
	if x % 4 == 2 then tk.rect x, 18, 1, 4, tk.shade(rust, 0.55) else tk.rect x, 18, 1, 4, tk.shade(rust, 0.75)
end for
tk.rect 0, 11, 32, 1, tk.shade(rust, 1.5)
tk.rect 0, 14, 32, 2, iron
tk.rect 0, 14, 32, 1, tk.shade(iron, 1.4)
tk.rect 0, 18, 32, 1, tk.shade(rust, 0.95)
tk.rect 0, 21, 32, 1, tk.shade(rust, 0.4)
for x in [3, 11, 19, 27]
	tk.pixel x, 14, [225, 228, 235, 255]
	tk.rect x, 19, 2, 2, iron
	tk.pixel x, 19, [210, 214, 224, 255]
end for

tk.cell tk.TILE_COLS.doorV, 0
tk.clearCell
tk.rect 19, 0, 4, 32, shadowCol
tk.rect 12, 0, 2, 32, tk.shade(rust, 0.85)
for y in range(0, 31)
	if y % 4 == 0 then f = 1.3 else if y % 4 == 2 then f = 0.85 else f = 1.1
	if y >= 16 and y < 24 then f *= 0.8
	tk.rect 14, y, 5, 1, tk.shade(rust, f)
end for
tk.rect 14, 0, 1, 32, tk.shade(rust, 1.5)
tk.rect 18, 0, 1, 32, tk.shade(rust, 0.7)
tk.rect 16, 0, 2, 32, iron
tk.rect 16, 0, 1, 32, tk.shade(iron, 1.4)
for y in [3, 11, 19, 27]
	tk.pixel 16, y, [225, 228, 235, 255]
	tk.rect 12, y, 2, 2, iron
	tk.pixel 12, y, [210, 214, 224, 255]
end for

//----------------------------------------------------------------------
// Exit: a pit in the cave floor with a rocky rim and a ladder going down
// into it, warm light glowing at the bottom.

tk.cell tk.TILE_COLS.exit, 0
blit floorGrid(0)
tk.ellipse 16, 16, 15, 15, rockGap
rimStone = [96, 88, 84, 255]
tk.ellipse 16, 16, 14, 14, tk.shade(rimStone, 0.8)
for k in range(0, 11)    // rim stones
	a = k * pi / 6 + 0.2
	c = tk.shade(rimStone, 0.9 + 0.25 * (k % 3 == 1))
	tk.circle 16 + cos(a) * 12, 16 + sin(a) * 12, 2, c
	tk.pixel 16 + cos(a) * 12 - 1, 16 + sin(a) * 12 + 1, tk.shade(rimStone, 1.4)
end for
// the hole: the far (north) wall shows, lit by the glow from below
holeCols = [[8, 6, 10, 255], [22, 16, 18, 255], [48, 32, 26, 255], [90, 60, 34, 255]]
tk.ellipse 16, 16, 10, 10, holeCols[0]
tk.ellipse 16, 18, 8, 7, holeCols[1]
tk.ellipse 16, 20, 6, 5, holeCols[2]
tk.ellipse 16, 22, 4, 3, holeCols[3]
tk.ellipse 16, 22, 2, 1.5, [220, 160, 70, 255]
// ladder going down
lad = [150, 100, 56, 255]
tk.rect 11, 5, 1, 21, lad
tk.rect 20, 5, 1, 21, lad
tk.rect 12, 5, 1, 21, tk.shade(lad, 0.6)
tk.rect 21, 5, 1, 21, tk.shade(lad, 0.6)
for y in [7, 11, 15, 19, 23]
	tk.rect 12, y, 8, 1, tk.shade(lad, 1.15)
	tk.rect 12, y + 1, 8, 1, tk.shade(lad, 0.5)
end for

//----------------------------------------------------------------------
// Teleporter: a round riveted iron plate set in the floor, with a glowing
// purple swirl.

tk.cell tk.TILE_COLS.teleporter, 0
blit floorGrid(0)
tk.circle 16, 16, 14, [20, 20, 26, 255]
tk.circle 16, 16, 13, iron
tk.circle 15, 17, 12, tk.shade(iron, 1.2)
tk.circle 16, 16, 10, [40, 22, 60, 255]
for k in range(0, 7)    // rivets around the rim
	a = k * pi / 4 + pi / 8
	tk.pixel 16 + cos(a) * 12, 16 + sin(a) * 12, [220, 224, 232, 255]
end for
glow = [190, 110, 255, 255]
for t in range(0, 40)    // a spiral
	a = t * 0.42
	r = 1 + t * 0.21
	c = tk.mix([110, 50, 170, 255], glow, t / 40)
	tk.rect 16 + cos(a) * r - 0.5, 16 + sin(a) * r - 0.5, 2, 2, c
end for
tk.circle 16, 16, 2, [245, 220, 255, 255]

tk.standardWeb [225, 235, 215, 210]

tk.save
exit
