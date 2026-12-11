// aurora.ms: tile set for the "aurora" theme (The Aurora Labyrinth): a
// starlit midnight-purple floor of ice slabs with faint star specks;
// faceted walls of violet crystal-ice shot through with a turquoise aurora
// shimmer, a glowing rim and runes along their faces; breakable walls of
// fractured, glowing mint-green crystal; rune-carved indigo-and-gold seals
// as doors; a starry pit as the exit; and glowing rune circles as
// teleporter pads.
//
// Run from the project folder:  ./raylib-miniscript gfx-work/tiles/aurora.ms

env.MS_IMPORT_PATH = env.MS_IMPORT_PATH + ":" + file.child(file.curdir, "gfx-work") + ":" + file.child(file.curdir, "assets")
import "util"
import "sprites"
import "tilekit"
tk = tilekit

// palette
night = [26, 17, 50, 255]        // floor
seam = [14, 8, 30, 255]
speck = [78, 66, 130, 255]
starDim = [120, 150, 200, 255]
violet = [112, 58, 190, 255]
violetDark = [52, 24, 104, 255]
turq = [54, 206, 210, 255]
turqPale = [170, 250, 240, 255]
mint = [92, 236, 176, 255]
mintDark = [24, 96, 92, 255]
crack = [10, 30, 40, 255]
gold = [246, 204, 80, 255]
goldPale = [255, 244, 180, 255]
indigo = [48, 36, 104, 255]
white = [255, 255, 255, 255]
shadowCol = [6, 2, 22, 130]

// little rune glyphs, 3 wide by 5 tall
runes = [
  ["X.X", ".X.", "XXX", ".X.", "X.X"],
  [".X.", "XXX", ".X.", "X.X", "X.X"],
  ["XX.", "X.X", "XX.", "X.X", "XX."],
  ["X..", "XX.", "X.X", "XX.", "X.."],
  [".XX", "X..", ".X.", "..X", "XX."],
  ["X.X", "XXX", "X.X", ".X.", ".X."]]

// Draw rune i with its top-left at (x, y) in the current cell.
drawRune = function(i, x, y, c)
	g = runes[i % runes.len]
	for r in range(0, 4)
		for k in range(0, 2)
			if g[r][k] == "X" then tk.pixel x + k, y + r, c
		end for
	end for
end function

// 4-point sparkle
sparkle = function(x, y, c, arm=1)
	tk.pixel x, y, white
	for d in range(1, arm)
		cc = c
		if d > 1 then cc = tk.shade(c, 0.7)
		tk.pixel x - d, y, cc
		tk.pixel x + d, y, cc
		tk.pixel x, y - d, cc
		tk.pixel x, y + d, cc
	end for
end function

tk.begin "aurora"

//----------------------------------------------------------------------
// Floor: one smooth ice slab per tile, edged by a dark seam on the top and
// left (the lit bottom/left rims sit next to it), with faint frost streaks
// and dim star specks frozen in the ice.  The edges are the same in all
// variants, so any two join up.

floorColor = function(x, y, v)
	if x == 0 or y == 0 then return seam
	f = 1.0
	if x == 1 or y == 31 then f = 1.18        // lit lower-left rim
	if y == 1 or x == 31 then f = 0.85        // shaded upper-right rim
	// faint diagonal frost streaks, shifted per variant (kept off the rims)
	if f == 1.0 then
		d = (x + y * 2 + v * 11) % 23
		if d == 0 then f = 1.07
		if d == 1 and tk.hash(x, y, v) < 0.6 then f = 1.035
	end if
	c = tk.shade(night, f)
	// a gentle aurora tint across part of the slab
	if f == 1.0 and (x - y + 40 + v * 7) % 37 < 3 then c = tk.mix(c, [30, 40, 70, 255], 0.5)
	return c
end function

for v in range(0, 3)
	tk.cell v, 0
	tk.fillWith function(x, y)
		return floorColor(x, y, v)
	end function
	for k in range(0, 5)
		px = 3 + floor(tk.hash(k, v, 21) * 26)
		py = 3 + floor(tk.hash(k, v, 37) * 26)
		tk.pixel px, py, speck
	end for
end for
// a few faint stars, one per variant at most, kept small
tk.cell 1, 0
tk.pixel 21, 9, starDim
tk.pixel 20, 9, speck
tk.pixel 22, 9, speck
tk.pixel 21, 8, speck
tk.pixel 21, 10, speck
tk.cell 2, 0
tk.pixel 9, 22, starDim
tk.cell 3, 0
tk.pixel 12, 13, speck
tk.pixel 25, 24, starDim

//----------------------------------------------------------------------
// Walls: faceted violet crystal-ice.  The top is a lattice of diamond
// facets (period 16) colored by an aurora band that drifts from violet to
// turquoise (period 32 across, 16 down), with a little star at the heart
// of one diamond per tile.  The front face glows: a bright rim, a band of
// turquoise light, and carved runes.

auroraT = function(x, y)
	return 0.5 + 0.5 * sin(2 * pi * (x + 2 * y) / 32)
end function

wall = new tk.SimpleMaterial
wall.drawTop = function
	tk.fillWith function(x, y)
		// position within a 16x16 diamond cell, centered at (8, 8)
		lx = (x % 16) - 8 + 0.5
		ly = (y % 16) - 8 + 0.5
		ax = abs(lx)
		ay = abs(ly)
		base = tk.mix(violet, turq, auroraT(x, y) * 0.75)
		// the diamond's edge (|lx| + |ly| == 8): a dark groove
		s = ax + ay
		if s >= 7.5 and s <= 8.5 then return tk.shade(base, 0.55)
		if s > 8.5 then
			// the corners between diamonds belong to the neighboring diamonds;
			// reflect into them
			lx = -lx + 8 * sign(lx)
			ly = -ly + 8 * sign(ly)
		end if
		// pyramid facets: which face are we on?  lit from lower left
		if abs(lx) > abs(ly) then
			if lx < 0 then f = 1.18 else f = 0.82    // west lit, east shaded
		else
			if ly > 0 then f = 1.3 else f = 0.92     // south lit, north dim
		end if
		c = tk.shade(base, f)
		// a pale ridge along the lit facet seam
		if abs(abs(lx) - abs(ly)) < 0.6 and lx < 0 and ly > 0 then c = tk.mix(c, turqPale, 0.45)
		return c
	end function
	// a glowing star in one diamond per tile
	sparkle 8, 8, turqPale, 2
	tk.pixel 24, 24, turqPale
end function
wall.face = function(x, y)
	if y == 0 then return turqPale                       // bright rim
	if y == 1 then return tk.mix(turq, violet, 0.2)
	// runes, one every 16 px, alternating designs
	rx = x % 16 - 6
	if rx >= 0 and rx <= 2 and y >= 2 and y <= 6 then
		g = runes[floor(x / 16) * 2 % runes.len]
		if g[y - 2][rx] == "X" then return turq
	end if
	c = tk.mix(violetDark, violet, (7 - y) / 10)
	if x % 16 == 0 or x % 16 == 13 then c = tk.shade(c, 0.75)   // crystal joints
	return c
end function
wall.leftSide = function(x, y)
	if x == 0 then return tk.mix(violet, turqPale, 0.35)
	return tk.shade(tk.mix(violet, turq, 0.3), 1.05)
end function
wall.rightSide = function(x, y)
	if x == 0 then return tk.shade(violetDark, 0.7)
	return violetDark
end function
wall.drawCap = function
	// a thin glowing frost rim along the north edge
	for h in [0, 16]
		tk.rect h, 0, 16, 1, tk.mix(turq, turqPale, 0.5)
		tk.pixel h + 4, 1, turqPale
		tk.pixel h + 11, 1, tk.mix(turq, turqPale, 0.3)
	end for
end function
tk.wallPieces tk.WALL_ROW, wall

//----------------------------------------------------------------------
// Breakable walls: fractured, glowing mint crystal.  The top is broken
// into shards (a wrapping Voronoi pattern, so it tiles), each shard shaded
// a bit differently, with dark cracks between them and a glint on each.

shardPts = [[4, 5], [15, 2], [26, 7], [9, 15], [21, 14], [30, 21], [3, 25], [14, 26], [24, 29]]

shardAt = function(x, y)
	best = 9999
	second = 9999
	bi = 0
	for i in shardPts.indexes
		p = shardPts[i]
		dx = abs(x - p[0])
		dx = min(dx, 32 - dx)
		dy = abs(y - p[1])
		dy = min(dy, 32 - dy)
		d = sqrt(dx * dx + dy * dy)
		if d < best then
			second = best
			best = d
			bi = i
		else if d < second then
			second = d
		end if
	end for
	return [bi, second - best]
end function

shardTop = []   // precomputed colors, 32x32
for y in range(0, 31)
	for x in range(0, 31)
		s = shardAt(x + 0.5, y + 0.5)
		if s[1] < 1.1 then
			c = crack
		else
			f = 0.78 + 0.4 * tk.hash(s[0], 3, 9)
			c = tk.shade(tk.mix(mint, turq, tk.hash(s[0], 5, 2) * 0.6), f)
			// lit lower-left inside each shard, near the crack
			if s[1] < 2.2 then
				p = shardPts[s[0]]
				if x + 0.5 < p[0] or y + 0.5 > p[1] then c = tk.shade(c, 1.2) else c = tk.shade(c, 0.75)
			end if
		end if
		shardTop.push c
	end for
end for

pile = new tk.SimpleMaterial
pile.drawTop = function
	tk.fillWith function(x, y)
		return shardTop[y * 32 + x]
	end function
	for p in shardPts
		tk.pixel p[0] - 1, p[1] + 1, [230, 255, 245, 255]   // glints
	end for
end function
pile.face = function(x, y)
	if y == 0 then return [200, 255, 230, 255]
	// jagged vertical fractures every 8 px
	jx = (x + floor(y / 2) * ((floor(x / 8) % 2) * 2 - 1)) % 8
	if jx == 0 then return crack
	if y == 4 and x % 16 < 9 then return crack
	f = 0.7 - y * 0.03
	if jx == 1 then f += 0.25
	return tk.shade(tk.mix(mint, turq, (x % 16) / 24), f)
end function
pile.leftSide = function(x, y)
	if y % 8 == 3 then return crack
	return tk.shade(mint, 0.9)
end function
pile.rightSide = function(x, y)
	if y % 8 == 3 then return crack
	return mintDark
end function
tk.wallPieces tk.BREAKABLE_ROW, pile

tk.shadows shadowCol

//----------------------------------------------------------------------
// Doors: rune-carved seals of dark indigo stone banded with gold, glowing
// gold runes along the top.

doorTop = tk.shade(indigo, 1.25)
tk.cell tk.TILE_COLS.doorH, 0
tk.clearCell
tk.rect 0, 7, 32, 4, shadowCol
tk.rect 0, 11, 32, 7, doorTop
tk.rect 0, 11, 32, 1, gold
tk.rect 0, 17, 32, 1, tk.shade(gold, 0.7)
for k in range(0, 3)
	drawRune k * 2 + 1, k * 8 + 3, 12, goldPale
end for
tk.rect 0, 18, 32, 4, tk.shade(indigo, 0.75)
tk.rect 0, 18, 32, 1, tk.shade(indigo, 0.95)
for x in [7, 15, 23, 31]
	tk.rect x, 18, 1, 4, tk.shade(indigo, 0.5)
end for
for x in [3, 11, 19, 27]
	tk.rect x, 19, 2, 2, gold
	tk.pixel x, 19, goldPale
end for

tk.cell tk.TILE_COLS.doorV, 0
tk.clearCell
tk.rect 19, 0, 4, 32, shadowCol
tk.rect 12, 0, 2, 32, tk.shade(indigo, 0.95)
tk.rect 14, 0, 5, 32, doorTop
tk.rect 14, 0, 1, 32, gold
tk.rect 18, 0, 1, 32, tk.shade(gold, 0.7)
for k in range(0, 3)
	drawRune k * 2 + 2, 15, k * 8 + 1, goldPale
end for
for y in [3, 11, 19, 27]
	tk.rect 12, y, 2, 2, gold
	tk.pixel 12, y, goldPale
end for

//----------------------------------------------------------------------
// Exit: a square pit dropping into a starry void, its rim of pale crystal
// stepping down into the dark, with a gold arrow pointing in.

tk.cell tk.TILE_COLS.exit, 0
tk.fillWith function(x, y)
	return floorColor(x, y, 0)
end function
tk.rect 1, 1, 30, 30, tk.shade(gold, 0.55)          // gold-rimmed frame
tk.rect 2, 2, 28, 28, gold
tk.rect 2, 29, 28, 1, goldPale
tk.rect 2, 2, 1, 28, goldPale
steps = [[200, 186, 236, 255], [138, 120, 196, 255], [84, 66, 150, 255], [44, 30, 92, 255]]
for i in steps.indexes
	m = 3 + i * 3
	tk.rect m, m, 32 - 2 * m, 32 - 2 * m, steps[i]
	// lit lower-left edge of each step
	tk.rect m, 32 - m - 1, 32 - 2 * m, 1, tk.shade(steps[i], 1.2)
	tk.rect m, m, 1, 32 - 2 * m, tk.shade(steps[i], 1.1)
end for
// void at the bottom, with stars far below
tk.rect 14, 14, 4, 4, [4, 2, 12, 255]
tk.pixel 15, 16, [220, 230, 255, 255]
tk.pixel 17, 14, [150, 170, 220, 255]
// gold chevrons on the steps, pointing in from all four sides
arrow = function(x, y, dx, dy)
	for k in range(0, 2)
		for j in range(-k, k)
			if dy then tk.pixel x + j, y - dy * k, gold else tk.pixel x - dx * k, y + j, gold
		end for
	end for
end function
arrow 16, 7, 0, 1
arrow 16, 24, 0, -1
arrow 7, 16, 1, 0
arrow 24, 16, -1, 0

//----------------------------------------------------------------------
// Teleporter: a raised rune circle.  An outer ring of turquoise light with
// runes between two bands, a violet disc inside, and a bright eight-point
// star at the center.

tk.cell tk.TILE_COLS.teleporter, 0
tk.fillWith function(x, y)
	return floorColor(x, y, 0)
end function
tk.circle 17, 15, 15, shadowCol           // cast shadow, up and right
tk.circle 16, 16, 15, tk.shade(turq, 0.45)     // raised edge
tk.circle 16, 16, 14, tk.shade(turq, 0.8)
tk.circle 16, 16, 13, [20, 40, 70, 255]       // rune band
tk.ring 16, 16, 13, turqPale
tk.ring 16, 16, 9, turq
// runes around the band: little glyphs at 8 points
for k in range(0, 7)
	a = k * pi / 4 + pi / 8
	cx = 16 + cos(a) * 11
	cy = 16 + sin(a) * 11
	tk.pixel cx, cy, turqPale
	tk.pixel cx + 0.6 * cos(a + pi / 2), cy + 0.6 * sin(a + pi / 2), turq
	if k % 2 then tk.pixel cx - cos(a), cy - sin(a), turq else tk.pixel cx + cos(a), cy + sin(a), turq
end for
tk.circle 16, 16, 8, [110, 50, 190, 255]   // violet disc
tk.circle 16, 16, 6, [150, 80, 220, 255]
// eight-point star
for k in range(0, 3)
	a = k * pi / 4
	r = 7
	if k % 2 then r = 5
	c = turqPale
	if k % 2 then c = [220, 180, 255, 255]
	tk.line 16 - cos(a) * r, 16 - sin(a) * r, 16 + cos(a) * r, 16 + sin(a) * r, c
end for
tk.circle 16, 16, 2, turqPale
tk.pixel 16, 16, white

tk.standardWeb [225, 215, 255, 210]

tk.save
exit
