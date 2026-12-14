// headless_test.ms: runs the game with no window, by replacing raylib's
// window, drawing, and input calls with stubs, and feeding it scripted and
// random keyboard input.  Catches runtime errors in game logic and reports
// how long the game logic takes per frame.
//
// Run from the project folder:
//     ./raylib-miniscript tools/headless_test.ms [frames] [seed] [--visual DIR]
//       (main.ms's own --level N and --theme NAME work here too)
//
// With --visual, the game opens a real window and draws normally (input is
// still scripted), and saves the canvas as PNGs into DIR at SHOT_FRAMES.

FRAMES = 8000
SEED = 1
VISUAL = false
SHOT_DIR = "."
SHOT_FRAMES = [1838, 1846, 1858, 1864, 5, 60, 250, 450, 950, 1250, 1510, 1525, 1560, 1700, 1730, 1760, 1790, 2176, 2186, 2199, 2205, 2230]
positional = []
args = shellArgs[1:]
i = 0
while i < args.len
	if args[i] == "--visual" then
		VISUAL = true
		if i + 1 < args.len then SHOT_DIR = args[i + 1]
		i += 1
	else if args[i] == "--level" or args[i] == "--theme" then
		i += 1   // (main.ms reads these itself)
	else
		positional.push args[i]
	end if
	i += 1
end while
if positional.len > 0 then FRAMES = positional[0].val
if positional.len > 1 then SEED = positional[1].val
rnd -SEED

//----------------------------------------------------------------------
// Stub out raylib

stub = function(a=0, b=0, c=0, d=0, e=0, f=0, g=0, h=0, i=0, j=0)
end function

stubGraphics = function
	for k in raylib.indexes
		if k isa string and (k.indexOf("Draw") == 0 or k.indexOf("Begin") == 0 or k.indexOf("End") == 0) then
			raylib[k] = @stub
		end if
	end for
	for k in ["InitWindow", "SetConfigFlags", "SetExitKey", "SetTargetFPS",
	  "ToggleBorderlessWindowed", "ToggleFullscreen", "ClearBackground", "SetTextureFilter", "GenTextureMipmaps",
	  "rlSetBlendFactorsSeparate", "SetGamepadMappings"]
		raylib[k] = @stub
	end for

	raylib.LoadTexture = function(path)
		if not file.exists(path) then print "MISSING TEXTURE: " + path
		return {"width":32, "height":32, "path":path}
	end function
	raylib.LoadFontEx = function(path, size)
		if not file.exists(path) then print "MISSING FONT: " + path
		return {"texture":{"width":512, "height":512}, "baseSize":size, "path":path}
	end function
	raylib.MeasureTextEx = function(font, s, size, spacing)
		return {"x":s.len * size * 0.6, "y":size}
	end function
	raylib.LoadRenderTexture = function(w, h)
		return {"texture":{"width":w, "height":h}}
	end function
end function

if not VISUAL then stubGraphics

frameNum = 0
raylib.GetFrameTime = function; return 1/60; end function
raylib.GetTime = function; return frameNum / 60; end function
if not VISUAL then
	raylib.GetScreenWidth = function; return 1600; end function
	raylib.GetScreenHeight = function; return 900; end function
	raylib.WindowShouldClose = function; return false; end function
end if

// Nothing should use raylib's built-in font: all text goes through fonts.ms.
raylib.DrawText = function(s, x=0, y=0, size=0, color=null)
	fail frameNum, "drew text in raylib's built-in font: " + s
end function
raylib.MeasureText = function(s, size=0)
	fail frameNum, "measured text in raylib's built-in font: " + s
	return 0
end function

saveShot = function(frame)
	img = raylib.LoadImageFromTexture(canvas.texture)
	raylib.ImageFlipVertical img
	path = file.child(SHOT_DIR, "shot_" + ("0000" + frame)[-5:] + ".png")
	raylib.ExportImage img, path
	raylib.UnloadImage img
	print "Saved " + path
end function
raylib.IsGamepadAvailable = function(i); return false; end function

keysDown = {}
keysPressed = {}
raylib.IsKeyDown = function(k); return keysDown.hasIndex(k); end function
raylib.IsKeyPressed = function(k); return keysPressed.hasIndex(k); end function

press = function(k)
	keysPressed[k] = 1
end function

//----------------------------------------------------------------------
// The test script

heroKeys = null   // filled in on the first frame, from input.keySets
startTime = 0
lastReport = 0

report = function(frame)
	g = globals.game
	s = "frame " + frame + ": " + g.state
	if g.level then s += " L" + g.levelNum + " lives=" + g.lives
	s += " enemies=" + g.enemies.len + " gens=" + g.generators.len + " shots=" + g.shots.len
	print s
	for p in g.players
		print "    " + p.hero.name + " " + p.state + " hp=" + floor(p.health) + " score=" + p.score +
		  " keys=" + p.keys + " potions=" + p.potions + " at " + floor(p.x) + "," + floor(p.y)
	end for
	caption = audio.caption
	if caption then print "    caption: " + caption
end function

randomInput = function(frame)
	// every 20 frames, each hero picks a new random stick direction and fire state
	if frame % 20 != 0 then return
	for ks in heroKeys
		for k in [ks.up, ks.down, ks.left, ks.right, ks.fire]
			keysDown.remove k
		end for
		dirKey = [ks.up, ks.down, ks.left, ks.right][floor(rnd * 4)]
		keysDown[dirKey] = 1
		if rnd < 0.3 then
			keysDown[ks.fire] = 1
			press ks.fire
		end if
		if rnd < 0.05 then press ks.magic
	end for
end function

// Find the center of an exit tile in the current level: a regular one, or
// a shortcut (";exit Y to 5").
exitSpot = function(g, shortcut=false)
	for row in range(0, g.level.rows - 1)
		for col in range(0, g.level.cols - 1)
			if g.level.tile(col, row) != "X" then continue
			if g.level.exitDests.hasIndex(dungeon.webKey(col, row)) != shortcut then continue
			return [(col + 0.5) * config.TILE, (row + 0.5) * config.TILE]
		end for
	end for
	return null
end function

// Count a level's exit tiles that lead to level dest (given the next level).
countExitsTo = function(lv, dest, nextLevel)
	n = 0
	for row in range(0, lv.rows - 1)
		for col in range(0, lv.cols - 1)
			if lv.tile(col, row) == "X" and lv.exitDest(col, row, nextLevel) == dest then n += 1
		end for
	end for
	return n
end function

// Shortcut exits, on a fresh copy of level 1 (which has an exit to level 5):
// taking either kind of exit should remove every exit of the other kind.
shortcutTest = function
	for dest in [5, 2]
		lv = dungeon.load(levelPath(1))
		toNext = countExitsTo(lv, 2, 2)
		toFive = countExitsTo(lv, 5, 2)
		if toNext == 0 or toFive == 0 then
			print "  FAIL: shortcut test: level 1 has " + toNext + " exits to 2 and " + toFive + " to 5"
			return
		end if
		removed = lv.lockExits(dest, 2)
		print "  shortcut test: taking an exit to " + dest + " removed " + removed.len + " exits; " + countExitsTo(lv, dest, 2) + " left, all to " + lv.exitLock
		if dest == 5 then other = 2 else other = 5
		if countExitsTo(lv, other, 2) != 0 or removed.len != countExitsTo(dungeon.load(levelPath(1)), other, 2) then
			print "  FAIL: exits to level " + other + " were not all removed"
		end if
		if countExitsTo(lv, dest, 2) == 0 then print "  FAIL: exits to level " + dest + " were removed too"
	end for
end function

// Move all living players to open spots near the exit.
gatherNearExit = function(g)
	ex = exitSpot(g)
	for p in g.players
		if p.state != "alive" then continue
		p.releaseCells
		spot = g.level.openSpotNear(ex[0], ex[1], @g.spotIsFree)
		p.place spot[0], spot[1]
	end for
	g.updateCamera
end function

// Put living players onto the exit (just the first one, or all of them).
sendToExit = function(g, justOne)
	ex = exitSpot(g)
	for p in g.players
		if p.state != "alive" then continue
		p.place ex[0], ex[1]
		if justOne then
			print "  " + p.hero.name + " steps onto the exit"
			return
		end if
	end for
	print "  everyone steps onto the exit"
end function

// The right song should be playing: the level's ";music:" song, or the
// title music (pass it as want).
checkMusic = function(g, want=null)
	if want == null then want = g.level.music
	name = "(none)"
	if audio.bgm.current then name = audio.bgm.current.name + " " + audio.bgm.synth.tempo
	spec = audio.bgm.parseSpec(want)
	print "  music: " + name + " (want " + want + ")"
	if name != spec[0] + " " + spec[1] then print "  FAIL: wrong music in state " + g.state
end function

exitTest = function(frame, g)
	if frame == 1480 then shortcutTest
	if frame == 1490 then gatherNearExit g
	if frame == 1500 then sendToExit g, true
	if frame == 1580 then
		// one player has exited, but the level should NOT have advanced
		states = []
		for p in g.players
			states.push p.hero.name + ":" + p.state
		end for
		print "  after one exit: level " + g.levelNum + " " + states.join(" ")
		if g.levelNum != 1 then print "  FAIL: level advanced when only one player exited"
		if exitSpot(g, true) != null then print "  FAIL: the shortcut exit is still there after a regular exit was taken"
		checkMusic g
	end if
	if frame == 1600 then sendToExit g, false
	if frame == 1700 then
		print "  after all exited: level " + g.levelNum
		if g.levelNum != 2 then print "  FAIL: level did not advance after everyone exited"
		checkMusic g
	end if
end function

// Check the occupancy grid's promises: no two collision boxes overlap,
// no box overlaps a wall, and every claim in the grid belongs to its holder.
violations = 0
// Put a hero just west of a generator, and push east into it: hand-to-hand
// combat should damage generators as well as monsters.
meleeGen = null
meleeHero = null
meleeGenHp = 0
meleeGeneratorTest = function(frame, g)
	if g.state != "playing" or not g.players then return
	T = config.TILE
	if frame == 2100 then
		globals.keysDown = {}    // let go of whatever random input was holding
		globals.meleeGen = null
		for gen in g.generators
			x = (gen.col - 0.5) * T
			y = (gen.rowInMap + 0.5) * T
			if gen.dead or g.level.tile(gen.col - 1, gen.rowInMap) != "." then continue
			p = g.players[0]
			p.releaseCells
			if not g.spotIsFree(x, y) then
				p.claimCells
				continue
			end if
			p.place x, y
			for q in g.players     // gather the team so the camera keeps us in view
				if q != p and q.state == "alive" then
					spot = g.level.openSpotNear(x - T, y, @g.spotIsFree)
					q.releaseCells
					q.place spot[0], spot[1]
				end if
			end for
			globals.meleeGen = gen
			globals.meleeHero = p
			globals.meleeGenHp = gen.hp
			break
		end for
		if meleeGen == null then print "  melee test: no suitable generator"
	end if
	if meleeGen == null then return
	key = heroKeys[meleeHero.heroIndex].right
	if frame > 2100 and frame < 2160 then keysDown[key] = 1
	if frame == 2160 then
		keysDown.remove key
		print "  melee test: " + meleeHero.hero.name + " pushed into a generator: hp " + meleeGenHp + " -> " + meleeGen.hp
		if meleeGen.hp >= meleeGenHp then fail frame, "melee did not damage generator"
	end if
end function

// Breakable walls: a hero stands below one and shoots it down; then knock
// down a wall with a hidden treasure in it, and check the treasure appears.
wallCell = null
wallTest = function(frame, g)
	if g.state != "playing" or not g.players then return
	T = config.TILE
	lv = g.level
	p = g.players[0]
	ks = heroKeys[p.heroIndex]
	if frame == 2172 then
		globals.keysDown = {}
		globals.wallCell = null
		for row in range(1, lv.rows - 2)
			for col in range(1, lv.cols - 2)
				if wallCell == null and lv.tile(col, row) == "%" and lv.tile(col, row + 1) == "." and not lv.hidden.hasIndex(col + "," + row) then
					globals.wallCell = [col, row]
				end if
			end for
		end for
		if wallCell == null then
			print "  wall test: no breakable wall on level " + g.levelNum
			return
		end if
		x = (wallCell[0] + 0.5) * T
		y = (wallCell[1] + 1.5) * T
		for q in g.players
			q.releaseCells
		end for
		p.place x, y
		for q in g.players
			if q != p and q.state == "alive" then
				spot = lv.openSpotNear(x, y + T, @g.spotIsFree)
				q.place spot[0], spot[1]
			end if
		end for
		g.updateCamera true
		keysDown[ks.up] = 1        // face the wall...
	end if
	if wallCell == null then return
	if frame == 2174 then
		keysDown.remove ks.up
		keysDown[ks.fire] = 1      // ...and hold fire
	end if
	if frame == 2199 then
		keysDown.remove ks.fire
		t = lv.tile(wallCell[0], wallCell[1])
		print "  wall test: " + p.hero.name + " shot the wall at " + wallCell[0] + "," + wallCell[1] + "; it is now '" + t + "'"
		if t != "." then fail frame, "breakable wall not destroyed by shots"
		// hidden treasure
		for k in lv.hidden.indexes
			parts = k.split(",")
			col = parts[0].val
			row = parts[1].val
			kind = lv.hidden[k].kind
			before = g.items.len
			for i in range(1, config.WALL_HITS)
				actors.breakWall col, row
			end for
			found = false
			for item in g.items
				if floor(item.x / T) == col and floor(item.y / T) == row then found = true
			end for
			print "  hidden " + kind + " at " + k + ": tile now '" + lv.tile(col, row) + "', revealed: " + found
			if not found then fail frame, "hidden item not revealed"
			break
		end for
	end if
end function

// Magic: for each power, blast a fresh set of level-3 monsters and
// generators (stand-ins off the real lists), and check the levels left.
magicTest = function(g)
	cx = g.camX + config.WORLD_VIEW_W / 2
	cy = g.camY + config.WORLD_VIEW_H / 2
	saveE = g.enemies
	saveG = g.generators
	// expected levels left after a blast, by power: [bug, grinch, nutcracker], generator
	print "  magic test (levels left after a blast, from level 3):"
	for power in range(1, 4)
		g.enemies = []
		for kind in [actors.Bug, actors.Grinch, actors.Nutcracker]
			e = (new kind).init(cx, cy)
			e.setLevel 3
			g.enemies.push e
		end for
		gen = (new actors.TrashPile).init(cx, cy)
		gen.setLevel 3
		gen.col = -5; gen.rowInMap = -5     // (off the map, so dying leaves no hole)
		g.generators = [gen]
		actors.magicBlast power, null
		got = []
		for e in g.enemies
			if e.dead then got.push 0 else got.push e.level
		end for
		genLeft = gen.level
		if gen.dead then genLeft = 0
		wantE = 3 - config.MAGIC_MONSTER_LEVELS[power]
		wantG = 3 - config.MAGIC_GENERATOR_LEVELS[power]
		print "    power " + power + ": monsters " + got + ", generator " + genLeft
		for v in got
			if v != max(0, wantE) then fail 6400, "magic power " + power + " left a monster at level " + v
		end for
		if genLeft != max(0, wantG) then fail 6400, "magic power " + power + " left a generator at level " + genLeft
	end for
	g.enemies = saveE
	g.generators = saveG
end function

// Ranged attackers: put a Toy Soldier, then a Snow Goon, five tiles from a
// hero along a clear line, run just that monster and its missiles, and
// check the hero gets hurt.
rangedTest = function(g)
	T = config.TILE
	lv = g.level
	for kind in [actors.ToySoldier, actors.SnowGoon]
		name = "Toy Soldier"
		if kind == actors.SnowGoon then name = "Snow Goon"
		spot = null
		for p in g.players
			if p.state != "alive" or spot then continue
			pc = floor(p.x / T)
			pr = floor(p.y / T)
			for d in [[1, 0], [-1, 0], [0, 1], [0, -1]]
				ok = true
				for i in range(1, 5)
					if lv.tile(pc + d[0] * i, pr + d[1] * i) != "." then ok = false
				end for
				x = (pc + d[0] * 5 + 0.5) * T
				y = (pr + d[1] * 5 + 0.5) * T
				if ok and g.spotIsFree(x, y) and g.inView(x, y, 0) then
					spot = [x, y]
					hero = p
					// line the hero up exactly with the cell center, too
					hero.releaseCells
					hero.place (pc + 0.5) * T, (pr + 0.5) * T
					break
				end if
			end for
		end for
		if spot == null then
			print "  ranged test: no clear line for a " + name
			continue
		end if
		// set the other heroes aside, so the monster targets this one
		asideStates = {}
		for q in g.players
			if q != hero then
				asideStates[q.heroIndex] = q.state
				q.state = "exited"
			end if
		end for
		m = (new kind).init(spot[0], spot[1])
		m.setLevel 1
		m.reload = 0.5
		m.claimCells
		saveShots = g.shots
		g.shots = []
		before = hero.health
		fired = 0
		for i in range(1, 240)
			m.update 1/60
			for s in g.shots
				if not s.dead then s.update 1/60
			end for
			if g.shots.len > fired then fired = g.shots.len
			if hero.health < before then break
		end for
		print "  ranged test: " + name + " " + round(sqrt((m.x - hero.x)^2 + (m.y - hero.y)^2)) + " px away fired " + fired + "; " + hero.hero.name + " health " + round(before) + " -> " + round(hero.health)
		if hero.health >= before then fail 6450, name + " never hurt the hero"
		m.releaseCells
		g.shots = saveShots
		for q in g.players
			if asideStates.hasIndex(q.heroIndex) then q.state = asideStates[q.heroIndex]
		end for
	end for
end function

// Mutant and Exploding Snow Goons.  A dying mutant (with the pile chance
// forced to 1) leaves a mutant snow pile on its tile; an exploding goon
// walks up to a hero and blows up, hurting them; and one shot dead blows up
// the monsters beside it, scoring for the shooter.
goonTest = function(g)
	T = config.TILE
	lv = g.level
	hero = null
	for p in g.players
		if p.state == "alive" and hero == null then hero = p
	end for
	if hero == null then return
	saveE = g.enemies
	saveShots = g.shots
	// set the other heroes aside, so the monsters target this one
	asideStates = {}
	for q in g.players
		if q != hero then
			asideStates[q.heroIndex] = q.state
			q.state = "exited"
		end if
	end for
	// mutant: dies, leaves a pile
	g.enemies = []
	spot = lv.openSpotNear(hero.x + 4 * T, hero.y, @g.spotIsFree)
	m = (new actors.MutantSnowGoon).init(spot[0], spot[1]).setLevel(1)
	m.claimCells
	g.enemies.push m
	saveChance = config.MUTANT_PILE_CHANCE
	config.MUTANT_PILE_CHANCE = 1
	m.hit 100, hero
	config.MUTANT_PILE_CHANCE = saveChance
	col = floor(m.x / T)
	row = floor(m.y / T)
	gen = g.generatorAt(col, row)
	print "  goon test: mutant died at " + col + "," + row + "; tile now '" + lv.tile(col, row) + "', pile: " + (gen != null)
	if gen == null or not gen isa actors.MutantSnowPile or lv.tile(col, row) != "G" then
		fail 6460, "dying mutant left no snow pile"
	end if
	if gen then gen.hit 999, null        // (clear it away again)
	// exploding goon: walks up and blows up
	g.enemies = []
	g.shots = []
	spot = null
	pc = floor(hero.x / T)
	pr = floor(hero.y / T)
	for d in [[1, 0], [-1, 0], [0, 1], [0, -1]]
		ok = true
		for i in range(1, 4)
			cx = (pc + d[0] * i + 0.5) * T
			cy = (pr + d[1] * i + 0.5) * T
			if lv.tile(pc + d[0] * i, pr + d[1] * i) != "." or not g.spotIsFree(cx, cy) then ok = false
		end for
		x = (pc + d[0] * 4 + 0.5) * T
		y = (pr + d[1] * 4 + 0.5) * T
		if ok and g.spotIsFree(x, y) then
			spot = [x, y]
			break
		end if
	end for
	if spot == null then
		print "  goon test: no clear line for an exploding goon"
	else
		hero.releaseCells
		hero.place (pc + 0.5) * T, (pr + 0.5) * T
		b = (new actors.ExplodingSnowGoon).init(spot[0], spot[1]).setLevel(1)
		b.claimCells
		g.enemies.push b
		before = hero.health
		for i in range(1, 300)
			b.update 1/60
			if b.dead then break
		end for
		print "  goon test: exploding goon dead: " + b.dead + " after " + round(i / 60, 2) + " s; " + hero.hero.name + " health " + round(before) + " -> " + round(hero.health)
		if not b.dead or hero.health >= before then fail 6460, "exploding goon didn't blow up on the hero"
		b.releaseCells
	end if
	// exploding goon shot dead next to a bug
	g.enemies = []
	spot = lv.openSpotNear(hero.x + 6 * T, hero.y, @g.spotIsFree)
	b = (new actors.ExplodingSnowGoon).init(spot[0], spot[1]).setLevel(1)
	b.claimCells
	g.enemies.push b
	spot = null    // a free tile right beside it (within the blast)
	for d in [[1, 0], [-1, 0], [0, 1], [0, -1], [1, 1], [-1, 1], [1, -1], [-1, -1]]
		x = b.x + d[0] * T
		y = b.y + d[1] * T
		if spot == null and lv.tileAt(x, y) == "." and g.spotIsFree(x, y) then spot = [x, y]
	end for
	if spot == null then spot = lv.openSpotNear(b.x + T, b.y, @g.spotIsFree)
	bug = (new actors.Bug).init(spot[0], spot[1]).setLevel(3)
	bug.claimCells
	g.enemies.push bug
	score = hero.score
	b.hit 1, hero
	print "  goon test: shot an exploding goon " + round(sqrt((bug.x - b.x)^2 + (bug.y - b.y)^2)) + " px from a level-3 bug: bug dead: " + bug.dead + "; score +" + (hero.score - score)
	if not bug.dead then fail 6460, "exploding goon's blast didn't kill the bug beside it"
	if hero.score - score != b.points + bug.points * 3 then fail 6460, "the shooter didn't get points for the blast"
	bug.releaseCells
	g.enemies = saveE
	g.shots = saveShots
	for q in g.players
		if asideStates.hasIndex(q.heroIndex) then q.state = asideStates[q.heroIndex]
	end for
end function

// Spiderwebs: a hero walks into a web and is stuck; holding fire tears it
// away (taking WEB_HP / shot damage tries); webs stop a bug but not a
// spider; shots fly through; and a spider spins webs.
webTest = function(g)
	T = config.TILE
	lv = g.level
	hero = null
	for p in g.players
		if p.state == "alive" and hero == null then hero = p
	end for
	if hero == null then return
	asideStates = {}
	for q in g.players
		if q != hero then
			asideStates[q.heroIndex] = q.state
			q.state = "exited"
		end if
	end for
	saveControls = hero.controls
	ctl = {"stick":[0, 0], "fireDown":false, "firePressed":false, "magicPressed":false}
	hero.controls = ctl
	// find a clear spot with clear floor beside it
	spot = null
	for radius in range(0, 6)
		for dr in range(-radius, radius)
			for dc in range(-radius, radius)
				if spot then break
				c = floor(hero.x / T) + dc
				r = floor(hero.y / T) + dr
				x = (c + 0.5) * T
				y = (r + 0.5) * T
				if lv.tile(c, r) == "." and lv.tile(c + 1, r) == "." and g.spotIsFree(x, y) and g.spotIsFree(x + T, y) and g.inView(x + T, y, -T) then spot = [c, r]
			end for
		end for
	end for
	if spot == null then
		print "  web test: no room"
	else
		col = spot[0] + 1
		row = spot[1]
		hero.releaseCells
		hero.place (spot[0] + 0.5) * T, (row + 0.5) * T
		lv.addWeb col, row
		ctl.stick = [1, 0]
		for i in range(1, 120)
			hero.update 1/60
			if hero.stuck then break
		end for
		x0 = hero.x
		for j in range(1, 30)
			hero.update 1/60
		end for
		print "  web test: " + hero.hero.name + " walked into a web: stuck " + hero.stuck + " after " + i + " frames; moved " + round(hero.x - x0, 1) + " px in the next 30"
		if not hero.stuck or hero.x != x0 then fail 6470, "web didn't hold the hero"
		ctl.fireDown = true
		shotsBefore = g.shots.len
		for i in range(1, 600)
			hero.update 1/60
			if not hero.stuck then break
		end for
		ctl.fireDown = false
		tries = ceil(config.WEB_HP / hero.hero.shotDamage)
		print "  web test: holding fire freed the hero after " + round(i / 60, 2) + " s (" + tries + " tries expected); web gone: " + (not lv.hasWeb(col, row)) + "; shots fired: " + (g.shots.len - shotsBefore)
		if hero.stuck or lv.hasWeb(col, row) then fail 6470, "couldn't tear the web away"
		if g.shots.len != shotsBefore then fail 6470, "a stuck hero fired real shots"
		if abs(i / 60 - (tries - 1) * config.WEB_TEAR_DELAY) > 0.05 + tries / 60 then fail 6470, "tearing the web took the wrong time"
		// a bug can't walk into a web, but a spider can; a shot flies through
		hero.releaseCells
		hero.place (spot[0] + 0.5) * T, (row + 0.5) * T
		hero.claimCells
		lv.addWeb col, row
		bug = (new actors.Bug).init(0, 0)
		spider = (new actors.Spider).init(0, 0)
		bugBlocked = bug.blockerAt((col + 0.5) * T, (row + 0.5) * T)
		spiderBlocked = spider.blockerAt((col + 0.5) * T, (row + 0.5) * T)
		print "  web test: a bug moving into a web meets " + bugBlocked + "; a spider meets " + spiderBlocked
		if bugBlocked != "wall" then fail 6470, "web didn't stop a bug"
		if spiderBlocked != null then fail 6470, "web stopped a spider"
		shot = (new actors.Shot).init(hero.x + 10, hero.y)
		shot.vx = 300
		for i in range(1, 12)
			shot.update 1/60
		end for
		print "  web test: a shot crossed the web to x=" + round(shot.x) + " (web ends at " + (col + 1) * T + "); still flying: " + (not shot.dead)
		if shot.dead and shot.x < (col + 1) * T then fail 6470, "web stopped a shot"
		lv.webs.remove dungeon.webKey(col, row)
		// a spider spins a web where it stands
		spider = (new actors.Spider).init((col + 0.5) * T, (row + 0.5) * T)
		spider.claimCells
		spider.webTimer = 0
		saveE = g.enemies
		g.enemies = [spider]
		spider.update 1/60
		sc = floor(spider.x / T)
		sr = floor(spider.y / T)
		print "  web test: spider spun a web at " + sc + "," + sr + ": " + lv.hasWeb(sc, sr)
		if not lv.hasWeb(sc, sr) then fail 6470, "spider didn't spin a web"
		lv.webs.remove dungeon.webKey(sc, sr)
		spider.releaseCells
		// magic: power 1 leaves webs alone; MAGIC_WEB_POWER clears them
		saveG = g.generators
		g.enemies = []
		g.generators = []
		lv.addWeb col, row
		actors.magicBlast config.MAGIC_WEB_POWER - 1, null
		weak = lv.hasWeb(col, row)
		actors.magicBlast config.MAGIC_WEB_POWER, null
		strong = lv.hasWeb(col, row)
		print "  web test: web left after power " + (config.MAGIC_WEB_POWER - 1) + " magic: " + weak + "; after power " + config.MAGIC_WEB_POWER + ": " + strong
		if not weak or strong then fail 6470, "magic didn't clear webs at the right power"
		lv.webs.remove dungeon.webKey(col, row)
		g.enemies = saveE
		g.generators = saveG
	end if
	hero.controls = saveControls
	for q in g.players
		if asideStates.hasIndex(q.heroIndex) then q.state = asideStates[q.heroIndex]
	end for
end function

// Traps: a hero walks onto a trap plate; the trap's walls vanish and its
// plates go away, so stepping there again does nothing.
trapTest = function(g)
	T = config.TILE
	lv = g.level
	hero = null
	for p in g.players
		if p.state == "alive" and hero == null then hero = p
	end for
	if hero == null then return
	asideStates = {}
	for q in g.players
		if q != hero then
			asideStates[q.heroIndex] = q.state
			q.state = "exited"
		end if
	end for
	saveControls = hero.controls
	ctl = {"stick":[0, 0], "fireDown":false, "firePressed":false, "magicPressed":false}
	hero.controls = ctl
	// a clear spot with clear floor to its right (for the plate), and any
	// two plain walls (to be the trap's walls)
	spot = null
	for radius in range(0, 6)
		for dr in range(-radius, radius)
			for dc in range(-radius, radius)
				if spot then break
				c = floor(hero.x / T) + dc
				r = floor(hero.y / T) + dr
				x = (c + 0.5) * T
				y = (r + 0.5) * T
				if lv.tile(c, r) == "." and lv.tile(c + 1, r) == "." and g.spotIsFree(x, y) and g.spotIsFree(x + T, y) and g.inView(x + T, y, -T) then spot = [c, r]
			end for
		end for
	end for
	walls = []
	for r in range(1, lv.rows - 2)
		for c in range(1, lv.cols - 2)
			if walls.len < 2 and lv.tile(c, r) == "#" then walls.push [c, r]
		end for
	end for
	if spot == null or walls.len < 2 then
		print "  trap test: no room"
	else
		col = spot[0] + 1
		row = spot[1]
		hero.releaseCells
		hero.place (spot[0] + 0.5) * T, (row + 0.5) * T
		lv.trapPlates[col + "," + row] = "test"
		lv.trapPlates["0,0"] = "test"      // a second plate for the same trap
		lv.trapWalls.test = walls
		effectsBefore = g.effects.len
		ctl.stick = [1, 0]
		for i in range(1, 120)
			hero.update 1/60
			if lv.tile(walls[0][0], walls[0][1]) != "#" then break
		end for
		ctl.stick = [0, 0]
		opened = lv.tile(walls[0][0], walls[0][1]) == "." and lv.tile(walls[1][0], walls[1][1]) == "."
		print "  trap test: " + hero.hero.name + " stepped on a plate after " + i + " frames; walls opened: " + opened + "; plates left: " + lv.trapPlates.len + "; poofs: " + (g.effects.len - effectsBefore)
		if not opened then fail 6485, "trap didn't open its walls"
		if lv.trapPlates.hasIndex("0,0") or lv.trapPlates.hasIndex(col + "," + row) then fail 6485, "trap plates remain after it was sprung"
		if lv.trapWalls.hasIndex("test") then fail 6485, "sprung trap still has walls"
		if g.effects.len - effectsBefore < 2 then fail 6485, "trap walls vanished without a poof"
		// put the walls back (nobody has moved since)
		for w in walls
			lv.setTile w[0], w[1], "#"
		end for
	end if
	hero.controls = saveControls
	for q in g.players
		if asideStates.hasIndex(q.heroIndex) then q.state = asideStates[q.heroIndex]
	end for
end function

// Monster melee: the hero stands so their box pokes 10 px into the next
// cell, and a nutcracker comes at them from beyond it.  The cell the hero's
// box pokes into is closed to the monster, so the grid holds it ~22 px
// from the hero's box; it must still attack (straight across, and
// diagonally).
meleeTest = function(g)
	T = config.TILE
	lv = g.level
	hero = null
	for p in g.players
		if p.state == "alive" and hero == null then hero = p
	end for
	if hero == null then return
	asideStates = {}
	for q in g.players
		if q != hero then
			asideStates[q.heroIndex] = q.state
			q.state = "exited"
		end if
	end for
	saveE = g.enemies
	for d in [[1, 0], [1, 1]]
		// find a spot where the hero's cell and the monster's are both free
		spot = null
		for radius in range(0, 6)
			for dr in range(-radius, radius)
				for dc in range(-radius, radius)
					if spot then break
					c = floor(hero.x / T) + dc
					r = floor(hero.y / T) + dr
					hx = (c + 0.5) * T + d[0] * 10
					hy = (r + 0.5) * T + d[1] * 10
					mx = (c + 2 * d[0] + 0.5) * T
					my = (r + 2 * d[1] + 0.5) * T
					if lv.tile(c, r) != "." or lv.tile(c + d[0], r + d[1]) != "." or lv.tile(c + 2 * d[0], r + 2 * d[1]) != "." then continue
					hero.releaseCells
					if g.spotIsFree(hx, hy) and g.spotIsFree(mx, my) then spot = [hx, hy, mx, my]
					hero.claimCells
				end for
			end for
		end for
		if spot == null then
			print "  melee test: no room"
			continue
		end if
		hero.releaseCells
		hero.place spot[0], spot[1]
		m = (new actors.Nutcracker).init(spot[2], spot[3]).setLevel(1)
		m.claimCells
		g.enemies = [m]
		before = hero.health
		x0 = m.x
		y0 = m.y
		for i in range(1, 120)
			m.update 1/60
		end for
		gap = max(abs(m.x - hero.x), abs(m.y - hero.y)) - m.body - hero.body
		print "  melee test: nutcracker coming from " + d.join(",") + " (box gap " + round(gap, 1) + " px), 2 s: " + hero.hero.name + " health " + round(before) + " -> " + round(hero.health)
		if hero.health >= before - 1 then fail 6490, "a grid-adjacent monster didn't attack"
		m.releaseCells
	end for
	g.enemies = saveE
	for q in g.players
		if asideStates.hasIndex(q.heroIndex) then q.state = asideStates[q.heroIndex]
	end for
end function

// Tangled lights spawn gremlins in bursts of 2 or 3.
burstTest = function(g)
	T = config.TILE
	lv = g.level
	cam = [g.camX + config.WORLD_VIEW_W / 2, g.camY + config.WORLD_VIEW_H / 2]
	// a free tile with room around it for a whole burst
	roomy = function(x, y)
		if not g.spotIsFree(x, y) then return false
		n = 0
		for d in actors.NEIGHBORS
			nx = x + d[0] * T
			ny = y + d[1] * T
			if lv.tileAt(nx, ny) == "." and g.spotIsFree(nx, ny) then n += 1
		end for
		return n >= 3
	end function
	spot = lv.openSpotNear(cam[0], cam[1], @roomy)
	col = floor(spot[0] / T)
	row = floor(spot[1] / T)
	gen = (new actors.TangledLights).init(spot[0], spot[1])
	gen.col = col
	gen.rowInMap = row
	gen.setLevel 1
	lv.setTile col, row, "G"
	saveE = g.enemies
	counts = []
	for i in range(1, 6)
		g.enemies = []
		gen.timer = 0
		gen.update 1/60
		counts.push g.enemies.len
		for e in g.enemies
			e.releaseCells
		end for
	end for
	g.enemies = saveE
	gen.hit 999, null      // (clear it away again)
	print "  burst test: tangled lights at " + col + "," + row + " spawned gremlins in bursts of " + counts.join(", ")
	for n in counts
		if n < 1 or n > 3 then fail 6480, "tangled lights spawned " + n + " at once"
	end for
	if counts.indexOf(2) == null and counts.indexOf(3) == null then fail 6480, "tangled lights never spawned a burst"
end function

// Teleporters (level 2): pad 3 has no link, so it sends you to the nearest
// pad, 4; you mustn't bounce straight back; pads 1 <-> 2 are too far apart
// for the team to fit on one screen, so pad 1 works only for a lone hero.
// If the level hasn't got pads 1-4, installTestPads lays them down.

// Put teleporter pads on open floor of the current level: 3 (unlinked)
// beside the team with room to walk onto it from the left, 4 a few tiles
// from it, and 1 <-> 2 as far apart as the level allows.
installTestPads = function(g)
	lv = g.level
	if lv.pads.hasIndex("1") and lv.pads.hasIndex("2") and lv.pads.hasIndex("3") and lv.pads.hasIndex("4") then return
	T = config.TILE
	isOpen = function(c, r)
		return lv.tile(c, r) == "." and lv.trapAt(c, r) == null and not lv.hasLights(c, r) and not lv.hasWeb(c, r)
	end function
	d2 = function(a, b)
		return (a[0] - b[0])^2 + (a[1] - b[1])^2
	end function
	tiles = []
	for r in range(1, lv.rows - 2)
		for c in range(1, lv.cols - 2)
			if isOpen(c, r) then tiles.push [c, r]
		end for
	end for
	p = g.players[0]
	here = [floor(p.x / T), floor(p.y / T)]
	pad3 = null
	for t in tiles
		if not isOpen(t[0] - 1, t[1]) or not isOpen(t[0] - 2, t[1]) or not g.inView((t[0] - 2) * T, t[1] * T, 0) then continue
		if pad3 == null or d2(t, here) < d2(pad3, here) then pad3 = t
	end for
	pad4 = null
	for t in tiles
		dd = d2(t, pad3)
		if dd >= 9 and dd <= 36 and t[1] != pad3[1] and pad4 == null then pad4 = t
	end for
	pad1 = null
	for t in tiles
		if pad1 == null or d2(t, pad3) > d2(pad1, pad3) then pad1 = t
	end for
	pad2 = null
	for t in tiles
		if d2(t, pad3) <= 64 then continue
		if pad2 == null or d2(t, pad1) > d2(pad2, pad1) then pad2 = t
	end for
	pads = {"1":pad1, "2":pad2, "3":pad3, "4":pad4}
	for d in pads.indexes
		lv.setTile pads[d][0], pads[d][1], d
		lv.pads[d] = pads[d]
	end for
	lv.links = {"1":"2", "2":"1"}
	print "  teleport test: laid pads 1-4 at " + [pad1, pad2, pad3, pad4]
end function

teleHero = null
teleSeen = false
teleAside = null
tileOf = function(a)
	return floor(a.x / config.TILE) + "," + floor(a.y / config.TILE)
end function
teleportTest = function(frame, g)
	if g.state != "playing" then return
	T = config.TILE
	lv = g.level
	if frame == 1800 then
		globals.keysDown = {}
		globals.teleHero = null
		if g.levelNum != 2 then
			print "  teleport test: on level " + g.levelNum + ", not 2; skipped"
			return
		end if
		for q in g.players
			if q.state == "alive" and teleHero == null then globals.teleHero = q
		end for
		if teleHero == null then return
		installTestPads g
		for q in g.players
			q.releaseCells
		end for
		pad = lv.pads["3"]
		teleHero.place (pad[0] - 1.5) * T, (pad[1] + 0.5) * T
		for q in g.players
			if q != teleHero and q.state == "alive" then
				spot = lv.openSpotNear(teleHero.x - T, teleHero.y + 2 * T, @g.spotIsFree)  // (out of the way)
				q.place spot[0], spot[1]
			end if
		end for
		globals.teleSeen = false
		keysDown[heroKeys[teleHero.heroIndex].right] = 1
	end if
	if teleHero == null then return
	p = teleHero
	if frame <= 1876 then
		// keep monsters away from pad 4 until the hero lands (else they
		// land beside it; generators nearby keep spawning)
		p4 = lv.pads["4"]
		for e in g.enemies
			if abs(e.x - (p4[0] + 0.5) * T) < 3 * T and abs(e.y - (p4[1] + 0.5) * T) < 3 * T then
				e.releaseCells
				e.dead = true
			end if
		end for
	end if
	if p.state == "teleporting" then globals.teleSeen = true
	if frame == 1835 then keysDown.remove heroKeys[p.heroIndex].right
	if frame == 1876 then
		dest = lv.pads["4"]
		print "  teleport test: " + p.hero.name + " stepped on pad 3 (unlinked); now " + p.state + " at " + tileOf(p) + " (pad 4 is " + dest.join(",") + ")"
		if not teleSeen then fail frame, "pad 3 did not teleport"
		if tileOf(p) != dest.join(",") then fail frame, "pad 3 did not send the hero to pad 4"
	end if
	if frame == 1885 then
		dest = lv.pads["4"]
		if tileOf(p) != dest.join(",") or p.state != "alive" then fail frame, "hero bounced off the arrival pad"
		// now pad 1, whose partner is too far away for the team
		globals.teleSeen = false
		pad = lv.pads["1"]
		for q in g.players
			q.releaseCells
		end for
		p.onPad = false
		p.place (pad[0] + 0.5) * T, (pad[1] + 0.5) * T
		for q in g.players
			if q != p and q.state == "alive" then
				spot = lv.openSpotNear(p.x + T, p.y, @g.spotIsFree)
				q.place spot[0], spot[1]
			end if
		end for
		g.updateCamera true
	end if
	if frame == 1895 then
		others = 0
		for q in g.players
			if q != p and q.state == "alive" then others += 1
		end for
		print "  teleport test: on pad 1 with " + others + " teammates: " + p.state + " at " + tileOf(p)
		if others and teleSeen then fail frame, "pad 1 split up the team"
		// set the teammates aside, and it should work
		globals.teleAside = {}
		for q in g.players
			if q != p then
				teleAside[q.heroIndex] = q.state
				q.releaseCells
				q.state = "exited"
			end if
		end for
	end if
	if frame == 1935 then
		dest = lv.pads["2"]
		inView = g.inView(p.x, p.y, -T)
		print "  teleport test: alone on pad 1: now " + p.state + " at " + tileOf(p) + " (pad 2 is " + dest.join(",") + "); on screen: " + inView
		if tileOf(p) != dest.join(",") then fail frame, "pad 1 did not send a lone hero to pad 2"
		if not inView then fail frame, "camera did not follow the teleport"
		for q in g.players
			if teleAside.hasIndex(q.heroIndex) then
				q.state = teleAside[q.heroIndex]
				if q.state == "alive" then g.placeNearTeam q
			end if
		end for
		globals.teleHero = null
	end if
end function

// Fast-forward the level clock to check the doors-open and walls-become-exits
// safety valve.
countTiles = function(g, t)
	n = 0
	for rowTiles in g.level.tiles
		for c in rowTiles
			if c == t then n += 1
		end for
	end for
	return n
end function

timeoutTest = function(frame, g)
	if g.state != "playing" then return
	if frame == 2200 then
		print "  timeout test: level " + g.levelNum + " has " + countTiles(g, "D") + " door tiles, " + countTiles(g, "#") + " walls"
		g.levelTime = config.DOORS_OPEN_TIME - 0.05
	end if
	if frame == 2210 then
		print "  after " + config.DOORS_OPEN_TIME + " s: " + countTiles(g, "D") + " door tiles, " + countTiles(g, "#") + " walls; caption: " + audio.caption
		if countTiles(g, "D") then fail frame, "doors still closed after DOORS_OPEN_TIME"
		g.levelTime = config.WALLS_EXIT_TIME - 0.05
	end if
	if frame == 2220 then
		print "  after " + config.WALLS_EXIT_TIME + " s: " + countTiles(g, "#") + " walls, " + countTiles(g, "X") + " exits"
		if countTiles(g, "#") then fail frame, "walls remain after WALLS_EXIT_TIME"
	end if
	if frame == 2320 then
		print "  100 frames later: level " + g.levelNum + ", players " + g.players.len
	end if
end function

checkGrid = function(g, frame)
	movers = []
	for p in g.players
		if p.state == "alive" or (p.state == "teleporting" and p.claims != null) then movers.push p
	end for
	for e in g.enemies
		if not e.dead then movers.push e
	end for
	T = config.TILE
	for i in range(0, movers.len - 1, 1)
		a = movers[i]
		h = a.body
		// box must not touch walls, and each covered cell must be held by a
		for row in range(floor((a.y - h) / T), floor((a.y + h - 0.001) / T))
			for col in range(floor((a.x - h) / T), floor((a.x + h - 0.001) / T))
				if g.level.isSolid(col, row) then fail frame, "box in wall: " + a.x + "," + a.y
				who = g.occupant(col, row)
				if who == null or who.id != a.id then fail frame, "unclaimed cell under actor " + a.id
			end for
		end for
		for j in range(i + 1, movers.len - 1, 1)
			b = movers[j]
			if abs(a.x - b.x) < a.body + b.body - 0.01 and abs(a.y - b.y) < a.body + b.body - 0.01 then
				fail frame, "overlap between actors " + a.id + " and " + b.id
			end if
		end for
	end for
	// every occupied cell is held by a live mover who covers it
	ids = {}
	for m in movers
		ids[m.id] = 1
	end for
	for who in g.occ
		if who != null and not ids.hasIndex(who.id) then fail frame, "stale claim by actor " + who.id
	end for
end function

// Jack Frost: shots and fighting glance off; next to a hero he drains
// exactly FROST_DRAIN_TOTAL (ignoring armor) and melts away; magic of
// any power destroys him, for the first FROST_POINTS score.
frostTest = function(g)
	T = config.TILE
	lv = g.level
	hero = null
	for p in g.players
		if p.state == "alive" and hero == null then hero = p
	end for
	if hero == null then return
	saveE = g.enemies
	asideStates = {}
	for q in g.players
		if q != hero then
			asideStates[q.heroIndex] = q.state
			q.state = "exited"
		end if
	end for
	g.enemies = []
	// two tiles from the hero, with open floor between (he doesn't pathfind)
	hc = floor(hero.x / T); hr = floor(hero.y / T)
	spot = null
	for d in [[1,0], [-1,0], [0,1], [0,-1]]
		c = hc + 2 * d[0]; r = hr + 2 * d[1]
		if lv.isSolid(hc + d[0], hr + d[1]) or lv.isSolid(c, r) then continue
		if g.occupant(hc + d[0], hr + d[1]) != null then continue
		if g.spotIsFree((c + 0.5) * T, (r + 0.5) * T) then
			spot = [(c + 0.5) * T, (r + 0.5) * T]
			break
		end if
	end for
	if spot == null then spot = lv.openSpotNear(hero.x + 2 * T, hero.y, @g.spotIsFree)
	jf = (new actors.JackFrost).init(spot[0], spot[1]).setLevel(1)
	jf.claimCells
	g.enemies.push jf
	jf.hit 100, hero
	hero.melee jf
	if jf.dead then fail 6495, "Jack Frost died from a shot or melee"
	hero.health = 1000
	for i in range(1, 900)
		jf.update 1/60
		if jf.dead then break
	end for
	lost = 1000 - hero.health
	print "  frost test: drained " + round(lost, 1) + " from " + hero.hero.name + " in " + round(i / 60, 2) + " s; gone: " + jf.dead
	if not jf.dead or abs(lost - config.FROST_DRAIN_TOTAL) > 0.01 then fail 6495, "Jack Frost didn't drain " + config.FROST_DRAIN_TOTAL + " and melt"
	if not jf.dead then jf.releaseCells
	// magic, even the weakest, destroys him
	g.enemies = []
	spot = lv.openSpotNear(hero.x + 3 * T, hero.y, @g.spotIsFree)
	jf = (new actors.JackFrost).init(spot[0], spot[1]).setLevel(1)
	jf.claimCells
	g.enemies.push jf
	score = hero.score
	actors.frostKills = 0
	actors.magicBlast 1, hero
	print "  frost test: power-1 magic: dead " + jf.dead + ", score +" + (hero.score - score)
	if not jf.dead or hero.score - score != config.FROST_POINTS[0] then fail 6495, "magic didn't destroy Jack Frost for points"
	g.enemies = saveE
	for q in g.players
		if asideStates.hasIndex(q.heroIndex) then q.state = asideStates[q.heroIndex]
	end for
end function

// "It": a hero who touches a lump of coal becomes It and the coal goes;
// monsters then go after only them; touching a teammate passes It on, but
// not straight back until they've got clear of each other; coal passes
// over someone already It; dying ends It; and coal drifts without ever
// entering a wall.
itTest = function(g)
	T = config.TILE
	lv = g.level
	if g.players.len < 2 then
		print "  It test: skipped (fewer than 2 heroes in the game)"
		return
	end if
	a = g.players[0]
	b = g.players[1]
	saved = []
	for p in g.players
		saved.push {"p":p, "state":p.state, "x":p.x, "y":p.y, "health":p.health}
		p.releaseCells
		p.state = "exited"   // (others out of the way, so It can't go to them)
	end for
	for p in [a, b]
		p.state = "alive"
		p.health = 1000
	end for
	// put a on a free tile in view with a free tile beside it, if there is one
	spot = null
	for r in range(ceil(g.camY / T), floor((g.camY + config.WORLD_VIEW_H) / T) - 1)
		for c in range(ceil(g.camX / T), floor((g.camX + config.WORLD_VIEW_W) / T) - 2)
			x = (c + 0.5) * T
			y = (r + 0.5) * T
			if g.spotIsFree(x, y) and g.spotIsFree(x + T, y) then spot = [x, y]
			if spot then break
		end for
		if spot then break
	end for
	if spot == null then spot = lv.openSpotNear(g.camX + config.WORLD_VIEW_W / 2, g.camY + config.WORLD_VIEW_H / 2, @g.spotIsFree)
	a.place spot[0], spot[1]
	// b, right beside a (a tile away, which the grid counts as touching)
	besideA = function
		for d in [[T, 0], [-T, 0], [0, T], [0, -T]]
			if b.blockerAt(a.x + d[0], a.y + d[1]) == null then
				b.place a.x + d[0], a.y + d[1]
				return true
			end if
		end for
		return false
	end function
	awayFromA = function
		far = lv.openSpotNear(a.x + 5 * T, a.y, @g.spotIsFree)
		b.releaseCells
		b.place far[0], far[1]
	end function
	awayFromA
	g.clearIt
	saveItems = g.items
	g.items = []
	coal = (new actors.Coal).init(a.x, a.y)
	g.items.push coal
	a.checkPickups
	if not a.isIt or not coal.dead then fail 6499, "touching coal didn't make the hero It"
	// monsters near b chase a anyway
	if not refEquals(g.nearestPlayer(b.x, b.y), a) then fail 6499, "a monster beside a non-It hero didn't target It"
	// coal passes over someone already It
	coal2 = (new actors.Coal).init(a.x, a.y)
	g.items.push coal2
	a.checkPickups
	if coal2.dead then fail 6499, "coal was used up by a hero already It"
	// pass It to b; no tag-back while they're still touching
	if not besideA then
		fail 6499, "no room beside " + a.hero.name + " to test passing It"
	else
		a.checkTag
		if not a.isIt then fail 6499, "a new It passed it on within IT_HOLD_TIME"
		g.itSince -= config.IT_HOLD_TIME
		a.checkTag
		if not b.isIt then fail 6499, "touching a teammate didn't pass It"
		g.itSince -= config.IT_HOLD_TIME
		b.checkTag
		if not b.isIt then fail 6499, "It was tagged straight back"
		awayFromA
		b.checkTag
		if g.itFrom != null then fail 6499, "getting clear didn't allow a tag-back"
		b.releaseCells
		besideA
		g.itSince -= config.IT_HOLD_TIME
		b.checkTag
		if not a.isIt then fail 6499, "It couldn't be passed back after getting clear"
	end if
	// dying ends It
	saveLives = g.lives
	g.lives = 1
	a.die
	g.lives = saveLives
	if g.itPlayer != null then fail 6499, "It outlived the hero's death"
	print "  It test: checked tagging, chasing, hold time, passing, no tag-back, and death"
	// coal drifts, and never into a wall
	coal3 = (new actors.Coal).init(b.x, b.y)
	x0 = coal3.x
	y0 = coal3.y
	moved = 0
	for i in range(1, 1200)
		coal3.update 1/60
		if not coal3.canFloat(coal3.x, coal3.y) then
			fail 6499, "coal drifted into a wall at " + coal3.x + ", " + coal3.y
			break
		end if
	end for
	moved = sqrt((coal3.x - x0) ^ 2 + (coal3.y - y0) ^ 2)
	print "  It test: coal drifted " + round(moved) + " units in 20 s"
	if moved < 1 then fail 6499, "coal didn't drift"
	// put things back
	g.items = saveItems
	g.clearIt
	for sv in saved
		p = sv.p
		p.releaseCells
		p.state = sv.state
		p.health = sv.health
		if p.state == "alive" then
			sp = lv.openSpotNear(sv.x, sv.y, @g.spotIsFree)
			p.place sp[0], sp[1]
		end if
	end for
end function

// Mistletoe: two heroes side by side in the spot under it don't kiss
// unless they face each other; when they do, the team gets a life and a
// heart, and neither may kiss again on this level (not even someone else).
mistletoeTest = function(g)
	T = config.TILE
	lv = g.level
	if g.players.len < 2 then
		print "  mistletoe test: skipped (fewer than 2 heroes in the game)"
		return
	end if
	a = g.players[0]
	b = g.players[1]
	others = g.players[2:]
	saved = []
	for p in g.players
		saved.push {"p":p, "state":p.state, "x":p.x, "y":p.y, "facing":p.facing}
		p.releaseCells
	end for
	// a pair of free tiles side by side, in view
	spot = null
	for r in range(ceil(g.camY / T), floor((g.camY + config.WORLD_VIEW_H) / T) - 1)
		for c in range(ceil(g.camX / T), floor((g.camX + config.WORLD_VIEW_W) / T) - 2)
			x = (c + 0.5) * T
			y = (r + 0.5) * T
			if g.spotIsFree(x, y) and g.spotIsFree(x + T, y) then spot = [x, y]
			if spot then break
		end for
		if spot then break
	end for
	if spot == null then
		print "  mistletoe test: skipped (no two free tiles side by side in view)"
	else
		for p in [a, b]
			p.state = "alive"
		end for
		for p in others   // (out of the way)
			p.state = "exited"
		end for
		a.place spot[0], spot[1]
		b.place spot[0] + T, spot[1]
		m = (new actors.Mistletoe).init(spot[0] + T / 2, spot[1] - T)
		g.kissed = {}
		lives = g.lives
		fx = g.effects.len
		a.facing = [0, 1]    // both facing south
		b.facing = [0, 1]
		m.update 1/60
		if g.lives != lives then fail 6496, "heroes kissed without facing each other"
		a.facing = [1, 0]    // face to face
		b.facing = [-1, 0]
		m.update 1/60
		hearts = 0
		for e in g.effects[fx:]
			if e isa actors.HeartEffect then hearts += 1
		end for
		print "  mistletoe test: kissed " + (g.lives - lives) + ", hearts " + hearts + ", kissed: " + g.kissed.indexes
		if g.lives != lives + 1 then fail 6496, "a kiss under the mistletoe didn't add a life"
		if hearts != 1 then fail 6496, "a kiss didn't make a heart"
		m.update 1/60
		if g.lives != lives + 1 then fail 6496, "the same pair kissed twice on one level"
		if others then
			c = others[0]
			b.releaseCells
			b.state = "exited"
			c.state = "alive"
			c.place spot[0] + T, spot[1]
			c.facing = [-1, 0]
			m.update 1/60
			if g.lives != lives + 1 then fail 6496, "a hero who had kissed kissed someone else"
			c.releaseCells
		end if
		a.releaseCells
		b.releaseCells
		g.lives = lives
		g.kissed = {}
	end if
	for sv in saved
		p = sv.p
		p.state = sv.state
		p.facing = sv.facing
		if p.state == "alive" then
			sp = lv.openSpotNear(sv.x, sv.y, @g.spotIsFree)
			p.place sp[0], sp[1]
		end if
	end for
end function

// Light strands: a hero standing on one takes no harm while it's dark,
// loses LIGHTS_DAMAGE per second (armor or not) while it's lit; and the
// lights go dark, flicker, light, and go dark again on schedule.
lightsTest = function(g)
	T = config.TILE
	lv = g.level
	hero = null
	for p in g.players
		if p.state == "alive" and hero == null then hero = p
	end for
	if hero == null then return
	saveControls = hero.controls
	hero.controls = {"stick":[0, 0], "fireDown":false, "firePressed":false, "magicPressed":false}
	saveTime = g.levelTime
	saveDecay = config.HEALTH_DECAY
	config.HEALTH_DECAY = 0
	col = floor(hero.x / T)
	row = floor(hero.y / T)
	k = dungeon.webKey(col, row)
	had = lv.lights.hasIndex(k)
	lv.lights[k] = 1
	hero.health = 1000
	g.levelTime = 0.1   // dark
	for i in range(1, 30)
		hero.update 1/60
	end for
	darkLoss = 1000 - hero.health
	g.levelTime = config.LIGHTS_OFF_TIME + 0.1   // lit
	for i in range(1, 60)
		hero.update 1/60
	end for
	litLoss = 1000 - hero.health - darkLoss
	print "  lights test: " + hero.hero.name + " lost " + round(darkLoss, 2) + " on a dark strand, " + round(litLoss, 2) + " in 1 s on a lit one"
	if darkLoss != 0 then fail 6497, "a dark light strand hurt the hero"
	if abs(litLoss - config.LIGHTS_DAMAGE) > 0.01 then fail 6497, "a lit strand didn't do LIGHTS_DAMAGE per second"
	states = []
	for t in [0, config.LIGHTS_OFF_TIME - 0.01, config.LIGHTS_OFF_TIME + 0.01, config.LIGHTS_OFF_TIME + config.LIGHTS_ON_TIME + 0.01]
		states.push dungeon.lightsState(t)
	end for
	print "  lights test: cycle " + states.join(" ")
	if states != ["off", "warn", "on", "off"] then fail 6497, "lights cycle is wrong"
	if not had then lv.lights.remove k
	g.levelTime = saveTime
	config.HEALTH_DECAY = saveDecay
	hero.controls = saveControls
end function

// Invisible walls: make the floor tile beside a hero an invisible wall,
// check that it doesn't look like a wall, then walk the hero into it and
// check that it stopped them and shimmered.  Then check the shot path.
invisibleTest = function(g)
	T = config.TILE
	lv = g.level
	hero = null
	for p in g.players
		if p.state == "alive" and hero == null then hero = p
	end for
	if hero == null then return
	col = floor(hero.x / T)
	row = floor(hero.y / T)
	dir = null
	for d in [[1,0], [-1,0], [0,1], [0,-1]]
		c = col + d[0]
		r = row + d[1]
		if lv.tile(c, r) != "." or g.occupant(c, r) != null then continue
		if not g.inView((c + 0.5) * T, (r + 0.5) * T, -T) then continue
		dir = d
		break
	end for
	if dir == null then
		print "  invisible wall test: skipped (no open tile beside the hero)"
		return
	end if
	c = col + dir[0]
	r = row + dir[1]
	k = dungeon.webKey(c, r)
	lv.setTile c, r, "#"
	lv.invisible[k] = 1
	if not lv.isHiddenWall(c, r) then fail 6498, "a ? wall isn't hidden"
	if lv.isWallish(c, r) then fail 6498, "a ? wall looks like a wall"
	if not lv.isWallish(c, r, true) then fail 6498, "a ? wall isn't a wall with seeHidden"
	saveControls = hero.controls
	hero.controls = {"stick":dir, "fireDown":false, "firePressed":false, "magicPressed":false}
	for i in range(1, 40)
		hero.update 1/60
	end for
	hero.controls = saveControls
	inside = floor(hero.x / T) == c and floor(hero.y / T) == r
	shimmer = lv.wallShimmer.get(k, 0) > raylib.GetTime
	print "  invisible wall test: " + hero.hero.name + " walked into a ? wall: stopped " + (not inside) + ", shimmered " + shimmer
	if inside then fail 6498, "a hero walked into an invisible wall"
	if not shimmer then fail 6498, "an invisible wall didn't shimmer when bumped"
	lv.wallShimmer.remove k
	lv.shimmer col, row   // the hero's own (floor) tile: nothing to shimmer
	if lv.wallShimmer.len then fail 6498, "a floor tile shimmered"
	shot = new actors.Shot
	shot.x = (c + 0.5) * T
	shot.y = (r + 0.5) * T
	shot.owner = hero
	hero.shotsOut += 1
	shot.update 0
	if not lv.wallShimmer.hasIndex(k) then fail 6498, "an invisible wall didn't shimmer when shot"
	lv.wallShimmer.remove k
	lv.invisible.remove k
	lv.setTile c, r, "."
end function

// Tab pauses the game (nothing moves, the level clock stops), and unpauses it.
pauseTest = function(frame, g)
	if frame == 2400 then press raylib.KEY_TAB
	if frame == 2401 then
		if not g.paused then fail frame, "Tab didn't pause"
		globals.pauseClock = g.levelTime
		globals.pauseSpots = []
		for e in g.enemies
			pauseSpots.push [e.x, e.y]
		end for
	end if
	if frame == 2410 then
		if g.levelTime != pauseClock then fail frame, "the level clock ran while paused"
		for i in pauseSpots.indexes
			if i >= g.enemies.len or g.enemies[i].x != pauseSpots[i][0] or g.enemies[i].y != pauseSpots[i][1] then
				fail frame, "a monster moved while paused"
				break
			end if
		end for
		press raylib.KEY_TAB
	end if
	if frame == 2412 then
		if g.paused then fail frame, "Tab didn't unpause"
		if g.levelTime == pauseClock then fail frame, "the level clock didn't restart after unpausing"
		print "  pause test: paused 9 frames with " + pauseSpots.len + " monsters; unpaused"
	end if
end function

fail = function(frame, msg)
	globals.violations += 1
	if violations <= 10 then print "  GRID VIOLATION at frame " + frame + ": " + msg
end function

// Surround the first player with a horde, to measure the worst case.
stressTest = function(g)
	p = g.players[0]
	n = 0
	for i in range(1, 3000)
		x = g.camX + rnd * config.WORLD_VIEW_W
		y = g.camY + rnd * config.WORLD_VIEW_H
		e = (new actors.Bug).init(x, y).setLevel(3)
		if e.blockerAt(x, y) != null then continue
		e.claimCells
		g.enemies.push e
		n += 1
		if n >= 150 then break
	end for
	print "STRESS TEST: added " + n + " bugs on screen"
	globals.stressStart = time
	globals.stressFrame = frameNum
end function

globals.testDriver = function(frame)
	globals.frameNum = frame
	globals.keysPressed = {}
	if frame == 0 then
		globals.heroKeys = input.keySets
		globals.startTime = time
		config.START_COUNTDOWN = 0.05   // (3 frames: the title screen waits for more players)
	end if
	g = globals.game
	if frame == 5 then checkMusic g, config.TITLE_MUSIC
	if frame == 10 then press heroKeys[0].fire      // Warrior joins (starts the countdown)
	if frame == 11 and g.state != "title" then fail frame, "game started without a countdown"
	if frame == 16 and g.state != "playing" then fail frame, "countdown didn't start the game"
	if frame == 20 then press heroKeys[1].fire      // Valkyrie joins
	if frame >= 30 and frame < 200 then keysDown[heroKeys[0].right] = 1
	if frame == 200 then keysDown.remove heroKeys[0].right
	if frame >= 200 and frame < 300 then keysDown[heroKeys[0].fire] = 1
	if frame == 300 then keysDown.remove heroKeys[0].fire
	if frame == 400 then
		press heroKeys[2].fire    // Wizard and Elf join
		press heroKeys[3].fire
	end if
	quiet = (frame >= 5000 and frame < 5800) or (frame >= 1480 and frame <= 1700) or (frame >= 2100 and frame <= 2199) or (frame >= 1800 and frame <= 1935)
	if frame > 400 and not quiet then randomInput frame
	if frame == 5000 then
		keysDown = {}
		for p in g.players
			p.health = 1
		end for
	end if
	if frame == 6400 and g.state == "playing" then magicTest g
	if frame == 6450 and g.state == "playing" then rangedTest g
	if frame == 6460 and g.state == "playing" then goonTest g
	if frame == 6470 and g.state == "playing" then webTest g
	if frame == 6480 and g.state == "playing" then burstTest g
	if frame == 6485 and g.state == "playing" then trapTest g
	if frame == 6490 and g.state == "playing" then meleeTest g
	if frame == 6495 and g.state == "playing" then frostTest g
	if frame == 6496 and g.state == "playing" then mistletoeTest g
	if frame == 6497 and g.state == "playing" then lightsTest g
	if frame == 6498 and g.state == "playing" then invisibleTest g
	if frame == 6499 and g.state == "playing" then itTest g
	if frame == 6500 and g.state == "playing" then stressTest g
	if frame == 900 and g.players then
		g.players[0].potions = 3
		g.players[0].keys = 2
	end if
	if frame == 1200 and g.players then g.players[0].die   // a death...
	if frame == 1300 and g.players then press heroKeys[g.players[0].heroIndex].fire  // too soon to continue...
	if frame == 1301 and g.players then
		if g.players[0].state != "continue" then fail frame, "fire continued during the CONTINUE_DELAY"
	end if
	if frame == 1400 and g.players then press heroKeys[g.players[0].heroIndex].fire  // ...now continue
	if frame == 1401 and g.players then
		if g.players[0].state != "alive" then fail frame, "fire didn't continue after the CONTINUE_DELAY"
		print "  continue test: " + g.players[0].hero.name + " continued at " + tileOf(g.players[0])
	end if
	if frame >= 1480 and frame <= 1700 then exitTest frame, g
	if frame >= 1800 and frame <= 1935 then teleportTest frame, g
	if frame == 2000 and g.players then g.players[-1].health = 1 // a death with no continue
	if frame >= 2400 and frame <= 2420 and g.state == "playing" then pauseTest frame, g
	if frame >= 2100 and frame <= 2170 then meleeGeneratorTest frame, g
	if frame >= 2172 and frame <= 2199 then wallTest frame, g
	if frame >= 2200 and frame <= 2320 then timeoutTest frame, g
	if frame == 3000 or frame == 4000 then sendToExit g, false   // (on to levels 3 and 4)
	if frame % 500 == 0 then report frame
	if frame % 50 == 25 and g.state == "playing" and g.level then checkGrid g, frame
	if VISUAL and SHOT_FRAMES.indexOf(frame) != null then saveShot frame
	if frame == 6800 and globals.hasIndex("stressStart") then
		print "Stress: " + round((time - stressStart) / (frame - stressFrame) * 1000, 2) + " ms/frame with " + g.enemies.len + " enemies"
	end if
	if g.state == "title" and frame > 30 and frame % 100 == 50 then press heroKeys[0].fire  // rejoin after game over
	if frame >= FRAMES then
		report frame
		elapsed = time - startTime
		print "Failed checks (grid and scripted): " + violations
		print "Ran " + frame + " frames in " + round(elapsed, 2) + " s: " +
		  round(elapsed / frame * 1000, 2) + " ms/frame (logic only, drawing stubbed)"
		return true
	end if
	return false
end function

//----------------------------------------------------------------------
HIGH_SCORE_FILE = file.child(env.TMPDIR, "xmas-gauntlet-test-scores.txt")
if file.exists(HIGH_SCORE_FILE) then file.delete HIGH_SCORE_FILE
DIFFICULTY_LOG_FILE = null   // print the difficulty log, but don't save it
env.MS_IMPORT_PATH = env.MS_IMPORT_PATH + ":" + file.child(file.curdir, "assets")
run "assets/main.ms"
