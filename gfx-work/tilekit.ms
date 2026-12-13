// tilekit.ms: shared code for the tile-set scripts in gfx-work/tiles/, one
// per level theme.  Each of those scripts draws one sheet,
// assets/sprites/tiles_<theme>.png, laid out as assets/sprites.ms says (see
// also notes/art-spec.md, "Walls, shadows and doors").
//
// A theme script looks like this:
//
//     env.MS_IMPORT_PATH = env.MS_IMPORT_PATH + ":" + file.child(file.curdir, "gfx-work") + ":" + file.child(file.curdir, "assets")
//     import "util"
//     import "sprites"
//     import "tilekit"
//     tk = tilekit
//     tk.begin "forest"
//     tk.cell 0, 0          // pick a cell; drawing is then relative to it
//     tk.rect 0, 0, 32, 32, [40, 60, 30, 255]
//     ...
//     tk.save
//     exit
//
// Run it from the project folder:  ./raylib-miniscript gfx-work/tiles/forest.ms
// See the result:  ./raylib-miniscript gfx-work/preview_tiles.ms forest OUT.png
//
// basicTheme (at the end) draws a complete, plain sheet from a few colors;
// a theme script can call it first and then redraw just the cells it wants.

TILE_COLS = sprites.TILE_COLS
WALL_ROW = sprites.WALL_ROW
BREAKABLE_ROW = sprites.BREAKABLE_ROW
SHADOW_ROW = sprites.SHADOW_ROW
WALL_PIECES = sprites.WALL_PIECES

C = 32          // cell size
FACE_H = 8      // height of a wall's front (south) face, at the bottom of the tile
SIDE_W = 3      // width of a wall's side faces
SHADOW = [5, 5, 20, 115]   // default shadow color (translucent)

theme = null
img = null
ox = 0
oy = 0

//----------------------------------------------------------------------
// Sheet

begin = function(themeName)
	if sprites.THEME_NAMES.indexOf(themeName) == null then
		print "tilekit.begin: unknown theme '" + themeName + "'"
		exit 1
	end if
	outer.theme = themeName
	s = sprites.sheets["tiles_" + themeName]
	outer.img = raylib.GenImageColor(s.cols * C, s.rows * C, [0, 0, 0, 0])
	cell 0, 0
end function

// Select a cell; coordinates in the drawing functions are then relative to it.
cell = function(col, row)
	outer.ox = col * C
	outer.oy = row * C
end function

// Is the current cell entirely transparent?
cellIsEmpty = function
	for y in range(0, C - 1)
		for x in range(0, C - 1)
			if raylib.GetImageColor(img, ox + x, oy + y).a then return false
		end for
	end for
	return true
end function

// Erase the current cell to transparent.
clearCell = function
	raylib.ImageDrawRectangle img, ox, oy, C, C, [0, 0, 0, 0]
end function

save = function
	// themes that don't draw a trap plate get the standard one
	cell TILE_COLS.trap, 0
	if cellIsEmpty then standardTrap
	path = file.child("assets", sprites.sheets["tiles_" + theme].file)
	ok = raylib.ExportImage(img, path)
	if ok then print "Wrote " + path else print "FAILED to write " + path
end function

//----------------------------------------------------------------------
// Colors

shade = function(c, f)
	return [min(255, round(c[0] * f)), min(255, round(c[1] * f)), min(255, round(c[2] * f)), c[3]]
end function

// Mix colors a and b: t = 0 gives a, t = 1 gives b.
mix = function(a, b, t)
	return [round(a[0] + (b[0] - a[0]) * t), round(a[1] + (b[1] - a[1]) * t),
	  round(a[2] + (b[2] - a[2]) * t), round(a[3] + (b[3] - a[3]) * t)]
end function

withAlpha = function(c, a)
	return [c[0], c[1], c[2], a]
end function

// (a * b) mod 2^32, for whole numbers 0 to 2^32-1, without going past
// 2^53, where MiniScript numbers lose precision.
M32 = 4294967296
mulmod32 = function(a, b)
	lo = b % 65536
	hi = (b - lo) / 65536
	return (a * lo + ((a * hi) % 65536) * 65536) % M32
end function

// A repeatable pseudo-random number from 0 to 1 for integer inputs (for
// speckles, grain, and so on).  The same inputs always give the same
// result, and neighboring inputs give unrelated results (no streaks).
hash = function(x, y, seed=0)
	h = (round(x) * 73856093 + round(y) * 19349663 + round(seed) * 83492791 + 2654435769) % M32
	if h < 0 then h += M32
	// MurmurHash3's finalizer
	h = bitXor(h, floor(h / 65536))
	h = mulmod32(h, 2246822507)
	h = bitXor(h, floor(h / 8192))
	h = mulmod32(h, 3266489909)
	h = bitXor(h, floor(h / 65536))
	return h / M32
end function

//----------------------------------------------------------------------
// Drawing, relative to the current cell.  These overwrite pixels (no
// blending), except blendPixel and blendRect.

pixel = function(x, y, c)
	raylib.ImageDrawPixel img, round(ox + x), round(oy + y), c
end function

rect = function(x, y, w, h, c)
	if w <= 0 or h <= 0 then return
	raylib.ImageDrawRectangle img, round(ox + x), round(oy + y), round(w), round(h), c
end function

line = function(x1, y1, x2, y2, c, thick=1)
	if thick <= 1 then
		raylib.ImageDrawLine img, round(ox + x1), round(oy + y1), round(ox + x2), round(oy + y2), c
	else
		raylib.ImageDrawLineEx img, [ox + x1, oy + y1], [ox + x2, oy + y2], thick, c
	end if
end function

circle = function(x, y, r, c)
	raylib.ImageDrawCircle img, round(ox + x), round(oy + y), round(r), c
end function

ring = function(x, y, r, c)
	raylib.ImageDrawCircleLines img, round(ox + x), round(oy + y), round(r), c
end function

ellipse = function(x, y, rx, ry, c)
	for yy in range(-floor(ry), floor(ry))
		f = 1 - (yy / ry) * (yy / ry)
		if f < 0 then continue
		w = rx * sqrt(f)
		raylib.ImageDrawRectangle img, round(ox + x - w), round(oy + y + yy), round(w * 2), 1, c
	end for
end function

tri = function(a, b, d, c)
	p1 = [ox + a[0], oy + a[1]]
	p2 = [ox + b[0], oy + b[1]]
	p3 = [ox + d[0], oy + d[1]]
	// raylib wants counter-clockwise order; fix it up if needed
	cross = (p2[0] - p1[0]) * (p3[1] - p1[1]) - (p2[1] - p1[1]) * (p3[0] - p1[0])
	if cross > 0 then
		raylib.ImageDrawTriangle img, p1, p3, p2, c
	else
		raylib.ImageDrawTriangle img, p1, p2, p3, c
	end if
end function

// The color at (x, y) in the current cell.
getPixel = function(x, y)
	m = raylib.GetImageColor(img, round(ox + x), round(oy + y))
	return [m.r, m.g, m.b, m.a]
end function

// Draw c over what's there, using c's alpha.
blendPixel = function(x, y, c)
	if x < 0 or y < 0 or x >= C or y >= C then return
	d = getPixel(x, y)
	a = c[3] / 255
	outA = a + d[3] / 255 * (1 - a)
	if outA <= 0 then return
	r = []
	for i in range(0, 2)
		r.push round((c[i] * a + d[i] * d[3] / 255 * (1 - a)) / outA)
	end for
	r.push round(outA * 255)
	pixel x, y, r
end function

blendRect = function(x, y, w, h, c)
	for yy in range(y, y + h - 1, 1)
		for xx in range(x, x + w - 1, 1)
			blendPixel xx, yy, c
		end for
	end for
end function

// Fill the whole cell from a function f(x, y) that returns a color (or
// null to leave that pixel alone).
fillWith = function(f)
	for y in range(0, C - 1)
		for x in range(0, C - 1)
			c = f(x, y)
			if c then pixel x, y, c
		end for
	end for
end function

//----------------------------------------------------------------------
// Walls
//
// Seen from a little south of straight overhead, lit from the lower left.
// Where a wall is open to the south, its front face shows in the bottom
// FACE_H rows of the tile; where it's open to the east or west, a SIDE_W
// sliver of that side shows.  The game builds each wall tile from quarters
// of the 5 pieces, so each quarter may depend only on its own two neighbors
// and the diagonal between them.  wallPieces takes care of that, given a
// "material" map with these functions:
//
// (MiniScript functions see their own locals, their enclosing function's
// locals, and globals, but not this module's other names.  So in a theme
// script, set a global `tk = tilekit` and call tk.rect and so on.)
//
//   mat.drawTop       draws the top surface over the whole cell.  It must
//                     look the same in every piece (it's called for each),
//                     and should tile seamlessly with itself left-right and
//                     up-down, since walls run in both directions.
//   mat.face(x, y)    color of the front face at (x, y): x 0-31 across the
//                     tile, y 0 to FACE_H-1 down the face (0 = its top edge).
//                     Should repeat every 32 pixels in x (or every 16, 8...).
//   mat.leftSide(x, y), mat.rightSide(x, y)
//                     color of the side slivers: x 0 to SIDE_W-1 from the
//                     outside edge inward, y 0-31 down the tile.  The left
//                     side is lit; the right is in shade.
//   mat.drawCap       (optional) drawn on top where the wall is open to the
//                     north, like snow along the top edge.  Keep it within
//                     the top 16 rows, and make it repeat every 16 pixels
//                     across (or draw it the same at x and x+16), so quarters
//                     line up.
//   mat.drawDetail(piece) (optional) drawn last; for touches that need to
//                     know the piece (0-4, see sprites.WALL_PIECES).  Keep in
//                     mind each quarter of the piece can end up anywhere.

// Whether map m (or anything it inherits from) has key k.
has = function(m, k)
	while m isa map
		if m.hasIndex(k) then return true
		if not m.hasIndex("__isa") then return false
		m = m.__isa
	end while
	return false
end function

// [north, east, south, west, diagonals] for each wall piece
pieceNeighbors = [[0,0,0,0,0], [1,0,1,0,0], [0,1,0,1,0], [1,1,1,1,0], [1,1,1,1,1]]

drawWallPiece = function(piece, mat)
	nb = pieceNeighbors[piece]
	mat.drawTop
	for y in range(0, C - 1)
		south = y >= C / 2
		if south then v = nb[2] else v = nb[0]
		for x in range(0, C - 1)
			east = x >= C / 2
			if east then h = nb[1] else h = nb[3]
			inFace = south and y >= C - FACE_H
			c = null
			if inFace and not v then
				c = mat.face(x, y - (C - FACE_H))
			else if not h and east and x >= C - SIDE_W then
				c = mat.rightSide(C - 1 - x, y)
			else if not h and not east and x < SIDE_W then
				c = mat.leftSide(x, y)
			else if inFace and v and h and not nb[4] and (x < SIDE_W or x >= C - SIDE_W) then
				// inside corner: a bit of front face joins the neighbors' faces
				c = mat.face(x, y - (C - FACE_H))
			end if
			if c then pixel x, y, c
		end for
	end for
	if not nb[0] and has(mat, "drawCap") then mat.drawCap
	if has(mat, "drawDetail") then mat.drawDetail piece
end function

// Draw all 5 pieces of a wall material into a sheet row (WALL_ROW or
// BREAKABLE_ROW).
wallPieces = function(row, mat)
	for piece in range(0, WALL_PIECES - 1)
		cell piece, row
		clearCell
		drawWallPiece piece, mat
	end for
end function

// Breakable walls: the theme's own walls, a little cracked and chipped, so
// they blend in until you look closely.  Copies the finished WALL_ROW into
// BREAKABLE_ROW and damages the copy, so call it after drawing the walls.
// The damage sits at the same spot in every piece, so cracks join up
// across quarters.  opts (optional map):
//   dark:  how much a crack darkens what's under it (default 0.55)
//   light: how much a crack's lit edge brightens it (default 1.2)
//   crack: a color to draw cracks in instead of darkening (e.g. pale for ice)
//   wide:  true for cracks 2 pixels wide (for dark or busy walls, where
//          thin cracks get lost)
CRACKS = [
  [[5,5], [8,7], [11,7], [14,10], [13,13], [17,16]],
  [[11,7], [13,4]],
  [[26,12], [24,16], [25,19], [22,23], [23,27], [21,30]],
  [[24,16], [28,18]]]
CHIPS = [[27, 4], [9, 24]]   // small pits (top) or notches (face edge)

crackedWalls = function(opts=null)
	if opts == null then opts = {}
	dark = mapGet(opts, "dark", 0.55)
	light = mapGet(opts, "light", 1.2)
	crackColor = mapGet(opts, "crack", null)
	wide = mapGet(opts, "wide", false)
	// copy the walls
	for piece in range(0, WALL_PIECES - 1)
		for y in range(0, C - 1)
			for x in range(0, C - 1)
				cell piece, WALL_ROW
				c = getPixel(x, y)
				cell piece, BREAKABLE_ROW
				pixel x, y, c
			end for
		end for
	end for
	// which pixels are cracked
	marks = {}
	for path in CRACKS
		for i in range(1, path.len - 1)
			a = path[i - 1]; b = path[i]
			n = max(abs(b[0] - a[0]), abs(b[1] - a[1]))
			for k in range(0, n)
				x = round(a[0] + (b[0] - a[0]) * k / n)
				y = round(a[1] + (b[1] - a[1]) * k / n)
				marks[x + "," + y] = 1
				if wide then marks[(x + 1) + "," + y] = 1
			end for
		end for
	end for
	for p in CHIPS
		for d in [[0,0], [1,0], [0,1], [1,1], [2,0]]
			marks[(p[0] + d[0]) + "," + (p[1] + d[1])] = 1
		end for
	end for
	// light comes from the lower left, so the upper-right lip of a crack
	// catches it
	lit = {}
	for k in marks.indexes
		xy = k.split(",")
		k2 = (xy[0].val + 1) + "," + (xy[1].val - 1)
		if not marks.hasIndex(k2) then lit[k2] = 1
	end for
	for piece in range(0, WALL_PIECES - 1)
		cell piece, BREAKABLE_ROW
		for k in marks.indexes
			xy = k.split(","); x = xy[0].val; y = xy[1].val
			c = getPixel(x, y)
			if c[3] == 0 then continue
			if crackColor then pixel x, y, crackColor else pixel x, y, shade(c, dark)
		end for
		for k in lit.indexes
			xy = k.split(","); x = xy[0].val; y = xy[1].val
			c = getPixel(x, y)
			if c[3] == 0 then continue
			pixel x, y, shade(c, light)
		end for
	end for
end function

// A simple material: a flat top with optional brick courses, a darker
// face, lit left side and shaded right side.
//   base: the top color
//   brick: true for a running-bond brick pattern (mortar lines)
//   mortar: mortar color (default: base darkened)
//   cap: color for a cap along the north edge (like snow), or null
// To vary it, make one and replace some of its functions, or make your own
// material with `new tilekit.SimpleMaterial` and override what you like.
SimpleMaterial = {}
SimpleMaterial.base = [150, 32, 40, 255]
SimpleMaterial.brick = true
SimpleMaterial.mortar = [95, 20, 28, 255]
SimpleMaterial.cap = null
SimpleMaterial.drawTop = function
	rect 0, 0, C, C, shade(self.base, 1.1)
	if not self.brick then return
	for y in [7, 15, 23, 31]
		rect 0, y, C, 1, self.mortar
	end for
	for y in [0, 8, 16, 24]
		off = (y / 8 % 2) * 8
		for x in [off, off + 16]
			rect x, y, 1, 7, self.mortar
		end for
	end for
end function
SimpleMaterial.face = function(x, y)
	if y == 0 then return shade(self.base, 1.35)   // lit top edge
	if self.brick then
		if y == 4 then return shade(self.mortar, 0.7)
		if y < 4 and x % 8 == 0 then return shade(self.mortar, 0.7)
		if y > 4 and (x + 4) % 8 == 0 then return shade(self.mortar, 0.7)
	end if
	return shade(self.base, 0.62)
end function
SimpleMaterial.leftSide = function(x, y)
	return shade(self.base, 0.85)
end function
SimpleMaterial.rightSide = function(x, y)
	return shade(self.base, 0.4)
end function
SimpleMaterial.drawCap = function
	if not self.cap then return
	rect 0, 0, C, 5, self.cap
	circle 7, 5, 2, self.cap     // drips, the same in each half
	circle 23, 5, 2, self.cap
	circle 12, 5, 1, self.cap
	circle 28, 5, 1, self.cap
end function
SimpleMaterial.drawDetail = function(piece)
end function

simpleMaterial = function(base, brick=true, mortar=null, cap=null)
	m = new SimpleMaterial
	m.base = base
	m.brick = brick
	if mortar == null then mortar = shade(base, 0.62)
	m.mortar = mortar
	m.cap = cap
	return m
end function

//----------------------------------------------------------------------
// Shadows: each wall's shadow is its footprint swept FACE_H pixels up and
// to the right.  Cell `mask` of SHADOW_ROW shades a floor tile that has
// walls to its west (1), southwest (2) and south (4).

shadows = function(color=null)
	if color == null then color = SHADOW
	for mask in range(0, 7)
		cell mask, SHADOW_ROW
		clearCell
		if mask == 0 then continue
		for y in range(0, C - 1)
			for x in range(0, C - 1)
				inW = bitAnd(mask, 1) and x < FACE_H and y < C - x
				inSW = bitAnd(mask, 2) and x < FACE_H and y >= C - FACE_H
				inS = bitAnd(mask, 4) and y >= C - FACE_H and x >= C - y
				if inW or inSW or inS then pixel x, y, color
			end for
		end for
	end for
end function

//----------------------------------------------------------------------
// Doors: a thin slab across the middle of the tile, over a transparent
// background (the game draws the floor first).  An east-west door (doorH)
// shows its top (rows 11-17) and front face (rows 18-21); a north-south
// door (doorV) shows its top (columns 14-18) and a sliver of its left side
// (columns 12-13).  Each casts a small shadow up and to the right.  Doors
// in a row join up, so make doorH repeat across and doorV repeat down.

standardDoors = function(body, trim, stud=null, shadowColor=null)
	if stud == null then stud = trim
	if shadowColor == null then shadowColor = SHADOW
	cell TILE_COLS.doorH, 0
	clearCell
	rect 0, 7, C, 4, shadowColor
	rect 0, 11, C, 7, shade(body, 1.15)
	rect 0, 11, C, 1, shade(body, 1.4)
	rect 0, 14, C, 1, trim
	rect 0, 18, C, 4, shade(body, 0.8)
	for x in [3, 11, 19, 27]
		rect x, 19, 2, 2, stud
	end for
	cell TILE_COLS.doorV, 0
	clearCell
	rect 19, 0, 4, C, shadowColor
	rect 12, 0, 2, C, shade(body, 0.95)
	rect 14, 0, 5, C, shade(body, 1.15)
	rect 18, 0, 1, C, shade(body, 0.8)
	rect 16, 0, 1, C, trim
	for y in [3, 11, 19, 27]
		rect 12, y, 2, 2, stud
	end for
end function

//----------------------------------------------------------------------
// Other single tiles.  The exit and teleporter are drawn opaque (they
// replace the floor); the web is transparent between its threads (it's
// drawn over the floor and over anyone stuck in it).

standardExit = function(hole=null, rings=null)
	if hole == null then hole = [10, 10, 20, 255]
	if rings == null then rings = [[200, 220, 255, 255], [150, 170, 220, 255], [100, 120, 180, 255]]
	cell TILE_COLS.exit, 0
	rect 0, 0, C, C, hole
	r = 13
	for c in rings
		ring 16, 16, r, c
		r -= 4
	end for
end function

standardTeleporter = function(floor, rim=null, disc=null, mark=null)
	if rim == null then rim = [70, 90, 140, 255]
	if disc == null then disc = [120, 170, 230, 255]
	if mark == null then mark = [255, 255, 255, 255]
	cell TILE_COLS.teleporter, 0
	rect 0, 0, C, C, floor
	circle 16, 16, 14, rim
	circle 16, 16, 12, disc
	ring 16, 16, 12, mix(disc, mark, 0.6)
	ring 16, 16, 8, mix(disc, mark, 0.3)
	for k in range(0, 2)   // a snowflake
		a = k * pi / 3
		line 16 - cos(a) * 9, 16 - sin(a) * 9, 16 + cos(a) * 9, 16 + sin(a) * 9, mark
	end for
	circle 16, 16, 2, mark
end function

standardWeb = function(thread=null)
	if thread == null then thread = [240, 240, 250, 220]
	cell TILE_COLS.web, 0
	clearCell
	ends = [[16, 0], [31, 0], [31, 16], [31, 31], [16, 31], [0, 31], [0, 16], [0, 0]]
	for e in ends
		line 16, 16, e[0], e[1], thread
	end for
	for t in [0.28, 0.55, 0.82]
		for i in range(0, 7)
			a = ends[i]
			b = ends[(i + 1) % 8]
			sag = 1 - 0.08 * (t > 0.3)
			line 16 + (a[0] - 16) * t, 16 + (a[1] - 16) * t, 16 + (b[0] - 16) * t * sag, 16 + (b[1] - 16) * t * sag, thread
		end for
	end for
	pixel 22, 9, [255, 255, 200, 255]
	pixel 9, 21, [200, 230, 255, 255]
end function

// The trap plate: a pressure plate set into the floor, drawn over the floor
// (keep the rest of the cell transparent).  Players should be able to spot
// it, but it shouldn't shout.  This standard one is translucent, so it
// suits any floor; save() puts it in for themes that don't draw their own.
standardTrap = function
	cell TILE_COLS.trap, 0
	clearCell
	rect 8, 8, 16, 16, [0, 0, 0, 90]           // recess
	rect 9, 9, 14, 14, [40, 40, 50, 120]        // plate
	rect 9, 22, 14, 1, [255, 255, 255, 70]      // lit lower edge
	rect 9, 9, 1, 14, [255, 255, 255, 50]       // lit left edge
	rect 9, 9, 14, 1, [0, 0, 0, 120]            // shaded top edge
	rect 22, 9, 1, 14, [0, 0, 0, 120]           // shaded right edge
	for p in [[11, 11], [20, 11], [11, 20], [20, 20]]
		pixel p[0], p[1], [200, 200, 210, 140]  // rivets
	end for
	rect 14, 15, 4, 2, [0, 0, 0, 110]           // slot
end function

// Plain floor tiles: four slight variations of one color, with a faint
// grid line on the top and left edges and a few sparkles.
standardFloors = function(base, speck=null)
	if speck == null then speck = shade(base, 1.6)
	for i in range(0, 3)
		cell i, 0
		rect 0, 0, C, C, shade(base, 1 + i * 0.04)
		rect 0, 0, C, 1, shade(base, 0.8)
		rect 0, 0, 1, C, shade(base, 0.8)
		for k in range(0, 5)
			pixel (k * 13 + i * 7) % 30 + 1, (k * 7 + i * 11) % 30 + 1, speck
		end for
	end for
end function

//----------------------------------------------------------------------
// A complete, plain sheet from a palette: a map with any of
//   floor, wall, mortar, cap, door, trim, shadow
// (colors; wallBrick is true/false).

basicTheme = function(p)
	standardFloors p.floor
	w = simpleMaterial(p.wall, mapGet(p, "wallBrick", true), mapGet(p, "mortar", null), mapGet(p, "cap", null))
	wallPieces WALL_ROW, w
	crackedWalls
	shadows mapGet(p, "shadow", null)
	standardDoors mapGet(p, "door", [120, 72, 32, 255]), mapGet(p, "trim", [235, 195, 60, 255])
	standardExit
	standardTeleporter p.floor
	standardWeb
end function
