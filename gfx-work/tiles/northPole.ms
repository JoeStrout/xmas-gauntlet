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
// Breakable walls: the walls above, cracked and chipped (see tilekit).

tk.crackedWalls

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
