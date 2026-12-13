// ending.ms: the ending screen, shown when the players finish level 12.
// A big Christmas tree with ornaments and blinking lights, a toy train
// going around it, and presents underneath.
//
// From the game (with the window open and fonts and audio loaded):
//
//     import "ending"
//     ending.main canvas, scores   // returns when a player presses fire
//
//   canvas  the game's 1920x1080 render texture (or null to make one)
//   scores  list of {"name", "score", "color"}, one per player (color is
//           optional); those with nonzero scores are listed, highest first,
//           in a "FINAL SCORES" panel on the right
//
// Run on its own, to work on it:
//
//     ./raylib-miniscript assets/ending.ms
//     ./raylib-miniscript assets/ending.ms --shot OUT.png [SECONDS]
//          (save a screenshot after SECONDS, default 3, and quit)
//
// For the first MIN_TIME seconds, no button or key leaves (and "PRESS FIRE"
// isn't shown); after that, fire or Esc does.  F8 saves a screenshot to
// ~/DailyPurge; F11 toggles fullscreen.
//
// The tree, its decorations and the room are drawn once, into render
// textures; each frame draws those, then the lights, star, train, smoke,
// presents and snow on top.

// In the game, this uses the game's own (global) modules, already set up;
// importing them here would make fresh, unloaded copies.  Run on its own,
// it imports them itself.
if refEquals(locals, globals) then
	import "util"
	import "config"
	import "fonts"
	import "input"
	import "audio"
	import "dateTime"
end if

W = config.SCREEN_W
H = config.SCREEN_H
CX = W / 2

MUSIC = "tannenbaum"
MIN_TIME = 3          // seconds before fire (or Esc) leaves the screen

//----------------------------------------------------------------------
// Layout
//----------------------------------------------------------------------
// Tree tiers, top to bottom: [top y, bottom y, half width at the bottom]
TIERS = [[100, 330, 170], [200, 470, 265], [315, 610, 350], [435, 735, 420], [555, 835, 480]]
STAR_Y = 92
TRUNK_HALF_W = 48
TRUNK_BOTTOM = 880

// The train's track: an ellipse on the floor around the tree
TRACK_CY = 892
TRACK_RX = 790
TRACK_RY = 106
RAIL_DX = 16          // half the gauge, across the ellipse (x and y)
RAIL_DY = 7
TRAIN_SPEED = 0.3     // radians per second around the track
TRAIN_SCALE = 1.45    // size of the train (at the front of the track)

FLOOR_Y = 700         // where the wall meets the floor

// Colors
NEEDLE_DARK = [10, 46, 28, 255]
NEEDLE_MID = [28, 98, 50, 255]
NEEDLE_LIGHT = [92, 170, 90, 255]
GOLD = [235, 190, 60, 255]
LIGHT_COLORS = [[255, 50, 50, 255], [60, 230, 80, 255], [70, 130, 255, 255],
  [255, 215, 50, 255], [255, 130, 30, 255], [235, 80, 235, 255]]
BAUBLE_COLORS = [[200, 25, 35, 255], [235, 185, 50, 255], [40, 80, 200, 255],
  [190, 195, 210, 255], [130, 40, 160, 255], [30, 150, 140, 255]]
PAPER_COLORS = [[200, 30, 40, 255], [30, 120, 60, 255], [40, 70, 170, 255],
  [230, 220, 200, 255], [120, 40, 140, 255], [230, 160, 40, 255], [30, 140, 170, 255]]
RIBBON_COLORS = [[240, 200, 70, 255], [235, 235, 245, 255], [200, 30, 40, 255], [40, 150, 70, 255]]

//----------------------------------------------------------------------
// Small helpers
//----------------------------------------------------------------------
clamp01 = function(x)
	if x < 0 then return 0
	if x > 1 then return 1
	return x
end function

lerp = function(a, b, t)
	return a + (b - a) * t
end function

shade = function(c, f)
	return raylib.ColorBrightness(c, f)
end function

alpha = function(c, a)
	return raylib.ColorAlpha(c, clamp01(a))
end function

pick = function(list)
	return list[floor(rnd * list.len)]
end function

// Half the tree's width at height y (0 above or below it).
treeHalfWidth = function(y)
	result = 0
	for t in TIERS
		if y >= t[0] and y <= t[1] then
			result = max(result, t[2] * (y - t[0]) / (t[1] - t[0]))
		end if
	end for
	return result
end function

// Point on the track's center line at angle a (radians; pi/2 is the front)
trackPoint = function(a, rx=null, ry=null)
	if rx == null then rx = TRACK_RX
	if ry == null then ry = TRACK_RY
	return [CX + rx * cos(a), TRACK_CY + ry * sin(a)]
end function

beginNormalBlend = function
	// Blend colors as usual, but keep the target opaque where anything is
	// drawn (as main.ms does for its canvas).
	raylib.rlSetBlendFactorsSeparate raylib.RL_SRC_ALPHA, raylib.RL_ONE_MINUS_SRC_ALPHA,
	  raylib.RL_ONE, raylib.RL_ONE, raylib.RL_FUNC_ADD, raylib.RL_MAX
	raylib.BeginBlendMode raylib.BLEND_CUSTOM_SEPARATE
end function

drawTarget = function(rt)
	raylib.DrawTexturePro rt.texture, [0, 0, W, -H], [0, 0, W, H], [0, 0], 0, raylib.WHITE
end function

//----------------------------------------------------------------------
// The room (drawn once): wall, floor, rug, track
//----------------------------------------------------------------------
drawRoom = function
	// wall: dark, with faint stripes, and a warm glow behind the tree
	raylib.DrawRectangleGradientV 0, 0, W, FLOOR_Y, [16, 22, 44, 255], [38, 30, 52, 255]
	for x in range(0, W, 64)
		raylib.DrawRectangle x, 0, 22, FLOOR_Y, [255, 255, 255, 6]
	end for
	raylib.DrawCircleGradient CX, 470, 760, [255, 190, 100, 50], [255, 190, 100, 0]
	// chair rail and baseboard
	raylib.DrawRectangle 0, 430, W, 10, [60, 44, 60, 255]
	raylib.DrawRectangle 0, FLOOR_Y - 26, W, 26, [70, 40, 34, 255]
	raylib.DrawRectangle 0, FLOOR_Y - 26, W, 4, [100, 62, 50, 255]
	// floor: planks, closer (lower) ones a little wider and lighter
	raylib.DrawRectangleGradientV 0, FLOOR_Y, W, H - FLOOR_Y, [62, 36, 24, 255], [112, 66, 40, 255]
	y = FLOOR_Y
	gap = 18
	while y < H
		raylib.DrawRectangle 0, y, W, 2, [40, 22, 14, 160]
		y += gap
		gap *= 1.16
	end while
	// rug under the tree
	raylib.DrawEllipse CX, TRACK_CY + 8, TRACK_RX + 110, TRACK_RY + 52, [150, 120, 50, 255]
	raylib.DrawEllipse CX, TRACK_CY + 8, TRACK_RX + 96, TRACK_RY + 44, [120, 20, 32, 255]
	raylib.DrawEllipse CX, TRACK_CY + 8, TRACK_RX + 40, TRACK_RY + 22, [140, 30, 40, 255]
	raylib.DrawEllipseLines CX, TRACK_CY + 8, TRACK_RX + 70, TRACK_RY + 34, [200, 160, 70, 255]
	drawFireplace
	drawTrack
end function

drawTrack = function
	n = 120
	// ties
	for i in range(0, n - 1)
		a = 2 * pi * i / n
		p0 = trackPoint(a, TRACK_RX - RAIL_DX - 8, TRACK_RY - RAIL_DY - 4)
		p1 = trackPoint(a, TRACK_RX + RAIL_DX + 8, TRACK_RY + RAIL_DY + 4)
		raylib.DrawLineEx p0, p1, 7, [74, 48, 30, 255]
		raylib.DrawLineEx p0, p1, 3, [96, 64, 40, 255]
	end for
	// rails
	for side in [-1, 1]
		pts = []
		for i in range(0, 240)
			pts.push trackPoint(2 * pi * i / 240, TRACK_RX + side * RAIL_DX, TRACK_RY + side * RAIL_DY)
		end for
		for i in range(0, pts.len - 2)
			raylib.DrawLineEx pts[i], pts[i + 1], 4, [120, 125, 135, 255]
		end for
		for i in range(0, pts.len - 2)
			p = pts[i]
			q = pts[i + 1]
			raylib.DrawLineEx [p[0], p[1] - 1], [q[0], q[1] - 1], 1.5, [210, 215, 225, 255]
		end for
	end for
end function

//----------------------------------------------------------------------
// The tree (drawn once): needles, garlands, ornaments, light wires
//----------------------------------------------------------------------
drawTrunk = function
	x = CX - TRUNK_HALF_W
	raylib.DrawRectangleGradientH x, 780, TRUNK_HALF_W * 2, TRUNK_BOTTOM - 780, [92, 56, 30, 255], [50, 28, 16, 255]
	for i in range(0, 5)
		bx = x + 10 + i * 15
		raylib.DrawLineEx [bx, 790], [bx + 3, TRUNK_BOTTOM - 4], 2, [40, 22, 12, 200]
	end for
end function

// Many short needle strokes across one tier, lit from the upper left;
// tips (the tier's edges) are lighter than the middle.
drawTier = function(tier)
	top = tier[0]
	bottom = tier[1]
	hw = tier[2]
	h = bottom - top
	raylib.DrawTriangle [CX, top - 10], [CX - hw, bottom], [CX + hw, bottom], NEEDLE_DARK
	segs = round(hw * 2 / 64)
	seg = hw * 2 / segs
	for j in range(0, segs - 1)
		raylib.DrawEllipse CX - hw + (j + 0.5) * seg, bottom - 2, seg * 0.58, 14 + rnd * 8, NEEDLE_DARK
	end for
	count = round(hw * h / 14)
	for k in range(1, count)
		v = sqrt(rnd)
		u = rnd * 2 - 1
		drawNeedle top, h, hw, u, v, 0
	end for
	// tips along the bottom and sides
	for k in range(1, round(count / 3))
		if rnd < 0.6 then
			u = rnd * 2 - 1
			v = 0.9 + rnd * 0.12
		else
			u = (0.82 + rnd * 0.2) * pick([-1, 1])
			v = 0.15 + rnd * 0.85
		end if
		drawNeedle top, h, hw, u, v, 0.25
	end for
end function

drawNeedle = function(top, h, hw, u, v, boost)
	y = top + v * h + (1 - u * u) * 10 * v * v   // the tier's bottom droops
	x = CX + u * hw * v
	edge = max(abs(u), v * v)
	lit = 0.2 + 0.55 * edge * edge - 0.22 * u + (rnd - 0.5) * 0.35 + boost
	lit = clamp01(lit)
	if lit < 0.5 then
		c = raylib.ColorLerp(NEEDLE_DARK, NEEDLE_MID, lit * 2)
	else
		c = raylib.ColorLerp(NEEDLE_MID, NEEDLE_LIGHT, lit * 2 - 1)
	end if
	ang = atan(y - (top - h * 0.3), x - CX) + (rnd - 0.5) * 1.1
	len = (7 + rnd * 12) * (0.6 + 0.6 * v)
	raylib.DrawLineEx [x, y], [x + cos(ang) * len, y + sin(ang) * len], 2 + rnd * 1.5, c
end function

// A swagged garland of gold beads across the tree at height y.
drawGarland = function(y, slope, swags)
	n = 90
	for i in range(0, n)
		t = i / n
		yy = y + slope * (t - 0.5) + 22 * abs(sin(pi * t * swags))
		x = CX + (2 * t - 1) * treeHalfWidth(yy) * 0.9
		raylib.DrawCircle x, yy, 3.6, [150, 110, 30, 255]
		raylib.DrawCircle x - 0.8, yy - 0.8, 2.6, GOLD
		raylib.DrawCircle x - 1.2, yy - 1.4, 1, [255, 245, 200, 255]
	end for
end function

// Light strings: each one a sagging curve that hugs the tree's outline.
// Fills in bulbs, a list of {x, y, color, phase, speed, b}.
makeLights = function
	result = []
	for k in range(0, 6)
		yL = 190 + k * 95
		yR = yL + 55
		if k % 2 then
			tmp = yL
			yL = yR
			yR = tmp
		end if
		widest = treeHalfWidth(max(yL, yR) + 30)
		n = round(widest * 2 / 46)
		for i in range(1, n - 1)
			t = i / n
			y = lerp(yL, yR, t) + 32 * sin(pi * t)
			x = CX + (2 * t - 1) * treeHalfWidth(y) * 0.92
			b = {"x":x, "y":y, "color":LIGHT_COLORS[(i + k) % LIGHT_COLORS.len]}
			b.colorIndex = (i + k) % LIGHT_COLORS.len
			b.index = result.len
			b.phase = rnd * 2 * pi
			b.speed = 2 + rnd * 3
			b.b = 1
			result.push b
		end for
	end for
	return result
end function

drawLightWires = function
	prev = null
	for b in bulbs
		if prev and abs(prev.x - b.x) < 80 then
			mx = (prev.x + b.x) / 2
			my = (prev.y + b.y) / 2 + 6
			raylib.DrawLineEx [prev.x, prev.y - 7], [mx, my - 7], 2, [12, 26, 16, 255]
			raylib.DrawLineEx [mx, my - 7], [b.x, b.y - 7], 2, [12, 26, 16, 255]
		end if
		raylib.DrawRectangle b.x - 3, b.y - 9, 6, 5, [30, 60, 30, 255]
		prev = b
	end for
end function

drawBauble = function(x, y, r, c)
	raylib.DrawLineEx [x, y - r - 9], [x, y - r], 1.5, [200, 170, 90, 255]
	raylib.DrawRectangle x - r * 0.3, y - r - 3, r * 0.6, 5, [210, 180, 90, 255]
	raylib.DrawCircle x, y, r, shade(c, -0.45)
	raylib.DrawCircle x - r * 0.12, y - r * 0.12, r * 0.86, c
	raylib.DrawCircle x - r * 0.25, y - r * 0.25, r * 0.5, shade(c, 0.25)
	raylib.DrawCircle x - r * 0.4, y - r * 0.4, r * 0.22, [255, 255, 255, 200]
end function

drawCandyCane = function(x, y)
	pts = []
	for i in range(0, 6)   // the hook: half a circle, from the tip over to the stem
		a = pi - pi * i / 6
		pts.push [x - 8 + 8 * cos(a), y - 8 * sin(a)]
	end for
	for i in range(1, 4)
		pts.push [x, y + i * 9]
	end for
	for i in range(0, pts.len - 2)
		c = [245, 245, 245, 255]
		if i % 2 then c = [210, 30, 40, 255]
		raylib.DrawLineEx pts[i], pts[i + 1], 6, c
		raylib.DrawCircleV pts[i + 1], 3, c
	end for
end function

makeOrnaments = function
	result = []
	tries = 0
	while result.len < 64 and tries < 5000
		tries += 1
		y = 170 + rnd * 640
		x = CX + (rnd * 2 - 1) * treeHalfWidth(y) * 0.82
		ok = true
		for o in result
			if (o.x - x)^2 + (o.y - y)^2 < 48^2 then
				ok = false
				break
			end if
		end for
		for b in bulbs
			if (b.x - x)^2 + (b.y - y)^2 < 24^2 then
				ok = false
				break
			end if
		end for
		if not ok then continue
		o = {"x":x, "y":y, "r":9 + 7 * (y - 170) / 640 + rnd * 3, "color":pick(BAUBLE_COLORS)}
		o.cane = (result.len % 8 == 5)
		result.push o
	end while
	return result
end function

drawTree = function
	drawTrunk
	for i in range(TIERS.len - 1, 0)
		drawTier TIERS[i]
	end for
	drawGarland 260, 40, 2
	drawGarland 445, -50, 3
	drawGarland 640, 60, 4
	drawLightWires
	for o in ornaments
		if o.cane then drawCandyCane o.x, o.y else drawBauble o.x, o.y, o.r, o.color
	end for
end function

//----------------------------------------------------------------------
// The fireplace, on the wall left of the tree.  The bricks, mantel and
// stockings are drawn once, with the room; the logs and fire every frame.
//----------------------------------------------------------------------
FP_X = 330            // center
FP_LEFT = 150         // brick surround
FP_RIGHT = 510
FP_TOP = 470
OPEN_HALF_W = 118     // the opening (arched at the top)
OPEN_TOP = 560
FIRE_Y = 668          // where the flames start (top of the log pile)
// The heroes (as in actors.heroes), for their stockings and the sample scores
HERO_NAMES = ["Warrior", "Valkyrie", "Wizard", "Elf"]
HERO_COLORS = [[205, 40, 45, 255], [60, 110, 230, 255], [235, 200, 40, 255], [40, 170, 70, 255]]

drawBricks = function(x0, y0, x1, y1, base)
	raylib.DrawRectangle x0, y0, x1 - x0, y1 - y0, [70, 40, 36, 255]   // mortar
	bw = 40
	bh = 18
	row = 0
	for y in range(y0, y1 - 1, bh)
		off = (row % 2) * bw / 2
		for x in range(x0 - off, x1 - 1, bw)
			l = max(x, x0) + 1.5
			r = min(x + bw, x1) - 1.5
			if r <= l then continue
			c = shade(base, (rnd - 0.5) * 0.25)
			raylib.DrawRectangleRec [l, y + 1.5, r - l, min(bh, y1 - y) - 3], c
		end for
		row += 1
	end for
end function

drawStocking = function(x, c, toeLeft)
	dir = 1
	if toeLeft then dir = -1
	top = FP_TOP + 6
	raylib.DrawLineEx [x, FP_TOP - 2], [x, top + 4], 2, GOLD
	raylib.DrawRectangleRec [x - 15, top + 14, 30, 62], c
	raylib.DrawRectangleRounded [x - 15 + min(0, dir) * 22, top + 58, 52, 30], 0.9, 12, c
	raylib.DrawRectangleRec [x - 15 + (dir < 0) * 15, top + 14, 15, 62], shade(c, -0.2)
	raylib.DrawCircle x + dir * 30, top + 74, 8, [240, 240, 240, 255]   // toe
	raylib.DrawRectangleRounded [x - 19, top + 2, 38, 18], 0.6, 8, [245, 245, 245, 255]   // cuff
	for i in range(0, 4)
		raylib.DrawCircle x - 16 + i * 8, top + 4, 4, [250, 250, 250, 255]
	end for
end function

drawFireplace = function
	// hearth: a stone slab on the floor, seen a little from above
	quad [FP_LEFT - 20, FLOOR_Y], [FP_RIGHT + 20, FLOOR_Y], [FP_RIGHT + 40, FLOOR_Y + 34], [FP_LEFT - 40, FLOOR_Y + 34], [120, 112, 108, 255]
	raylib.DrawRectangle FP_LEFT - 40, FLOOR_Y + 34, FP_RIGHT - FP_LEFT + 80, 8, [80, 74, 72, 255]
	// brick surround and the opening
	drawBricks FP_LEFT, FP_TOP, FP_RIGHT, FLOOR_Y, [150, 58, 44, 255]
	raylib.DrawEllipse FP_X, OPEN_TOP, OPEN_HALF_W + 10, 42, [60, 34, 30, 255]
	raylib.DrawRectangle FP_X - OPEN_HALF_W - 10, OPEN_TOP, OPEN_HALF_W * 2 + 20, FLOOR_Y - OPEN_TOP, [60, 34, 30, 255]
	raylib.DrawEllipse FP_X, OPEN_TOP, OPEN_HALF_W, 34, [18, 10, 9, 255]
	raylib.DrawRectangleGradientV FP_X - OPEN_HALF_W, OPEN_TOP, OPEN_HALF_W * 2, FLOOR_Y - OPEN_TOP, [18, 10, 9, 255], [44, 24, 18, 255]
	// soot-dark bricks at the back of the firebox
	for y in range(OPEN_TOP + 20, FLOOR_Y - 20, 18)
		raylib.DrawRectangle FP_X - OPEN_HALF_W + 26, y, OPEN_HALF_W * 2 - 52, 1, [60, 34, 26, 255]
	end for
	// firebox floor, and its sides angling in
	quad [FP_X - OPEN_HALF_W, FLOOR_Y], [FP_X - OPEN_HALF_W + 24, FLOOR_Y - 18], [FP_X + OPEN_HALF_W - 24, FLOOR_Y - 18], [FP_X + OPEN_HALF_W, FLOOR_Y], [36, 26, 22, 255]
	// mantel
	raylib.DrawRectangle FP_LEFT - 30, FP_TOP - 24, FP_RIGHT - FP_LEFT + 60, 26, [92, 54, 32, 255]
	raylib.DrawRectangle FP_LEFT - 30, FP_TOP - 24, FP_RIGHT - FP_LEFT + 60, 5, [130, 82, 50, 255]
	raylib.DrawRectangle FP_LEFT - 22, FP_TOP + 2, FP_RIGHT - FP_LEFT + 44, 6, [60, 34, 20, 255]
	// stockings, one per hero
	for i in HERO_COLORS.indexes
		x = FP_LEFT + 45 + i * (FP_RIGHT - FP_LEFT - 90) / 3
		drawStocking x, HERO_COLORS[i], i < 2
	end for
end function

// Fire particles: {x, y, vx, vy, age, life, r, spark}
fire = []
fireTimer = 0

updateFire = function(dt)
	for i in range(fire.len - 1, 0, -1)
		f = fire[i]
		f.age += dt
		if f.age >= f.life or f.y < OPEN_TOP - 20 then
			fire.remove i
			continue
		end if
		f.x += f.vx * dt + sin(f.age * 9 + f.phase) * 18 * dt
		f.y += f.vy * dt
		f.vx -= (f.x - FP_X) * 1.4 * dt   // flames lean in toward the middle
	end for
	outer.fireTimer += dt
	while fireTimer > 0
		outer.fireTimer -= 1 / 160
		spark = rnd < 0.04
		f = {"x":FP_X + (rnd - 0.5) * 150, "y":FIRE_Y + rnd * 10, "age":0, "phase":rnd * 6}
		f.spark = spark
		if spark then
			f.vx = (rnd - 0.5) * 50
			f.vy = -(140 + rnd * 80)
			f.life = 0.6 + rnd * 0.5
			f.r = 1.6
		else
			f.vx = (rnd - 0.5) * 20
			f.vy = -(90 + rnd * 90)
			f.life = 0.45 + rnd * 0.55
			f.r = 11 + rnd * 9 - abs(f.x - FP_X) * 0.07   // (taller in the middle)
		end if
		fire.push f
	end while
end function

FLAME_RAMP = [[255, 245, 190], [255, 200, 70], [245, 120, 25], [190, 45, 15], [90, 15, 10]]

flameColor = function(frac, a)
	x = clamp01(frac) * (FLAME_RAMP.len - 1)
	i = min(floor(x), FLAME_RAMP.len - 2)
	t = x - i
	c0 = FLAME_RAMP[i]
	c1 = FLAME_RAMP[i + 1]
	return [lerp(c0[0], c1[0], t), lerp(c0[1], c1[1], t), lerp(c0[2], c1[2], t), 255 * clamp01(a)]
end function

drawLog = function(x, y, len, thick, ang, glow)
	raylib.DrawRectanglePro [x, y, len, thick], [len / 2, thick / 2], ang, [74, 46, 28, 255]
	raylib.DrawRectanglePro [x, y - thick * 0.22, len, thick * 0.25], [len / 2, thick * 0.125], ang, [96, 62, 38, 255]
	a = ang * pi / 180
	for side in [-1, 1]
		ex = x + side * cos(a) * len / 2
		ey = y + side * sin(a) * len / 2
		raylib.DrawEllipse ex, ey, thick * 0.28, thick / 2, [168, 120, 76, 255]
		raylib.DrawEllipse ex, ey, thick * 0.14, thick / 4, [130, 88, 52, 255]
	end for
	// glowing embers along the underside
	raylib.BeginBlendMode raylib.BLEND_ADDITIVE
	for k in range(-2, 2)
		ex = x + cos(a) * k * len / 6
		ey = y + sin(a) * k * len / 6 + thick * 0.35
		raylib.DrawCircleGradient ex, ey, thick * 0.6, [255, 90, 20, 140 * glow], [255, 60, 10, 0]
	end for
	beginNormalBlend
end function

drawFire = function(t)
	flick = 0.75 + 0.15 * sin(t * 13) + 0.1 * sin(t * 29 + 1)
	// firelight on the wall, hearth and floor
	raylib.BeginBlendMode raylib.BLEND_ADDITIVE
	raylib.DrawCircleGradient FP_X, FIRE_Y, 380 * flick, [255, 130, 40, 55 * flick], [255, 100, 30, 0]
	raylib.DrawCircleGradient FP_X, FIRE_Y - 10, 130, [255, 120, 30, 120 * flick], [255, 80, 20, 0]
	beginNormalBlend
	// grate and logs (the back one first, flames, then the front ones)
	raylib.DrawRectangle FP_X - 80, FIRE_Y + 18, 160, 6, [20, 20, 22, 255]
	for x in [FP_X - 70, FP_X + 66]
		raylib.DrawRectangle x, FIRE_Y + 18, 6, FLOOR_Y - 18 - FIRE_Y - 6, [20, 20, 22, 255]
	end for
	drawLog FP_X + 6, FIRE_Y - 2, 150, 24, -4, flick
	raylib.BeginBlendMode raylib.BLEND_ADDITIVE
	for f in fire
		frac = f.age / f.life
		if f.spark then
			raylib.DrawCircle f.x, f.y, f.r, flameColor(frac * 0.6, 1.2 - frac)
		else
			r = f.r * (1 - frac * 0.7)
			raylib.DrawCircleGradient f.x, f.y, r, flameColor(frac, 0.75 * (1 - frac)), flameColor(frac + 0.2, 0)
		end if
	end for
	beginNormalBlend
	drawLog FP_X - 30, FIRE_Y + 12, 140, 26, 8, flick
	drawLog FP_X + 40, FIRE_Y + 14, 130, 24, -10, flick
end function

//----------------------------------------------------------------------
// Things drawn every frame: star, lights, glints
//----------------------------------------------------------------------
drawStar = function(t)
	pulse = 0.75 + 0.25 * sin(t * 2.2)
	raylib.BeginBlendMode raylib.BLEND_ADDITIVE
	raylib.DrawCircleGradient CX, STAR_Y, 150 * pulse, [255, 220, 120, 90], [255, 200, 80, 0]
	for i in range(0, 7)   // slowly turning rays
		a = t * 0.3 + i * pi / 4
		len = 120 + 30 * sin(t * 3 + i)
		p1 = [CX + cos(a) * len, STAR_Y + sin(a) * len]
		p2 = [CX + cos(a + 0.05) * 20, STAR_Y + sin(a + 0.05) * 20]
		p3 = [CX + cos(a - 0.05) * 20, STAR_Y + sin(a - 0.05) * 20]
		raylib.DrawTriangle p1, p2, p3, [255, 230, 150, 50]
	end for
	beginNormalBlend
	pts = []
	for i in range(0, 9)
		a = -pi / 2 + i * pi / 5
		r = 56
		if i % 2 then r = 23
		pts.push [CX + cos(a) * r, STAR_Y + sin(a) * r]
	end for
	for i in range(0, 9)
		j = (i + 1) % 10
		c = [255, 200, 50, 255]
		if i % 2 then c = [225, 160, 30, 255]   // facets
		raylib.DrawTriangle [CX, STAR_Y], pts[i], pts[j], c
	end for
	raylib.DrawCircle CX, STAR_Y, 9, [255, 245, 200, 255]
end function

// How bright each bulb wants to be: the pattern changes every few seconds.
updateLights = function(t, dt)
	mode = floor(t / 7) % 4
	step = floor(t * 7)
	for b in bulbs
		if mode == 0 then        // twinkle
			target = clamp01(0.5 + sin(t * b.speed + b.phase) * 1.5)
		else if mode == 1 then   // chase
			target = ((b.index + step) % 4 != 0)
		else if mode == 2 then   // colors take turns
			target = (b.colorIndex % 3 == floor(t * 2.5) % 3)
		else                     // all on, a few flickering
			target = 1
			if (b.index * 7 + step) % 23 == 0 then target = 0.2
		end if
		b.b += (target - b.b) * min(1, dt * 14)
	end for
end function

drawLights = function
	raylib.BeginBlendMode raylib.BLEND_ADDITIVE
	for b in bulbs
		if b.b < 0.05 then continue
		c = b.color
		raylib.DrawCircleGradient b.x, b.y, 14 + 10 * b.b, [c[0], c[1], c[2], 120 * b.b], [c[0], c[1], c[2], 0]
	end for
	beginNormalBlend
	for b in bulbs
		c = b.color
		raylib.DrawEllipse b.x, b.y, 5, 7, raylib.ColorLerp(shade(c, -0.7), c, b.b)
		raylib.DrawCircle b.x - 1, b.y - 2, 2.2, raylib.ColorLerp(shade(c, -0.4), [255, 255, 240, 255], b.b)
	end for
end function

// Now and then an ornament catches the light.
drawGlints = function(t)
	for i in ornaments.indexes
		o = ornaments[i]
		if o.cane then continue
		g = (t * 0.6 + i * 0.37) % 4
		if g > 0.5 then continue
		s = sin(g / 0.5 * pi) * o.r * 0.9
		x = o.x - o.r * 0.4
		y = o.y - o.r * 0.4
		raylib.DrawLineEx [x - s, y], [x + s, y], 2, [255, 255, 255, 220]
		raylib.DrawLineEx [x, y - s], [x, y + s], 2, [255, 255, 255, 220]
	end for
end function

//----------------------------------------------------------------------
// Presents
//----------------------------------------------------------------------
// Presents are drawn in two-point perspective, each with its own pair of
// vanishing points, so each one sits at its own angle.  The points lie on
// the horizon (eye height, PRESENT_HORIZON) and fairly close to the box
// (PRESENT_FOCAL), so the faces visibly converge.  We see the box's front corner, its left and
// right faces, and its top.
PRESENT_FOCAL = [700, 1000]    // range: distance from the box to its "eye"
PRESENT_HORIZON = 540         // eye height: y of the horizon line

colorDiff = function(a, b)
	return abs(a[0] - b[0]) + abs(a[1] - b[1]) + abs(a[2] - b[2])
end function

// x: where the box's center goes; bottom: y of its front corner;
// w: about how wide it looks; h: its height
makePresent = function(x, bottom, w, h)
	p = {"y":bottom, "h":h}
	turn = (25 + rnd * 40) * pi / 180      // left face's angle from facing us
	focal = lerp(PRESENT_FOCAL[0], PRESENT_FOCAL[1], rnd)
	p.lenL = w * 0.75                      // the faces' real lengths
	p.lenR = w * 0.75 * (0.6 + rnd * 0.7)
	wl = p.lenL * cos(turn)                // and how wide they look
	wr = p.lenR * sin(turn)
	p.x = x + (wl - wr) / 2                // the front corner
	p.vl = [p.x - focal / tan(turn), PRESENT_HORIZON]
	p.vr = [p.x + focal * tan(turn), PRESENT_HORIZON]
	p.kl = wl / (p.x - p.vl[0])            // how far toward each VP the faces reach
	p.kr = wr / (p.vr[0] - p.x)
	p.color = pick(PAPER_COLORS)
	p.ribbon = pick(RIBBON_COLORS)
	while colorDiff(p.ribbon, p.color) < 160   // (keep the ribbon distinct from the paper)
		p.ribbon = pick(RIBBON_COLORS)
	end while
	p.pattern = pick(["plain", "stripes", "dots", "plain"])
	return p
end function

makePresents = function
	inner = []
	// in front of the trunk, inside the track (keep their bottoms above it)
	specs = [[CX - 20, 905, 110, 100], [CX - 270, 915, 120, 80], [CX + 250, 910, 130, 95],
	  [CX - 140, 950, 100, 70], [CX + 110, 955, 120, 64], [CX - 420, 935, 90, 62],
	  [CX + 420, 932, 96, 72], [CX + 15, 968, 80, 50], [CX - 330, 965, 70, 52],
	  [CX + 320, 970, 74, 46], [CX - 560, 915, 76, 58], [CX + 565, 918, 84, 60]]
	for s in specs
		inner.push makePresent(s[0], s[1], s[2] * 0.85, s[3] * 0.85)
	end for
	front = []
	// out front, in the corners, outside the track
	specs = [[110, 1068, 150, 120], [280, 1075, 120, 80], [70, 960, 90, 70],
	  [420, 1072, 90, 60],
	  [W - 120, 1070, 160, 110], [W - 300, 1076, 110, 90], [W - 70, 965, 80, 66],
	  [W - 430, 1074, 84, 54]]
	for s in specs
		front.push makePresent(s[0], s[1], s[2], s[3])
	end for
	for list in [inner, front]
		list.sort "y"
	end for
	return [inner, front]
end function

quad = function(a, b, c, d, color)
	raylib.DrawTriangle a, b, c, color
	raylib.DrawTriangle a, c, d, color
end function

lerpPt = function(a, b, t)
	return [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t]
end function

// Where line a-b crosses line c-d.
intersect = function(a, b, c, d)
	den = (a[0] - b[0]) * (c[1] - d[1]) - (a[1] - b[1]) * (c[0] - d[0])
	if den == 0 then return lerpPt(b, d, 0.5)
	t = ((a[0] - c[0]) * (c[1] - d[1]) - (a[1] - c[1]) * (c[0] - d[0])) / den
	return lerpPt(a, b, t)
end function

// A point on a present's side face.  side: -1 left, 1 right; s: 0 at the
// front corner to 1 at the far edge; t: 0 at the bottom to 1 at the top.
facePt = function(p, side, s, t)
	if side < 0 then
		v = p.vl
		k = p.kl
	else
		v = p.vr
		k = p.kr
	end if
	bot = lerpPt([p.x, p.y], v, k * s)
	top = lerpPt([p.x, p.y - p.h], v, k * s)
	return lerpPt(bot, top, t)
end function

// A point on a present's top: a from the front corner along the left
// edge, b along the right edge (each 0 to 1).
topPt = function(p, a, b)
	t0 = [p.x, p.y - p.h]
	pa = lerpPt(t0, p.vl, p.kl * a)
	pb = lerpPt(t0, p.vr, p.kr * b)
	if a == 0 then return pb
	if b == 0 then return pa
	return intersect(pa, p.vr, pb, p.vl)
end function

// A band (s0..s1) up a side face.
faceBand = function(p, side, s0, s1, c)
	quad facePt(p, side, s0, 0), facePt(p, side, s1, 0), facePt(p, side, s1, 1), facePt(p, side, s0, 1), c
end function

// A region (a0..a1 by b0..b1) of the top.
topPatch = function(p, a0, a1, b0, b1, c)
	quad topPt(p, a0, b0), topPt(p, a1, b0), topPt(p, a1, b1), topPt(p, a0, b1), c
end function

drawPresent = function(p)
	c = p.color
	// shadow: the base, nudged right and down
	base = []
	for ab in [[0, 0], [1, 0], [1, 1], [0, 1]]
		q = topPt(p, ab[0], ab[1])
		base.push [q[0] + 10, q[1] + p.h + 4]
	end for
	quad base[0], base[1], base[2], base[3], [0, 0, 0, 70]
	// left face (lit), right face (in shade), top
	faces = [[-1, c, p.lenL], [1, shade(c, -0.32), p.lenR]]
	for f in faces
		faceBand p, f[0], 0, 1, f[1]
	end for
	topPatch p, 0, 1, 0, 1, shade(c, 0.22)
	// paper pattern on the sides
	for f in faces
		side = f[0]
		len = f[2]
		if p.pattern == "stripes" then
			sc = shade(f[1], 0.3)
			for x in range(10, len - 10, 18)
				faceBand p, side, x / len, (x + 7) / len, sc
			end for
		else if p.pattern == "dots" then
			sc = shade(f[1], 0.45)
			row = 0
			for y in range(10, p.h - 6, 16)
				off = 8 * (row % 2)
				for x in range(8 + off, len - 6, 16)
					q = facePt(p, side, x / len, y / p.h)
					squash = abs(q[0] - p.x) / max(1, x)   // (narrower on the face that turns away)
					raylib.DrawEllipse q[0], q[1], max(1, 3 * squash), 3, sc
				end for
				row += 1
			end for
		end if
	end for
	// ribbon: around the box both ways, crossing on top
	rc = p.ribbon
	rw = max(8, (p.lenL + p.lenR) * 0.07)
	hl = rw / 2 / p.lenL
	hr = rw / 2 / p.lenR
	faceBand p, -1, 0.5 - hl, 0.5 + hl, rc
	faceBand p, 1, 0.5 - hr, 0.5 + hr, shade(rc, -0.3)
	topPatch p, 0.5 - hl, 0.5 + hl, 0, 1, shade(rc, 0.15)
	topPatch p, 0, 1, 0.5 - hr, 0.5 + hr, shade(rc, 0.15)
	// bow
	q = topPt(p, 0.5, 0.5)
	bx = q[0]
	by = q[1]
	s = rw * 1.3
	raylib.DrawTriangle [bx, by], [bx - s * 1.6, by - s * 1.1], [bx - s * 1.5, by + s * 0.4], shade(rc, -0.15)
	raylib.DrawTriangle [bx, by], [bx + s * 1.5, by + s * 0.4], [bx + s * 1.6, by - s * 1.1], shade(rc, -0.15)
	raylib.DrawTriangle [bx, by], [bx - s * 0.5, by + s * 1.3], [bx - s * 0.1, by + s * 1.4], shade(rc, -0.3)
	raylib.DrawTriangle [bx, by], [bx + s * 0.6, by + s * 1.4], [bx + s * 0.2, by + s * 1.4], shade(rc, -0.3)
	raylib.DrawCircle bx, by, s * 0.45, rc
	raylib.DrawCircle bx - s * 0.12, by - s * 0.12, s * 0.18, shade(rc, 0.5)
end function

//----------------------------------------------------------------------
// The train
//----------------------------------------------------------------------
// Each car: kind, length.  The engine leads.
CARS = [["engine", 100], ["tender", 62], ["gondola", 86], ["coach", 92], ["caboose", 80]]
CAR_GAP = 10

// Draws car parts in the car's own coordinates: u along the car
// (+ toward its front), v up from the rails (negative is up).  The car
// is squashed in x by fx (and mirrored when it is negative) as it turns,
// and scaled by s for depth.
CarPen = {}
CarPen.make = function(x, y, fx, s)
	p = new CarPen
	p.x = x
	p.y = y
	p.fx = fx
	p.s = s
	return p
end function
CarPen.pt = function(u, v)
	return [self.x + u * self.fx * self.s, self.y + v * self.s]
end function
CarPen.rect = function(u0, v0, u1, v1, c)
	a = self.pt(u0, v0)
	b = self.pt(u1, v1)
	raylib.DrawRectangleRec [min(a[0], b[0]), min(a[1], b[1]), abs(b[0] - a[0]), abs(b[1] - a[1])], c
end function
CarPen.oval = function(u, v, r, c)
	p = self.pt(u, v)
	raylib.DrawEllipse p[0], p[1], max(1, r * self.s * abs(self.fx)), r * self.s, c
end function
CarPen.tri = function(u0, v0, u1, v1, u2, v2, c)
	raylib.DrawTriangle self.pt(u0, v0), self.pt(u1, v1), self.pt(u2, v2), c
end function
CarPen.line = function(u0, v0, u1, v1, thick, c)
	raylib.DrawLineEx self.pt(u0, v0), self.pt(u1, v1), thick * self.s, c
end function
CarPen.wheel = function(u, r, crank)
	self.oval u, -r, r, [30, 30, 34, 255]
	self.oval u, -r, r * 0.78, [190, 30, 40, 255]
	self.oval u, -r, r * 0.3, [220, 200, 120, 255]
	self.line u, -r, u + cos(crank) * r * 0.7, -r + sin(crank) * r * 0.7, 2, [60, 20, 20, 255]
end function

drawEngine = function(p, crank)
	black = [34, 34, 40, 255]
	red = [190, 30, 40, 255]
	green = [24, 110, 60, 255]
	p.rect -50, -18, 44, -8, black                       // frame
	p.rect -50, -74, -12, -18, red                       // cab
	p.rect -56, -82, -6, -72, black                      // cab roof
	p.rect -40, -64, -22, -44, [255, 220, 120, 255]      // lit window
	p.rect -12, -52, 40, -18, green                      // boiler
	p.rect -12, -52, 40, -46, shade(green, 0.3)
	for u in [2, 18, 34]
		p.rect u, -52, u + 3, -18, GOLD                   // boiler bands
	end for
	p.rect 22, -72, 34, -52, black                       // smokestack
	p.rect 18, -78, 38, -70, black
	p.oval 6, -55, 8, GOLD                               // dome
	p.rect 40, -50, 46, -22, black                       // smokebox front
	p.tri 44, -18, 58, -2, 44, -2, [150, 30, 30, 255]     // cowcatcher
	p.wheel -30, 13, crank
	p.wheel -2, 13, crank
	p.wheel 24, 13, crank
	p.line -30 + cos(crank) * 9, -13 + sin(crank) * 9, 24 + cos(crank) * 9, -13 + sin(crank) * 9, 3, [200, 200, 210, 255]
end function

drawCar = function(p, kind, len, crank)
	half = len / 2
	black = [34, 34, 40, 255]
	p.rect -half, -16, half, -8, black
	if kind == "tender" then
		p.rect -half, -46, half, -16, [30, 30, 36, 255]
		p.rect -half, -46, half, -42, GOLD
		for u in range(-half + 8, half - 8, 11)
			p.oval u, -48, 7, [20, 20, 20, 255]
		end for
	else if kind == "gondola" then
		p.rect -half, -38, half, -16, [40, 70, 160, 255]
		p.rect -half, -38, half, -34, [255, 255, 255, 255]
		p.rect -30, -58, -8, -38, [200, 30, 40, 255]       // presents riding along
		p.rect -21, -58, -17, -38, GOLD
		p.rect -4, -52, 18, -38, [40, 150, 70, 255]
		p.rect 5, -52, 9, -38, [240, 240, 245, 255]
		p.rect 22, -64, 36, -38, [240, 200, 60, 255]
		p.rect 27, -64, 31, -38, [200, 30, 40, 255]
	else if kind == "coach" then
		p.rect -half, -62, half, -16, [30, 120, 64, 255]
		p.rect -half - 3, -68, half + 3, -60, [120, 30, 34, 255]
		for u in range(-half + 10, half - 18, 20)
			p.rect u, -54, u + 12, -38, [255, 225, 130, 255]
		end for
		p.rect -half, -26, half, -22, GOLD
	else if kind == "caboose" then
		p.rect -half, -60, half, -16, [190, 30, 40, 255]
		p.rect -half - 3, -66, half + 3, -58, [40, 30, 30, 255]
		p.rect -14, -82, 14, -66, [190, 30, 40, 255]      // cupola
		p.rect -17, -86, 17, -80, [40, 30, 30, 255]
		p.rect -8, -78, 8, -70, [255, 225, 130, 255]
		p.rect -half + 10, -50, -half + 24, -34, [255, 225, 130, 255]
		p.rect half - 24, -50, half - 10, -34, [255, 225, 130, 255]
		p.oval -half + 2, -40, 4, [255, 60, 60, 255]         // tail lamp
	end if
	p.wheel -half + 18, 9, crank
	p.wheel half - 18, 9, crank
end function

// Positions of the cars this frame: list of {kind, len, a (angle), x, y}
trainCars = function(headAngle)
	result = []
	a = headAngle
	prevLen = 0
	for i in CARS.indexes
		kind = CARS[i][0]
		len = CARS[i][1]
		if i > 0 then a += ((prevLen + len) / 2 + CAR_GAP) * TRAIN_SCALE / TRACK_RX  // (the train runs clockwise, so cars behind have bigger angles)
		pt = trackPoint(a)
		result.push {"kind":kind, "len":len, "a":a, "x":pt[0], "y":pt[1]}
		prevLen = len
	end for
	return result
end function

carPen = function(car)
	sa = sin(car.a)
	fx = max(abs(sa), 0.22)
	if sa < 0 then fx = -fx            // on the far side it heads left
	s = (0.8 + 0.2 * (sa + 1) / 2) * TRAIN_SCALE   // farther cars look smaller
	return CarPen.make(car.x, car.y, fx, s)
end function

// Draw the cars on one side of the track: front (near) or back (far).
drawTrain = function(cars, front, crank)
	sorted = cars[:]
	sorted.sort "y"
	for car in sorted
		if (car.y >= TRACK_CY) != front then continue
		p = carPen(car)
		if car.kind == "engine" then drawEngine p, crank else drawCar p, car.kind, car.len, crank
	end for
end function

// Smoke puffs: {x, y, r, age, front}
updateSmoke = function(dt, engine)
	for i in range(smoke.len - 1, 0, -1)
		f = smoke[i]
		f.age += dt
		if f.age > 1.8 then
			smoke.remove i
			continue
		end if
		f.y -= 50 * dt
		f.x += f.drift * dt
		f.r += 22 * dt
	end for
	outer.puffTimer -= dt
	if puffTimer <= 0 then
		outer.puffTimer = 0.14
		p = carPen(engine)
		top = p.pt(28, -78)
		smoke.push {"x":top[0], "y":top[1], "r":6 * p.s, "age":0, "front":engine.y >= TRACK_CY,
		  "drift":-p.fx * 30 + (rnd - 0.5) * 20}
	end if
end function

drawSmoke = function(front)
	for f in smoke
		if f.front != front then continue
		a = (1 - f.age / 1.8) * 0.45
		raylib.DrawCircleGradient f.x, f.y, f.r * 1.3, alpha([235, 235, 240, 255], a), [235, 235, 240, 0]
	end for
end function

//----------------------------------------------------------------------
// Snow and text
//----------------------------------------------------------------------
makeSnow = function
	result = []
	for i in range(1, 120)
		result.push {"x":rnd * W, "y":rnd * H, "s":1 + rnd * 2.5}
	end for
	return result
end function

updateSnow = function(dt)
	for f in snow
		f.y += f.s * 28 * dt
		f.x += sin(f.y / 40 + f.s) * 10 * dt
		if f.y > H then
			f.y = -5
			f.x = rnd * W
		end if
	end for
end function

drawSnow = function
	for f in snow
		raylib.DrawCircle f.x, f.y, f.s, [255, 255, 255, 170]
	end for
end function

// "1234567" -> "1,234,567"
withCommas = function(n)
	s = str(floor(n))
	result = ""
	while s.len > 3
		result = "," + s[-3:] + result
		s = s[:-3]
	end while
	return s + result
end function

// The players with nonzero scores, highest first.
sortScores = function(scores)
	result = []
	if scores == null then return result
	for e in scores
		if e.score > 0 then result.push e
	end for
	result.sort "score", false
	return result
end function

SCORE_PANEL_X = W - 330      // center
SCORE_PANEL_Y = 290          // top
SCORE_PANEL_W = 400
SCORE_ROW_H = 50

drawScores = function
	if not finalScores then return
	h = 78 + finalScores.len * SCORE_ROW_H
	x0 = SCORE_PANEL_X - SCORE_PANEL_W / 2
	rec = [x0, SCORE_PANEL_Y, SCORE_PANEL_W, h]
	raylib.DrawRectangleRounded rec, 0.12, 12, [10, 14, 30, 200]
	raylib.DrawRectangleRoundedLinesEx rec, 0.12, 12, 3, GOLD
	fonts.drawCentered fonts.text, "FINAL SCORES", SCORE_PANEL_X, SCORE_PANEL_Y + 18, 32, GOLD
	raylib.DrawRectangle x0 + 30, SCORE_PANEL_Y + 60, SCORE_PANEL_W - 60, 2, alpha(GOLD, 0.6)
	y = SCORE_PANEL_Y + 76
	for e in finalScores
		c = e.get("color", [235, 230, 210, 255])
		fonts.draw fonts.text, e.name.upper, x0 + 30, y, 28, c
		num = withCommas(e.score)
		fonts.draw fonts.text, num, x0 + SCORE_PANEL_W - 30 - fonts.width(fonts.text, num, 28), y, 28, [240, 240, 240, 255]
		y += SCORE_ROW_H
	end for
end function

drawText = function(t)
	fonts.drawCentered fonts.title, "Merry", 330, 120, 140, [30, 10, 10, 160]
	fonts.drawCentered fonts.title, "Merry", 324, 114, 140, [220, 40, 50, 255]
	fonts.drawCentered fonts.title, "Christmas!", W - 330, 120, 140, [10, 30, 10, 160]
	fonts.drawCentered fonts.title, "Christmas!", W - 336, 114, 140, [60, 190, 80, 255]
	if t > MIN_TIME and (t * 2) % 2 < 1.4 then
		fonts.drawCentered fonts.text, "PRESS FIRE", CX, 1032, 30, [255, 255, 255, 255]
	end if
end function

//----------------------------------------------------------------------
// Setup and main loop
//----------------------------------------------------------------------
roomRT = null
treeRT = null
bulbs = []
ornaments = []
presents = [[], []]
smoke = []
puffTimer = 0
snow = []
finalScores = []

// Make (or remake) everything drawn once.  Call with the window open.
setup = function
	rnd 1225   // (seed: the same tree every time)
	outer.bulbs = makeLights
	outer.ornaments = makeOrnaments
	outer.presents = makePresents
	outer.snow = makeSnow
	outer.smoke = []
	outer.fire = []
	if roomRT == null then outer.roomRT = raylib.LoadRenderTexture(W, H)
	if treeRT == null then outer.treeRT = raylib.LoadRenderTexture(W, H)
	raylib.BeginTextureMode roomRT
	raylib.ClearBackground [0, 0, 0, 0]
	beginNormalBlend
	drawRoom
	raylib.EndBlendMode
	raylib.EndTextureMode
	raylib.BeginTextureMode treeRT
	raylib.ClearBackground [0, 0, 0, 0]
	beginNormalBlend
	drawTree
	raylib.EndBlendMode
	raylib.EndTextureMode
	raylib.SetTextureFilter treeRT.texture, raylib.TEXTURE_FILTER_BILINEAR
end function

drawScene = function(t)
	raylib.ClearBackground raylib.BLACK
	beginNormalBlend
	drawTarget roomRT
	drawFire t
	cars = trainCars(-t * TRAIN_SPEED + 2.2)
	crank = t * TRAIN_SPEED * TRACK_RX / (13 * TRAIN_SCALE)   // (wheels roll toward +u: clockwise as seen with the car facing right)
	drawTrain cars, false, crank
	drawSmoke false
	drawTarget treeRT
	drawLights
	drawGlints t
	drawStar t
	for p in presents[0]
		drawPresent p
	end for
	drawTrain cars, true, crank
	drawSmoke true
	for p in presents[1]
		drawPresent p
	end for
	drawText t
	drawSnow
	drawScores   // (over the snow, so flakes don't speckle the text)
	raylib.EndBlendMode
end function

present = function(canvas)
	raylib.BeginDrawing
	raylib.ClearBackground raylib.BLACK
	sw = raylib.GetScreenWidth
	sh = raylib.GetScreenHeight
	scale = min(sw / W, sh / H)
	w = W * scale
	h = H * scale
	raylib.DrawTexturePro canvas.texture, [0, 0, W, -H], [(sw - w) / 2, (sh - h) / 2, w, h], [0, 0], 0, raylib.WHITE
	raylib.EndDrawing
end function

saveImage = function(canvas, path)
	img = raylib.LoadImageFromTexture(canvas.texture)
	raylib.ImageFlipVertical img
	if raylib.ExportImage(img, path) then
		print "Saved screenshot: " + path
	else
		print "Screenshot failed: couldn't write " + path
	end if
	raylib.UnloadImage img
end function

screenshotPath = function
	dir = file.child(env.HOME, "DailyPurge")
	if not file.exists(dir) then file.makedir dir
	return file.child(dir, "ending_" + dateTime.now("yyyy-MM-dd_HH-mm-ss") + ".png")
end function

firePressed = function
	for c in input.heroControls
		if c.firePressed then return true
	end for
	return raylib.IsKeyPressed(raylib.KEY_ENTER) or raylib.IsKeyPressed(raylib.KEY_SPACE)
end function

// Show the ending until a player presses fire or Esc (after MIN_TIME).
// shotPath/shotTime: save a screenshot at that time and return (for testing).
main = function(canvas=null, scores=null, shotPath=null, shotTime=3)
	outer.finalScores = sortScores(scores)
	if canvas == null then canvas = raylib.LoadRenderTexture(W, H)
	setup
	audio.playMusic MUSIC
	t = 0
	while true
		dt = min(raylib.GetFrameTime, 0.05)
		t += dt
		audio.update dt
		updateLights t, dt
		updateSmoke dt, trainCars(-t * TRAIN_SPEED + 2.2)[0]
		updateSnow dt
		updateFire dt
		raylib.BeginTextureMode canvas
		drawScene t
		raylib.EndTextureMode
		present canvas
		if shotPath and t >= shotTime then
			saveImage canvas, shotPath
			break
		end if
		if raylib.IsKeyPressed(raylib.KEY_F8) then saveImage canvas, screenshotPath
		if raylib.IsKeyPressed(raylib.KEY_F11) then raylib.ToggleBorderlessWindowed
		if raylib.WindowShouldClose then break
		if t > MIN_TIME and (firePressed or raylib.IsKeyPressed(raylib.KEY_ESCAPE)) then break
		yield
	end while
end function

if refEquals(locals, globals) then
	raylib.SetTraceLogLevel raylib.LOG_ERROR
	ASSETS = env.MS_SCRIPT_DIR
	shotPath = null
	shotTime = 3
	args = shellArgs
	for i in args.indexes
		if args[i] == "--shot" and i + 1 < args.len then
			shotPath = args[i + 1]
			if i + 2 < args.len then shotTime = args[i + 2].val
		end if
	end for
	raylib.SetConfigFlags raylib.FLAG_WINDOW_RESIZABLE + raylib.FLAG_VSYNC_HINT
	raylib.InitWindow 1600, 900, "A Very Gauntlet Christmas: ending"
	raylib.SetExitKey 0
	raylib.SetTargetFPS 60
	fonts.load ASSETS
	audio.init ASSETS
	scores = []   // (random ones, for trying it out)
	for i in HERO_NAMES.indexes
		scores.push {"name":HERO_NAMES[i], "score":floor(10000 + rnd * 990001), "color":HERO_COLORS[i]}
	end for
	main null, scores, shotPath, shotTime
	audio.stopMusic
	exit
end if
