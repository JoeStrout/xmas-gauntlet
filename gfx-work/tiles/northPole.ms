// northPole.ms: tile set for the "northPole" theme (The North Pole Citadel),
// the grand finale: a deep red velvet carpet with a faint diamond lattice
// and tiny gold studs, walls of cream marble slabs veined in gray and
// joined with gold, trimmed with a gold molding along the top and a red
// velvet swag with gold tassels on their faces; breakable walls are stacks
// of giant gift boxes (blue, green, purple and gold paper, never red, so
// they can't be taken for the present item); gilded doors set with rubies;
// a marble staircase with a red runner as the exit; and a gold medallion
// with a glowing star as the teleporter.
//
// Run from the project folder:  ./raylib-miniscript gfx-work/tiles/northPole.ms

env.MS_IMPORT_PATH = env.MS_IMPORT_PATH + ":" + file.child(file.curdir, "gfx-work") + ":" + file.child(file.curdir, "assets")
import "util"
import "sprites"
import "tilekit"
tk = tilekit

// palette
velvet = [62, 12, 22, 255]
velvetDark = [44, 7, 15, 255]
inlay = [118, 84, 38, 255]       // dim gold, for the carpet studs
marble = [226, 218, 198, 255]
seam = [168, 156, 132, 255]
vein = [184, 180, 178, 255]
gold = [232, 188, 64, 255]
goldLight = [255, 238, 150, 255]
goldDark = [150, 102, 30, 255]
goldDeep = [96, 62, 20, 255]
red = [170, 24, 40, 255]
redLight = [212, 52, 64, 255]
redDark = [104, 12, 26, 255]
ruby = [230, 30, 60, 255]
white = [255, 255, 255, 255]

tk.begin "northPole"

//----------------------------------------------------------------------
// Floor: red velvet carpet.  A diamond lattice (period 16) of slightly
// darker pile, with a dim gold stud where the lines cross.  Only the nap
// (a faint speckle) differs between the variants, so they all join up.

floorColor = function(x, y, variant)
	d1 = (x + y) % 16
	d2 = (x - y + 32) % 16
	c = velvet
	n = tk.hash(x, y, variant + 7)
	if n < 0.12 then c = tk.shade(velvet, 0.9)
	if n > 0.93 then c = tk.shade(velvet, 1.1)
	if d1 == 0 or d2 == 0 then c = velvetDark
	if d1 == 0 and d2 == 0 then c = inlay
	return c
end function

for v in range(0, 3)
	tk.cell v, 0
	tk.fillWith function(x, y)
		return floorColor(x, y, v)
	end function
end for

//----------------------------------------------------------------------
// Walls: cream marble blocks (32x16, in running bond) with gray veins and
// gold studs at the joints; a gold molding along the north edge; a gold
// rail and red velvet swag on the face.

// a vein across each of the two blocks: y offset for each local x
veinY = function(k, lx)
	if k == 0 then return round(4 + lx * 0.22 + 1.5 * sin(lx * 0.45))
	return round(12 - lx * 0.25 + 1.2 * sin(lx * 0.6 + 1))
end function

topColor = function(x, y)
	k = floor(y / 16)
	ly = y % 16
	lx = (x - k * 16 + 32) % 32
	if ly == 0 then
		if lx == 0 then return gold
		if lx == 1 or lx == 31 then return goldDark
		return seam
	end if
	if lx == 0 then
		if ly == 1 or ly == 15 then return goldDark
		return seam
	end if
	if ly == 15 then return tk.shade(marble, 1.07)    // lit lower rim
	if lx == 1 then return tk.shade(marble, 1.05)     // lit left rim
	if lx == 31 or ly == 1 then return tk.shade(marble, 0.9)   // shaded rims
	vy = veinY(k, lx)
	if ly == vy then return vein
	if ly == vy + 1 and lx % 3 == 0 then return tk.mix(vein, marble, 0.5)
	return tk.shade(marble, 0.98 + 0.03 * k)
end function

topCache = []
for y in range(0, 31)
	row = []
	for x in range(0, 31)
		row.push topColor(x, y)
	end for
	topCache.push row
end for

wall = new tk.SimpleMaterial
wall.base = marble
wall.drawTop = function
	tk.fillWith function(x, y)
		return topCache[y][x]
	end function
end function
wall.face = function(x, y)
	sx = x % 16
	if y == 0 then return goldLight
	if y == 1 then
		if sx % 4 == 1 then return goldLight
		return gold
	end if
	if y == 7 then return goldDeep
	// red velvet swag hanging from the rail between tassels
	sag = round(1 + 2.4 * sin(sx / 16 * pi))
	if sx == 0 then
		if y <= 4 then return gold
		if y == 5 then return goldDark
	end if
	if y >= 2 and y <= 2 + sag then
		if y == 2 + sag then return redDark
		if (sx + y) % 5 == 0 then return redLight
		return red
	end if
	// marble below
	if y == 6 then return tk.shade(marble, 0.55)
	return tk.shade(marble, 0.68)
end function
wall.leftSide = function(x, y)
	if y % 16 == 0 then return gold
	if x == 0 then return tk.shade(marble, 0.78)
	return tk.shade(marble, 0.9)
end function
wall.rightSide = function(x, y)
	if y % 16 == 0 then return goldDark
	if x == 0 then return tk.shade(marble, 0.38)
	return tk.shade(marble, 0.5)
end function
wall.drawCap = function
	for h in [0, 16]
		tk.rect h, 0, 16, 1, goldLight
		tk.rect h, 1, 16, 2, gold
		tk.rect h, 3, 16, 1, goldDark
		tk.rect h, 4, 16, 1, tk.shade(marble, 0.8)
		// beads along the molding
		for b in [1, 5, 9, 13]
			tk.pixel h + b, 1, goldLight
			tk.pixel h + b + 1, 2, goldDark
		end for
	end for
end function
tk.wallPieces tk.WALL_ROW, wall

//----------------------------------------------------------------------
// Breakable walls: stacked giant gift boxes, 16 px each, with ribbons.

// [paper, ribbon] per box; boxes at (col, row) in the 2x2 top layout
papers = [
  [[40, 72, 176, 255], [215, 220, 235, 255]],    // royal blue, silver ribbon
  [[28, 120, 70, 255], [240, 200, 70, 255]],     // emerald, gold ribbon
  [[200, 150, 40, 255], [60, 90, 200, 255]],     // gold foil, blue ribbon
  [[112, 48, 150, 255], [240, 200, 70, 255]]]    // purple, gold ribbon
boxLine = [24, 14, 30, 255]

boxAt = function(bx, by)   // bx, by: 0 or 1
	return papers[bx + by * 2]
end function

gift = new tk.SimpleMaterial
gift.drawTop = function
	for by in [0, 1]
		for bx in [0, 1]
			pr = boxAt(bx, by)
			p = pr[0]
			rb = pr[1]
			x0 = bx * 16
			y0 = by * 16
			tk.rect x0, y0, 16, 16, boxLine
			tk.rect x0 + 1, y0 + 1, 14, 14, p
			// paper pattern: small diagonal dots
			for yy in range(2, 13, 4)
				for xx in range(2, 13, 4)
					tk.pixel x0 + xx + (yy / 4 % 2) * 2, y0 + yy, tk.shade(p, 1.3)
				end for
			end for
			// lit lower-left, shaded upper-right edges of the lid
			tk.rect x0 + 1, y0 + 14, 14, 1, tk.shade(p, 1.25)
			tk.rect x0 + 1, y0 + 1, 1, 14, tk.shade(p, 1.15)
			tk.rect x0 + 1, y0 + 1, 14, 1, tk.shade(p, 0.7)
			tk.rect x0 + 14, y0 + 1, 1, 14, tk.shade(p, 0.7)
			// ribbon cross
			tk.rect x0 + 7, y0 + 1, 2, 14, rb
			tk.rect x0 + 1, y0 + 7, 14, 2, rb
			tk.rect x0 + 7, y0 + 1, 1, 14, tk.shade(rb, 1.15)
			// bow
			tk.rect x0 + 5, y0 + 5, 2, 2, tk.shade(rb, 0.8)
			tk.rect x0 + 9, y0 + 5, 2, 2, tk.shade(rb, 0.8)
			tk.rect x0 + 7, y0 + 7, 2, 2, tk.shade(rb, 1.3)
		end for
	end for
	// a torn corner on one box, to look breakable
	tk.tri [17, 1], [22, 1], [17, 6], tk.shade(boxAt(1, 0)[0], 0.5)
	tk.line 22, 1, 17, 6, tk.shade(boxAt(1, 0)[0], 1.4)
	tk.line 3, 18, 6, 21, boxLine
	tk.pixel 6, 22, boxLine
end function
gift.face = function(x, y)
	pr = boxAt(floor(x / 16), 1)
	p = pr[0]
	rb = pr[1]
	sx = x % 16
	if sx == 0 or sx == 15 then return boxLine
	if y == 7 then return boxLine
	if sx == 7 or sx == 8 then return tk.shade(rb, 0.75)
	if y == 0 then return tk.shade(p, 0.9)
	if (sx + y * 2) % 6 == 0 then return tk.shade(p, 0.8)
	return tk.shade(p, 0.6)
end function
gift.leftSide = function(x, y)
	p = boxAt(0, floor(y / 16))
	ly = y % 16
	if ly == 0 or ly == 15 then return boxLine
	if ly == 7 or ly == 8 then return tk.shade(p[1], 0.9)
	return tk.shade(p[0], 0.85)
end function
gift.rightSide = function(x, y)
	p = boxAt(1, floor(y / 16))
	ly = y % 16
	if ly == 0 or ly == 15 then return boxLine
	if ly == 7 or ly == 8 then return tk.shade(p[1], 0.5)
	return tk.shade(p[0], 0.42)
end function
gift.drawCap = null
tk.wallPieces tk.BREAKABLE_ROW, gift

shadowCol = [10, 0, 5, 125]
tk.shadows shadowCol

//----------------------------------------------------------------------
// Doors: gilded slabs with a red velvet band and ruby studs.

tk.cell tk.TILE_COLS.doorH, 0
tk.clearCell
tk.rect 0, 7, 32, 4, shadowCol
tk.rect 0, 11, 32, 7, gold
tk.rect 0, 11, 32, 1, goldLight
tk.rect 0, 17, 32, 1, goldDark
tk.rect 0, 13, 32, 3, red
tk.rect 0, 13, 32, 1, redLight
tk.rect 0, 15, 32, 1, redDark
for x in [7, 15, 23, 31]
	tk.rect x, 12, 1, 6, goldDark
end for
tk.rect 0, 18, 32, 4, goldDark
tk.rect 0, 18, 32, 1, gold
tk.rect 0, 21, 32, 1, goldDeep
for x in [3, 11, 19, 27]
	tk.rect x, 19, 2, 2, ruby
	tk.pixel x, 19, [255, 170, 180, 255]
end for

tk.cell tk.TILE_COLS.doorV, 0
tk.clearCell
tk.rect 19, 0, 4, 32, shadowCol
tk.rect 12, 0, 2, 32, goldDark
tk.rect 12, 0, 1, 32, gold
tk.rect 14, 0, 5, 32, gold
tk.rect 14, 0, 1, 32, goldLight
tk.rect 18, 0, 1, 32, goldDark
tk.rect 15, 0, 3, 32, red
tk.rect 15, 0, 1, 32, redLight
tk.rect 17, 0, 1, 32, redDark
for y in [7, 15, 23, 31]
	tk.rect 14, y, 5, 1, goldDark
end for
for y in [3, 11, 19, 27]
	tk.rect 12, y, 2, 2, ruby
	tk.pixel 12, y, [255, 170, 180, 255]
end for

//----------------------------------------------------------------------
// Exit: a grand staircase going down, framed in gold, with a red runner
// held by gold stair rods, and warm light rising from below.

tk.cell tk.TILE_COLS.exit, 0
tk.fillWith function(x, y)
	return floorColor(x, y, 0)
end function
tk.rect 1, 1, 30, 30, goldDeep
tk.rect 2, 2, 28, 28, gold
tk.rect 2, 29, 28, 1, goldLight
tk.rect 2, 2, 1, 28, goldLight
tk.rect 29, 2, 1, 28, goldDark
tk.rect 4, 4, 24, 24, [10, 4, 8, 255]
// steps: nearest (bottom) lightest marble, going down into the dark
for i in range(0, 5)
	y = 4 + i * 4
	f = 0.12 + i * 0.17
	c = tk.shade(marble, f)
	tk.rect 4, y, 24, 4, c
	if i > 0 then tk.rect 4, y, 24, 1, tk.shade(marble, f + 0.15)
	// the runner
	tk.rect 10, y, 12, 4, tk.shade(red, 0.25 + i * 0.16)
	if i > 0 then
		tk.rect 10, y, 12, 1, tk.shade(redLight, 0.25 + i * 0.16)
		tk.rect 9, y + 1, 14, 1, tk.shade(gold, 0.3 + i * 0.14)   // stair rod
	end if
end for
tk.rect 4, 4, 24, 1, [10, 4, 8, 255]
// a glowing arrow pointing down the stairs
tk.tri [11, 14], [21, 14], [16, 8], goldLight
tk.rect 15, 14, 3, 6, goldLight
tk.pixel 16, 9, white

//----------------------------------------------------------------------
// Teleporter: a gold medallion set in the carpet, with a glowing star.

tk.cell tk.TILE_COLS.teleporter, 0
tk.fillWith function(x, y)
	return floorColor(x, y, 0)
end function
tk.circle 16, 16, 14, goldDeep
tk.circle 16, 16, 13, gold
tk.ring 16, 16, 13, goldDark
tk.circle 16, 16, 10, goldDark
tk.circle 16, 16, 9, [30, 60, 140, 255]
tk.circle 16, 16, 6, [70, 140, 230, 255]
tk.circle 16, 16, 3, [170, 225, 255, 255]
// beads on the rim
for k in range(0, 11)
	a = k * pi / 6
	tk.pixel 16 + cos(a) * 12, 16 + sin(a) * 12, goldLight
end for
// an eight-pointed star
for k in range(0, 3)
	a = k * pi / 4
	tk.line 16 - cos(a) * 8, 16 - sin(a) * 8, 16 + cos(a) * 8, 16 + sin(a) * 8, [230, 245, 255, 255]
end for
tk.line 16, 7, 16, 25, white
tk.line 7, 16, 25, 16, white
tk.circle 16, 16, 1, white

tk.standardWeb [250, 244, 225, 215]

tk.save
exit
