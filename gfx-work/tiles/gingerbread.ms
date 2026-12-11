// gingerbread.ms: tile set for the "gingerbread" theme (The Gingerbread
// Kingdom): a dark chocolate-bar floor (raised squares in shallow grooves),
// gingerbread-cookie walls with white icing piping and gumdrops along their
// faces and frosting dripping over their tops, slabs of peppermint bark
// (white chocolate with crushed candy, cracked into shards) as breakable
// walls, candy-cane-striped bars as doors, cookie steps going down as the
// exit, frosted sugar cookies as teleporter pads, and spun-sugar webs.
//
// Run from the project folder:  ./raylib-miniscript gfx-work/tiles/gingerbread.ms

env.MS_IMPORT_PATH = env.MS_IMPORT_PATH + ":" + file.child(file.curdir, "gfx-work") + ":" + file.child(file.curdir, "assets")
import "util"
import "sprites"
import "tilekit"
tk = tilekit

// palette
choc = [60, 35, 27, 255]
chocLit = [72, 43, 32, 255]
chocDark = [45, 26, 21, 255]
groove = [38, 22, 18, 255]
cookie = [150, 80, 38, 255]
cookieDark = [112, 56, 26, 255]
cookieSpot = [128, 66, 30, 255]
icing = [248, 246, 240, 255]
icingShade = [206, 204, 222, 255]
gumdrops = [[230, 50, 60, 255], [70, 190, 80, 255], [250, 200, 50, 255], [90, 160, 240, 255]]
bark = [232, 222, 210, 255]
barkShade = [196, 182, 172, 255]
mint = [214, 36, 52, 255]
mintPink = [240, 140, 150, 255]
darkChoc = [70, 38, 28, 255]
caneRed = [205, 30, 45, 255]
caneWhite = [240, 236, 236, 255]
shadowCol = [15, 4, 0, 125]

// a better-scattered random number for (x, y) than tk.hash, which streaks
rnd = function(x, y, seed)
	v = sin(x * 12.9898 + y * 78.233 + seed * 37.719) * 43758.5453
	return v - floor(v)
end function

tk.begin "gingerbread"

//----------------------------------------------------------------------
// Floor: a chocolate bar.  Each tile holds four 16x16 raised squares,
// lit on the lower-left bevel, shaded on the upper-right, with a groove
// along the tile's top and left edges (and so between every square).  The
// layout is the same in all four variants; only the squares' shading and
// a couple of tiny touches differ.

floorColor = function(x, y, variant)
	lx = x % 16
	ly = y % 16
	if lx == 0 or ly == 0 then return groove
	f = 0.95 + 0.1 * tk.hash(floor(x / 16), floor(y / 16), variant + 7)
	if lx == 1 or ly == 15 then return tk.shade(chocLit, f)
	if lx == 15 or ly == 1 then return tk.shade(chocDark, f)
	return tk.shade(choc, f)
end function

for v in range(0, 3)
	tk.cell v, 0
	tk.fillWith function(x, y)
		return floorColor(x, y, v)
	end function
end for
// tiny touches, away from the edges
tk.cell 1, 0     // a cocoa crumb
tk.pixel 22, 7, chocDark
tk.pixel 23, 7, chocLit
tk.cell 2, 0     // a scuff on one square
tk.line 6, 22, 9, 25, tk.shade(choc, 0.88)
tk.cell 3, 0     // a couple of sugar grains
tk.pixel 9, 6, tk.shade(choc, 1.45)
tk.pixel 25, 21, tk.shade(choc, 1.45)

//----------------------------------------------------------------------
// Walls: gingerbread cookie.  The top is baked cookie with darker flecks
// and a few docker holes; open to the north, frosting drips over the top;
// the front face has a line of icing piping and a gumdrop every 16 px.

wall = new tk.SimpleMaterial
wall.base = cookie
wall.drawTop = function
	tk.fillWith function(x, y)
		h = rnd(x, y, 3)
		m = rnd(floor(x / 4) % 8, floor(y / 4) % 8, 4)   // broad mottling
		base = tk.shade(cookie, 0.95 + 0.08 * m)
		if h < 0.08 then return cookieSpot
		if h > 0.95 then return tk.shade(cookie, 1.12)
		return base
	end function
	// docker holes, arranged to repeat cleanly
	for p in [[6, 6], [22, 9], [13, 21], [28, 25]]
		tk.rect p[0], p[1], 2, 2, cookieDark
		tk.pixel p[0] + 1, p[1], tk.shade(cookieDark, 0.85)
		tk.rect p[0] - 1, p[1] + 2, 2, 1, tk.shade(cookie, 1.12)   // lit lower-left lip
		tk.pixel p[0] - 1, p[1] + 1, tk.shade(cookie, 1.12)
	end for
end function
wall.face = function(x, y)
	if y == 0 then return tk.shade(cookie, 1.2)
	sx = x % 8
	// icing piping: a band of scallops
	if y == 1 then return icing
	if y == 2 and sx >= 1 and sx <= 6 then return icing
	if y == 2 then return icingShade
	if y == 3 and sx >= 2 and sx <= 5 then return icingShade
	// a gumdrop every 16 px
	gx = x % 16 - 8
	if y >= 4 and y <= 6 and gx >= -1 and gx <= 1 then
		g = gumdrops[floor(x / 16) % 2]
		if y == 4 and gx != 0 then return tk.shade(cookie, 0.62)
		if y == 4 then return tk.shade(g, 1.3)
		if gx == -1 then return tk.shade(g, 1.15)
		return g
	end if
	if y == 7 then return tk.shade(cookie, 0.5)
	if tk.hash(x, y, 9) < 0.08 then return tk.shade(cookieSpot, 0.62)
	return tk.shade(cookie, 0.62)
end function
wall.leftSide = function(x, y)
	if x == 0 then return tk.shade(cookie, 0.95)
	return tk.shade(cookie, 0.82)
end function
wall.rightSide = function(x, y)
	if x == 0 then return tk.shade(cookie, 0.36)
	return tk.shade(cookie, 0.45)
end function
wall.drawCap = function
	for h in [0, 16]
		tk.rect h, 0, 16, 3, icing
		tk.rect h, 3, 16, 1, icingShade
		// drips, the same in each half
		tk.rect h + 2, 3, 3, 2, icing
		tk.pixel h + 3, 5, icing
		tk.pixel h + 3, 6, icingShade
		tk.rect h + 9, 3, 2, 1, icing
		tk.pixel h + 9, 4, icingShade
		tk.rect h + 12, 3, 3, 3, icing
		tk.rect h + 13, 6, 1, 2, icing
		tk.pixel h + 13, 8, icingShade
		tk.pixel h + 6, 1, [255, 255, 255, 255]
	end for
end function
tk.wallPieces tk.WALL_ROW, wall

//----------------------------------------------------------------------
// Breakable walls: peppermint bark.  White chocolate full of crushed red
// peppermint, cracked into shards; the face shows the white layer over
// dark chocolate.

// crack polylines; each touches the cell edge at matching points so the
// top tiles with itself
cracks = [
  [[0, 9], [6, 11], [13, 8], [21, 12], [27, 10], [32, 9]],
  [[0, 24], [8, 22], [17, 26], [25, 23], [32, 24]],
  [[10, 0], [12, 5], [11, 9]],
  [[11, 25], [9, 29], [10, 32]],
  [[21, 12], [24, 17], [25, 23]],
  [[6, 11], [3, 17], [4, 23]]]

// crushed peppermint in 2x2 chunks, wrapping at the cell edge
mintAt = function(x, y)
	h = rnd(floor(x / 2) % 16, floor(y / 2) % 16, 5)
	if h < 0.09 then return mint
	if h < 0.14 then return mintPink
	return null
end function

piece = new tk.SimpleMaterial
piece.base = bark
piece.drawTop = function
	tk.fillWith function(x, y)
		c = mintAt(x, y)
		if c then
			if (x + y) % 2 then return tk.shade(c, 0.85)
			return c
		end if
		if rnd(x, y, 9) < 0.1 then return tk.shade(bark, 0.96)
		return bark
	end function
	for c in cracks
		for i in range(0, c.len - 2)
			a = c[i]
			b = c[i + 1]
			// a lit edge below-left of each crack, then the crack itself
			tk.line a[0] - 1, a[1] + 1, b[0] - 1, b[1] + 1, barkShade
			tk.line a[0], a[1], b[0], b[1], darkChoc
		end for
	end for
end function
piece.face = function(x, y)
	if y == 0 then return [250, 244, 236, 255]
	if y <= 3 then
		c = mintAt(x, y + 7)
		if c then return tk.shade(c, 0.8)
		return barkShade
	end if
	// a jagged boundary between the white layer and the chocolate
	if y == 4 and (x * 7) % 5 < 2 then return barkShade
	if (x % 11 == 5) and y >= 4 then return tk.shade(darkChoc, 0.6)   // cracks
	if y == 7 then return tk.shade(darkChoc, 0.7)
	return darkChoc
end function
piece.leftSide = function(x, y)
	if mintAt(x + 5, y) then return tk.shade(mint, 0.85)
	return tk.shade(bark, 0.88)
end function
piece.rightSide = function(x, y)
	if mintAt(x + 9, y) then return tk.shade(mint, 0.5)
	return tk.shade(bark, 0.55)
end function
piece.drawCap = function
end function
tk.wallPieces tk.BREAKABLE_ROW, piece

tk.shadows shadowCol

//----------------------------------------------------------------------
// Doors: candy-cane bars, red and white stripes (the keys are candy canes).

stripe = function(x, y)
	if (x + y) % 8 < 4 then return caneRed
	return caneWhite
end function

tk.cell tk.TILE_COLS.doorH, 0
tk.clearCell
tk.rect 0, 7, 32, 4, shadowCol
for y in range(11, 21)
	for x in range(0, 31)
		c = stripe(x, y)
		if y == 11 then
			c = tk.shade(c, 1.1)
		else if y >= 18 then
			c = tk.shade(c, 0.68)
			if y == 21 then c = tk.shade(c, 0.8)
		else if y == 17 then
			c = tk.shade(c, 0.9)
		end if
		tk.pixel x, y, c
	end for
end for
for x in range(0, 31)   // glossy highlight
	tk.blendPixel x, 13, [255, 255, 255, 110]
end for

tk.cell tk.TILE_COLS.doorV, 0
tk.clearCell
tk.rect 19, 0, 4, 32, shadowCol
for y in range(0, 31)
	for x in range(12, 18)
		c = stripe(x, y)
		if x <= 13 then
			c = tk.shade(c, 0.8)
		else if x == 18 then
			c = tk.shade(c, 0.78)
		end if
		tk.pixel x, y, c
	end for
	tk.blendPixel 15, y, [255, 255, 255, 110]
end for

//----------------------------------------------------------------------
// Exit: cookie steps going down into the dark, in an icing frame.

tk.cell tk.TILE_COLS.exit, 0
tk.fillWith function(x, y)
	return floorColor(x, y, 0)
end function
tk.rect 2, 2, 28, 28, icingShade
tk.rect 3, 3, 26, 26, icing
tk.rect 3, 3, 26, 1, [255, 255, 255, 255]
for k in range(0, 5)    // piped dots around the frame
	tk.pixel 4 + k * 5, 2, icing
	tk.pixel 4 + k * 5, 29, icingShade
end for
stepCols = [[14, 8, 8, 255], [38, 20, 14, 255], [66, 36, 20, 255], [100, 54, 26, 255], [136, 74, 34, 255], [176, 100, 48, 255]]
for i in range(0, 5)
	y = 5 + i * 4
	c = stepCols[i]
	tk.rect 5, y, 22, 4, c
	if i > 0 then tk.rect 5, y, 22, 1, tk.shade(c, 1.35)   // lit step edge
	if i > 1 then tk.rect 5, y + 1, 22, 1, tk.mix(icing, c, 0.55)   // a line of icing on each step
end for
tk.rect 5, 5, 1, 24, [20, 10, 10, 255]
tk.rect 26, 5, 1, 24, [20, 10, 10, 255]
tk.tri [12, 20], [20, 20], [16, 14], [255, 235, 160, 255]
tk.rect 15, 20, 2, 5, [255, 235, 160, 255]

//----------------------------------------------------------------------
// Teleporter: a big frosted sugar cookie with sprinkles and a glowing
// center.

tk.cell tk.TILE_COLS.teleporter, 0
tk.fillWith function(x, y)
	return floorColor(x, y, 0)
end function
tk.circle 16, 17, 14, [120, 70, 34, 255]       // cookie edge (shadowed side)
tk.circle 15, 16, 14, [214, 160, 92, 255]       // sugar cookie
tk.circle 15, 16, 11, [240, 150, 196, 255]      // pink frosting
tk.ring 15, 16, 11, [200, 100, 150, 255]
tk.circle 15, 16, 6, [150, 220, 255, 255]       // magic glow
tk.circle 15, 16, 4, [210, 245, 255, 255]
tk.circle 15, 16, 2, [255, 255, 255, 255]
sprinkleCols = [[255, 255, 255, 255], [90, 200, 255, 255], [255, 230, 80, 255], [120, 220, 120, 255]]
k = 0
for a in range(0, 11)
	ang = a * pi / 6 + 0.2
	r = 8.5 + (a % 2)
	x = round(15 + cos(ang) * r)
	y = round(16 + sin(ang) * r)
	c = sprinkleCols[a % 4]
	if a % 2 then tk.rect x, y, 2, 1, c else tk.rect x, y, 1, 2, c
end for

tk.standardWeb [255, 236, 190, 210]   // spun sugar

tk.save
exit
