// snowmen.ms: tile set for the "snowmen" theme (Snowman Uprising): a snowy
// field at dusk.  The floor is trampled snow in deep blue-violet shadow
// (dark, so the white Snow Goons stand out), the walls are snow-brick forts
// with a soft snow lip and icicles, the breakable walls are stacks of
// snowballs, the doors are wooden sled-board gates with a candy-striped rail,
// the exit is a hole in a frozen pond with ice steps down into the water's
// glow, and the teleporter is a little round frozen pond with a snowflake.
//
// Run from the project folder:  ./raylib-miniscript gfx-work/tiles/snowmen.ms

env.MS_IMPORT_PATH = env.MS_IMPORT_PATH + ":" + file.child(file.curdir, "gfx-work") + ":" + file.child(file.curdir, "assets")
import "util"
import "sprites"
import "tilekit"
tk = tilekit

// palette
duskSnow = [46, 52, 88, 255]       // floor base
duskLit = [58, 66, 106, 255]       // lit side of lumps
duskDark = [36, 40, 72, 255]       // shaded side of lumps, footprints
brickTop = [194, 210, 238, 255]
brickJoint = [126, 146, 192, 255]
faceCol = [128, 150, 198, 255]
faceJoint = [82, 98, 150, 255]
snow = [246, 250, 255, 255]
snowShade = [184, 202, 236, 255]
icicle = [170, 230, 255, 255]
ball = [184, 196, 226, 255]
ballGap = [52, 58, 96, 255]
carrot = [240, 128, 30, 255]
wood = [120, 74, 40, 255]
stripeRed = [214, 34, 44, 255]
white = [255, 255, 255, 255]
shadowCol = [8, 6, 28, 125]

tk.begin "snowmen"

//----------------------------------------------------------------------
// Floor: trampled snow at dusk.  The base color is the same all along the
// edges; each variant has a few soft lumps (lit on their lower left, shaded
// on the upper right) placed inside the tile, and one has faint footprints.

lumpSets = [
  [[8, 9, 5, 3], [22, 20, 6, 3], [11, 25, 4, 2]],
  [[20, 8, 5, 2], [9, 19, 6, 3], [24, 26, 3, 2]],
  [[15, 14, 7, 3], [6, 26, 4, 2], [26, 6, 3, 2]],
  [[7, 7, 4, 2], [21, 15, 5, 3], [13, 25, 6, 2]]]

floorColor = function(x, y, v)
	c = duskSnow
	for L in lumpSets[v]
		dx = (x - L[0]) / L[2]
		dy = (y - L[1]) / L[3]
		d = dx * dx + dy * dy
		if d <= 1 then
			// lit lower-left, shaded upper-right
			s = dy - dx
			if s > 0.45 then return duskLit
			if s < -0.55 then return duskDark
			return tk.mix(duskSnow, duskLit, 0.4)
		end if
	end for
	// faint sparkle of frost, sparse and never on the edge
	if x > 0 and y > 0 and x < 31 and y < 31 and tk.hash(x, y, v + 7) < 0.012 then
		return [92, 104, 150, 255]
	end if
	return c
end function

for v in range(0, 3)
	tk.cell v, 0
	tk.fillWith function(x, y)
		return floorColor(x, y, v)
	end function
end for
// faint boot prints in variant 1
tk.cell 1, 0
for p in [[4, 4], [9, 9]]
	tk.ellipse p[0] + 20, p[1] + 1, 1.5, 2.5, duskDark
end for

//----------------------------------------------------------------------
// Walls: snow-brick fort.  Packed snow blocks (16 x 8, running bond) on
// top, blue-shaded front face with icicles, a soft snow lip on the north.

fort = new tk.SimpleMaterial
fort.drawTop = function
	tk.fillWith function(x, y)
		row = floor(y / 8)
		ly = y % 8
		off = (row % 2) * 8
		lx = (x - off + 32) % 16
		if ly == 7 or lx == 0 then return brickJoint
		bi = floor(((x - off + 32) % 32) / 16)
		f = 0.97 + 0.06 * tk.hash(bi, row, 3)
		if ly == 6 or lx == 1 then return tk.mix(brickTop, snow, 0.5)   // lit lower-left
		if ly == 0 or lx == 15 then return tk.mix(brickTop, brickJoint, 0.35)  // shaded upper-right
		return tk.shade(brickTop, f)
	end function
end function
fort.face = function(x, y)
	if y == 0 then return snow
	// icicles hanging from the top edge
	ix = x % 16
	if (ix == 4 and y <= 4) or (ix == 11 and y <= 3) or (ix == 5 and y <= 2) then
		if y == 1 then return white
		return icicle
	end if
	if y == 7 then return tk.shade(faceJoint, 0.8)
	if y == 4 then return faceJoint
	if y < 4 and x % 16 == 0 then return faceJoint
	if y > 4 and (x + 8) % 16 == 0 then return faceJoint
	if y == 3 or y == 6 then return tk.shade(faceCol, 0.9)
	return faceCol
end function
fort.leftSide = function(x, y)
	if y % 8 == 7 then return brickJoint
	if x == 0 then return tk.mix(brickTop, snow, 0.5)
	return brickTop
end function
fort.rightSide = function(x, y)
	if y % 8 == 7 then return faceJoint
	if x == 0 then return tk.shade(faceCol, 0.7)
	return tk.shade(faceCol, 0.85)
end function
fort.drawCap = function
	for h in [0, 16]
		tk.rect h, 0, 16, 3, snow
		tk.circle h + 4, 3, 2, snow
		tk.circle h + 12, 3, 2, snow
		tk.rect h + 2, 5, 4, 1, snowShade
		tk.rect h + 10, 5, 4, 1, snowShade
		tk.pixel h + 8, 3, snowShade
		tk.pixel h + 8, 4, snowShade
	end for
end function
tk.wallPieces tk.WALL_ROW, fort

//----------------------------------------------------------------------
// Breakable walls: stacked snowballs, in rows 8 px apart, each row offset
// by half a ball; dark gaps between, lit lower-left.

ballShade = function(dx, dy, r)
	// dx, dy from the ball's center; r its radius.  null outside.
	d = dx * dx + dy * dy
	if d > r * r then return null
	s = (dy - dx) / r      // + toward lower left
	if s > 0.9 then return snow
	if s > 0.2 then return tk.shade(ball, 1.1)
	if s < -0.9 then return tk.shade(ball, 0.7)
	if s < -0.3 then return tk.shade(ball, 0.85)
	return ball
end function

stack = new tk.SimpleMaterial
stack.drawTop = function
	tk.fillWith function(x, y)
		row = floor(y / 8)
		off = (row % 2) * 4
		cx = floor(((x - off + 32) % 32) / 8) * 8 + 3.5 + off
		dx = ((x - cx + 48) % 32) - 16
		c = ballShade(dx, (y % 8) - 3.5, 4)
		if c == null then return ballGap
		return c
	end function
	// a couple of cracks: these balls are loosely packed
	tk.line 9, 2, 11, 4, tk.shade(ball, 0.6)
	tk.line 25, 18, 27, 19, tk.shade(ball, 0.6)
end function
stack.face = function(x, y)
	if y == 0 then return ballGap
	dx = (x % 8) - 3.5
	c = ballShade(dx, y - 4, 4)
	if c == null then return tk.shade(ballGap, 0.7)
	return tk.shade(c, 0.78)
end function
stack.leftSide = function(x, y)
	if y % 8 == 0 then return ballGap
	return tk.shade(ball, 1.05)
end function
stack.rightSide = function(x, y)
	if y % 8 == 0 then return tk.shade(ballGap, 0.7)
	return tk.shade(ball, 0.6)
end function
tk.wallPieces tk.BREAKABLE_ROW, stack

tk.shadows shadowCol

//----------------------------------------------------------------------
// Doors: a gate of dark wooden boards with a red-and-white candy-striped
// rail along the top, matching the candy-cane keys.

tk.cell tk.TILE_COLS.doorH, 0
tk.clearCell
tk.rect 0, 7, 32, 4, shadowCol
tk.rect 0, 11, 32, 7, tk.shade(wood, 1.1)
for x in [0, 8, 16, 24]
	tk.rect x, 11, 1, 7, tk.shade(wood, 0.7)    // board joints
end for
for x in range(0, 31)                             // candy-striped rail
	if floor((x + 2) / 4) % 2 then c = stripeRed else c = white
	tk.rect x, 13, 1, 3, c
end for
tk.rect 0, 11, 32, 1, tk.shade(wood, 1.45)
tk.rect 0, 16, 32, 1, tk.shade(wood, 0.8)
tk.rect 0, 18, 32, 4, tk.shade(wood, 0.7)
tk.rect 0, 18, 32, 1, tk.shade(wood, 0.95)
for x in [3, 11, 19, 27]
	tk.rect x, 19, 2, 2, [200, 210, 230, 255]     // bolt heads
	tk.pixel x, 20, [110, 120, 150, 255]
end for

tk.cell tk.TILE_COLS.doorV, 0
tk.clearCell
tk.rect 19, 0, 4, 32, shadowCol
tk.rect 12, 0, 2, 32, tk.shade(wood, 0.95)
tk.rect 14, 0, 5, 32, tk.shade(wood, 1.1)
for y in [7, 15, 23, 31]
	tk.rect 14, y, 5, 1, tk.shade(wood, 0.7)
end for
for y in range(0, 31)
	if floor((y + 2) / 4) % 2 then c = stripeRed else c = white
	tk.rect 15, y, 3, 1, c
end for
tk.rect 14, 0, 1, 32, tk.shade(wood, 1.45)
tk.rect 18, 0, 1, 32, tk.shade(wood, 0.75)
for y in [3, 11, 19, 27]
	tk.rect 12, y, 2, 2, [200, 210, 230, 255]
end for

//----------------------------------------------------------------------
// Exit: a hole cut in a frozen pond, with ice steps going down into the
// glowing water and an arrow pointing in.

tk.cell tk.TILE_COLS.exit, 0
tk.fillWith function(x, y)
	return floorColor(x, y, 0)
end function
pond = [70, 120, 180, 255]
tk.ellipse 16, 16, 15, 15, [150, 200, 240, 255]   // pale ice rim
tk.ellipse 16, 16, 14, 14, pond
tk.ellipse 16, 16, 11, 11, tk.shade(pond, 0.6)
// steps: top dark (deep), bottom light (near)
stepCols = [[6, 14, 34, 255], [14, 36, 70, 255], [30, 70, 120, 255], [60, 120, 180, 255], [120, 190, 240, 255]]
for i in range(0, 4)
	y = 7 + i * 4
	tk.rect 8, y, 16, 4, stepCols[i]
	if i > 0 then tk.rect 8, y, 16, 1, tk.shade(stepCols[i], 1.35)
end for
tk.rect 7, 7, 1, 20, [20, 40, 80, 255]
tk.rect 24, 7, 1, 20, [20, 40, 80, 255]
tk.tri [11, 17], [21, 17], [16, 23], [255, 235, 120, 255]
tk.rect 14, 11, 4, 6, [255, 235, 120, 255]
// sparkles of ice on the rim
tk.pixel 5, 9, white
tk.pixel 27, 22, white

//----------------------------------------------------------------------
// Teleporter: a small round frozen pond with a magic snowflake in the ice.

tk.cell tk.TILE_COLS.teleporter, 0
tk.fillWith function(x, y)
	return floorColor(x, y, 0)
end function
tk.circle 16, 16, 14, snowShade      // snowy bank around it
tk.circle 16, 16, 13, snow
tk.circle 16, 16, 11, [60, 150, 220, 255]
tk.circle 16, 16, 9, [90, 190, 245, 255]
tk.ring 16, 16, 7, [160, 230, 255, 255]
for k in range(0, 2)
	a = k * pi / 3 + pi / 6
	tk.line 16 - cos(a) * 8, 16 - sin(a) * 8, 16 + cos(a) * 8, 16 + sin(a) * 8, white
end for
tk.circle 16, 16, 2, white
// a carrot left on the bank
tk.line 23, 27, 27, 25, carrot, 2
tk.pixel 28, 24, [60, 170, 60, 255]

tk.standardWeb [225, 240, 255, 210]

tk.save
exit
