// make_standin_art.ms: draws simple stand-in sprite sheets out of basic
// shapes, and saves them as PNGs in assets/sprites/, laid out exactly as
// assets/sprites.ms specifies.  Replace any of them with real art any time.
// (Tile sheets are drawn per level theme by the scripts in gfx-work/tiles/.)
//
// Run from the project folder (no window needed):
//     ./raylib-miniscript gfx-work/make_standin_art.ms

env.MS_IMPORT_PATH = env.MS_IMPORT_PATH + ":" + file.child(file.curdir, "assets")
import "sprites"

C = sprites.CELL   // current sheet's cell size (set by newSheet)
S = 1              // drawing scale: the shapes below are designed for 32-pixel
                   // cells, and get scaled up for the 48-pixel character sheets
OUT = "assets"

img = null
ox = 0
oy = 0
padX = 0   // extra offset of the design space within each cell
padY = 0

//----------------------------------------------------------------------
// Drawing helpers: coordinates are relative to the current cell, in a
// 32x32 design space (scaled by S).

setCell = function(col, row)
	globals.ox = col * C + padX
	globals.oy = row * C + padY
end function

newSheet = function(name)
	s = sprites.sheets[name]
	globals.C = s.cell
	globals.S = 1
	globals.padX = 0
	globals.padY = 0
	if s.cell > 32 then
		// characters: scale the 32-pixel designs up a bit, centered, and
		// nudged down so hats fit (feet end up near the bottom of the cell)
		globals.S = 1.3
		globals.padX = (s.cell - 32 * S) / 2
		globals.padY = padX + 4
	end if
	globals.img = raylib.GenImageColor(s.cols * C, s.rows * C, [0, 0, 0, 0])
	resetClipped
end function

saveSheet = function(name)
	path = file.child(OUT, sprites.sheets[name].file)
	ok = raylib.ExportImage(img, path)
	if ok then print "Wrote " + path else print "FAILED to write " + path
	raylib.UnloadImage img
end function

min = function(a, b)
	if a < b then return a else return b
end function

max = function(a, b)
	if a > b then return a else return b
end function

shade = function(c, f)
	return [min(255, round(c[0] * f)), min(255, round(c[1] * f)), min(255, round(c[2] * f)), c[3]]
end function

circle = function(x, y, r, c)
	raylib.ImageDrawCircle img, round(ox + x * S), round(oy + y * S), round(r * S), c
end function

ring = function(x, y, r, c)
	raylib.ImageDrawCircleLines img, round(ox + x * S), round(oy + y * S), round(r * S), c
end function

rect = function(x, y, w, h, c)
	raylib.ImageDrawRectangle img, round(ox + x * S), round(oy + y * S), max(1, round(w * S)), max(1, round(h * S)), c
end function

ellipse = function(x, y, rx, ry, c)
	// work in actual pixels, so scaled ellipses have no gaps
	cx = ox + x * S
	cy = oy + y * S
	rx *= S
	ry *= S
	for yy in range(-floor(ry), floor(ry))
		f = 1 - (yy / ry) * (yy / ry)
		if f < 0 then continue
		w = rx * sqrt(f)
		raylib.ImageDrawRectangle img, round(cx - w), round(cy + yy), round(w * 2), 1, c
	end for
end function

// A shaded snowball: an ellipse of color c, lit from the upper left, with
// bluer shadow toward the lower right and a white highlight near the top left.
snowBall = function(x, y, rx, ry, c)
	cx = ox + x * S
	cy = oy + y * S
	rx *= S
	ry *= S
	mid = [round(c[0] * 0.88), round(c[1] * 0.91), round(c[2] * 0.97), c[3]]
	dark = [round(c[0] * 0.72), round(c[1] * 0.79), round(c[2] * 0.92), c[3]]
	hilite = [255, 255, 255, c[3]]
	for py in range(floor(cy - ry), ceil(cy + ry))
		dy = (py + 0.5 - cy) / ry
		for px in range(floor(cx - rx), ceil(cx + rx))
			dx = (px + 0.5 - cx) / rx
			if dx * dx + dy * dy > 1 then continue
			// distance from the lit spot, up and left of center
			lx = dx + 0.35
			ly = dy + 0.35
			d = lx * lx + ly * ly
			col = c
			if d > 1.35 then
				col = dark
			else if d > 0.95 then
				col = mid
			end if
			hx = dx + 0.4
			hy = dy + 0.45
			if hx * hx + hy * hy < 0.05 then col = hilite
			raylib.ImageDrawPixel img, px, py, col
		end for
	end for
end function

line = function(x1, y1, x2, y2, thick, c)
	thick *= S
	if thick <= 1 then
		raylib.ImageDrawLine img, round(ox + x1 * S), round(oy + y1 * S), round(ox + x2 * S), round(oy + y2 * S), c
	else
		raylib.ImageDrawLineEx img, [ox + x1 * S, oy + y1 * S], [ox + x2 * S, oy + y2 * S], thick, c
	end if
end function

tri = function(a, b, d, c)
	p1 = [ox + a[0] * S, oy + a[1] * S]
	p2 = [ox + b[0] * S, oy + b[1] * S]
	p3 = [ox + d[0] * S, oy + d[1] * S]
	// raylib wants counter-clockwise order; fix it up if needed
	cross = (p2[0] - p1[0]) * (p3[1] - p1[1]) - (p2[1] - p1[1]) * (p3[0] - p1[0])
	if cross > 0 then
		raylib.ImageDrawTriangle img, p1, p3, p2, c
	else
		raylib.ImageDrawTriangle img, p1, p2, p3, c
	end if
end function

pixel = function(x, y, c)
	if S == 1 then
		raylib.ImageDrawPixel img, round(ox + x), round(oy + y), c
	else
		rect x, y, 1, 1, c
	end if
end function

// Orientation helper: point at (fwd, side) relative to (cx, cy), where fwd
// runs along the facing vector v and side runs to its right.
orient = function(cx, cy, v, fwd, side)
	return [cx + v[0] * fwd - v[1] * side, cy + v[1] * fwd + v[0] * side]
end function

white = [255, 255, 255, 255]
black = [0, 0, 0, 255]
shadow = [0, 0, 0, 80]
skin = [250, 210, 175, 255]
gold = [235, 195, 60, 255]
gray = [160, 165, 175, 255]

//----------------------------------------------------------------------
// Heroes

heroColor = {}
heroColor.warrior = [205, 40, 45, 255]
heroColor.valkyrie = [60, 110, 230, 255]
heroColor.wizard = [235, 200, 40, 255]
heroColor.elf = [40, 170, 70, 255]

drawHeroWeapon = function(hero, v, attack)
	reach = 8
	if attack then reach = 14
	hand = orient(16, 19, v, 4, 7)
	tip = orient(16, 19, v, reach, 7)
	if hero == "warrior" then
		line hand[0], hand[1], tip[0], tip[1], 2, [120, 80, 40, 255]
		circle tip[0], tip[1], 3, gray     // axe head
	else if hero == "valkyrie" then
		line hand[0], hand[1], tip[0], tip[1], 2, gray   // sword
		sh = orient(16, 19, v, 3, -8)
		circle sh[0], sh[1], 4, gold       // shield
		circle sh[0], sh[1], 2, heroColor.valkyrie
	else if hero == "wizard" then
		line hand[0], hand[1] + 4, tip[0], tip[1] - 6, 2, [120, 80, 40, 255]   // staff
		circle tip[0], tip[1] - 6, 2, [120, 220, 255, 255]
	else
		line hand[0], hand[1], tip[0], tip[1], 1, [120, 80, 40, 255]   // bow
		b = orient(16, 19, v, reach - 2, 4)
		b2 = orient(16, 19, v, reach - 2, 10)
		line b[0], b[1], b2[0], b2[1], 1, [180, 140, 80, 255]
	end if
end function

drawHeroHat = function(hero, hx, hy, v)
	c = heroColor[hero]
	if hero == "warrior" then
		// Santa hat
		tri [hx - 6, hy - 3], [hx + 6, hy - 3], [hx + 7 - v[0] * 3, hy - 12], c
		circle hx + 7 - v[0] * 3, hy - 12, 2, white
		rect hx - 7, hy - 5, 14, 3, white
	else if hero == "valkyrie" then
		// winged helmet
		circle hx, hy - 3, 6, gray
		rect hx - 6, hy - 3, 12, 2, shade(gray, 0.8)
		tri [hx - 6, hy - 4], [hx - 12, hy - 10], [hx - 7, hy - 1], white
		tri [hx + 6, hy - 4], [hx + 12, hy - 10], [hx + 7, hy - 1], white
	else if hero == "wizard" then
		// tall starry hat
		rect hx - 8, hy - 4, 16, 2, shade(c, 0.7)
		tri [hx - 6, hy - 3], [hx + 6, hy - 3], [hx - v[0] * 2, hy - 16], [130, 60, 170, 255]
		pixel hx - 1, hy - 8, gold
		pixel hx + 2, hy - 6, gold
	else
		// elf hat with bell, and pointy ears
		tri [hx - 7, hy + 1], [hx - 12, hy - 3], [hx - 6, hy - 2], skin
		tri [hx + 7, hy + 1], [hx + 12, hy - 3], [hx + 6, hy - 2], skin
		tri [hx - 6, hy - 3], [hx + 6, hy - 3], [hx + 9 - v[0] * 4, hy - 11], c
		circle hx + 9 - v[0] * 4, hy - 11, 2, gold
		rect hx - 6, hy - 5, 12, 3, [200, 30, 40, 255]
	end if
end function

drawHero = function(hero, dir, frame)
	v = sprites.dirVectors[dir]
	c = heroColor[hero]
	attack = (frame == sprites.HERO_ATTACK_COL)
	step = [0, 2, -2, 0][frame]
	ellipse 16, 28, 9, 3, shadow
	// feet
	side = [-v[1], v[0]]
	for s in [-1, 1]
		fx = 16 + side[0] * 4 * s + v[0] * step * s
		fy = 26 + side[1] * 2 * s + v[1] * step * s
		circle fx, fy, 3, [60, 40, 30, 255]
	end for
	facingAway = v[1] < -0.5
	if facingAway then drawHeroWeapon hero, v, attack
	// body
	circle 16, 19, 9, c
	rect 8, 20, 17, 2, shade(c, 0.5)
	circle 16, 21, 1, gold
	if not facingAway then drawHeroWeapon hero, v, attack
	// head
	hx = 16 + v[0] * 2
	hy = 10 + v[1]
	circle hx, hy, 6, skin
	if hero == "warrior" and v[1] > -0.5 then
		ellipse hx + v[0] * 2, hy + 4, 5, 3, white   // beard
	end if
	if not facingAway then
		ex = hx + v[0] * 3
		ey = hy - 1 + v[1]
		if abs(v[0]) < 0.9 then pixel ex - 2, ey, black
		pixel ex + 2 * (abs(v[0]) < 0.9) + v[0], ey, black
	end if
	drawHeroHat hero, hx, hy, v
end function

// Character drawings can reach a little past the edge of their cell, which
// would show up as stray slivers in the neighboring cells of the sheet.  So
// each character cell is drawn alone on a slightly bigger scratch image, and
// only the cell itself is copied into the sheet.  clipped tracks how much
// got trimmed, for a summary when the sheet is saved.
CLIP_MARGIN = 8
clipped = {}

resetClipped = function
	globals.clipped = {"cells":0, "top":0, "bottom":0, "left":0, "right":0}
end function

drawCell = function(col, row, drawFn)
	sheetImg = img
	m = CLIP_MARGIN
	size = C + m * 2
	globals.img = raylib.GenImageColor(size, size, [0, 0, 0, 0])
	globals.ox = m + padX
	globals.oy = m + padY
	drawFn
	over = {"top":0, "bottom":0, "left":0, "right":0}
	for y in range(0, size - 1)
		for x in range(0, size - 1)
			if x >= m and x < m + C and y >= m and y < m + C then continue
			if raylib.GetImageColor(img, x, y).a == 0 then continue
			if y < m then over.top = max(over.top, m - y)
			if y >= m + C then over.bottom = max(over.bottom, y - m - C + 1)
			if x < m then over.left = max(over.left, m - x)
			if x >= m + C then over.right = max(over.right, x - m - C + 1)
		end for
	end for
	if over.top or over.bottom or over.left or over.right then
		clipped.cells += 1
		for side in over.indexes
			clipped[side] = max(clipped[side], over[side])
		end for
	end if
	raylib.ImageDrawImageRec sheetImg, img, [m, m, C, C], [col * C, row * C], [255, 255, 255, 255]
	raylib.UnloadImage img
	globals.img = sheetImg
end function

reportClipped = function(name)
	if not clipped.cells then return
	parts = []
	for side in ["top", "bottom", "left", "right"]
		if clipped[side] then parts.push side + " " + clipped[side] + " px"
	end for
	print "  (" + name + ": " + clipped.cells + " cells drawn past their edges were trimmed: " + parts.join(", ") + ")"
end function

for hero in sprites.HERO_NAMES
	newSheet hero
	for dir in range(0, 7)
		for frame in range(0, 3)
			drawCell frame, dir, function; drawHero hero, dir, frame; end function
		end for
	end for
	saveSheet hero
	reportClipped hero
end for

//----------------------------------------------------------------------
// Enemies (three monster levels side by side).  Each drawer gets the
// monster level, lv (1-3), shown by the color of one feature, with its own
// three distinct colors per monster.

green = [40, 170, 60, 255]
red = [215, 30, 40, 255]

drawBug = function(dir, frame, c, lv)
	v = sprites.dirVectors[dir]
	wig = [0, 2, -2][frame]
	for i in [-1, 0, 1]
		a = orient(16, 17, v, i * 4 + wig, -10)
		b = orient(16, 17, v, i * 4 - wig, 10)
		line a[0], a[1], b[0], b[1], 1, black
	end for
	p = orient(16, 17, v, -3, 0)
	circle p[0], p[1], 6, c
	p = orient(16, 17, v, 4, 0)
	circle p[0], p[1], 4, shade(c, 0.7)
	for s in [-2, 2]
		e = orient(16, 17, v, 6, s)
		pixel e[0], e[1], [255, 60, 60, 255]
	end for
	a = orient(16, 17, v, -9, 0)
	b = orient(16, 17, v, 2, 0)
	line a[0], a[1], b[0], b[1], 1, shade(c, 0.5)
	// level: spots on its shell (none, yellow, red)
	if lv > 1 then
		spot = [[255, 220, 40, 255], red][lv - 2]
		for k in [[-1, -3], [-1, 3], [-5, -2], [-5, 2]]
			q = orient(16, 17, v, k[0], k[1])
			circle q[0], q[1], 1, spot
		end for
	end if
end function

drawGremlin = function(dir, frame, c, lv)
	v = sprites.dirVectors[dir]
	y = 18 + [0, -1, 1][frame]
	ellipse 16, 28, 7, 2, shadow
	tri [9, y - 2], [12, y - 6], [3, y - 12], c
	tri [23, y - 2], [20, y - 6], [29, y - 12], c
	// level: the insides of its ears (pink, green, red)
	ear = [[240, 160, 190, 255], green, red][lv - 1]
	tri [9, y - 4], [11, y - 6], [5, y - 10], ear
	tri [23, y - 4], [21, y - 6], [27, y - 10], ear
	circle 16, y, 8, c
	if v[1] > -0.5 then
		ex = 16 + v[0] * 3
		circle ex - 3, y - 2, 2, [255, 230, 0, 255]
		circle ex + 3, y - 2, 2, [255, 230, 0, 255]
		line ex - 3, y + 4, ex + 3, y + 4, 1, black
	end if
	fy = 26 + [0, 1, -1][frame]
	circle 12, fy, 2, shade(c, 0.6)
	circle 20, 52 - fy, 2, shade(c, 0.6)
end function

drawGingerbread = function(dir, frame, c, lv)
	v = sprites.dirVectors[dir]
	sw = [0, 3, -3][frame]
	ellipse 16, 29, 7, 2, shadow
	line 16, 18, 10 + sw, 28, 4, c
	line 16, 18, 22 - sw, 28, 4, c
	line 7, 15 - sw, 25, 15 + sw, 4, c
	circle 16, 17, 6, c
	hx = 16 + v[0] * 2
	circle hx, 9, 5, c
	// level: the color of its frosting (white, green, red)
	icing = [white, [90, 220, 90, 255], [240, 50, 60, 255]][lv - 1]
	line 8, 14 - sw, 8, 16 - sw, 1, icing           // cuffs on wrists and ankles
	line 24, 14 + sw, 24, 16 + sw, 1, icing
	line 9 + sw, 26, 12 + sw, 26, 1, icing
	line 20 - sw, 26, 23 - sw, 26, 1, icing
	if v[1] > -0.5 then
		pixel hx - 2 + v[0] * 2, 8, white
		pixel hx + 2 + v[0] * 2, 8, white
		line hx - 2 + v[0] * 2, 11, hx + 2 + v[0] * 2, 11, 1, icing
		pixel 16, 15, icing
		pixel 16, 19, icing
	end if
end function

drawGrinch = function(dir, frame, c, lv)
	v = sprites.dirVectors[dir]
	ellipse 16, 29, 12, 3, shadow
	fy = [0, 1, -1][frame]
	circle 10, 27 + fy, 3, shade(c, 0.6)
	circle 22, 27 - fy, 3, shade(c, 0.6)
	circle 16, 16, 12, c
	if v[1] > -0.5 then
		ex = 16 + v[0] * 4
		// level: the color of its eyes (white, yellow, red)
		eye = [white, [250, 230, 40, 255], [235, 30, 30, 255]][lv - 1]
		circle ex - 4, 13, 3, eye
		circle ex + 4, 13, 3, eye
		pixel ex - 4, 13, black
		pixel ex + 4, 13, black
		line ex - 8, 8, ex - 2, 10, 2, shade(c, 0.4)
		line ex + 8, 8, ex + 2, 10, 2, shade(c, 0.4)
		line ex - 6, 20, ex + 6, 18, 2, shade(c, 0.4)
	end if
	// a stolen Santa hat
	tri [9, 6], [23, 6], [26 - v[0] * 4, 0], [200, 30, 40, 255]
	rect 8, 5, 16, 3, white
end function

drawNutcracker = function(dir, frame, c, lv)
	v = sprites.dirVectors[dir]
	st = [0, 2, -2][frame]
	ellipse 16, 30, 8, 2, shadow
	rect 11, 20, 4, 9 + st, [30, 30, 30, 255]
	rect 17, 20, 4, 9 - st, [30, 30, 30, 255]
	// level: the color of its coat (blue, green, red)
	coat = [[40, 70, 190, 255], [30, 140, 60, 255], c][lv - 1]
	rect 9, 11, 14, 11, coat
	rect 9, 18, 14, 2, gold
	hx = 16 + v[0] * 2
	rect hx - 4, 6, 8, 6, skin
	if v[1] > -0.5 then
		pixel hx - 2 + v[0], 8, black
		pixel hx + 2 + v[0], 8, black
		rect hx - 3, 10, 6, 2, white
	end if
	rect hx - 5, 0, 10, 7, [20, 20, 20, 255]
	rect hx - 5, 5, 10, 1, gold
end function

drawSnowGoon = function(dir, frame, c, lv)
	v = sprites.dirVectors[dir]
	bob = [0, -1, 1][frame]
	ellipse 16, 29, 10, 3, shadow
	snowBall 16, 23 + bob, 8, 8, c     // bottom snowball
	snowBall 16, 13 + bob, 6, 6, c     // head
	// stick arms; the throwing arm holds up a snowball
	line 9, 21 + bob, 3, 15 + bob, 1, [110, 70, 35, 255]
	line 23, 21 + bob, 28, 13 + bob - frame, 1, [110, 70, 35, 255]
	snowBall 28, 12 + bob - frame, 2.5, 2.5, c
	if v[1] > -0.5 then
		ex = 16 + v[0] * 2
		// angry eyebrows, coal eyes, carrot nose
		line ex - 4, 9 + bob, ex - 1, 11 + bob, 1, black
		line ex + 4, 9 + bob, ex + 1, 11 + bob, 1, black
		pixel ex - 2, 12 + bob, black
		pixel ex + 2, 12 + bob, black
		tri [ex, 14 + bob], [ex, 16 + bob], [ex + 4 + v[0] * 3, 15 + bob], [240, 130, 30, 255]
		pixel 16, 21 + bob, black
		pixel 16, 25 + bob, black
	end if
	// a battered top hat; level: its color (black, green, red)
	hat = [[30, 30, 40, 255], [30, 130, 50, 255], [200, 30, 40, 255]][lv - 1]
	band = [[200, 30, 40, 255], [200, 30, 40, 255], [30, 130, 50, 255]][lv - 1]
	rect 10, 6 + bob, 12, 2, hat
	rect 12, 0 + bob, 8, 6, hat
	rect 12, 4 + bob, 8, 1, band
end function

drawToySoldier = function(dir, frame, c, lv)
	v = sprites.dirVectors[dir]
	st = [0, 2, -2][frame]
	ellipse 16, 30, 8, 2, shadow
	rect 11, 21, 4, 8 + st, [235, 235, 235, 255]   // white trousers
	rect 17, 21, 4, 8 - st, [235, 235, 235, 255]
	facingAway = v[1] < -0.5
	// musket, held pointing the way it faces
	a = orient(16, 17, v, -2, 6)
	b = orient(16, 17, v, 13, 6)
	if facingAway then line a[0], a[1], b[0], b[1], 2, [100, 65, 30, 255]
	rect 9, 11, 14, 11, c                          // coat
	line 9, 11, 23, 21, 1, white                   // cross belts
	line 23, 11, 9, 21, 1, white
	if not facingAway then
		line a[0], a[1], b[0], b[1], 2, [100, 65, 30, 255]
		circle b[0], b[1], 1, gray
	end if
	hx = 16 + v[0] * 2
	circle hx, 9, 4, skin
	if v[1] > -0.5 then
		pixel hx - 2 + v[0], 9, black
		pixel hx + 2 + v[0], 9, black
		circle hx - 3 + v[0], 11, 1, [240, 120, 130, 255]   // painted cheeks
		circle hx + 3 + v[0], 11, 1, [240, 120, 130, 255]
	end if
	rect hx - 4, -1, 8, 8, [25, 25, 30, 255]       // tall shako
	rect hx - 4, 5, 8, 1, gold
	// level: the color of its plume (white, green, red)
	circle hx, -1, 2, [white, green, red][lv - 1]  // plume
end function

drawMutantGoon = function(dir, frame, c, lv)
	v = sprites.dirVectors[dir]
	bob = [0, -1, 1][frame]
	wave = [0, 2, -2][frame]
	stick = [110, 70, 35, 255]
	wart = shade(c, 0.75)
	ellipse 16, 28, 11, 2, shadow
	// three stick arms: two on the goon's own left side, one on its right.
	// Its left is on our right when it faces us, and on our left when it
	// faces away (mirror the x coordinates with m).
	if v[1] > -0.5 then m = function(x); return 32 - x; end function else m = function(x); return x; end function
	line m(8), 19 + bob, m(1), 12 + bob + wave, 1, stick
	line m(8), 25 + bob, m(1), 28 + bob - wave, 1, stick
	line m(24), 21 + bob, m(31), 15 + bob - wave, 1, stick
	snowBall 16, 21 + bob, 8, 8, c            // bottom snowball
	snowBall 10, 12 + bob, 5, 5, c            // two lumpy heads, no hats
	snowBall 21, 12 + bob - frame % 2, 5, 5, c
	// level: a scarf on each neck (none, green, red)
	if lv > 1 then
		scarf = [green, red][lv - 2]
		rect 6, 16 + bob, 8, 2, scarf
		rect 17, 16 + bob - frame % 2, 8, 2, scarf
		tail = 1 - 2 * (v[1] > -0.5)               // ends hang on the far side
		rect 10 + tail * 3, 17 + bob, 2, 4, shade(scarf, 0.8)
		rect 21 + tail * 3, 17 + bob - frame % 2, 2, 4, shade(scarf, 0.8)
	end if
	pixel 13, 26 + bob, wart
	pixel 19, 20 + bob, wart
	pixel 21, 27 + bob, wart
	if v[1] > -0.5 then
		s = v[0] * 2
		// left head: mismatched eyes
		circle 8 + s, 11 + bob, 1, black
		pixel 12 + s, 11 + bob, black
		tri [10 + s, 13 + bob], [10 + s, 15 + bob], [13 + s + v[0] * 2, 14 + bob], [240, 130, 30, 255]
		// right head: angry
		h = 12 + bob - frame % 2
		line 18 + s, h - 3, 20 + s, h - 2, 1, black
		line 24 + s, h - 3, 22 + s, h - 2, 1, black
		pixel 19 + s, h - 1, black
		pixel 23 + s, h - 1, black
		tri [21 + s, h + 1], [21 + s, h + 3], [25 + s + v[0] * 2, h + 2], [240, 130, 30, 255]
		pixel 16, 21 + bob, black
		pixel 16, 25 + bob, black
	end if
end function

drawBoomGoon = function(dir, frame, c, lv)
	v = sprites.dirVectors[dir]
	bob = [0, -1, 1][frame]
	orange = [255, 120, 20, 255]
	reflect = [235, 240, 120, 255]
	stick = [110, 70, 35, 255]
	ellipse 16, 28, 17, 2, shadow
	line 1, 16 + bob, -2, 10 + bob - frame, 1, stick      // stubby arms
	line 31, 16 + bob, 34, 10 + bob + frame - 2, 1, stick
	snowBall 16, 18 + bob, 15, 14, c                      // one very fat snowball
	// level: its safety vest (none; plain yellow; orange with reflective stripes)
	if lv > 1 then
		vest = [[250, 215, 40, 255], orange][lv - 2]
		ellipse 16, 13 + bob, 14, 9, vest
		if lv == 3 then
			rect 2, 10 + bob, 28, 2, reflect              // reflective stripes
			rect 2, 15 + bob, 28, 2, reflect
		end if
		if v[1] > -0.5 then
			rect 15, 8 + bob, 2, 15, c                    // vest opening
		else if lv == 3 then
			rect 14, 8 + bob, 4, 14, reflect              // back of the vest
		end if
	end if
	if v[1] > -0.5 then                                   // coal buttons
		pixel 16, 15 + bob, black
		pixel 16, 20 + bob, black
		pixel 16, 26 + bob, black
	end if
	snowBall 15, 4 + bob, 7, 6, c                         // smallish head
	if v[1] > -0.5 then
		ex = 16 + v[0] * 2
		pixel ex - 2, 3 + bob, black
		pixel ex + 2, 3 + bob, black
		tri [ex, 5 + bob], [ex, 7 + bob], [ex + 4 + v[0] * 3, 6 + bob], [240, 130, 30, 255]
	end if
	// a fuse on top, sparking
	line 16, 0 + bob, 18, -3 + bob, 1, [60, 50, 40, 255]
	if frame != 1 then pixel 18, -4 + bob, [255, 230, 80, 255] else pixel 19, -4 + bob, [255, 120, 40, 255]
end function

drawSpider = function(dir, frame, c, lv)
	v = sprites.dirVectors[dir]
	leg = shade(c, 0.55)
	ellipse 16, 28, 10, 2, shadow
	// eight legs, four a side, scuttling in alternate pairs
	for i in range(0, 3)
		f = 6 - i * 3.5
		step = [0, 2, -2][frame]
		if i % 2 then step = -step
		for side in [-1, 1]
			a = orient(16, 15, v, f * 0.5, side * 3)
			b = orient(16, 15, v, f + step * side, side * 9)
			d = orient(16, 15, v, f * 1.3 + step * side - 1, side * 13)
			line a[0], a[1], b[0], b[1], 1, leg
			line b[0], b[1], d[0], d[1], 1, leg
		end for
	end for
	p = orient(16, 15, v, -4, 0)
	circle p[0], p[1], 6, c                                  // abdomen
	// level: a spot on its abdomen (none, green, red)
	if lv > 1 then
		m = orient(16, 15, v, -5, 0)
		circle m[0], m[1], 2, [[60, 200, 80, 255], [235, 30, 40, 255]][lv - 2]
	end if
	h = orient(16, 15, v, 4, 0)
	circle h[0], h[1], 4, shade(c, 1.3)                      // head
	for sd in [-2, -1, 1, 2]
		e = orient(16, 15, v, 6 + (abs(sd) == 1), sd)
		pixel e[0], e[1], [255, 80, 80, 255]
	end for
end function

// Jack Frost: an icy imp who floats instead of walking, his robe trailing
// off into a wisp, with spiky frost for hair and a sparkle of snow about him.
drawJackFrost = function(dir, frame, c, lv)
	v = sprites.dirVectors[dir]
	bob = [0, -1, 1][frame]
	ice = [235, 248, 255, 255]
	face = [205, 230, 255, 255]
	ellipse 16, 29, 6, 2, shadow                            // floating: a small shadow
	tail = 16 - v[0] * 5
	tri [8, 15 + bob], [24, 15 + bob], [tail, 28 + bob], c  // robe, trailing off
	for i in range(0, 3)                                    // icicle fringe
		x = 10 + i * 4
		tri [x - 1, 19 + bob], [x + 2, 19 + bob], [x + 0.5, 23 + bob], ice
	end for
	ellipse 16, 15 + bob, 8, 4, c                           // shoulders
	wave = [0, 2, -2][frame]
	line 9, 15 + bob, 4, 19 + bob + wave, 1, c              // arms, with frosty fingers
	line 23, 15 + bob, 28, 19 + bob - wave, 1, c
	circle 4, 19 + bob + wave, 1, ice
	circle 28, 19 + bob - wave, 1, ice
	hx = 16 + v[0] * 1.5
	hy = 9 + bob
	for k in range(-3, 3)                                   // spiky frost hair
		a = k * 0.42 - pi / 2
		tri [hx + cos(a - 0.35) * 4, hy + sin(a - 0.35) * 4], [hx + cos(a + 0.35) * 4, hy + sin(a + 0.35) * 4],
		  [hx + cos(a) * (11 - abs(k)), hy + sin(a) * (11 - abs(k))], ice
	end for
	tri [hx - 4, hy], [hx - 4, hy + 2], [hx - 8, hy - 2], face   // pointed ears
	tri [hx + 4, hy], [hx + 4, hy + 2], [hx + 8, hy - 2], face
	circle hx, hy, 5, face
	if v[1] > -0.5 then
		ex = hx + v[0] * 2
		pixel ex - 2, hy - 1, [20, 60, 170, 255]
		pixel ex + 2, hy - 1, [20, 60, 170, 255]
		line ex - 2, hy + 2, ex, hy + 3, 1, [60, 110, 190, 255]   // a sly grin
		line ex, hy + 3, ex + 3, hy + 1, 1, [60, 110, 190, 255]
	else
		circle hx, hy, 4, ice                               // back of the head: all frost
	end if
	for sp in [[3, 8], [28, 10], [6, 26], [26, 25], [15, 1]]   // twinkling snow
		if (sp[0] + frame * 7) % 3 == 0 then pixel sp[0], sp[1] + bob, white
	end for
end function

enemyDrawers = {"bug":@drawBug, "gremlin":@drawGremlin, "gingerbread":@drawGingerbread,
  "grinch":@drawGrinch, "nutcracker":@drawNutcracker, "snowgoon":@drawSnowGoon,
  "toysoldier":@drawToySoldier, "mutantgoon":@drawMutantGoon, "boomgoon":@drawBoomGoon,
  "spider":@drawSpider, "jackfrost":@drawJackFrost}
enemyColor = {"bug":[70, 150, 70, 255], "gremlin":[150, 90, 180, 255],
  "gingerbread":[185, 115, 55, 255], "grinch":[120, 185, 50, 255], "nutcracker":[200, 25, 35, 255],
  "snowgoon":[222, 232, 248, 255], "toysoldier":[40, 80, 200, 255],
  "mutantgoon":[210, 240, 190, 255], "boomgoon":[222, 232, 248, 255],
  "spider":[115, 85, 140, 255], "jackfrost":[138, 201, 255, 255]}

for name in sprites.ENEMY_NAMES
	newSheet name
	drawer = enemyDrawers[name]
	for level in range(0, 2)
		c = enemyColor[name]
		for dir in range(0, 7)
			for frame in range(0, sprites.ENEMY_WALK_FRAMES - 1)
				drawCell level * sprites.ENEMY_WALK_FRAMES + frame, dir, function; drawer dir, frame, c, level + 1; end function
			end for
		end for
	end for
	saveSheet name
	reportClipped name
end for

//----------------------------------------------------------------------
// Generators (one row per type; columns are levels 1-3).  As in Gauntlet, a
// generator's level shows in its size and detail: each drawer gets lv (1-3),
// and most draw inside withScale, so lower levels are smaller piles.

// Draw with fn at scale k, shrinking toward the middle of the cell's bottom
// edge (16, 30), so a smaller generator still sits on the floor.
withScale = function(k, fn)
	saved = [S, ox, oy]
	globals.ox = ox + 16 * S * (1 - k)
	globals.oy = oy + 30 * S * (1 - k)
	globals.S = S * k
	fn
	globals.S = saved[0]
	globals.ox = saved[1]
	globals.oy = saved[2]
end function

genScale = [0.72, 0.86, 1]

drawTrashPile = function(lv)
	withScale genScale[lv - 1], function
		ellipse 16, 22, 14, 7, [90, 85, 70, 255]
		circle 10, 18, 6, [120, 115, 95, 255]
		if lv >= 2 then circle 22, 19, 5, [105, 100, 85, 255]
		if lv == 3 then
			circle 16, 13, 6, [135, 130, 110, 255]
			rect 18, 6, 5, 8, [200, 60, 60, 255]        // a juice box on top
			line 25, 22, 29, 17, 2, [70, 120, 80, 255]  // a bottle
		else if lv == 2 then
			rect 18, 11, 5, 7, [200, 60, 60, 255]
		end if
		rect 6, 10, 6, 4, [220, 220, 200, 255]          // crumpled paper
	end function
	for p in [[5, 4], [26, 6], [13, 2]][:lv]              // flies: one per level
		pixel p[0], p[1], black
	end for
end function

drawGingerbreadHouse = function(lv)
	withScale genScale[lv - 1], function
		if lv == 3 then rect 21, 2, 5, 9, [140, 80, 35, 255]   // chimney
		rect 4, 12, 24, 17, [170, 100, 45, 255]
		tri [1, 13], [31, 13], [16, 1], white                  // icing roof
		rect 13, 20, 6, 9, [100, 55, 20, 255]                  // door
		if lv >= 2 then                                        // gumdrops
			circle 8, 17, 2, [255, 60, 60, 255]
			circle 24, 17, 2, [60, 200, 60, 255]
		end if
		if lv == 3 then
			circle 16, 8, 2, [255, 60, 60, 255]
			for x in [6, 10, 22, 26]                           // icing trim
				pixel x, 23, white
			end for
			line 6, 28, 6, 23, 1, [240, 240, 240, 255]         // a candy cane
			pixel 6, 25, [230, 40, 50, 255]
			pixel 6, 27, [230, 40, 50, 255]
			pixel 7, 23, [230, 40, 50, 255]
		end if
	end function
end function

drawGrinchCave = function(lv)
	withScale genScale[lv - 1], function
		ellipse 16, 18, 15, 12, [95, 95, 105, 255]
		if lv >= 2 then ellipse 16, 8, 10, 4, white            // snow on top
		if lv == 3 then
			ellipse 5, 20, 4, 8, [80, 80, 90, 255]             // boulders
			ellipse 28, 22, 4, 6, [110, 110, 120, 255]
		end if
		ellipse 16, 22, 7, 7, [15, 15, 20, 255]                // the cave mouth
		if lv == 3 then
			for x in [11, 15, 19]                              // icicles
				tri [x, 15], [x + 3, 15], [x + 1.5, 19], [210, 235, 255, 255]
			end for
		end if
		pixel 14, 21, [250, 230, 40, 255]                      // eyes in the dark
		pixel 18, 21, [250, 230, 40, 255]
	end function
end function

drawToyChest = function(lv)
	withScale genScale[lv - 1], function
		if lv == 3 then
			line 6, 6, 8, 0, 2, [200, 25, 35, 255]             // a nutcracker hat poking out
			circle 24, 5, 3, [60, 110, 230, 255]               // a ball
		end if
		rect 2, 12, 28, 17, [120, 70, 35, 255]
		rect 1, 6, 30, 7, [150, 90, 45, 255]
		if lv >= 2 then
			rect 1, 12, 30, 2, gold
			rect 3, 18, 2, 11, gold                            // corner straps
			rect 27, 18, 2, 11, gold
		end if
		rect 13, 11, 6, 6, gold                                // latch
	end function
end function

// A snow pile: lumps of snow, more of them at higher levels; c tints them
snowLumps = function(lv, c)
	ellipse 16, 22, 15, 8, shade(c, 0.85)
	snowBall 10, 18, 7, 6, c
	if lv >= 2 then snowBall 22, 19, 6, 5, c
	if lv == 3 then snowBall 15, 11, 6, 6, c
end function

drawSnowPile = function(lv)
	withScale genScale[lv - 1], function
		if lv == 3 then line 20, 4, 23, 12, 1, [110, 70, 35, 255]   // a stick arm poking out
		snowLumps lv, [225, 235, 250, 255]
		pixel 9, 16, black                                          // a lump of coal
		if lv == 3 then pixel 13, 10, black
	end function
end function

drawToyFort = function(lv)
	wall = [175, 150, 110, 255]
	dark = shade(wall, 0.8)
	withScale genScale[lv - 1], function
		line 16, 1, 16, 9, 1, [90, 60, 30, 255]                // flagpole
		tri [16, 1], [16, 5], [23, 3], [40, 80, 200, 255]
		rect 3, 12, 26, 17, wall
		if lv >= 2 then
			for x in [3, 10, 17, 24]
				rect x, 8, 5, 5, wall                          // battlements
			end for
		end if
		if lv == 3 then
			for x in [0, 26]                                   // corner towers
				rect x, 5, 6, 24, dark
				rect x, 2, 2, 3, dark
				rect x + 4, 2, 2, 3, dark
				rect x + 2, 10, 2, 3, [40, 30, 25, 255]        // arrow slits
			end for
		end if
		rect 13, 19, 6, 10, [40, 30, 25, 255]                  // gate
	end function
end function

drawMutantSnowPile = function(lv)
	stick = [110, 70, 35, 255]
	withScale genScale[lv - 1], function
		arms = [[20, 4, 23, 12], [4, 8, 8, 14], [27, 9, 25, 15]]
		for a in arms[:lv]                                     // stick arms poking out
			line a[0], a[1], a[2], a[3], 1, stick
		end for
		snowLumps lv, [205, 235, 195, 255]
		for p in [[9, 16], [12, 19], [21, 17], [24, 20], [13, 10], [17, 10]][:lv * 2]
			pixel p[0], p[1], black                            // too many lumps of coal
		end for
	end function
end function

drawHazardSnowPile = function(lv)
	orange = [255, 120, 20, 255]
	withScale genScale[lv - 1], function
		ellipse 16, 22, 15, 8, [190, 205, 225, 255]
		snowBall 10, 18, 7, 6, [225, 235, 250, 255]
		snowBall 22, 19, 6, 5, [225, 235, 250, 255]
		tri [10, 15], [22, 15], [16, 1], orange                // a traffic cone on top
		if lv >= 2 then rect 12, 7, 8, 2, white                // with a reflective band
		rect 8, 14, 16, 3, orange
		if lv == 3 then
			for x in [3, 9, 15, 21]                            // hazard stripes along the base
				tri [x, 29], [x + 3, 29], [x + 6, 25], [250, 210, 30, 255]
			end for
		end if
	end function
end function

drawSpiderNest = function(lv)
	strand = [220, 220, 230, 150]
	withScale genScale[lv - 1], function
		strands = [[1, 2, 16, 14], [31, 3, 16, 14], [2, 30, 16, 20], [30, 29, 16, 20]]
		for s in strands[:lv + 1]                              // strands anchoring it
			line s[0], s[1], s[2], s[3], 1, strand
		end for
		silk = [235, 230, 215, 255]
		ellipse 16, 15, 9, 13, silk                            // the cocoon
		for y in [6, 11, 16, 21]
			line 8, y, 24, y + 3, 1, shade(silk, 0.8)          // wrapped silk
		end for
		for e in [[16, 3], [8, 24], [24, 23], [13, 27], [19, 27]][:lv * 2 - 1]
			circle e[0], e[1], 3, [250, 240, 195, 255]         // eggs bulging out
			pixel e[0] - 1, e[1] - 1, white
		end for
	end function
end function

// Not scaled: the game lights its bulbs at fixed spots (sprites.LIGHT_BULBS),
// 2 per level, so a higher level has more bulbs and a bigger tangle.
drawTangledLights = function(lv)
	wire = [60, 160, 75, 255]
	// a wall outlet in the corner, with the plug in it
	rect 22, 22, 9, 9, [225, 220, 205, 255]
	rect 25, 24, 1, 2, black
	rect 28, 24, 1, 2, black
	rect 24, 27, 5, 4, [60, 60, 60, 255]
	line 26, 27, 20, 22, 2, wire
	// a knot of wire, loops on loops
	loops = [[14, 14, 9], [12, 18, 7], [18, 12, 6], [16, 19, 8], [10, 12, 5]]
	for loop in loops[:[2, 4, 5][lv - 1]]
		ring loop[0], loop[1], loop[2], wire
		ring loop[0], loop[1], loop[2] - 0.8, shade(wire, 0.75)
	end for
	if lv >= 2 then line 4, 25, 13, 21, 1, wire
	if lv == 3 then line 3, 6, 9, 11, 1, wire
	// unlit bulbs (the game lights them up)
	for b in sprites.LIGHT_BULBS[:lv * 2]
		c = b[2]
		circle b[0], b[1], 2, [c[0] * 0.45, c[1] * 0.45, c[2] * 0.45, 255]
		pixel b[0], b[1] - 2, [140, 140, 120, 255]
	end for
	// sparks at the plug
	pixel 21, 20, [255, 240, 120, 255]
	pixel 19, 21, [255, 255, 255, 255]
	pixel 22, 19, [255, 200, 60, 255]
end function

genDrawers = {"trashPile":@drawTrashPile, "gingerbreadHouse":@drawGingerbreadHouse,
  "grinchCave":@drawGrinchCave, "toyChest":@drawToyChest, "snowPile":@drawSnowPile,
  "toyFort":@drawToyFort, "mutantSnowPile":@drawMutantSnowPile, "hazardSnowPile":@drawHazardSnowPile,
  "spiderNest":@drawSpiderNest, "tangledLights":@drawTangledLights}

newSheet "generators"
for row in range(0, sprites.GENERATOR_NAMES.len - 1)
	drawer = genDrawers[sprites.GENERATOR_NAMES[row]]
	for level in range(0, 2)
		setCell level, row
		drawer level + 1
	end for
end for
saveSheet "generators"

//----------------------------------------------------------------------
// Items

newSheet "items"
setCell 0, 0    // food: cookies and milk
ellipse 14, 22, 11, 5, [230, 230, 240, 255]
circle 9, 20, 4, [190, 130, 60, 255]
circle 17, 21, 4, [180, 120, 55, 255]
pixel 9, 19, [60, 30, 10, 255]
pixel 18, 20, [60, 30, 10, 255]
rect 21, 7, 7, 14, white
rect 21, 7, 7, 1, [180, 180, 200, 255]
setCell 1, 0    // treasure: a present
rect 7, 12, 18, 15, [200, 30, 40, 255]
rect 14, 12, 4, 15, [40, 170, 60, 255]
rect 7, 18, 18, 3, [40, 170, 60, 255]
circle 12, 9, 3, [40, 170, 60, 255]
circle 20, 9, 3, [40, 170, 60, 255]
setCell 2, 0    // key: a candy cane
line 19, 11, 19, 28, 4, white
ring 15, 11, 4, white
ring 15, 11, 3, white
rect 9, 9, 4, 4, white
for y in [14, 19, 24]
	rect 17, y, 5, 2, [220, 30, 40, 255]
end for
rect 10, 10, 2, 3, [220, 30, 40, 255]
setCell 3, 0    // potion: a blue flask
circle 16, 21, 8, [70, 120, 240, 255]
rect 13, 7, 6, 8, [70, 120, 240, 255]
rect 12, 5, 8, 3, [150, 100, 60, 255]
circle 13, 19, 2, [200, 220, 255, 255]
setCell 4, 0    // coal: a lump of coal ("It"), with embers glowing in its cracks
coalDark = [30, 28, 32, 255]
coalMid = [58, 55, 62, 255]
coalHi = [110, 108, 120, 255]
circle 16, 17, 9, coalDark
circle 11, 19, 6, coalDark
circle 21, 19, 6, coalDark
circle 15, 13, 5, coalMid
circle 20, 15, 3, coalMid
pixel 13, 11, coalHi
pixel 14, 10, coalHi
pixel 19, 13, coalHi
line 9, 20, 14, 17, 1, [230, 80, 20, 255]
line 14, 17, 17, 22, 1, [230, 80, 20, 255]
line 18, 18, 23, 17, 1, [255, 140, 40, 255]
pixel 14, 17, [255, 210, 90, 255]
pixel 18, 18, [255, 210, 90, 255]
saveSheet "items"

//----------------------------------------------------------------------
// Shots (one row per hero, frames spin)

newSheet "shots"
for row in range(0, 3)
	hero = sprites.HERO_NAMES[row]
	for frame in range(0, sprites.SHOT_FRAMES - 1)
		setCell frame, row
		a = frame * pi / 4
		v = [cos(a), sin(a)]
		if hero == "warrior" then        // spinning candy cane
			p = orient(16, 16, v, -7, 0)
			q = orient(16, 16, v, 7, 0)
			line p[0], p[1], q[0], q[1], 3, white
			m = orient(16, 16, v, 0, 0)
			circle m[0], m[1], 2, [220, 30, 40, 255]
			circle q[0], q[1], 2, [220, 30, 40, 255]
		else if hero == "valkyrie" then  // spinning ornament
			circle 16, 16, 6, heroColor.valkyrie
			p = orient(16, 16, v, 4, 0)
			circle p[0], p[1], 2, white
			rect 15, 8, 3, 3, gold
		else if hero == "wizard" then    // fireball
			circle 16, 16, 7, [255, 140, 20, 255]
			circle 16, 16, 4, [255, 230, 90, 255]
			p = orient(16, 16, v, 6, 0)
			circle p[0], p[1], 2, [255, 80, 0, 255]
		else                             // snowflake star
			for k in range(0, 2)
				b = a + k * pi / 3
				line 16 - cos(b) * 7, 16 - sin(b) * 7, 16 + cos(b) * 7, 16 + sin(b) * 7, 2, white
			end for
			circle 16, 16, 2, heroColor.elf
		end if
	end for
end for
for frame in range(0, sprites.SHOT_FRAMES - 1)
	setCell frame, sprites.ENEMY_SHOT_ROWS.musketBall   // a lead ball
	circle 16, 16, 3, [70, 70, 80, 255]
	pixel 15 + (frame % 2), 15, [200, 200, 210, 255]
	setCell frame, sprites.ENEMY_SHOT_ROWS.snowball     // a tumbling snowball
	circle 16, 16, 5, [245, 250, 255, 255]
	a = frame * pi / 2
	pixel 16 + cos(a) * 3, 16 + sin(a) * 3, [180, 200, 230, 255]
	pixel 16 - cos(a) * 2, 16 - sin(a) * 2, [200, 215, 240, 255]
end for
saveSheet "shots"

// (Tile sheets are drawn by the theme scripts in gfx-work/tiles/.)


//----------------------------------------------------------------------
// Effects

newSheet "effects"
for f in range(0, 3)
	setCell f, sprites.EFFECT_ROWS.poof
	r = 4 + f * 4
	ring 16, 16, r, [255, 255, 255, 255 - f * 50]
	ring 16, 16, r * 0.6, [255, 255, 255, 200 - f * 40]
	// snow burst: flakes flying outward and fading (played backward for an arrival)
	setCell f, sprites.EFFECT_ROWS.snow
	circle 16, 16, 9 - f * 2.5, [255, 255, 255, 200 - f * 60]
	for k in range(0, 11)
		a = k * pi / 6 + (k % 2) * 0.3
		d = 5 + f * 3.5 + (k % 3)
		sz = 2 - floor(f / 2)
		circle 16 + cos(a) * d, 16 + sin(a) * d, sz, [235, 245, 255, 255 - f * 55]
	end for
	// explosion: a fireball swelling and fading, with chunks of snow flying
	setCell f, sprites.EFFECT_ROWS.boom
	circle 16, 16, 7 + f * 2.5, [255, 140 - f * 25, 30, 255 - f * 55]
	circle 16, 16, 5 + f * 1.5, [255, 220, 90, 230 - f * 60]
	circle 16, 16, 2 + f, [255, 255, 230, 200 - f * 60]
	for k in range(0, 7)
		a = k * pi / 4 + 0.4
		d = 8 + f * 2.5
		circle 16 + cos(a) * d, 16 + sin(a) * d, 1.5, [240, 245, 255, 255 - f * 60]
	end for
	setCell f, sprites.EFFECT_ROWS.magic
	for k in range(0, 5)
		a = k * pi / 3 + f * 0.4
		d = 4 + f * 3
		circle 16 + cos(a) * d, 16 + sin(a) * d, 2, [255, 255, 160, 255 - f * 40]
	end for
end for
saveSheet "effects"

//----------------------------------------------------------------------
// Mistletoe: a sprig hanging from a red bow, drawn in its 48-pixel cell at
// full size (the game hangs it from the middle of the top edge)

newSheet "mistletoe"
globals.S = 1
globals.padX = 0
globals.padY = 0
setCell 0, 0
ribbon = [205, 25, 40, 255]
stem = [90, 110, 45, 255]
leafC = [140, 185, 70, 255]
leafEdge = [85, 125, 40, 255]
leafHi = [190, 220, 120, 255]
// a mistletoe leaf: a paddle, narrow at the stem and round at the tip
leaf = function(x1, y1, x2, y2, w)
	for pass in [0, 1]
		for k in range(0, 10)
			t = k / 10
			r = w * (0.35 + 0.65 * sin(t * pi * 0.8))
			if pass == 0 then circle x1 + (x2 - x1) * t, y1 + (y2 - y1) * t, r + 0.8, leafEdge
			if pass == 1 then circle x1 + (x2 - x1) * t, y1 + (y2 - y1) * t, r - 0.4, leafC
		end for
	end for
	line x1 + (x2 - x1) * 0.2, y1 + (y2 - y1) * 0.2, x1 + (x2 - x1) * 0.8, y1 + (y2 - y1) * 0.8, 1, leafHi
end function
berry = function(x, y)
	circle x, y, 2.6, [150, 150, 140, 255]
	circle x - 0.3, y - 0.3, 2.2, [245, 245, 230, 255]
	pixel x - 1, y - 1, [255, 255, 255, 255]
	pixel x + 1, y + 1, [120, 110, 100, 255]
end function
line 24, 0, 24, 6, 1, ribbon          // the ribbon it hangs from
line 24, 9, 24, 24, 2, stem
line 24, 11, 15, 22, 2, stem
line 24, 11, 33, 22, 2, stem
leaf 23, 13, 9, 21, 3.6
leaf 25, 13, 39, 21, 3.6
leaf 22, 20, 14, 35, 3.4
leaf 26, 20, 34, 35, 3.4
leaf 24, 22, 24, 41, 3.2
for b in [[24, 21], [20, 23], [28, 23], [22, 26], [26, 26], [17, 20], [31, 20]]
	berry b[0], b[1]
end for
// the bow: two loops, a knot, and two tails
ellipse 18, 7, 6, 3.5, shade(ribbon, 0.7)
ellipse 30, 7, 6, 3.5, shade(ribbon, 0.7)
ellipse 18, 7, 4.8, 2.4, ribbon
ellipse 30, 7, 4.8, 2.4, ribbon
line 23, 9, 19, 16, 2.5, ribbon
line 25, 9, 29, 16, 2.5, ribbon
circle 24, 8, 2.5, shade(ribbon, 1.15)
pixel 23, 7, [255, 150, 150, 255]
saveSheet "mistletoe"

print "Done."
exit
