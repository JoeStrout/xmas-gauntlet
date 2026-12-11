// village.ms: tile set for the "village" theme (Christmas Village), the
// introductory level: a night-time cobblestone street dusted with snow,
// red brick cottage walls with snowy tops and a garland of colored lights
// along their faces, woodpiles (stacked firewood) as breakable walls,
// green garden gates tied with red ribbon as doors, a cellar stairway as
// the exit, and holly wreaths as teleporter pads.
//
// Run from the project folder:  ./raylib-miniscript gfx-work/tiles/village.ms

env.MS_IMPORT_PATH = env.MS_IMPORT_PATH + ":" + file.child(file.curdir, "gfx-work") + ":" + file.child(file.curdir, "assets")
import "util"
import "sprites"
import "tilekit"
tk = tilekit

// palette
stone = [56, 60, 84, 255]
gap = [28, 30, 46, 255]
dust = [84, 92, 120, 255]
brick = [150, 34, 40, 255]
mortar = [92, 22, 30, 255]
snow = [236, 242, 255, 255]
snowShade = [176, 192, 226, 255]
pine = [34, 104, 58, 255]
pineDark = [20, 66, 38, 255]
bulbs = [[255, 70, 70, 255], [255, 210, 70, 255], [90, 200, 255, 255], [120, 240, 120, 255]]
wood = [150, 98, 52, 255]
bark = [92, 58, 32, 255]
logEnd = [214, 170, 112, 255]
ring = [158, 112, 64, 255]
gold = [240, 200, 70, 255]
ribbon = [210, 36, 44, 255]

tk.begin "village"

//----------------------------------------------------------------------
// Floor: cobblestones in rows 8 px tall, joints offset row to row.  The
// layout is the same in all four variants (so any two join up); only the
// shading of stones that lie wholly inside the tile, and a few small
// touches (snow, a crack), differ.

joints = [[0, 10, 21], [5, 15, 26], [2, 13, 23], [7, 18, 28]]

// a few flecks of snow on the stones, the same in every variant
dustSpots = [3 * 100 + 2, 17 * 100 + 5, 27 * 100 + 10, 8 * 100 + 12, 22 * 100 + 19, 4 * 100 + 26, 14 * 100 + 28, 30 * 100 + 25]

// [stone index, local x, stone width, wraps the tile edge?] for column x in row r
stoneAt = function(r, x)
	js = joints[r]
	for i in range(js.len - 1, 0)
		if x >= js[i] then
			if i == js.len - 1 then nxt = js[0] + 32 else nxt = js[i + 1]
			return [i, x - js[i], nxt - js[i], nxt > 32]
		end if
	end for
	// before the first joint: part of the last stone, which wraps
	last = js[js.len - 1]
	return [js.len - 1, x + 32 - last, js[0] + 32 - last, true]
end function

floorColor = function(x, y, variant)
	r = floor(y / 8)
	ly = y % 8
	if ly == 7 then return gap
	s = stoneAt(r, x)
	lx = s[1]
	w = s[2]
	if lx == 0 then return gap   // vertical joint
	// round the corners
	if (lx == 1 or lx == w - 1) and (ly == 0 or ly == 6) then return gap
	if s[3] then f = 1 else f = 0.9 + 0.16 * tk.hash(s[0], r, variant + 3)
	if ly == 6 or lx == 1 then f *= 1.1      // lit lower-left rim
	if ly == 0 or lx == w - 1 then f *= 0.86  // shaded upper-right rim
	c = tk.shade(stone, f)
	if dustSpots.indexOf(x * 100 + y) != null then c = dust   // snow dust, same in every variant
	return c
end function

for v in range(0, 3)
	tk.cell v, 0
	tk.fillWith function(x, y)
		return floorColor(x, y, v)
	end function
end for
// variant touches, kept small and away from the edges
tk.cell 1, 0     // a little drift of snow caught in a joint
tk.rect 12, 15, 5, 1, dust
tk.rect 13, 14, 3, 1, tk.mix(dust, stone, 0.5)
tk.cell 2, 0     // a cracked stone
tk.line 16, 18, 19, 21, gap
tk.pixel 20, 21, gap
tk.cell 3, 0     // a few snowflakes
tk.pixel 9, 4, dust
tk.pixel 25, 11, dust
tk.pixel 19, 27, dust

//----------------------------------------------------------------------
// Walls: red brick, dusted with snow on top, a snow cap where open to the
// north, and a garland of colored lights along the front face.

wall = new tk.SimpleMaterial
wall.base = brick
wall.mortar = mortar
wall.drawTop = function
	tk.rect 0, 0, 32, 32, mortar
	for row in range(0, 3)
		y = row * 8
		off = (row % 2) * 8
		for k in range(0, 1)
			x0 = off + k * 16
			f = 1.0 + 0.14 * tk.hash(k, row, 11)
			c = tk.shade(brick, f)
			for xx in range(x0 + 1, x0 + 15)
				px = xx % 32
				tk.rect px, y, 1, 7, c
				tk.pixel px, y + 6, tk.shade(c, 0.85)   // shaded lower lip
			end for
			tk.pixel (x0 + 1) % 32, y, tk.shade(c, 1.15)
		end for
	end for
	// snow resting on a few bricks
	for p in [[3, 5], [21, 13], [11, 29], [27, 21]]
		tk.rect p[0], p[1], 3, 1, snowShade
		tk.rect p[0] + 1, p[1] - 1, 1, 1, snowShade
	end for
end function
wall.face = function(x, y)
	// garland: a pine swag sagging between hooks every 16 px, with bulbs
	sx = x % 16
	sag = round(1 + 2.2 * sin(sx / 16 * pi))
	if y == sag or y == sag + 1 then
		if (x + y) % 3 == 0 then return pineDark
		return pine
	end if
	if y == sag + 2 then
		if sx == 8 then return bulbs[(floor(x / 16) * 2) % 4]
		if sx == 3 or sx == 13 then return bulbs[(floor(x / 16) * 2 + 1) % 4]
	end if
	if y == 0 then return tk.shade(brick, 1.3)
	// brick courses on the face
	if y == 4 then return tk.shade(mortar, 0.7)
	if y < 4 and x % 8 == 0 then return tk.shade(mortar, 0.7)
	if y > 4 and (x + 4) % 8 == 0 then return tk.shade(mortar, 0.7)
	return tk.shade(brick, 0.62)
end function
wall.leftSide = function(x, y)
	if (y + 4) % 8 == 0 then return tk.shade(mortar, 0.9)
	return tk.shade(brick, 0.85)
end function
wall.rightSide = function(x, y)
	if (y + 4) % 8 == 0 then return tk.shade(mortar, 0.5)
	return tk.shade(brick, 0.42)
end function
wall.drawCap = function
	for h in [0, 16]
		tk.rect h, 0, 16, 4, snow
		tk.rect h, 4, 16, 1, snowShade
		// lumps and icicles, the same in each half
		tk.rect h + 2, 4, 4, 1, snow
		tk.rect h + 3, 5, 2, 1, snowShade
		tk.rect h + 10, 4, 3, 1, snow
		tk.pixel h + 11, 5, snowShade
		tk.pixel h + 11, 6, [200, 225, 255, 255]
		tk.pixel h + 7, 0, [255, 255, 255, 255]
	end for
end function
tk.wallPieces tk.WALL_ROW, wall

//----------------------------------------------------------------------
// Breakable walls: woodpiles.  The top shows split logs lying east-west,
// with snow on them; the front face shows the log ends.

pile = new tk.SimpleMaterial
pile.drawTop = function
	tk.rect 0, 0, 32, 32, tk.shade(bark, 0.55)
	for row in range(0, 3)
		y = row * 8
		// logs 16 px long, offset by half a log each row
		off = (row % 2) * 8
		for k in range(0, 1)
			x0 = off + k * 16
			f = 0.92 + 0.16 * tk.hash(k, row, 5)
			// a round log: dark at the top and bottom, highlight low (lit from below)
			sh = [0.55, 0.8, 0.95, 1.05, 1.18, 0.7]
			for xx in range(x0 + 2, x0 + 15)
				px = xx % 32
				for j in range(0, 5)
					tk.pixel px, y + 1 + j, tk.shade(wood, f * sh[j])
				end for
			end for
			// cut end at the left of each log: pale wood with a ring
			ex = (x0 + 1) % 32
			tk.rect ex, y + 2, 1, 4, logEnd
			tk.pixel ex, y + 1, tk.shade(logEnd, 0.8)
			tk.pixel (x0 + 2) % 32, y + 3, logEnd
			tk.pixel (x0 + 2) % 32, y + 4, ring
			tk.pixel (x0 + 6) % 32, y + 3, tk.shade(bark, 1.1)
			tk.pixel (x0 + 7) % 32, y + 3, tk.shade(bark, 1.1)
			tk.pixel (x0 + 11) % 32, y + 4, tk.shade(bark, 1.1)
		end for
	end for
	// snow on top
	for p in [[4, 1], [20, 9], [12, 17], [26, 25]]
		tk.rect p[0], p[1], 4, 1, snowShade
		tk.rect p[0] + 1, p[1], 2, 1, snow
	end for
end function
pile.face = function(x, y)
	// a row of log ends, 8 px apart
	lx = x % 8 - 3.5
	ly = y - 3.5
	d = lx * lx + ly * ly
	if y == 0 then return tk.shade(bark, 0.9)
	if d <= 4 then
		if d <= 1 then return ring
		return logEnd
	end if
	if d <= 9 then return tk.shade(bark, 1.15)   // bark rim
	return tk.shade(bark, 0.4)
end function
pile.leftSide = function(x, y)
	if y % 8 == 0 then return tk.shade(bark, 0.5)
	return tk.shade(wood, 0.85)
end function
pile.rightSide = function(x, y)
	if y % 8 == 0 then return tk.shade(bark, 0.3)
	return tk.shade(wood, 0.45)
end function
pile.drawCap = function
	for h in [0, 16]
		tk.rect h, 0, 16, 2, snow
		tk.rect h, 2, 16, 1, snowShade
		tk.rect h + 4, 2, 5, 1, snow
	end for
end function
tk.wallPieces tk.BREAKABLE_ROW, pile

tk.shadows [5, 5, 25, 120]

//----------------------------------------------------------------------
// Doors: green garden gates, tied with a red ribbon, gold studs.

gate = pine
gateShadow = [5, 5, 25, 120]
tk.cell tk.TILE_COLS.doorH, 0
tk.clearCell
tk.rect 0, 7, 32, 4, gateShadow
tk.rect 0, 11, 32, 7, tk.shade(gate, 1.15)
tk.rect 0, 11, 32, 1, tk.shade(gate, 1.5)
for x in [7, 15, 23, 31]
	tk.rect x, 12, 1, 6, tk.shade(gate, 0.8)   // plank joints
end for
tk.rect 0, 14, 32, 2, ribbon
tk.rect 0, 14, 32, 1, tk.shade(ribbon, 1.25)
tk.rect 0, 18, 32, 4, tk.shade(gate, 0.75)
tk.rect 0, 18, 32, 1, tk.shade(gate, 0.95)
for x in [3, 11, 19, 27]
	tk.rect x, 19, 2, 2, gold
	tk.pixel x, 19, [255, 245, 190, 255]
end for

tk.cell tk.TILE_COLS.doorV, 0
tk.clearCell
tk.rect 19, 0, 4, 32, gateShadow
tk.rect 12, 0, 2, 32, tk.shade(gate, 0.95)
tk.rect 14, 0, 5, 32, tk.shade(gate, 1.15)
tk.rect 14, 0, 1, 32, tk.shade(gate, 1.5)
for y in [7, 15, 23, 31]
	tk.rect 14, y, 5, 1, tk.shade(gate, 0.8)
end for
tk.rect 16, 0, 2, 32, ribbon
tk.rect 16, 0, 1, 32, tk.shade(ribbon, 1.25)
for y in [3, 11, 19, 27]
	tk.rect 12, y, 2, 2, gold
	tk.pixel 12, y, [255, 245, 190, 255]
end for

//----------------------------------------------------------------------
// Exit: a cellar stairway going down, in a stone frame, with warm light
// glowing from below.

tk.cell tk.TILE_COLS.exit, 0
tk.fillWith function(x, y)
	return floorColor(x, y, 0)
end function
frame = [112, 116, 140, 255]
tk.rect 2, 2, 28, 28, tk.shade(frame, 0.7)
tk.rect 3, 3, 26, 26, frame
tk.rect 3, 28, 26, 1, tk.shade(frame, 1.2)
tk.rect 3, 3, 1, 26, tk.shade(frame, 1.15)
// steps: nearest (bottom) lightest, going down into the dark at the top
stepCols = [[16, 12, 18, 255], [40, 26, 26, 255], [74, 44, 34, 255], [112, 70, 42, 255], [156, 104, 52, 255], [204, 150, 70, 255]]
for i in range(0, 5)
	y = 5 + i * 4
	c = stepCols[i]
	tk.rect 5, y, 22, 4, c
	if i > 0 then tk.rect 5, y, 22, 1, tk.shade(c, 1.3)   // lit step edge
end for
tk.rect 5, 5, 1, 24, [20, 14, 20, 255]
tk.rect 26, 5, 1, 24, [20, 14, 20, 255]
// arrow on the steps pointing down into the cellar
tk.tri [12, 20], [20, 20], [16, 14], [255, 230, 150, 255]
tk.rect 15, 20, 2, 5, [255, 230, 150, 255]

//----------------------------------------------------------------------
// Teleporter: a holly wreath lying on the cobbles, with a magic glow in
// the middle and a red bow.

tk.cell tk.TILE_COLS.teleporter, 0
tk.fillWith function(x, y)
	return floorColor(x, y, 0)
end function
glow = [140, 220, 255, 255]
tk.circle 16, 16, 14, pineDark
tk.circle 16, 16, 13, pine
for k in range(0, 15)   // leafy bumps around the wreath
	a = k * pi / 8
	r = 11 + (k % 2)
	tk.circle 16 + cos(a) * r, 16 + sin(a) * r, 2, tk.shade(pine, 1.0 + 0.25 * (k % 3 == 0))
end for
tk.circle 16, 16, 7, pineDark
tk.circle 16, 16, 6, [60, 120, 200, 255]
tk.circle 16, 16, 4, glow
tk.circle 16, 16, 2, [235, 250, 255, 255]
for p in [[6, 10], [24, 7], [27, 20], [9, 25], [17, 28], [5, 18]]   // berries
	tk.rect p[0], p[1], 2, 2, [230, 40, 50, 255]
	tk.pixel p[0], p[1], [255, 150, 150, 255]
end for
// bow at the bottom
tk.tri [16, 27], [10, 24], [10, 31], ribbon
tk.tri [16, 27], [22, 24], [22, 31], ribbon
tk.rect 15, 26, 3, 3, tk.shade(ribbon, 1.3)

tk.standardWeb

tk.save
exit
