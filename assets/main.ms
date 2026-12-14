// A Very Gauntlet Christmas
// Main program: window setup, game state, and the main loop.
//
// Run from the project folder with:  ./raylib-miniscript
// For testing, options can follow the script's path:
//   ./raylib-miniscript assets/main.ms --level 5 --theme forest
//   --level N      start the game on level N
//   --theme NAME   draw every level in this theme (see sprites.THEME_NAMES)

raylib.SetTraceLogLevel raylib.LOG_ERROR   // (raylib's INFO messages are too chatty)

import "util"
import "config"
import "sprites"
import "input"
import "audio"
import "dungeon"
import "actors"
import "hud"
import "fonts"
import "dateTime"
import "ending"
import "joining"
import "howto"

ASSETS = env.MS_SCRIPT_DIR

// Command-line options (unknown arguments are ignored: the test harness
// has its own)
parseOptions = function
	args = shellArgs
	for i in range(0, args.len - 2, 1)
		if args[i] == "--level" then
			n = args[i + 1].val
			if n >= 1 and file.exists(levelPath(n)) then
				config.FIRST_LEVEL = n
			else
				print "--level: there's no " + levelPath(n)
			end if
		else if args[i] == "--theme" then
			th = args[i + 1]
			if sprites.THEME_NAMES.indexOf(th) == null then
				print "--theme: unknown theme '" + th + "' (themes: " + sprites.THEME_NAMES.join(", ") + ")"
			else
				config.THEME = th
			end if
		end if
	end for
end function
// (the test harness supplies its own HIGH_SCORE_FILE, to keep test scores out)
if not globals.hasIndex("HIGH_SCORE_FILE") then HIGH_SCORE_FILE = file.child(ASSETS, "highscores.txt")
// (and the difficulty log: null means print it but don't save it)
if not globals.hasIndex("DIFFICULTY_LOG_FILE") then DIFFICULTY_LOG_FILE = file.child(ASSETS, "difficulty-log.txt")

//======================================================================
// Game state
//======================================================================
game = {}
game.state = "title"     // "title", "howto", "playing", "ending", or "gameover"
game.stateTime = 0       // seconds in the current state
game.idleTime = 0        // seconds the title screen has gone with nobody joining
game.paused = false      // (Tab pauses and unpauses a game in progress)
game.lives = 0
game.levelNum = 0
game.level = null
game.players = []
game.enemies = []
game.generators = []
game.items = []
game.shots = []
game.effects = []
game.mistletoes = []
game.kissed = {}       // heroIndex -> true, for each hero who has kissed on this level
game.camX = 0
game.camY = 0
game.flash = 0
game.bannerTime = 0
game.levelTime = 0     // seconds spent on the current level
game.itPlayer = null   // the hero who is "It" (every monster goes after them), or null
game.itFrom = null     // who just passed It on (can't be tagged back until clear of It)
game.itSince = 0       // game.levelTime when the current It became It
game.highScores = []
game.finalScores = []  // for the ending: {name, score, color} per hero
game.heroScores = {}   // heroIndex -> score of that hero's last run this game (once it has left play)
game.stats = {}      // this level's difficulty numbers (see newStats)
game.occ = []        // occupancy grid: who holds each map cell (or null)

//----------------------------------------------------------------------
// Occupancy grid (see Actor.blockerAt in actors.ms)

game.clearOccupancy = function
	self.occ = [null] * (self.level.cols * self.level.rows)
end function

game.occupant = function(col, row)
	lv = self.level
	if col < 0 or row < 0 or col >= lv.cols or row >= lv.rows then return null
	return self.occ[col + row * lv.cols]
end function

game.setOccupant = function(col, row, actor)
	lv = self.level
	if col < 0 or row < 0 or col >= lv.cols or row >= lv.rows then return
	self.occ[col + row * lv.cols] = actor
end function

//----------------------------------------------------------------------
// Queries used by the actors

game.playerFor = function(heroIndex)
	for p in self.players
		if p.heroIndex == heroIndex and p.state != "out" then return p
	end for
	return null
end function

game.alivePlayers = function
	result = []
	for p in self.players
		if p.state == "alive" then result.push p
	end for
	return result
end function

// Players the camera should keep in view: living ones, ones teleporting,
// and ones still spinning down an exit.
game.onScreenPlayers = function
	result = []
	for p in self.players
		if p.state == "alive" or p.state == "exiting" or p.state == "teleporting" then result.push p
	end for
	return result
end function

// Would the team still fit on one screen if player p were at (x, y)?
// (For teleporters: players can't leave the screen, so the team can't split up.)
game.teamFits = function(p, x, y)
	x0 = x; x1 = x; y0 = y; y1 = y
	for q in self.onScreenPlayers
		if q.id == p.id then continue
		qx = q.x; qy = q.y
		if q.state == "teleporting" and not q.teleArrived then
			qx = q.teleDest[0]; qy = q.teleDest[1]
		end if
		x0 = min(x0, qx); x1 = max(x1, qx)
		y0 = min(y0, qy); y1 = max(y1, qy)
	end for
	m = 2 * p.radius
	return x1 - x0 <= config.WORLD_VIEW_W - m and y1 - y0 <= config.WORLD_VIEW_H - m
end function

// The level is done when every living player has gone down an exit (players
// waiting on a continue prompt come along to the next level).
game.allExited = function
	anyExited = false
	for p in self.players
		if p.state == "alive" or p.state == "exiting" or p.state == "teleporting" then return false
		if p.state == "exited" then anyExited = true
	end for
	return anyExited
end function

// The player monsters at (x, y) go after: whoever is "It", if anyone is
// (and is here to chase), or else the nearest living player.
game.nearestPlayer = function(x, y)
	it = self.itPlayer
	if it != null and it.state == "alive" then return it
	best = null
	bestD2 = 0
	for p in self.players
		if p.state != "alive" then continue
		d2 = (p.x - x) * (p.x - x) + (p.y - y) * (p.y - y)
		if best == null or d2 < bestD2 then
			best = p
			bestD2 = d2
		end if
	end for
	return best
end function

game.inView = function(x, y, margin)
	return x >= self.camX - margin and x <= self.camX + config.WORLD_VIEW_W + margin and
	  y >= self.camY - margin and y <= self.camY + config.WORLD_VIEW_H + margin
end function

game.generatorAt = function(col, row)
	for g in self.generators
		if g.col == col and g.rowInMap == row and not g.dead then return g
	end for
	return null
end function

// Is a spot clear of players and enemies?
game.spotIsFree = function(x, y)
	h = config.BODY_HALF
	for row in range(floor((y - h) / config.TILE), floor((y + h - 0.001) / config.TILE))
		for col in range(floor((x - h) / config.TILE), floor((x + h - 0.001) / config.TILE))
			if game.level.isSolid(col, row) or game.occupant(col, row) != null then return false
			if game.level.hasWeb(col, row) then return false
		end for
	end for
	return true
end function

// Put a (re)joining player next to a living teammate.  With no teammate
// alive, a player continuing comes back where they died (`fallback`), and
// one joining starts at a start spot.
game.placeNearTeam = function(p, fallback=null)
	anchor = fallback
	for other in self.players
		if other.state == "alive" and other.id != p.id then
			anchor = [other.x, other.y]
			break
		end if
	end for
	if anchor == null then
		starts = self.level.starts
		anchor = starts[p.heroIndex % starts.len]
	end if
	p.releaseCells
	spot = self.level.openSpotNear(anchor[0], anchor[1], @self.spotIsFree)
	p.place spot[0], spot[1]
end function

//----------------------------------------------------------------------
// Players joining and leaving

// Hero heroIndex joins the game (taking a life); see joining.ms for how
// players pick their heroes.
game.joinHero = function(heroIndex, greet=true)
	self.lives -= 1
	p = actors.makePlayer(heroIndex, 0, 0)
	self.players.push p
	self.placeNearTeam p
	self.updateCamera
	if greet then
		audio.play "join"
		audio.say "welcome", p.hero.name
	end if
end function

game.playerOut = function(p)
	p.releaseCells
	if refEquals(p, self.itPlayer) then self.clearIt
	p.state = "out"
	self.recordScore p
	// (each hero's score this game, for the ending's final scores; if a
	// hero is knocked out and rejoins, the last run's score is the one kept)
	self.heroScores[p.heroIndex] = p.score
end function

game.recordScore = function(p)
	if p.score <= 0 then return
	self.highScores.push {"name":p.hero.name, "score":p.score, "level":self.levelNum}
	self.highScores.sort "score", false
	if self.highScores.len > 10 then self.highScores = self.highScores[:10]
	saveHighScores
end function

// Make player p "It" (passed on from player `from`, or from a lump of coal).
game.makeIt = function(p, from=null)
	self.itPlayer = p
	self.itFrom = from
	self.itSince = self.levelTime
	audio.playAt "tagged", p.x, 0.5
	audio.say "nowIt", p.hero.name
end function

game.clearIt = function
	self.itPlayer = null
	self.itFrom = null
end function

//----------------------------------------------------------------------
// Game flow

game.setState = function(s)
	self.state = s
	self.stateTime = 0
	if s == "title" then joining.reset
	self.idleTime = 0
end function

game.startGame = function
	self.lives = config.START_LIVES
	if config.DIFFICULTY_LOG then logToFile "--- New game (damage scale " +
	  config.ENEMY_DAMAGE_SCALE + ", ramp " + config.DAMAGE_RAMP + ", spawn ramp " +
	  config.SPAWN_RAMP + ") ---"
	self.players = []
	self.heroScores = {}
	self.loadLevel config.FIRST_LEVEL
	self.setState "playing"
	// (the heroes claimed on the title screen; they were greeted then)
	for i in joining.claimedHeroes
		self.joinHero i, false
	end for
	joining.started
end function

// The players made it out of the last level: on to the ending screen
// (runGame shows it), with every hero's score this game, including those
// knocked out along the way.
game.winGame = function
	for p in self.players
		if p.state != "out" then self.playerOut p
	end for
	self.players = []
	self.finalScores = []
	for i in self.heroScores.indexes
		h = actors.heroes[i]
		self.finalScores.push {"name":h.name, "score":self.heroScores[i], "color":h.color}
	end for
	self.setState "ending"
end function

// After the ending: back to the title screen (and its high scores).
game.endingDone = function
	self.finalScores = []
	self.setState "title"
	audio.playMusic config.TITLE_MUSIC
end function

game.setPaused = function(p)
	if p == self.paused then return
	self.paused = p
	if p then audio.pause else audio.resume
end function

game.endGame = function
	self.setPaused false
	self.logLevel "lost"
	for p in self.players
		if p.state != "out" then self.playerOut p
	end for
	self.players = []
	self.setState "gameover"
	audio.say "gameOver"
	audio.playMusic config.TITLE_MUSIC
end function

//----------------------------------------------------------------------
// Difficulty

// How hard monsters hit on the current level (a multiplier).
game.damageScale = function
	return config.ENEMY_DAMAGE_SCALE * (1 + config.DAMAGE_RAMP * (self.levelNum - 1))
end function

// How much faster than normal generators spawn on the current level.
game.spawnScale = function
	return 1 + config.SPAWN_RAMP * (self.levelNum - 1)
end function

// Health totals for the difficulty log, summed over all players.
newStats = function
	return {"damage":0, "food":0, "decay":0, "deaths":0, "kisses":0}
end function

// Log how the level went (if config.DIFFICULTY_LOG): to the terminal, and
// appended to DIFFICULTY_LOG_FILE.
game.logLevel = function(how="cleared")
	if not config.DIFFICULTY_LOG or not self.level then return
	st = self.stats
	line = "Level " + self.levelNum + " " + how + " in " + round(self.levelTime) + "s" +
	  ": damage " + round(st.damage) + ", food +" + st.food +
	  ", decay " + round(st.decay) + ", deaths " + st.deaths +
	  ", kisses " + st.kisses + "; lives left " + self.lives + "; health"
	for p in self.players
		h = round(p.health)
		if p.state == "continue" then h = "dead"
		line += " " + p.hero.name + " " + h
	end for
	print line
	logToFile line
end function

logToFile = function(line)
	if not DIFFICULTY_LOG_FILE then return
	lines = []
	if file.exists(DIFFICULTY_LOG_FILE) then lines = file.readLines(DIFFICULTY_LOG_FILE)
	if not lines isa list then lines = []
	lines.push line
	file.writeLines DIFFICULTY_LOG_FILE, lines
end function

levelPath = function(num)
	return file.child(ASSETS, "levels/level" + ("0" + num)[-2:] + ".txt")
end function

game.loadLevel = function(num)
	if not file.exists(levelPath(num)) then num = 1   // ran out: start over
	lv = dungeon.load(levelPath(num))
	self.levelNum = num
	self.level = lv
	self.enemies = []
	self.generators = []
	self.items = []
	self.shots = []
	self.effects = []
	self.mistletoes = []
	self.kissed = {}
	self.stats = newStats
	self.flash = 0
	self.bannerTime = 3
	self.levelTime = 0
	self.clearIt
	self.clearOccupancy
	for sp in lv.spawns
		actors.spawnFor sp
	end for
	// bring along everyone still in the game
	i = 0
	for p in self.players
		p.shotsOut = 0
		if p.state == "exiting" or p.state == "exited" then p.state = "alive"
		start = lv.starts[i % lv.starts.len]
		p.claims = null   // (old level's claims are gone)
		p.deathSpot = null
		if p.state != "alive" then continue
		spot = lv.openSpotNear(start[0], start[1], @self.spotIsFree)
		p.place spot[0], spot[1]
		i += 1
	end for
	self.updateCamera true
	if lv.music then audio.playMusic lv.music else audio.playMusic "level"
	if num > config.FIRST_LEVEL then audio.say "levelStart"
end function

// Classic Gauntlet camera: center on the group of living players (who are
// themselves unable to leave the screen), clamped to the level edges.
game.updateCamera = function(snap=false)
	alive = self.onScreenPlayers
	if not alive then
		if not snap then return
		s = self.level.starts[0]
		x0 = s[0]; x1 = s[0]; y0 = s[1]; y1 = s[1]
	else
		x0 = alive[0].x; x1 = x0; y0 = alive[0].y; y1 = y0
		for p in alive
			x0 = min(x0, p.x); x1 = max(x1, p.x)
			y0 = min(y0, p.y); y1 = max(y1, p.y)
		end for
	end if
	vw = config.WORLD_VIEW_W
	vh = config.WORLD_VIEW_H
	cx = (x0 + x1) / 2 - vw / 2
	cy = (y0 + y1) / 2 - vh / 2
	maxX = self.level.pixelWidth - vw
	maxY = self.level.pixelHeight - vh
	if maxX < 0 then cx = maxX / 2 else cx = raylib.Clamp(cx, 0, maxX)
	if maxY < 0 then cy = maxY / 2 else cy = raylib.Clamp(cy, 0, maxY)
	self.camX = round(cx * config.ZOOM) / config.ZOOM
	self.camY = round(cy * config.ZOOM) / config.ZOOM
end function

// Gauntlet's safety valve: after a while on one level all the doors open,
// and after a while longer all the walls become exits, so nobody can get
// stuck for good (say, after spending the keys on the wrong doors).
game.updateLevelTimer = function(dt)
	before = self.levelTime
	self.levelTime += dt
	if before < config.DOORS_OPEN_TIME and self.levelTime >= config.DOORS_OPEN_TIME then
		if self.level.replaceAll("D", ".") then
			audio.play "door"
			audio.say "doorsOpen"
		end if
	end if
	if before < config.WALLS_EXIT_TIME and self.levelTime >= config.WALLS_EXIT_TIME then
		self.level.replaceAll "D", "."
		self.level.replaceAll "#", "X"
		self.level.replaceAll "%", "X"
		audio.play "exit"
		audio.say "wallsToExits"
		self.flash = 0.6
	end if
end function

removeDead = function(list)
	result = []
	for a in list
		if not a.dead then result.push a
	end for
	return result
end function

game.updatePlaying = function(dt)
	joining.updatePlaying dt
	self.updateLevelTimer dt
	for p in self.players
		p.update dt
	end for
	for g in self.generators
		if not g.dead and self.inView(g.x, g.y, config.TILE) then g.update dt
	end for
	margin = config.ACTIVE_MARGIN
	for it in self.items
		if not it.dead and self.inView(it.x, it.y, margin) then it.update dt
	end for
	for e in self.enemies
		if not e.dead and self.inView(e.x, e.y, margin) then e.update dt
	end for
	for s in self.shots
		if not s.dead then s.update dt
	end for
	for m in self.mistletoes
		m.update dt
	end for
	for fx in self.effects
		fx.update dt
	end for
	self.enemies = removeDead(self.enemies)
	self.generators = removeDead(self.generators)
	self.items = removeDead(self.items)
	self.shots = removeDead(self.shots)
	self.effects = removeDead(self.effects)
	stillIn = []
	for p in self.players
		if p.state != "out" then stillIn.push p
	end for
	self.players = stillIn
	self.updateCamera
	self.flash = max(0, self.flash - dt * 2)
	self.bannerTime -= dt
	if self.allExited then
		self.logLevel
		dest = self.level.exitLock
		if dest == null then dest = self.levelNum + 1
		if not file.exists(levelPath(dest)) then
			self.winGame
			return
		end if
		self.loadLevel dest
	end if
	if not self.players then self.endGame
end function

game.update = function(dt)
	if self.state == "playing" and raylib.IsKeyPressed(raylib.KEY_TAB) then
		self.setPaused not self.paused
	end if
	if self.paused then
		if raylib.IsKeyPressed(raylib.KEY_ESCAPE) then self.endGame
		return
	end if
	self.stateTime += dt
	audio.update dt
	updateSnow dt
	if self.state == "title" then
		if joining.updateTitle(dt) then
			self.startGame
		else if joining.cursors or joining.claimedHeroes then
			self.idleTime = 0
		else
			self.idleTime += dt
			if self.idleTime >= config.HOWTO_IDLE_TIME then self.setState "howto"
		end if
	else if self.state == "howto" then
		input.update
		if self.stateTime >= config.HOWTO_SHOW_TIME or input.anyButtonPressed or
		  raylib.IsKeyPressed(raylib.KEY_ESCAPE) then self.setState "title"
	else if self.state == "playing" then
		self.updatePlaying dt
		if raylib.IsKeyPressed(raylib.KEY_ESCAPE) then self.endGame
	else if self.state == "gameover" then
		if self.stateTime > 8 then self.setState "title"
		if self.stateTime > 2 and input.anyFirePressed then self.setState "title"
	end if
end function

//======================================================================
// High scores
//======================================================================
loadHighScores = function
	game.highScores = []
	if not file.exists(HIGH_SCORE_FILE) then return
	lines = file.readLines(HIGH_SCORE_FILE)
	if not lines isa list then return
	for line in lines
		parts = line.split(char(9))
		if parts.len < 3 then continue
		game.highScores.push {"name":parts[0], "score":parts[1].val, "level":parts[2].val}
	end for
end function

saveHighScores = function
	lines = []
	for h in game.highScores
		lines.push h.name + char(9) + h.score + char(9) + h.level
	end for
	file.writeLines HIGH_SCORE_FILE, lines
end function

//======================================================================
// Drawing
//======================================================================
snow = []
for i in range(1, 150)
	snow.push {"x":rnd * config.SCREEN_W, "y":rnd * config.SCREEN_H, "s":1 + rnd * 3}
end for

updateSnow = function(dt)
	for f in snow
		f.y += f.s * 30 * dt
		f.x += sin(f.y / 40 + f.s) * 10 * dt
		if f.y > config.SCREEN_H then
			f.y = -5
			f.x = rnd * config.SCREEN_W
		end if
	end for
end function

drawSnow = function(alpha=255)
	for f in snow
		raylib.DrawCircle f.x, f.y, f.s, [255, 255, 255, alpha]
	end for
end function

drawWorld = function
	cam = {"offsetX":0, "offsetY":0, "targetX":game.camX, "targetY":game.camY, "zoom":config.ZOOM}
	raylib.BeginMode2D cam
	game.level.draw game.camX, game.camY, config.WORLD_VIEW_W, config.WORLD_VIEW_H
	game.level.drawLights game.camX, game.camY, config.WORLD_VIEW_W, config.WORLD_VIEW_H, game.levelTime
	game.level.drawWebs game.camX, game.camY, config.WORLD_VIEW_W, config.WORLD_VIEW_H
	m = config.TILE
	for mt in game.mistletoes
		if game.inView(mt.spotX, mt.spotY, m) then mt.drawShadow
	end for
	for list in [game.items, game.generators, game.enemies, game.players, game.shots]
		for a in list
			if game.inView(a.x, a.y, m) then a.draw
		end for
	end for
	actors.drawBeams
	for mt in game.mistletoes   // (hanging over everything but effects)
		if game.inView(mt.x, mt.y, m * 2) then mt.draw
	end for
	for fx in game.effects
		fx.draw
	end for
	raylib.EndMode2D
	hud.drawOverlay
end function

drawHighScores = function(cx, y, count=8)
	fonts.drawCentered fonts.title, "Best Scores", cx, y, 36, [255, 220, 120, 255]
	y += 50
	for h in game.highScores[:count]
		fonts.drawCentered fonts.text, h.name.upper + "   " + h.score + "   (level " + h.level + ")", cx, y, 26, [220, 220, 230, 255]
		y += 34
	end for
end function

// Title-screen dance: each hero walks a little square, one side per measure
// of the music, taking two steps per beat.  Neighbors go opposite ways.
DANCE_STEP = 70     // pixels walked in one measure
DANCE_CW = [[0, 1, 4], [1, 0, 2], [0, -1, 0], [-1, 0, 6]]    // dx, dy, facing: S E N W
DANCE_CCW = [[0, 1, 4], [-1, 0, 6], [0, -1, 0], [1, 0, 2]]   // S W N E

dancePose = function(heroIndex, beat)
	moves = DANCE_CW
	if heroIndex % 2 then moves = DANCE_CCW
	side = beat.measure % 4
	t = beat.beatInMeasure / beat.perMeasure   // how far along this side
	x = 0
	y = 0
	for k in range(0, side - 1, 1)
		x += moves[k][0]
		y += moves[k][1]
	end for
	m = moves[side]
	pose = {}
	pose.dx = (x + m[0] * t - 0.5 * (moves[0][0] + moves[1][0])) * DANCE_STEP
	pose.dy = (y + m[1] * t - 0.5) * DANCE_STEP
	pose.dir = m[2]
	pose.frame = floor(beat.beat * 2) % sprites.HERO_WALK_FRAMES
	return pose
end function

drawTitle = function
	raylib.DrawRectangleGradientV 0, 0, config.SCREEN_W, config.SCREEN_H, [10, 15, 40, 255], [30, 50, 90, 255]
	drawSnow
	cx = config.SCREEN_W / 2
	fonts.drawCentered fonts.title, "A Very Gauntlet", cx, 90, 110, [220, 40, 50, 255]
	fonts.drawCentered fonts.title, "Christmas", cx, 210, 140, [60, 190, 80, 255]
	beat = audio.musicBeat
	white = [255, 255, 255, 255]
	gray = [170, 180, 190, 255]
	for i in range(0, 3)
		hero = actors.heroes[i]
		c = hero.color
		x = config.SCREEN_W * (i + 1) / 5
		claimed = joining.heroClaimed(i)
		// a claimed hero gets a glow behind it; each cursor on a hero, a frame
		box = [x - 165, 372, 330, 330]
		if claimed then raylib.DrawRectangleRounded box, 0.1, 12, [c[0], c[1], c[2], 70]
		pads = joining.cursorsOn(i)
		for k in pads.indexes
			inset = k * 9
			r = [box[0] + inset, box[1] + inset, box[2] - inset * 2, box[3] - inset * 2]
			raylib.DrawRectangleLinesEx r, 5, joining.CURSOR_COLORS[pads[k]]
		end for
		pose = dancePose(i, beat)
		sprites.drawScaled hero.sprite, pose.frame, pose.dir, x + pose.dx, 465 + pose.dy, 3.5
		fonts.drawCentered fonts.title, hero.name, x, 590, 44, c
		if claimed then
			fonts.drawCentered fonts.text, "READY!", x, 645, 30, c
		else if pads then
			if hud.blink(3) then fonts.drawCentered fonts.text, "FIRE TO JOIN", x, 634, 26, white
			fonts.drawCentered fonts.text, "LEFT/RIGHT TO CHOOSE", x, 662, 18, gray
		end if
		keys = input.heroControls[i].keys
		if keys then fonts.drawCentered fonts.text, "Keys: " + keys.label, x, 712, 18, gray
	end for
	if game.highScores then drawHighScores cx, 750, 6
	if joining.countdown != null then
		fonts.drawCentered fonts.text, "GAME STARTS IN: " + ceil(joining.countdown), cx, 1020, 40, [255, 220, 120, 255]
	else if hud.blink then
		fonts.drawCentered fonts.text, "PRESS ANY BUTTON TO JOIN", cx, 1024, 32, white
	end if
end function

drawHowTo = function
	raylib.DrawRectangleGradientV 0, 0, config.SCREEN_W, config.SCREEN_H, [10, 15, 40, 255], [30, 50, 90, 255]
	drawSnow 120
	howto.draw
end function

drawGameOver = function
	drawWorld
	raylib.DrawRectangle 0, 0, config.VIEW_W, config.VIEW_H, [0, 0, 0, 160]
	drawSnow 160
	cx = config.VIEW_W / 2
	fonts.drawCentered fonts.title, "Game Over", cx, 220, 120, [220, 40, 50, 255]
	fonts.drawCentered fonts.title, "Merry Christmas!", cx, 350, 50, [60, 190, 80, 255]
	drawHighScores cx, 470
	hud.draw
end function

render = function
	raylib.BeginTextureMode canvas
	raylib.ClearBackground raylib.BLACK
	// Blend colors as usual, but keep the canvas itself opaque: plain alpha
	// blending would also blend the canvas's alpha, so anything translucent
	// (shadows, webs) would leave see-through spots in it.
	raylib.rlSetBlendFactorsSeparate raylib.RL_SRC_ALPHA, raylib.RL_ONE_MINUS_SRC_ALPHA,
	  raylib.RL_ONE, raylib.RL_ONE, raylib.RL_FUNC_ADD, raylib.RL_MAX
	raylib.BeginBlendMode raylib.BLEND_CUSTOM_SEPARATE
	if game.state == "title" then
		drawTitle
	else if game.state == "howto" then
		drawHowTo
	else if game.state == "playing" then
		drawWorld
		hud.draw
		if game.paused then hud.drawPaused
	else
		drawGameOver
	end if
	raylib.EndBlendMode
	raylib.EndTextureMode

	// scale the 1920x1080 canvas to fit the window, letterboxed
	raylib.BeginDrawing
	raylib.ClearBackground raylib.BLACK
	sw = raylib.GetScreenWidth
	sh = raylib.GetScreenHeight
	scale = min(sw / config.SCREEN_W, sh / config.SCREEN_H)
	w = config.SCREEN_W * scale
	h = config.SCREEN_H * scale
	raylib.DrawTexturePro canvas.texture, [0, 0, config.SCREEN_W, -config.SCREEN_H],
	  [(sw - w) / 2, (sh - h) / 2, w, h], [0, 0], 0, raylib.WHITE
	raylib.EndDrawing
end function

//======================================================================
// Main loop
//======================================================================
toggleFullscreen = function
	raylib.ToggleBorderlessWindowed
end function

canvas = null

// Save the canvas (at full 1920x1080) to ~/DailyPurge, named for the level
// and the time, e.g. level05_2026-12-12_20-33-14.png.
saveScreenshot = function
	dir = file.child(env.HOME, "DailyPurge")
	if not file.exists(dir) then file.makedir dir
	if game.state == "title" or game.state == "howto" then
		what = game.state
	else
		what = "level" + ("0" + game.levelNum)[-2:]
		if game.state != "playing" then what += "_" + game.state
	end if
	base = file.child(dir, what + "_" + dateTime.now("yyyy-MM-dd_HH-mm-ss"))
	path = base + ".png"
	n = 2
	while file.exists(path)
		path = base + "_" + n + ".png"
		n += 1
	end while
	img = raylib.LoadImageFromTexture(canvas.texture)
	raylib.ImageFlipVertical img
	if raylib.ExportImage(img, path) then
		print "Saved screenshot: " + path
	else
		print "Screenshot failed: couldn't write " + path
	end if
	raylib.UnloadImage img
end function

runGame = function
	raylib.SetConfigFlags raylib.FLAG_WINDOW_RESIZABLE + raylib.FLAG_VSYNC_HINT
	raylib.InitWindow 1600, 900, "A Very Gauntlet Christmas"
	raylib.SetExitKey 0
	raylib.SetTargetFPS 60
	input.installMappings
	if config.FULLSCREEN then toggleFullscreen
	globals.canvas = raylib.LoadRenderTexture(config.SCREEN_W, config.SCREEN_H)
	raylib.SetTextureFilter canvas.texture, raylib.TEXTURE_FILTER_BILINEAR
	sprites.loadAll ASSETS
	fonts.load ASSETS
	audio.init ASSETS
	loadHighScores
	audio.playMusic config.TITLE_MUSIC
	frame = 0
	while true
		dt = min(raylib.GetFrameTime, 0.05)
		if globals.hasIndex("testDriver") then
			if testDriver(frame) then break
		end if
		onTitle = game.state == "title"   // (Esc that leaves How to Play shouldn't also quit)
		game.update dt
		if game.state == "ending" then
			// (the ending runs its own loop; the headless test skips it)
			if not globals.hasIndex("testDriver") then ending.main canvas, game.finalScores
			game.endingDone
		end if
		render
		if raylib.IsKeyPressed(raylib.KEY_F8) then saveScreenshot
		frame += 1
		if raylib.WindowShouldClose then break
		if onTitle and game.state == "title" and raylib.IsKeyPressed(raylib.KEY_ESCAPE) then break
		alt = raylib.IsKeyDown(raylib.KEY_LEFT_ALT) or raylib.IsKeyDown(raylib.KEY_RIGHT_ALT)
		if raylib.IsKeyPressed(raylib.KEY_F11) or (alt and raylib.IsKeyPressed(raylib.KEY_ENTER)) then
			toggleFullscreen
		end if
		yield
	end while
	audio.stopMusic
end function

parseOptions
runGame
exit

