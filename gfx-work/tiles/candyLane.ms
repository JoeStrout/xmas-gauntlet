// candyLane.ms: tile set for the "candyLane" theme (Candy Cane Lane): a
// dark plum floor with faint broad candy stripes and sugar sparkles,
// peppermint walls (red-and-white candy-cane stripes, glossy), stacked
// sugared gumdrops as breakable walls, mint-green striped candy sticks as
// doors, a chocolate-wafer stairway in a gold frame as the exit, and
// big peppermint swirl candies as teleporter pads.
//
// Run from the project folder:  ./raylib-miniscript gfx-work/tiles/candyLane.ms

env.MS_IMPORT_PATH = env.MS_IMPORT_PATH + ":" + file.child(file.curdir, "gfx-work") + ":" + file.child(file.curdir, "assets")
import "util"
import "sprites"
import "tilekit"
tk = tilekit

// palette
plum = [50, 28, 50, 255]
plumStripe = [66, 35, 63, 255]
plumLine = [42, 23, 42, 255]
sugar = [120, 92, 120, 255]
red = [206, 34, 52, 255]
redDark = [150, 20, 40, 255]
white = [240, 232, 236, 255]
whiteShade = [212, 200, 210, 255]
mint = [36, 170, 104, 255]
gold = [240, 200, 70, 255]
choc = [96, 56, 36, 255]
gumBg = [36, 18, 34, 255]
gumColors = [[80, 200, 90, 255], [170, 80, 220, 255], [255, 150, 40, 255], [250, 220, 60, 255], [240, 70, 120, 255]]
shadowCol = [15, 0, 25, 125]

tk.begin "candyLane"

//----------------------------------------------------------------------
// Floor: dark plum with broad, faint diagonal candy stripes (period 16, so
// they run on across tiles), a faint seam on the top/left edges, and sugar
// sparkles that differ per variant.

floorColor = function(x, y)
	d = (x + y) % 16
	if d < 6 then c = plumStripe else c = plum
	if d == 0 or d == 5 then c = tk.mix(plum, plumStripe, 0.5)
	if x == 0 or y == 0 then c = tk.shade(c, 0.85)
	return c
end function

for v in range(0, 3)
	tk.cell v, 0
	tk.fillWith @floorColor
	for k in range(0, 6)
		x = 2 + floor(tk.hash(k, v, 21) * 28)
		y = 2 + floor(tk.hash(k, v, 22) * 28)
		tk.pixel x, y, sugar
	end for
end for
// small variant touches: a few colored sprinkles, very muted
tk.cell 2, 0
tk.rect 10, 20, 2, 1, [92, 60, 70, 255]
tk.rect 22, 9, 1, 2, [60, 76, 84, 255]
tk.cell 3, 0
tk.rect 17, 14, 2, 1, [90, 78, 52, 255]

//----------------------------------------------------------------------
// Walls: peppermint.  The top is red-and-white diagonal candy-cane
// stripes (period 8, so it tiles both ways); the front face has stripes
// slanting the other way, like the side of a candy-cane rod.

stripe = function(d, r, w)
	// d = 0..7 position across a stripe pair
	if d < 3 then return r
	if d == 3 then return tk.mix(r, w, 0.5)
	return w
end function

wall = new tk.SimpleMaterial
wideStripe = function(d)
	// d = 0..15: a 6 px red band and a 10 px white band, with shading
	if d == 0 then return redDark
	if d < 6 then return red
	if d == 6 then return tk.mix(red, white, 0.45)
	if d == 15 then return whiteShade
	return white
end function
wall.drawTop = function
	tk.fillWith function(x, y)
		return wideStripe((x + y) % 16)
	end function
	// glossy glints, same in every quarter
	for p in [[9, 12], [25, 28], [25, 12], [9, 28]]
		tk.pixel p[0], p[1], [255, 255, 255, 255]
	end for
end function
wall.face = function(x, y)
	if y == 0 then return [255, 246, 250, 255]
	c = wideStripe((x - y + 64) % 16)
	f = 0.72
	if y == 1 then f = 0.9
	if y == FACE_H - 1 then f = 0.5
	return tk.shade(c, f)
end function
FACE_H = tk.FACE_H
wall.leftSide = function(x, y)
	c = wideStripe((y + 64) % 16)
	if x == 0 then return tk.shade(c, 1.0)
	return tk.shade(c, 0.85)
end function
wall.rightSide = function(x, y)
	c = wideStripe((y + 64) % 16)
	if x == 0 then return tk.shade(c, 0.32)
	return tk.shade(c, 0.45)
end function
wall.drawCap = function
	// a thin dark rim along the north edge, so the wall top reads crisply
	tk.rect 0, 0, 32, 1, tk.shade(redDark, 0.6)
end function
tk.wallPieces tk.WALL_ROW, wall

//----------------------------------------------------------------------
// Breakable walls: stacked, sugared gumdrops in assorted colors, on a
// staggered 8 px grid.

gumMask = [
  "........",
  "..####..",
  ".######.",
  ".######.",
  ".######.",
  ".######.",
  "..####..",
  "........"]

gumTop = function(x, y)
	row = floor(y / 8)
	xx = (x + (row % 2) * 4) % 32
	col = floor(xx / 8)
	lx = xx % 8
	ly = y % 8
	if gumMask[ly][lx] != "#" then return gumBg
	base = gumColors[(col * 3 + row * 2) % gumColors.len]
	f = 1.0
	if lx <= 2 and ly >= 4 then f = 1.2         // lit lower left
	if lx >= 5 and ly <= 2 then f = 0.7         // shaded upper right
	if ly == 6 or (lx == 1 and ly >= 2) then f = 1.05
	if ly == 1 or lx == 6 then f = 0.7
	c = tk.shade(base, f)
	if lx == 2 and ly == 4 then c = tk.mix(base, [255, 255, 255, 255], 0.6)
	// sugar crystals
	if tk.hash(x, y, 7) < 0.12 then c = tk.mix(c, [255, 255, 255, 255], 0.45)
	return c
end function

pile = new tk.SimpleMaterial
pile.drawTop = function
	tk.fillWith @gumTop
end function
pile.face = function(x, y)
	// a row of gumdrops seen from the side: domes 8 px wide
	col = floor(x / 8)
	lx = x % 8
	base = gumColors[(col * 3 + 1) % gumColors.len]
	inDome = false
	if y == 1 then inDome = lx >= 3 and lx <= 4
	if y == 2 then inDome = lx >= 2 and lx <= 5
	if y >= 3 and y <= 6 then inDome = lx >= 1 and lx <= 6
	if not inDome then
		if y == 7 then return tk.shade(gumBg, 0.7)
		return gumBg
	end if
	f = 0.72
	if lx <= 2 then f = 0.85
	if lx == 6 then f = 0.55
	if y == 6 then f *= 0.8
	c = tk.shade(base, f)
	if (lx == 2 and y == 3) then c = tk.mix(base, [255, 255, 255, 255], 0.5)
	return c
end function
pile.leftSide = function(x, y)
	if y % 8 == 0 or y % 8 == 7 then return gumBg
	c = gumColors[(floor(y / 8) * 2 + 3) % gumColors.len]
	return tk.shade(c, 0.85)
end function
pile.rightSide = function(x, y)
	if y % 8 == 0 or y % 8 == 7 then return tk.shade(gumBg, 0.7)
	c = gumColors[(floor(y / 8) * 2 + 1) % gumColors.len]
	return tk.shade(c, 0.42)
end function
tk.wallPieces tk.BREAKABLE_ROW, pile

tk.shadows shadowCol

//----------------------------------------------------------------------
// Doors: mint-green and white striped candy sticks with gold bands.

mintStripe = function(d)
	if d < 3 then return mint
	if d == 3 then return tk.mix(mint, white, 0.5)
	return white
end function

tk.cell tk.TILE_COLS.doorH, 0
tk.clearCell
tk.rect 0, 7, 32, 4, shadowCol
for x in range(0, 31)
	for y in range(11, 17)
		c = mintStripe((x + y) % 8)
		f = 1.0
		if y == 11 then f = 1.15
		if y == 17 then f = 0.85
		tk.pixel x, y, tk.shade(c, f)
	end for
	for y in range(18, 21)
		c = mintStripe((x - y + 64) % 8)
		tk.pixel x, y, tk.shade(c, 0.65 - 0.05 * (y - 18))
	end for
end for
for x in [6, 22]
	tk.rect x, 11, 3, 11, gold
	tk.rect x, 11, 1, 11, [255, 240, 170, 255]
	tk.rect x + 2, 11, 1, 11, [180, 130, 40, 255]
	tk.rect x, 18, 3, 4, tk.shade(gold, 0.7)
end for

tk.cell tk.TILE_COLS.doorV, 0
tk.clearCell
tk.rect 19, 0, 4, 32, shadowCol
for y in range(0, 31)
	for x in range(12, 18)
		c = mintStripe((x + y) % 8)
		if x < 14 then f = 0.85 else f = 1.0
		if x == 14 then f = 1.15
		if x == 18 then f = 0.8
		tk.pixel x, y, tk.shade(c, f)
	end for
end for
for y in [6, 22]
	tk.rect 12, y, 7, 3, gold
	tk.rect 12, y, 7, 1, [255, 240, 170, 255]
	tk.rect 12, y + 2, 7, 1, [180, 130, 40, 255]
	tk.rect 12, y, 2, 3, tk.shade(gold, 0.8)
end for

//----------------------------------------------------------------------
// Exit: chocolate-wafer stairs going down into the dark, in a gold
// frame, with a glowing arrow.

tk.cell tk.TILE_COLS.exit, 0
tk.fillWith @floorColor
// a gold-trimmed frame (so it can't be mistaken for a bit of wall)
tk.rect 2, 2, 28, 28, [120, 80, 30, 255]
tk.rect 2, 2, 27, 27, gold
tk.rect 2, 28, 27, 1, [255, 240, 170, 255]
tk.rect 2, 2, 1, 27, [255, 240, 170, 255]
tk.rect 4, 4, 24, 24, [60, 34, 20, 255]
stepCols = [[14, 6, 10, 255], [34, 16, 16, 255], [58, 30, 22, 255], [86, 48, 30, 255], [118, 70, 42, 255], [154, 96, 58, 255]]
for i in range(0, 5)
	c = stepCols[i]
	tk.rect 4, 4 + i * 4, 24, 4, c
	if i > 0 then
		tk.rect 4, 4 + i * 4, 24, 1, tk.shade(c, 1.35)   // lit step edge
		for x in range(6, 26, 4)                          // wafer grid marks
			tk.pixel x, 6 + i * 4, tk.shade(c, 0.75)
		end for
	end if
end for
arrow = [255, 220, 120, 255]
tk.tri [11, 19], [21, 19], [16, 13], arrow
tk.rect 14, 19, 4, 6, arrow
tk.rect 14, 24, 4, 1, tk.shade(arrow, 0.8)

//----------------------------------------------------------------------
// Teleporter: a big peppermint swirl candy lying on the floor.

tk.cell tk.TILE_COLS.teleporter, 0
tk.fillWith @floorColor
tk.circle 17, 17, 14, [20, 8, 20, 255]          // shadow under the candy
tk.fillWith function(x, y)
	dx = x - 15.5
	dy = y - 15.5
	r = sqrt(dx * dx + dy * dy)
	if r > 14 then return null
	if r > 13 then return tk.shade(redDark, 0.8)    // rim
	a = atan(dy, dx)
	// pinwheel swirl: 6 red wedges, twisting with radius
	t = (a / (2 * pi) * 6 + r / 9 + 12) % 1
	if t < 0.5 then c = red else c = white
	if r < 3.5 then c = [255, 250, 252, 255]
	f = 1.0
	if dx < -2 and dy > 2 then f = 1.08                   // lit lower left
	if dx > 3 and dy < -3 then f = 0.82                   // shaded upper right
	return tk.shade(c, f)
end function
tk.pixel 10, 20, [255, 255, 255, 255]
tk.pixel 11, 21, [255, 255, 255, 255]
tk.circle 15.5, 15.5, 2, [150, 255, 210, 255]     // a minty glow in the middle

//----------------------------------------------------------------------
// Web: spun sugar threads.

tk.standardWeb [255, 236, 210, 210]

tk.save
exit
