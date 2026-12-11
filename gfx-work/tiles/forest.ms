// forest.ms: tile set for the "forest" theme (The Enchanted Forest): a dark
// woodland path of earth, fallen needles and specks of snow; walls of dense
// snow-laden fir boughs (with the odd glass ornament), showing a skirt of
// low boughs and trunks on their front face; thorny bramble thickets with
// red berries as breakable walls; birch-log gates tied with red ribbon and
// a brass padlock as doors; a burrow under the tree roots with steps down
// as the exit; and a fairy ring of toadstools around glowing moss as the
// teleporter pad.
//
// Run from the project folder:  ./raylib-miniscript gfx-work/tiles/forest.ms

env.MS_IMPORT_PATH = env.MS_IMPORT_PATH + ":" + file.child(file.curdir, "gfx-work") + ":" + file.child(file.curdir, "assets")
import "util"
import "sprites"
import "tilekit"
tk = tilekit

// palette
earth = [48, 40, 35, 255]
needle = [56, 44, 32, 255]
needleDark = [28, 22, 20, 255]
fleck = [70, 74, 88, 255]
snow = [226, 236, 250, 255]
snowLit = [246, 250, 255, 255]
snowShade = [160, 180, 214, 255]
fir = [36, 92, 62, 255]
firDark = [16, 50, 36, 255]
firDeep = [8, 26, 22, 255]
trunk = [86, 56, 40, 255]
bramble = [138, 66, 78, 255]
brambleLit = [186, 108, 112, 255]
brambleBg = [44, 22, 32, 255]
thorn = [226, 200, 180, 255]
berry = [232, 36, 48, 255]
birch = [222, 218, 206, 255]
birchMark = [40, 36, 40, 255]
ribbon = [206, 32, 44, 255]
brass = [236, 190, 64, 255]
shadowCol = [4, 6, 14, 125]

// positive modulo
wrap = function(v, m)
	return (v % m + m) % m
end function

tk.begin "forest"

//----------------------------------------------------------------------
// Floor: dark earth with fallen needles and a few flecks of snow.  The
// texture is one 32x32 wrap-around pattern shared by all four variants (so
// any two join up); each variant only adds a small touch in the middle.

needles = []   // [x, y, dx, dy, color]
for k in range(0, 13)
	x = floor(tk.hash(k, 1, 7) * 32)
	y = floor(tk.hash(k, 2, 7) * 32)
	dir = floor(tk.hash(k, 3, 7) * 4)
	dx = [1, 1, 0, -1][dir]
	dy = [0, 1, 1, 1][dir]
	if k % 3 == 0 then c = needleDark else c = needle
	needles.push [x, y, dx, dy, c]
end for

floorBase = function(x, y)
	n = tk.hash(x, y, 3)
	f = 0.94 + 0.1 * n
	// soft mottling, wrapping every 32 px
	f += 0.05 * sin(x / 32 * 2 * pi + 1) * cos(y / 32 * 2 * pi)
	c = tk.shade(earth, f)
	if n > 0.985 then c = fleck
	return c
end function

drawFloor = function(v)
	tk.fillWith @floorBase
	for nd in needles
		for j in range(0, 2)
			tk.pixel wrap(nd[0] + nd[2] * j, 32), wrap(nd[1] + nd[3] * j, 32), nd[4]
		end for
	end for
end function

for v in range(0, 3)
	tk.cell v, 0
	drawFloor v
end for
tk.cell 1, 0      // a small pine cone
tk.rect 14, 13, 3, 4, [70, 48, 34, 255]
tk.pixel 15, 12, [70, 48, 34, 255]
tk.pixel 14, 14, needleDark
tk.pixel 16, 15, needleDark
tk.pixel 15, 17, needleDark
tk.cell 2, 0      // a patch of old snow
tk.rect 10, 18, 6, 1, [62, 64, 76, 255]
tk.rect 11, 17, 3, 1, [62, 64, 76, 255]
tk.pixel 12, 18, fleck
tk.cell 3, 0      // a pebble and a twig
tk.rect 20, 9, 2, 2, [64, 60, 58, 255]
tk.pixel 20, 9, [84, 80, 76, 255]
tk.line 8, 22, 12, 20, [60, 44, 34, 255]
tk.pixel 10, 20, [60, 44, 34, 255]

//----------------------------------------------------------------------
// Walls: dense snow-laden fir boughs, overlapping like scales, in rows
// 8 px apart, each row offset by half a bough.  Lower boughs (nearer the
// viewer) overlap the ones above.

boughAt = function(x, y)
	// returns [dx, dy, e, row, k] of the front-most bough covering (x, y)
	best = null
	for r in range(0, 3)
		cy = r * 8 + 3
		dy = wrap(y - cy + 16, 32) - 16
		if dy < -6 or dy > 6 then continue
		for k in range(0, 1)
			cx = (r % 2) * 8 + k * 16 + 8
			dx = wrap(x - cx + 16, 32) - 16
			e = (dx / 9.5) * (dx / 9.5) + (dy / 6.5) * (dy / 6.5)
			if e > 1 then continue
			if best == null or dy < best[1] then best = [dx, dy, e, r, k]
		end for
	end for
	return best
end function

wallTop = function(x, y)
	b = boughAt(x, y)
	if b == null then return firDeep
	dx = b[0]
	dy = b[1]
	e = b[2]
	// the needle tips at the bottom of a bough, where the next bough in
	// front begins, are in its shade
	below = boughAt(x, y + 1)
	if below != null and below[3] != b[3] then
		if (x % 2) == 0 then return firDeep
		return firDark
	end if
	// snow lies along the top of each bough; its lower edge is ragged
	edge = -3 + floor(tk.hash(wrap(x, 32), b[3], 21) * 2) + (abs(dx) < 4)
	if dy < edge then
		if dy == edge - 1 then return snowShade             // underside of the snow
		if dx < -3 then return snowLit                      // lit left
		return snow
	end if
	// green needles in chevrons, like the twigs of a fir branch
	m = wrap(abs(dx) - dy, 3)
	if m == 0 then return firDark
	if dx < 0 and m == 1 then return tk.shade(fir, 1.2)
	return fir
end function

topCache = []
for y in range(0, 31)
	row = []
	for x in range(0, 31)
		row.push wallTop(x, y)
	end for
	topCache.push row
end for

wall = new tk.SimpleMaterial
wall.drawTop = function
	for y in range(0, 31)
		row = topCache[y]
		for x in range(0, 31)
			tk.pixel x, y, row[x]
		end for
	end for
	// the odd ornament hung in the boughs
	for o in [[5, 15, [220, 40, 50, 255]], [22, 29, [240, 196, 70, 255]], [28, 6, [90, 160, 240, 255]]]
		tk.rect o[0], o[1], 2, 2, o[2]
		tk.pixel o[0], o[1] + 1, tk.shade(o[2], 1.3)
		tk.pixel o[0] + 1, o[1], tk.shade(o[2], 0.6)
		tk.pixel o[0] + 1, o[1] - 1, [200, 200, 210, 255]
	end for
end function
wall.face = function(x, y)
	// low boughs hanging over a dark underwood, with trunks
	sx = x % 8
	tip = 3 + abs(sx - 3.5) * -0.6 + 2   // bough tips: lowest in the middle
	if y == 0 then
		if sx == 0 then return snowShade
		return snow
	end if
	if y == 1 then
		if sx == 2 or sx == 5 then return snow
		return firDark
	end if
	if y <= tip then
		if (x + y) % 3 == 0 then return firDark
		if sx < 3 then return tk.shade(fir, 1.15)
		return fir
	end if
	if x % 16 == 11 or x % 16 == 12 then   // trunks
		if x % 16 == 11 then return trunk
		return tk.shade(trunk, 0.7)
	end if
	if y == 7 then return firDark
	return firDeep
end function
wall.leftSide = function(x, y)
	if y % 8 == 3 or y % 8 == 4 then return tk.mix(snow, snowShade, 0.3)
	if (y + x) % 3 == 0 then return fir
	return tk.shade(fir, 1.2)
end function
wall.rightSide = function(x, y)
	if y % 8 == 3 then return tk.shade(snowShade, 0.65)
	if (y + x) % 3 == 0 then return firDeep
	return firDark
end function
wall.drawCap = function
	for h in [0, 16]
		tk.rect h, 0, 16, 3, snowLit
		tk.rect h, 3, 16, 1, snow
		tk.rect h + 3, 4, 5, 1, snow
		tk.rect h + 4, 5, 3, 1, snowShade
		tk.rect h + 11, 4, 3, 1, snowShade
		tk.rect h, 0, 16, 1, snow
	end for
end function
tk.wallPieces tk.WALL_ROW, wall

//----------------------------------------------------------------------
// Breakable walls: bramble thickets.  Thorny stems wind through a dark
// tangle, with frost and red berries.

stems = function(x, y)
	// distance-ish tests against a few wrapping curves; returns 0 (none),
	// 1 (stem), 2 (lit upper edge of a stem)
	curves = [[6, 4, 0], [17, 3, 2.1], [27, 4, 4.2]]
	for c in curves
		fy = c[0] + c[1] * sin(x / 32 * 2 * pi + c[2])
		d = y - fy
		if d >= -0.5 and d < 1.5 then
			if d < 0.5 then return 2
			return 1
		end if
	end for
	// two stems running diagonally the other way
	for c in [[4, 3], [20, 3]]
		fx = c[0] + y + c[1] * sin(y / 32 * 4 * pi)
		d = wrap(x - fx + 16, 32) - 16
		if d >= -0.5 and d < 1.5 then
			if d < 0.5 then return 2
			return 1
		end if
	end for
	return 0
end function

brambleTop = function(x, y)
	s = stems(x, y)
	if s == 2 then return brambleLit
	if s == 1 then return bramble
	// dark tangle with fine twigs
	if (x * 3 + y * 5) % 11 == 0 then return tk.shade(bramble, 0.6)
	return brambleBg
end function

bCache = []
for y in range(0, 31)
	row = []
	for x in range(0, 31)
		row.push brambleTop(x, y)
	end for
	bCache.push row
end for

pile = new tk.SimpleMaterial
pile.drawTop = function
	for y in range(0, 31)
		row = bCache[y]
		for x in range(0, 31)
			tk.pixel x, y, row[x]
		end for
	end for
	// thorns along the stems
	for t in [[3, 5], [12, 2], [25, 9], [9, 18], [29, 16], [17, 26], [5, 29], [22, 21], [14, 11]]
		tk.pixel t[0], t[1], thorn
	end for
	// berries
	for p in [[7, 12], [26, 3], [19, 15], [2, 22], [12, 27], [28, 26]]
		tk.rect p[0], p[1], 2, 2, berry
		tk.pixel p[0], p[1] + 1, [255, 140, 140, 255]
	end for
	// frost
	for p in [[16, 6], [30, 12], [6, 25], [21, 30], [10, 8]]
		tk.pixel p[0], p[1], snowShade
	end for
end function
pile.face = function(x, y)
	if y == 0 then return brambleLit
	// crossing stems
	a = (x + y) % 8
	b = (x - y + 32) % 8
	if a == 0 then return bramble
	if b == 0 then return tk.shade(bramble, 0.8)
	if a == 4 and y == 3 then return thorn
	if b == 4 and y == 5 and x % 16 < 8 then return berry
	return tk.shade(brambleBg, 0.8)
end function
pile.leftSide = function(x, y)
	if (y + x) % 5 == 0 then return brambleLit
	return tk.shade(bramble, 0.85)
end function
pile.rightSide = function(x, y)
	if (y + x) % 5 == 0 then return tk.shade(bramble, 0.6)
	return tk.shade(brambleBg, 0.9)
end function
pile.drawCap = function
	for h in [0, 16]
		tk.rect h, 0, 16, 1, snowShade
		tk.rect h + 2, 1, 4, 1, snowShade
		tk.rect h + 10, 1, 3, 1, snowShade
		tk.rect h + 3, 0, 2, 1, snow
	end for
end function
tk.wallPieces tk.BREAKABLE_ROW, pile

tk.shadows shadowCol

//----------------------------------------------------------------------
// Doors: birch-log gates, bound with red ribbon, with a brass padlock.

tk.cell tk.TILE_COLS.doorH, 0
tk.clearCell
tk.rect 0, 7, 32, 4, shadowCol
tk.rect 0, 11, 32, 7, birch
tk.rect 0, 11, 32, 1, tk.shade(birch, 0.8)
tk.rect 0, 16, 32, 2, tk.shade(birch, 1.08)
tk.rect 0, 18, 32, 4, tk.shade(birch, 0.62)
tk.rect 0, 21, 32, 1, tk.shade(birch, 0.45)
for m in [[2, 13, 3], [9, 15, 2], [20, 12, 3], [26, 16, 2], [24, 19, 2], [5, 19, 3]]
	tk.rect m[0], m[1], m[2], 1, birchMark
end for
for x in [0, 31]    // ribbon wrapped around at each end, so joins look bound
	tk.rect x, 11, 1, 11, ribbon
end for
// padlock hanging on the front
tk.rect 13, 15, 6, 1, tk.shade(brass, 0.7)
tk.rect 14, 14, 1, 2, tk.shade(brass, 0.7)
tk.rect 17, 14, 1, 2, tk.shade(brass, 0.7)
tk.rect 13, 16, 6, 6, brass
tk.rect 13, 16, 1, 6, tk.shade(brass, 1.15)
tk.rect 18, 16, 1, 6, tk.shade(brass, 0.7)
tk.rect 15, 18, 2, 1, [40, 26, 10, 255]
tk.pixel 15, 19, [40, 26, 10, 255]

tk.cell tk.TILE_COLS.doorV, 0
tk.clearCell
tk.rect 19, 0, 4, 32, shadowCol
tk.rect 12, 0, 2, 32, tk.shade(birch, 0.9)
tk.rect 14, 0, 5, 32, birch
tk.rect 18, 0, 1, 32, tk.shade(birch, 0.78)
for m in [[15, 2, 3], [16, 9, 2], [14, 17, 3], [16, 23, 2], [12, 5, 2], [12, 26, 2]]
	tk.rect m[0], m[1], 1, m[2], birchMark
end for
for y in [0, 31]
	tk.rect 12, y, 7, 1, ribbon
end for
tk.rect 11, 13, 6, 6, brass
tk.rect 11, 13, 6, 1, tk.shade(brass, 1.15)
tk.rect 16, 13, 1, 6, tk.shade(brass, 0.7)
tk.rect 13, 15, 2, 1, [40, 26, 10, 255]
tk.pixel 13, 16, [40, 26, 10, 255]

//----------------------------------------------------------------------
// Exit: the open mouth of a burrow under the roots of a great tree, with
// earthen steps curving down into it toward warm lantern light deep inside.

tk.cell tk.TILE_COLS.exit, 0
drawFloor 0
root = [112, 78, 54, 255]
glowAt = [16, 10]
holeColor = function(x, y)
	dx = x - 16
	dy = y - 17
	ang = atan(dy, dx)
	rx = 13 + 1.2 * sin(ang * 5 + 0.7)
	ry = 12 + 1.0 * sin(ang * 4 + 2.1)
	e = (dx / rx) * (dx / rx) + (dy / ry) * (dy / ry)
	if e > 1 then return null
	// a lit tunnel arch at the far end of the stairway
	ax = x - 16
	ay = y - 10
	if ay <= 1 and ax * ax + ay * ay * 2 < 12 then
		if ax * ax + ay * ay * 2 < 4 then return [255, 240, 180, 255]
		return [246, 180, 90, 255]
	end if
	// the stairway narrows as it goes down and away from us
	half = 4 + (y - 10) * 0.45
	if y >= 11 and abs(dx) <= half then
		t = (28 - y) / 18          // nearer the light, the brighter
		edge = abs(dx) > half - 1
		m = (y - 11) % 3
		if m == 0 then
			c = tk.mix([150, 108, 70, 255], [250, 190, 110, 255], t)   // lit nosing
		else if m == 1 then
			c = tk.mix([84, 58, 42, 255], [190, 124, 64, 255], t)
		else
			c = tk.mix([30, 20, 18, 255], [90, 52, 28, 255], t)                      // riser
		end if
		if edge then c = tk.shade(c, 0.6)
		return c
	end if
	if e > 0.75 and dy < 0 then return [52, 36, 30, 255]   // far wall, in sight
	return [10, 6, 8, 255]                                // the dark of the hole
end function
tk.fillWith @holeColor
// roots arching over the far edge of the hole, with snow on them
pts = [[2, 12], [6, 6], [11, 4], [16, 3], [21, 4], [26, 6], [30, 11]]
for i in range(0, pts.len - 2)
	tk.line pts[i][0], pts[i][1] + 1, pts[i + 1][0], pts[i + 1][1] + 1, tk.shade(root, 0.6), 2
	tk.line pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1], root, 2
end for
tk.line 6, 6, 3, 22, tk.shade(root, 0.9), 2      // roots running down the sides
tk.line 26, 6, 29, 21, tk.shade(root, 0.6), 2
tk.line 11, 5, 10, 9, tk.shade(root, 0.8)        // root tendrils dangling in
tk.line 22, 5, 23, 8, tk.shade(root, 0.7)
for p in [[9, 3, 4], [15, 2, 4], [22, 3, 3], [4, 7, 2], [27, 6, 2]]
	tk.rect p[0], p[1], p[2], 1, snow
end for
tk.pixel 16, 2, snowLit
// a few snow lumps on the ground at the near lip
tk.rect 8, 29, 3, 1, snowShade
tk.rect 20, 29, 4, 1, snowShade

//----------------------------------------------------------------------
// Teleporter: a fairy ring of toadstools around a disc of glowing moss.

tk.cell tk.TILE_COLS.teleporter, 0
drawFloor 0
tk.circle 16, 16, 11, [30, 90, 90, 255]
tk.circle 16, 16, 9, [70, 180, 170, 255]
tk.circle 16, 16, 6, [140, 230, 215, 255]
tk.circle 16, 16, 3, [220, 255, 245, 255]
for p in [[16, 8], [8, 16], [24, 16], [16, 24]]
	tk.pixel p[0], p[1], [255, 255, 255, 255]
end for
for k in range(0, 7)
	a = k * pi / 4 + pi / 8
	mx = round(16 + cos(a) * 13)
	my = round(16 + sin(a) * 13)
	tk.rect mx - 1, my, 2, 2, [230, 220, 200, 255]     // stalk
	tk.rect mx - 2, my - 2, 4, 2, [214, 36, 44, 255]   // cap
	tk.pixel mx - 1, my - 2, [255, 255, 255, 255]       // spot
	tk.pixel mx - 2, my - 1, [255, 120, 120, 255]       // lit edge
end for

tk.standardWeb

tk.save
exit
