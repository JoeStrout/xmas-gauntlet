// actors.ms: everything that moves or can be touched in the dungeon:
// players, enemies, generators, shots, items, and visual effects.
//
// These functions refer to the global `game` map (defined in main.ms) for
// the current level, the lists of actors, the camera, and the occupancy grid.

T = config.TILE
nextId = 0

newId = function
	outer.nextId += 1
	return nextId
end function

white = [255, 255, 255, 255]

//======================================================================
// Actor: base class
//======================================================================
Actor = {}
Actor.id = 0
Actor.x = 0
Actor.y = 0
Actor.radius = 12
Actor.dead = false

Actor.init = function(x, y)
	self.id = newId
	self.x = x
	self.y = y
	return self
end function

Actor.update = function(dt); end function
Actor.draw = function; end function

//----------------------------------------------------------------------
// Movement and collision, after Gauntlet's grid algorithm (see Ed Logg's
// GDC 2012 postmortem): the map is a grid of TILE-sized cells; walls are
// part of the grid; every player and monster holds a claim on each cell its
// collision box overlaps (1 to 4 cells).  To move, the box must fit in cells
// that are not walls and not claimed by anyone else -- a diagonal step enters
// at most 3 new cells.  Claims change as the box crosses cell boundaries.
// The box (BODY_HALF each way) is smaller than a cell, while character
// sprites are bigger than one, so crowds pack together and overlap a bit.

Actor.body = config.BODY_HALF
Actor.claims = null    // list of [col, row] cells held, or null if none
Actor.webBlocks = false   // do spiderwebs stop us, like walls?  (most monsters: yes)

// What would stop us from standing at (x, y)?  Returns null if nothing,
// "wall" for a wall (or door, or generator), or the actor holding a cell.
Actor.blockerAt = function(x, y)
	h = self.body
	c0 = floor((x - h) / T)
	c1 = floor((x + h - 0.001) / T)
	r0 = floor((y - h) / T)
	r1 = floor((y + h - 0.001) / T)
	lv = game.level
	for row in range(r0, r1)
		for col in range(c0, c1)
			if lv.isSolid(col, row) then return "wall"
			if self.webBlocks and lv.webs.hasIndex(row * 10000 + col) then return "wall"   // (dungeon.webKey)
			who = game.occupant(col, row)
			if who != null and who.id != self.id then return who
		end for
	end for
	return null
end function

// Claim every cell our box covers at our current position (dropping any
// old claims).  Cells already held by someone else are skipped.
Actor.claimCells = function
	self.releaseCells
	h = self.body
	cells = []
	for row in range(floor((self.y - h) / T), floor((self.y + h - 0.001) / T))
		for col in range(floor((self.x - h) / T), floor((self.x + h - 0.001) / T))
			if game.occupant(col, row) == null then
				game.setOccupant col, row, self
				cells.push [col, row]
			end if
		end for
	end for
	self.claims = cells
end function

Actor.releaseCells = function
	if self.claims == null then return
	for c in self.claims
		who = game.occupant(c[0], c[1])
		if who != null and who.id == self.id then game.setOccupant c[0], c[1], null
	end for
	self.claims = null
end function

// Jump straight to a spot (spawning, teleporting), claiming cells there.
Actor.place = function(x, y)
	self.x = x
	self.y = y
	self.claimCells
end function

// Move by (dx, dy).  If a diagonal move is blocked, slide along whichever
// axis is free.  Returns what blocked the move (null, "wall", or an actor);
// a blocked diagonal reports its blocker even if we managed to slide.
Actor.tryMove = function(dx, dy)
	if dx == 0 and dy == 0 then return null
	blocker = self.blockerAt(self.x + dx, self.y + dy)
	if blocker == null then
		self.place self.x + dx, self.y + dy
		return null
	end if
	if dx != 0 and dy != 0 then
		if self.blockerAt(self.x + dx, self.y) == null then
			self.place self.x + dx, self.y
		else if self.blockerAt(self.x, self.y + dy) == null then
			self.place self.x, self.y + dy
		end if
	end if
	return blocker
end function

// Are we up against `p` (anyone on the grid): within `gap` of their box, or
// right next to them on the grid (so the cells they hold are all that keeps
// us apart)?
// Grid neighbors can be up to nearly a cell apart, since nobody may enter a
// cell someone else's box touches.
Actor.against = function(p, gap=6)
	dx = p.x - self.x
	dy = p.y - self.y
	reach = self.body + p.body + gap
	if abs(dx) < reach and abs(dy) < reach then return true
	if abs(dx) >= reach + T or abs(dy) >= reach + T then return false
	// would a small step toward them run into them?
	sx = sign(round(dx)) * 4
	sy = sign(round(dy)) * 4
	for probe in [[sx, 0], [0, sy], [sx, sy]]
		if probe[0] == 0 and probe[1] == 0 then continue
		if refEquals(self.blockerAt(self.x + probe[0], self.y + probe[1]), p) then return true
	end for
	return false
end function

Actor.touches = function(other, slop=0)
	d = self.radius + other.radius + slop
	ddx = other.x - self.x
	ddy = other.y - self.y
	return ddx*ddx + ddy*ddy < d*d
end function

//======================================================================
// Heroes and Players
//======================================================================
// Stats follow the arcade Gauntlet's relative strengths:
//   Warrior:  best shots and melee, weak magic, some armor, slowest
//   Valkyrie: best armor, good melee, fair shots and magic
//   Wizard:   best magic, no armor, weak melee
//   Elf:      fastest (and fastest shots), weak shots and melee, good magic
// shotDamage/melee are in monster hit points; magic is potion strength.
heroes = []
heroes.push {"name":"Warrior", "sprite":"warrior", "color":[205, 40, 45, 255],
  "speed":95, "armor":0.2, "shotDamage":3, "shotSpeed":260, "melee":3, "magic":1}
heroes.push {"name":"Valkyrie", "sprite":"valkyrie", "color":[60, 110, 230, 255],
  "speed":110, "armor":0.3, "shotDamage":2, "shotSpeed":280, "melee":2, "magic":2}
heroes.push {"name":"Wizard", "sprite":"wizard", "color":[235, 200, 40, 255],
  "speed":110, "armor":0.0, "shotDamage":2, "shotSpeed":300, "melee":1, "magic":4}
heroes.push {"name":"Elf", "sprite":"elf", "color":[40, 170, 70, 255],
  "speed":135, "armor":0.1, "shotDamage":1, "shotSpeed":380, "melee":1, "magic":3}

MAX_SHOTS = 2          // shots one player may have in flight at once
FIRE_DELAY = 0.15      // minimum seconds between shots
MELEE_DELAY = 0.3      // seconds between melee hits
EXIT_SPIN_TIME = 1.0   // seconds to spin down into an exit

Player = new Actor
Player.radius = config.BODY_HALF
Player.heroIndex = 0
Player.hero = null
Player.controls = null
Player.score = 0
Player.health = 0
Player.keys = 0
Player.potions = 0
Player.state = "alive"    // "alive", "teleporting", "exiting", "exited", "continue", or "out"
Player.continueTimer = 0
Player.continueDelay = 0  // seconds before the "Continue?" prompt appears
Player.deathSpot = null   // where we died on this level (where we continue, if alone)
Player.fireCooldown = 0
Player.meleeCooldown = 0
Player.attackPose = 0
Player.hurtFlash = 0
Player.walkPhase = 0
Player.dir = 4
Player.shotsOut = 0
Player.warnedLow = false
Player.warnedVeryLow = false
Player.exitTime = 0
Player.exitX = 0
Player.exitY = 0
Player.onPad = false      // standing on the teleporter pad we arrived at (or one that can't fire)
Player.teleTime = 0
Player.teleArrived = false
Player.teleDest = null
Player.stuck = false      // caught in a spiderweb?
Player.chill = 0          // time left to show the icy tint (Jack Frost)
Player.shocked = 0        // time left to show the electric flicker (lit light strands)
Player.zapSound = 0       // time until the shock sound may play again

makePlayer = function(heroIndex, x, y)
	p = (new Player).init(x, y)
	p.heroIndex = heroIndex
	p.hero = heroes[heroIndex]
	p.controls = input.heroControls[heroIndex]
	p.health = config.START_HEALTH
	p.facing = [0, 1]
	return p
end function

Player.update = function(dt)
	if self.state == "continue" then
		self.updateContinue dt
		return
	end if
	if self.state == "exiting" then
		self.updateExiting dt
		return
	end if
	if self.state == "teleporting" then
		self.updateTeleporting dt
		return
	end if
	if self.state != "alive" then return

	self.hurtFlash -= dt
	self.chill -= dt
	self.shocked -= dt
	self.zapSound -= dt
	self.attackPose -= dt
	self.fireCooldown -= dt
	self.meleeCooldown -= dt
	self.health -= config.HEALTH_DECAY * dt
	game.stats.decay += config.HEALTH_DECAY * dt
	self.checkHealthWarnings
	if self.health <= 0 then
		self.die
		return
	end if

	ctl = self.controls
	stick = ctl.stick
	sx = sign(round(stick[0] * 1.4) / 1.4)   // snap to 8 directions
	sy = sign(round(stick[1] * 1.4) / 1.4)
	if sx or sy then
		self.dir = sprites.dirIndex(sx, sy)
		self.facing = sprites.dirVectors[self.dir]
	end if

	if ctl.magicPressed then self.useMagic

	// Caught in a spiderweb: can't move, and "shooting" tears at the web.
	if self.checkWeb then
		if ctl.fireDown and self.fireCooldown <= 0 then self.tearWeb
	// Holding fire: stand still and shoot (the stick only aims).
	else if ctl.fireDown then
		if self.fireCooldown <= 0 and self.shotsOut < MAX_SHOTS then self.shoot
	else if sx or sy then
		dist = self.hero.speed * dt
		dx = self.facing[0] * dist
		dy = self.facing[1] * dist
		// players may not leave the screen
		r = self.radius
		if dx < 0 and self.x + dx < game.camX + r then dx = 0
		if dx > 0 and self.x + dx > game.camX + config.WORLD_VIEW_W - r then dx = 0
		if dy < 0 and self.y + dy < game.camY + r then dy = 0
		if dy > 0 and self.y + dy > game.camY + config.WORLD_VIEW_H - r then dy = 0
		bumped = self.tryMove(dx, dy)
		if bumped isa Enemy then self.melee bumped
		if bumped == "wall" then
			game.level.shimmerBox self.x + dx, self.y + dy, self.body
			gen = self.generatorInWay(dx, dy)
			if gen then
				self.melee gen     // bash generators hand-to-hand, too
			else if dx == 0 or dy == 0 then
				self.cornerAssist dx, dy
			end if
		end if
		self.walkPhase += dt * self.hero.speed / 12
	end if

	self.checkPickups
	self.checkDoors
	self.checkTraps
	self.checkLights dt
	self.checkTag
	if game.level.tileAt(self.x, self.y) == "X" then self.startExit
	self.checkTeleporter
end function

// Teleporter pads: step onto one to vanish in a puff of snow and reappear
// on its destination pad.  You have to step off a pad before it will send
// you anywhere, so you don't bounce straight back from the one you arrive
// on.  With teammates, a pad only works if the whole team would still fit
// on one screen afterward (players can't leave the screen).
Player.checkTeleporter = function
	lv = game.level
	t = lv.tileAt(self.x, self.y)
	if not dungeon.isPad(t) then
		self.onPad = false
		return
	end if
	if self.onPad then return
	dest = lv.padDestination(t)
	if dest == null then return
	x = (dest[0] + 0.5) * T
	y = (dest[1] + 0.5) * T
	if not game.teamFits(self, x, y) then return
	self.releaseCells
	self.state = "teleporting"
	self.teleTime = 0
	self.teleArrived = false
	self.teleDest = [x, y]
	addSnowPuff self.x, self.y - sprites.CHAR_FOOT_OFFSET, false
	audio.playAt "teleport", self.x
end function

Player.updateTeleporting = function(dt)
	self.teleTime += dt
	if self.teleArrived then
		if self.teleTime >= config.TELEPORT_IN_TIME then self.state = "alive"
		return
	end if
	if self.teleTime < config.TELEPORT_OUT_TIME then return
	// arrive on the pad, or next to it if someone's standing there
	// (if there's no room at all yet, wait in transit)
	spot = self.teleDest
	if not game.spotIsFree(spot[0], spot[1]) then
		spot = game.level.openSpotNear(spot[0], spot[1], @game.spotIsFree)
		if not game.spotIsFree(spot[0], spot[1]) then return
	end if
	self.place spot[0], spot[1]
	self.teleArrived = true
	self.teleTime = 0
	self.onPad = true
	addSnowPuff self.x, self.y - sprites.CHAR_FOOT_OFFSET, true
	audio.playAt "teleportIn", self.x
end function

// Step onto an exit: spin down into it, then wait (safely out of the level)
// for the rest of the team.
Player.startExit = function
	self.releaseCells
	self.state = "exiting"
	self.exitTime = 0
	self.exitX = (floor(self.x / T) + 0.5) * T
	self.exitY = (floor(self.y / T) + 0.5) * T
	audio.playAt "exit", self.x
	// The first one down an exit picks where the team goes: exits that lead
	// anywhere else vanish (in a puff of snow).
	lv = game.level
	if lv.exitLock == null then
		col = floor(self.x / T)
		row = floor(self.y / T)
		nextLevel = game.levelNum + 1
		for spot in lv.lockExits(lv.exitDest(col, row, nextLevel), nextLevel)
			addSnowPuff (spot[0] + 0.5) * T, (spot[1] + 0.5) * T, false
		end for
	end if
end function

Player.updateExiting = function(dt)
	self.exitTime += dt
	slide = min(1, dt * 8)   // drift to the center of the exit tile
	self.x += (self.exitX - self.x) * slide
	self.y += (self.exitY - self.y) * slide
	if self.exitTime >= EXIT_SPIN_TIME then self.state = "exited"
end function

// Moving straight into a wall corner, but nearly lined up with an opening?
// Nudge sideways to line up, so players don't snag on corners.
CORNER_ASSIST = 12     // how far off (in world units) we'll still nudge
Player.cornerAssist = function(dx, dy)
	step = abs(dx) + abs(dy)
	if dx != 0 then
		for row in range(floor((self.y - CORNER_ASSIST) / T), floor((self.y + CORNER_ASSIST) / T))
			cy = (row + 0.5) * T
			if abs(cy - self.y) > CORNER_ASSIST or cy == self.y then continue
			if self.blockerAt(self.x + dx, cy) == null then
				self.tryMove 0, sign(cy - self.y) * min(step, abs(cy - self.y))
				return
			end if
		end for
	else
		for col in range(floor((self.x - CORNER_ASSIST) / T), floor((self.x + CORNER_ASSIST) / T))
			cx = (col + 0.5) * T
			if abs(cx - self.x) > CORNER_ASSIST or cx == self.x then continue
			if self.blockerAt(cx, self.y + dy) == null then
				self.tryMove sign(cx - self.x) * min(step, abs(cx - self.x)), 0
				return
			end if
		end for
	end if
end function

// Is there a spiderweb in the cell we're standing in (by our center)?
// Notices when we've just been caught.  Returns true if we're stuck.
Player.checkWeb = function
	col = floor(self.x / T)
	row = floor(self.y / T)
	caught = game.level.hasWeb(col, row)
	if caught and not self.stuck then
		addFloatText self.x, self.y - 24, "STUCK!", [230, 230, 255, 255]
		audio.playAt "stuck", self.x
	end if
	self.stuck = caught
	return caught
end function

// A stuck player's shot: instead of firing, do the shot's damage to the web.
Player.tearWeb = function
	self.fireCooldown = config.WEB_TEAR_DELAY
	self.attackPose = 0.15
	col = floor(self.x / T)
	row = floor(self.y / T)
	if game.level.hitWeb(col, row, self.hero.shotDamage) then
		self.stuck = false
		addPoof (col + 0.5) * T, (row + 0.5) * T
		audio.playAt "webBreak", self.x
	else
		audio.playAt "webHit", self.x, 0.6
	end if
end function

// "It" (from Gauntlet II): while one hero is It, every monster goes after
// them and ignores everyone else.  A hero becomes It by touching a lump of
// coal (see Coal), and passes It on by touching a teammate.  The one who
// just passed it can't be tagged straight back: they have to get clear of
// the new It first.  And a new It can't pass it on at all for the first
// config.IT_HOLD_TIME seconds.  (game.itPlayer, game.itFrom, game.itSince;
// see main.ms.)
Player.isIt = function
	return refEquals(game.itPlayer, self)
end function

TAG_GAP = 10   // heroes this close (between boxes) count as touching; heroes
               // centered on neighboring tiles are 8 apart, and can't get closer
Player.checkTag = function
	if not self.isIt then return
	for q in game.players
		if refEquals(q, self) or q.state != "alive" then continue
		touching = self.against(q, TAG_GAP)
		if refEquals(q, game.itFrom) then
			if not touching then game.itFrom = null
			continue
		end if
		if touching and game.levelTime - game.itSince >= config.IT_HOLD_TIME then
			game.makeIt q, self
			return
		end if
	end for
end function

Player.checkHealthWarnings = function
	if self.health > config.LOW_HEALTH then
		self.warnedLow = false
		self.warnedVeryLow = false
	else if self.health > config.VERY_LOW_HEALTH then
		if not self.warnedLow then audio.say "needsFood", self.hero.name
		self.warnedLow = true
	else
		if not self.warnedVeryLow then audio.say "aboutToDie", self.hero.name
		self.warnedVeryLow = true
	end if
end function

Player.shoot = function
	s = (new Shot).init(self.x + self.facing[0] * 8, self.y + self.facing[1] * 8)
	s.vx = self.facing[0] * self.hero.shotSpeed
	s.vy = self.facing[1] * self.hero.shotSpeed
	s.damage = self.hero.shotDamage
	s.row = self.heroIndex
	s.owner = self
	game.shots.push s
	self.shotsOut += 1
	self.fireCooldown = FIRE_DELAY
	self.attackPose = 0.15
	audio.playAt "shoot", self.x, 0.5
end function

// Find a generator whose tile we'd run into by moving (dx, dy), or null.
Player.generatorInWay = function(dx, dy)
	T = config.TILE
	h = self.body
	x = self.x + dx
	y = self.y + dy
	for row in range(floor((y - h) / T), floor((y + h - 0.001) / T))
		for col in range(floor((x - h) / T), floor((x + h - 0.001) / T))
			if game.level.tile(col, row) == "G" then return game.generatorAt(col, row)
		end for
	end for
	return null
end function

// Hand-to-hand attack on an enemy or a generator.
Player.melee = function(enemy)
	if self.meleeCooldown > 0 then return
	self.meleeCooldown = MELEE_DELAY
	self.attackPose = 0.15
	enemy.hit self.hero.melee, self
end function

Player.useMagic = function
	if self.potions < 1 then return
	self.potions -= 1
	magicBlast self.hero.magic, self
end function

Player.checkPickups = function
	for item in game.items
		if not item.dead and self.touches(item) then item.pickUp self
	end for
end function

Player.checkDoors = function
	if self.keys < 1 then return
	door = game.level.doorNear(self.x, self.y, self.radius)
	if door == null then return
	game.level.openDoor door[0], door[1]
	self.keys -= 1
	audio.playAt "door", self.x
end function

// Stepping (by our center) onto a trap plate springs the trap: its walls
// vanish in a puff of dust.  Only players spring traps.
Player.checkTraps = function
	lv = game.level
	plate = lv.trapAt(floor(self.x / T), floor(self.y / T))
	if plate == null then return
	audio.playAt "trap", self.x
	for w in lv.springTrap(plate)
		addPoof (w[0] + 0.5) * T, (w[1] + 0.5) * T
	end for
end function

// Standing (by our center) on a lit strand of Christmas lights shocks us.
Player.checkLights = function(dt)
	lv = game.level
	if not lv.hasLights(floor(self.x / T), floor(self.y / T)) then return
	if dungeon.lightsState(game.levelTime) != "on" then return
	self.health -= config.LIGHTS_DAMAGE * dt   // armor doesn't help
	game.stats.damage += config.LIGHTS_DAMAGE * dt
	self.shocked = 0.1
	if self.zapSound <= 0 then
		audio.playAt "zap", self.x, 0.6
		self.zapSound = 0.3
	end if
end function

// A monster's hit (or shot, or blast).  This is where the difficulty
// settings come in: see game.damageScale.
Player.takeDamage = function(amount)
	if self.state != "alive" then return
	amount *= game.damageScale * (1 - self.hero.armor)
	self.health -= amount
	game.stats.damage += amount
	if self.hurtFlash <= 0 then audio.playAt "playerHurt", self.x, 0.6
	self.hurtFlash = 0.12
end function

// Lose health to Jack Frost: armor doesn't help.
Player.drain = function(amount)
	if self.state != "alive" then return
	self.health -= amount
	game.stats.damage += amount
	self.chill = 0.15
end function

Player.die = function
	self.releaseCells
	if self.isIt then game.clearIt
	self.health = 0
	game.stats.deaths += 1
	self.deathSpot = [self.x, self.y]
	addPoof self.x, self.y
	audio.playAt "playerDie", self.x
	if game.lives > 0 then
		self.state = "continue"
		self.continueDelay = config.CONTINUE_DELAY
		self.continueTimer = config.CONTINUE_TIME
	else
		game.playerOut self
	end if
end function

// After CONTINUE_DELAY seconds (when buttons do nothing), ask "Continue?"
// for CONTINUE_TIME seconds.
Player.updateContinue = function(dt)
	if self.continueDelay > 0 then
		self.continueDelay -= dt
		if self.continueDelay <= 0 and game.lives > 0 then audio.say "continue", self.hero.name
		if game.lives > 0 then return
	end if
	self.continueTimer -= dt
	if game.lives > 0 and self.controls.firePressed then
		game.lives -= 1
		self.health = config.START_HEALTH
		self.state = "alive"
		self.keys = 0
		self.warnedLow = false
		self.warnedVeryLow = false
		game.placeNearTeam self, self.deathSpot
		audio.play "continue"
	else if self.controls.magicPressed or self.continueTimer <= 0 or game.lives <= 0 then
		game.playerOut self
	end if
end function

Player.draw = function
	if self.state == "exiting" then
		f = min(1, self.exitTime / EXIT_SPIN_TIME)
		sprites.drawRotated self.hero.sprite, 0, self.dir, self.x, self.y - sprites.CHAR_FOOT_OFFSET * (1 - f),
		  1 - f, f * 720
		return
	end if
	if self.state == "teleporting" then
		if self.teleArrived then
			f = min(1, self.teleTime / config.TELEPORT_IN_TIME)
		else
			f = max(0, 1 - self.teleTime / config.TELEPORT_OUT_TIME)
		end if
		if f <= 0 then return
		sprites.drawScaled self.hero.sprite, 0, self.dir, self.x, self.y - sprites.CHAR_FOOT_OFFSET,
		  0.5 + f * 0.5, [200 + 55 * f, 230 + 25 * f, 255, 255 * f]
		return
	end if
	if self.state != "alive" then return
	if self.attackPose > 0 then
		col = sprites.HERO_ATTACK_COL
	else
		col = floor(self.walkPhase) % sprites.HERO_WALK_FRAMES
	end if
	tint = null
	if self.hurtFlash > 0 then tint = [255, 160, 160, 255]
	if self.chill > 0 then tint = [140, 200, 255, 255]
	t = raylib.GetTime
	if self.shocked > 0 then
		if floor(t * 30) % 2 then tint = [255, 255, 170, 255] else tint = [150, 190, 255, 255]
	end if
	sprites.draw self.hero.sprite, col, self.dir, self.x, self.y - sprites.CHAR_FOOT_OFFSET, tint
	if self.shocked > 0 then drawSparks self.x, self.y - sprites.CHAR_FOOT_OFFSET, t
	if self.isIt then drawItMarker self.x, self.y - sprites.CHAR_FOOT_OFFSET - 27 + sin(t * 6) * 1.5
end function

// "IT" with a little triangle pointing down, as in Gauntlet II, over the
// head of the hero who's It; (x, y) is the triangle's tip.
IT_COLOR = [255, 235, 90, 255]
IT_SHADOW = [0, 0, 0, 200]
drawItMarker = function(x, y)
	x = round(x)
	y = round(y)
	for pass in [1, 0]
		c = IT_COLOR
		if pass then c = IT_SHADOW
		raylib.DrawTriangle [x - 4 + pass, y - 5 + pass], [x + pass, y + pass], [x + 4 + pass, y - 5 + pass], c
		fonts.drawCentered fonts.text, "IT", x + pass, y - 16 + pass, 10, c
	end for
end function

// Little jagged electric arcs flickering around a shocked hero at (x, y).
drawSparks = function(x, y, t)
	f = floor(t * 24)
	for i in range(0, 2)
		a = (f * 2.3 + i * 2.1) % (2 * pi)
		r0 = 7
		px = x + cos(a) * r0
		py = y + sin(a) * r0
		for j in range(1, 3)
			r = r0 + j * 4
			jit = sin(f * 7.1 + i * 3 + j * 5.3) * 0.5
			qx = x + cos(a + jit) * r
			qy = y + sin(a + jit) * r
			raylib.DrawLineEx [px, py], [qx, qy], 1, [220, 240, 255, 230]
			px = qx
			py = qy
		end for
	end for
end function

//======================================================================
// Enemies.  An enemy's level (1-3) is its remaining hit points divided by
// hpPerLevel, rounded up: wounding a monster drops its level, as in Gauntlet.
//======================================================================
Enemy = new Actor
Enemy.sprite = "bug"
Enemy.hp = 1
Enemy.hpPerLevel = 1
Enemy.speed = 60
Enemy.damage = 3          // per hit, at level 1
Enemy.attackRate = 0.5
Enemy.attackTimer = 0
Enemy.points = 10         // per level
Enemy.armor = 0           // subtracted from each hit (minimum 0.5 damage)
Enemy.animRate = 8
Enemy.phase = 0
Enemy.dir = 4             // direction the sprite faces
Enemy.turnTimer = 0
Enemy.TURN_DELAY = 0.15   // a new facing must hold this long before we turn
Enemy.webBlocks = true

// Turn to face direction `d`, but only once it has been the desired facing
// for TURN_DELAY seconds, so a monster that's stuck (alternating between
// tiny sidesteps and being blocked) doesn't flicker between two poses.
Enemy.faceToward = function(d, dt)
	if d == self.dir then
		self.turnTimer = 0
		return
	end if
	self.turnTimer += dt
	if self.turnTimer >= self.TURN_DELAY then
		self.dir = d
		self.turnTimer = 0
	end if
end function

Enemy.setLevel = function(level)
	self.hp = level * self.hpPerLevel
	return self
end function

Enemy.level = function
	return raylib.Clamp(ceil(self.hp / self.hpPerLevel), 1, 3)
end function

Enemy.update = function(dt)
	self.phase += dt
	target = game.nearestPlayer(self.x, self.y)
	if target == null then return
	dx = target.x - self.x
	dy = target.y - self.y
	self.attackTimer -= dt
	// Head straight for the nearest player, in one of 8 directions.
	// (No pathfinding: getting stuck behind walls is part of the game.)
	angle = atan(dy, dx) / (pi / 4) + 2     // compass direction, 0-8 (fractional)
	want = (round(angle) + 8) % 8
	if self.against(target) then
		self.faceToward want, dt
		if self.attackTimer <= 0 then
			self.attack target
			self.attackTimer = self.attackRate
		end if
		return
	end if
	// which neighboring direction is closer to the true angle?
	side = 1
	if angle - round(angle) < 0 then side = -1
	moved = self.move(want, side, dt)
	// face the way we moved; if stuck, face (as near as we can) the player
	if moved == null then moved = want
	self.faceToward moved, dt
end function

// Step in compass direction `dir`; if that's blocked, try the two
// neighboring directions (the one on `side` first), so crowds spread out
// around obstacles instead of queuing up in lines.  A blocked diagonal
// slides along whichever axis is free (as in Gauntlet), which is what lets
// a monster blocked to the west sidestep north or south.
// Returns the direction we moved, or null if we're stuck.
Enemy.move = function(dir, side, dt)
	step = self.speed * dt
	for d in [dir, (dir + side + 8) % 8, (dir - side + 8) % 8]
		v = sprites.dirVectors[d]
		dx = v[0] * step
		dy = v[1] * step
		if self.blockerAt(self.x + dx, self.y + dy) == null then
			self.place self.x + dx, self.y + dy
		else if dx != 0 and dy != 0 and self.blockerAt(self.x + dx, self.y) == null then
			self.place self.x + dx, self.y
		else if dx != 0 and dy != 0 and self.blockerAt(self.x, self.y + dy) == null then
			self.place self.x, self.y + dy
		else
			continue
		end if
		return d
	end for
	return null
end function

Enemy.attack = function(player)
	player.takeDamage self.damage * (1 + (self.level - 1) * 0.5)
end function

// Points for a hit that takes a monster or generator from level `before`
// down to its current level (0 if it died): `points` per level removed, so
// it's worth the same however it's whittled down.
awardLevelPoints = function(target, before, attacker)
	after = 0
	if not target.dead then after = target.level
	if not attacker or before <= after then return 0
	pts = target.points * (before - after)
	attacker.score += pts
	return pts
end function

Enemy.hit = function(damage, attacker)
	damage = max(damage - self.armor, 0.5)
	before = self.level
	self.hp -= damage
	if self.hp > 0 then
		awardLevelPoints self, before, attacker
		audio.playAt "hitEnemy", self.x, 0.4
		return
	end if
	self.dead = true
	self.releaseCells
	awardLevelPoints self, before, attacker
	addPoof self.x, self.y
	audio.playAt "enemyDie", self.x, 0.5
end function

// Magic: knock `levels` levels off (see magicBlast).
Enemy.magicHit = function(levels, user)
	knockLevels self, levels, user
end function

Enemy.draw = function
	col = (self.level - 1) * sprites.ENEMY_WALK_FRAMES + floor(self.phase * self.animRate) % sprites.ENEMY_WALK_FRAMES
	sprites.draw self.sprite, col, self.dir, self.x, self.y - sprites.CHAR_FOOT_OFFSET
end function

//----------------------------------------------------------------------
Bug = new Enemy
Bug.sprite = "bug"
Bug.speed = 45
Bug.damage = 3
Bug.points = 10
Bug.animRate = 12

Gremlin = new Enemy
Gremlin.sprite = "gremlin"
Gremlin.speed = 115
Gremlin.damage = 3
Gremlin.points = 10
Gremlin.wander = 0
Gremlin.update = function(dt)
	// gremlins dart around unpredictably on the way to their victim
	self.wander -= dt
	if self.wander < 0 then
		self.wander = 0.3 + rnd * 0.5
		self.wobble = floor(rnd * 3) - 1   // veer -1, 0, or +1 compass points
	end if
	super.update dt
end function
Gremlin.wobble = 0
Gremlin.move = function(dir, side, dt)
	return super.move((dir + self.wobble + 8) % 8, side, dt)
end function

Gingerbread = new Enemy
Gingerbread.sprite = "gingerbread"
Gingerbread.speed = 105
Gingerbread.damage = 4
Gingerbread.points = 20
Gingerbread.animRate = 12

Grinch = new Enemy
Grinch.sprite = "grinch"
Grinch.hpPerLevel = 2
Grinch.speed = 60
Grinch.damage = 8
Grinch.attackRate = 0.7
Grinch.points = 30

Nutcracker = new Enemy
Nutcracker.sprite = "nutcracker"
Nutcracker.hpPerLevel = 3
Nutcracker.armor = 1
Nutcracker.speed = 40
Nutcracker.damage = 6
Nutcracker.attackRate = 0.8
Nutcracker.points = 40
Nutcracker.animRate = 5

//----------------------------------------------------------------------
// Monsters that attack from a distance.

// Toy Soldier: a straight shooter (like Gauntlet's demons).  It marches
// toward the nearest player like any monster, but whenever it's lined up
// with one (along one of the 8 directions) and its musket is loaded, it
// stops, aims, and fires a musket ball.  Walls stop musket balls, so
// stepping out of line or behind a wall is the defense.  It also fights
// hand-to-hand when adjacent.
ToySoldier = new Enemy
ToySoldier.sprite = "toysoldier"
ToySoldier.speed = 75
ToySoldier.damage = 4
ToySoldier.attackRate = 0.7
ToySoldier.points = 30
ToySoldier.animRate = 6
ToySoldier.shotDamage = 8        // per musket ball, at level 1
ToySoldier.shotSpeed = 240
ToySoldier.reloadTime = 0.8      // seconds between shots (randomized a bit)
ToySoldier.aimTime = 0.12        // stands still this long before firing
ToySoldier.range = 600           // won't shoot at players farther than this (about a screen)
ToySoldier.lineTolerance = 8     // how close to a line counts as lined up
ToySoldier.reload = 1
ToySoldier.aiming = 0
ToySoldier.aimDir = 4

ToySoldier.update = function(dt)
	self.reload -= dt
	if self.aiming > 0 then
		// standing still, taking aim
		self.phase += dt
		self.attackTimer -= dt
		self.aiming -= dt
		if self.aiming <= 0 then self.fire
		return
	end if
	target = game.nearestPlayer(self.x, self.y)
	if target and self.reload <= 0 and game.inView(self.x, self.y, 0) then
		dx = target.x - self.x
		dy = target.y - self.y
		dist = sqrt(dx * dx + dy * dy)
		tol = self.lineTolerance
		lined = abs(dx) < tol or abs(dy) < tol or abs(abs(dx) - abs(dy)) < tol
		if lined and dist < self.range and not self.against(target, 12) then
			self.aimDir = sprites.dirIndex(dx, dy)
			self.dir = self.aimDir
			self.aiming = self.aimTime
			return
		end if
	end if
	super.update dt
end function

ToySoldier.fire = function
	self.reload = self.reloadTime * (0.8 + rnd * 0.4)
	v = sprites.dirVectors[self.aimDir]
	b = (new MusketBall).init(self.x + v[0] * 10, self.y + v[1] * 10 - 6)
	b.vx = v[0] * self.shotSpeed
	b.vy = v[1] * self.shotSpeed
	b.damage = self.shotDamage * (1 + (self.level - 1) * 0.5)
	game.shots.push b
	audio.playAt "musket", self.x, 0.6
end function

// Snow Goon: a lobber (like Gauntlet's lobbers).  It keeps its distance:
// it closes in until a player is within throwing range, backs away from
// anyone who gets too close, and lobs snowballs in an arc that sails over
// walls and lands where the player was standing when it threw.
SnowGoon = new Enemy
SnowGoon.sprite = "snowgoon"
SnowGoon.speed = 60
SnowGoon.damage = 3
SnowGoon.points = 20
SnowGoon.animRate = 6
SnowGoon.shotDamage = 8          // per snowball, at level 1
SnowGoon.throwTime = 2.0         // seconds between throws (randomized a bit)
SnowGoon.throwRange = 260        // throws at players this close or closer...
SnowGoon.keepAway = 100          // ...but retreats from those closer than this
SnowGoon.reload = 1

SnowGoon.update = function(dt)
	self.phase += dt
	self.attackTimer -= dt
	self.reload -= dt
	target = game.nearestPlayer(self.x, self.y)
	if target == null then return
	dx = target.x - self.x
	dy = target.y - self.y
	dist = sqrt(dx * dx + dy * dy)
	angle = atan(dy, dx) / (pi / 4) + 2     // compass direction, 0-8 (fractional)
	toward = (round(angle) + 8) % 8
	side = 1
	if angle - round(angle) < 0 then side = -1
	// cornered?  then fight
	if self.against(target) then
		self.faceToward toward, dt
		if self.attackTimer <= 0 then
			self.attack target
			self.attackTimer = self.attackRate
		end if
		return
	end if
	if dist <= self.throwRange and self.reload <= 0 and game.inView(self.x, self.y, 0) then
		self.throwAt target
	end if
	if dist < self.keepAway then
		moved = self.move((toward + 4) % 8, side, dt)    // back off
		if moved == null then moved = toward              // (stuck: face them)
		self.faceToward moved, dt
	else if dist > self.throwRange * 0.8 then
		moved = self.move(toward, side, dt)
		if moved == null then moved = toward
		self.faceToward moved, dt
	else
		self.faceToward toward, dt                        // hold position
	end if
end function

SnowGoon.throwAt = function(target)
	self.reload = self.throwTime * (0.8 + rnd * 0.4)
	s = (new Snowball).init(self.x, self.y - 10)
	s.fromX = s.x
	s.fromY = s.y
	s.toX = target.x
	s.toY = target.y
	dist = sqrt((s.toX - s.x) ^ 2 + (s.toY - s.y) ^ 2)
	s.flightTime = 0.5 + dist / 400
	s.peak = 20 + dist / 6
	s.damage = self.shotDamage * (1 + (self.level - 1) * 0.5)
	game.shots.push s
	audio.playAt "throw", self.x, 0.5
end function

// Christmas Spider: a quick swarmer that, every few seconds, spins a web on
// the tile it's standing on (if that's bare floor with no web yet).  Spiders
// walk through webs; other monsters can't get past them; a player who steps
// into one is stuck until they tear it apart (see Player.tearWeb).
Spider = new Enemy
Spider.sprite = "spider"
Spider.speed = 85
Spider.damage = 4
Spider.points = 20
Spider.animRate = 14
Spider.webBlocks = false
Spider.webTime = 6       // seconds between webs (randomized a bit)
Spider.webTimer = 3

Spider.update = function(dt)
	self.webTimer -= dt
	if self.webTimer <= 0 then
		self.webTimer = self.webTime * (0.6 + rnd * 0.8)
		self.spinWeb
	end if
	super.update dt
end function

Spider.spinWeb = function
	lv = game.level
	if lv.webs.len >= config.MAX_WEBS then return
	col = floor(self.x / T)
	row = floor(self.y / T)
	if lv.tile(col, row) != "." or lv.hasWeb(col, row) then return
	// (the cell is ours: nobody else can be standing in it)
	who = game.occupant(col, row)
	if who != null and who.id != self.id then return
	lv.addWeb col, row
end function

// Mutant Snow Goon: a tough, fast swarmer (two heads, three arms).  Now and
// then (config.MUTANT_PILE_CHANCE), one that dies leaves a new mutant snow
// pile behind on the spot, so a horde left to fester keeps growing.
MutantSnowGoon = new Enemy
MutantSnowGoon.sprite = "mutantgoon"
MutantSnowGoon.hpPerLevel = 2
MutantSnowGoon.speed = 100
MutantSnowGoon.damage = 5
MutantSnowGoon.points = 30
MutantSnowGoon.animRate = 10

MutantSnowGoon.hit = function(damage, attacker)
	super.hit damage, attacker
	if self.dead and rnd < config.MUTANT_PILE_CHANCE then sproutPile self.x, self.y
end function

// Make a new mutant snow pile (level 1) on the tile at (x, y), if it's bare
// floor that nobody is standing on.  Returns the new generator, or null.
sproutPile = function(x, y)
	col = floor(x / T)
	row = floor(y / T)
	lv = game.level
	if lv.tile(col, row) != "." or game.occupant(col, row) != null then return null
	g = (new MutantSnowPile).init((col + 0.5) * T, (row + 0.5) * T)
	g.setLevel 1
	g.col = col
	g.rowInMap = row
	g.timer = g.interval
	lv.setTile col, row, "G"
	game.generators.push g
	addSnowPuff g.x, g.y, true
	audio.playAt "mutate", g.x
	return g
end function

// Exploding Snow Goon: very fat, in an orange safety vest.  It waddles
// toward the nearest player, and once it's close it lights its fuse, swells
// up, and explodes, hurting every player and monster nearby.  It explodes
// when killed, too, so shoot it from a distance (a blast can take out the
// monsters around it, and set off other exploding goons).
ExplodingSnowGoon = new Enemy
ExplodingSnowGoon.sprite = "boomgoon"
ExplodingSnowGoon.speed = 65
ExplodingSnowGoon.damage = 0
ExplodingSnowGoon.points = 20
ExplodingSnowGoon.animRate = 6
ExplodingSnowGoon.triggerGap = 16      // lights its fuse when its box is this close to a player's
ExplodingSnowGoon.fuseTime = 0.6       // seconds from lighting the fuse to the bang
ExplodingSnowGoon.blastRadius = 56     // hurts things whose center is within this of its center
ExplodingSnowGoon.blastDamage = 50     // to players, at level 1 (more at higher levels)
ExplodingSnowGoon.monsterDamage = 3    // to monsters, per level of the exploding goon
ExplodingSnowGoon.fuse = 0
ExplodingSnowGoon.exploded = false

ExplodingSnowGoon.update = function(dt)
	if self.fuse > 0 then
		self.phase += dt
		self.fuse -= dt
		if self.fuse <= 0 then self.explode self.level, null
		return
	end if
	target = game.nearestPlayer(self.x, self.y)
	if target then
		if self.against(target, self.triggerGap) then
			self.fuse = self.fuseTime
			self.dir = sprites.dirIndex(target.x - self.x, target.y - self.y)
			audio.playAt "fuse", self.x, 0.7
			return
		end if
	end if
	super.update dt
end function

ExplodingSnowGoon.hit = function(damage, attacker)
	level = self.level
	super.hit damage, attacker
	if self.dead then self.explode level, attacker
end function

// Blow up, as a monster of the given level.  `attacker` (who killed it, if
// anyone) gets the points for any monsters the blast kills.
ExplodingSnowGoon.explode = function(level, attacker)
	if self.exploded then return
	self.exploded = true
	if not self.dead then
		self.dead = true
		self.releaseCells
	end if
	addBoom self.x, self.y, self.blastRadius
	audio.playAt "explode", self.x
	r = self.blastRadius
	playerDamage = self.blastDamage * (1 + (level - 1) * 0.5)
	for p in game.players
		if p.state != "alive" then continue
		if (p.x - self.x) ^ 2 + (p.y - self.y) ^ 2 < r * r then p.takeDamage playerDamage
	end for
	for e in game.enemies
		if e.dead or e.id == self.id then continue
		if (e.x - self.x) ^ 2 + (e.y - self.y) ^ 2 < r * r then e.hit self.monsterDamage * level, attacker
	end for
end function

ExplodingSnowGoon.draw = function
	if self.fuse <= 0 then
		super.draw
		return
	end if
	// fuse lit: swell up and flash
	f = 1 - self.fuse / self.fuseTime
	col = (self.level - 1) * sprites.ENEMY_WALK_FRAMES
	tint = raylib.WHITE
	if floor(self.fuse * 16) % 2 then tint = [255, 120, 90, 255]
	sprites.drawScaled self.sprite, col, self.dir, self.x, self.y - sprites.CHAR_FOOT_OFFSET, 1 + f * 0.25, tint
end function

// Jack Frost: Gauntlet's Death.  He can't be hurt by shots, fighting, or
// blasts; only magic destroys him, for a big (and varying) score.  He
// drifts toward the nearest player, and while he's touching one he drains
// their health (ignoring armor), until he has taken FROST_DRAIN_TOTAL in
// all; then he melts away into the air.  Run, or use a potion.
JackFrost = new Enemy
JackFrost.sprite = "jackfrost"
JackFrost.speed = 80
JackFrost.damage = 0
JackFrost.points = 0
JackFrost.animRate = 6
JackFrost.drained = 0         // health taken so far
JackFrost.chillSound = 0      // time until the drain sound may play again

JackFrost.level = function
	return 1
end function

JackFrost.victim = null       // the one hero he's draining (or null)

// He drains one hero at a time: once he has a victim, he stays on them
// until they get away (or fall), even if another hero comes closer.
JackFrost.update = function(dt)
	self.chillSound -= dt
	target = self.victim
	if target != null and (target.state != "alive" or not self.against(target)) then target = null
	if target == null then
		target = game.nearestPlayer(self.x, self.y)
		if target and not self.against(target) then target = null
	end if
	self.victim = target
	if target then
		self.phase += dt
		self.faceToward sprites.dirIndex(target.x - self.x, target.y - self.y), dt
		amount = min(config.FROST_DRAIN_RATE * dt, config.FROST_DRAIN_TOTAL - self.drained)
		target.drain amount
		self.drained += amount
		if self.chillSound <= 0 then
			audio.playAt "frostDrain", self.x, 0.6
			self.chillSound = 0.3
		end if
		if self.drained >= config.FROST_DRAIN_TOTAL then self.vanish
		return
	end if
	super.update dt
end function

// Shots, fighting, and blasts just glance off.
JackFrost.hit = function(damage, attacker)
	audio.playAt "frostClink", self.x, 0.5
end function

// Magic (of any power) destroys him.  Points cycle through FROST_POINTS.
JackFrost.magicHit = function(levels, user)
	if self.dead then return
	self.dead = true
	self.victim = null
	self.releaseCells
	pts = config.FROST_POINTS[outer.frostKills % config.FROST_POINTS.len]
	outer.frostKills += 1
	if user then user.score += pts
	addSnowPuff self.x, self.y - sprites.CHAR_FOOT_OFFSET, false
	addFloatText self.x, self.y - 16, str(pts), [180, 230, 255, 255]
	audio.playAt "frostShatter", self.x
end function

// Had his fill: melt away (no points for anyone).
JackFrost.vanish = function
	self.dead = true
	self.victim = null
	self.releaseCells
	addSnowPuff self.x, self.y - sprites.CHAR_FOOT_OFFSET, false
	audio.playAt "frostGone", self.x
end function

JackFrost.draw = function
	col = floor(self.phase * self.animRate) % sprites.ENEMY_WALK_FRAMES
	a = 215 + 40 * sin(self.phase * 5)    // a faint icy shimmer
	sprites.draw self.sprite, col, self.dir, self.x, self.y - sprites.CHAR_FOOT_OFFSET, [255, 255, 255, a]
end function

frostKills = 0    // Jack Frosts destroyed by magic so far (picks the points)

// The freezing beam Jack Frost casts on his victim: a translucent wedge of
// frost that widens and fades away from him, with ice motes drifting down
// it.  Drawn over the characters (see main.ms drawWorld).
FROST_BEAM_WIDTH = 30     // across, at the far end (world units)
FROST_BEAM_BANDS = 8      // steps in the fade
JackFrost.drawBeam = function
	v = self.victim
	if v == null or self.dead then return
	t = raylib.GetTime
	ax = self.x
	ay = self.y - sprites.CHAR_FOOT_OFFSET - 2
	bx = v.x
	by = v.y - sprites.CHAR_FOOT_OFFSET
	dx = bx - ax
	dy = by - ay
	dist = sqrt(dx * dx + dy * dy)
	if dist < 1 then return
	ux = dx / dist
	uy = dy / dist
	ax += ux * 6           // start at his outstretched hand
	ay += uy * 6
	len = dist + 10        // reach a little past the victim's middle
	px = -uy               // across the beam
	py = ux
	flicker = 0.85 + 0.15 * sin(t * 23)
	halfW = FROST_BEAM_WIDTH / 2 * (0.9 + 0.1 * sin(t * 9))
	n = FROST_BEAM_BANDS
	for k in range(0, n - 1)
		f0 = k / n
		f1 = (k + 1) / n
		w0 = 1 + (halfW - 1) * f0
		w1 = 1 + (halfW - 1) * f1
		x0 = ax + ux * len * f0
		y0 = ay + uy * len * f0
		x1 = ax + ux * len * f1
		y1 = ay + uy * len * f1
		a = 170 * (1 - 0.85 * (f0 + f1) / 2) * flicker
		c = [110, 170, 255, a]
		raylib.DrawTriangle [x0 + px * w0, y0 + py * w0], [x1 + px * w1, y1 + py * w1], [x1 - px * w1, y1 - py * w1], c
		raylib.DrawTriangle [x0 + px * w0, y0 + py * w0], [x1 - px * w1, y1 - py * w1], [x0 - px * w0, y0 - py * w0], c
	end for
	// ice motes riding the beam toward the victim
	for i in range(0, 4)
		f = (t * 1.6 + i / 5) % 1
		off = sin(i * 2.3 + t * 3) * halfW * f * 0.7
		raylib.DrawCircle ax + ux * len * f + px * off, ay + uy * len * f + py * off, 1.2, [255, 255, 255, 230 * (1 - f)]
	end for
end function

// Draw every Jack Frost's beam (over the characters).
drawBeams = function
	raylib.BeginBlendMode raylib.BLEND_ADDITIVE    // (so it glows, even on dark floors)
	for e in game.enemies
		if e isa JackFrost and game.inView(e.x, e.y, T) then e.drawBeam
	end for
	raylib.EndBlendMode
end function

//======================================================================
// Generators: destructible spawners that sit on a tile (marked "G" in the
// level's tile map, so it's solid).  Like enemies, their level drops as
// they take damage, and they spawn monsters of their current level.
//======================================================================
Generator = new Actor
Generator.row = 0            // row in the generators sprite sheet
Generator.hp = 3
Generator.hpPerLevel = 3
Generator.spawnKind = Bug
Generator.interval = 3
Generator.timer = 1
Generator.points = 50        // per level
Generator.col = 0
Generator.rowInMap = 0

Generator.setLevel = function(level)
	self.hp = level * self.hpPerLevel
	return self
end function

Generator.level = function
	return raylib.Clamp(ceil(self.hp / self.hpPerLevel), 1, 3)
end function

NEIGHBORS = [[-1, -1], [0, -1], [1, -1], [-1, 0], [1, 0], [-1, 1], [0, 1], [1, 1]]

// How many monsters to spawn each time (most generators: one at a time).
Generator.burstSize = function
	return 1
end function

Generator.update = function(dt)
	self.timer -= dt
	if self.timer > 0 then return
	self.timer = self.interval * (0.6 + rnd * 0.8) / game.spawnScale
	want = self.burstSize
	made = 0
	// try the neighboring tiles, in random order
	NEIGHBORS.shuffle
	for d in NEIGHBORS
		if made >= want or game.enemies.len >= config.MAX_ENEMIES then break
		col = self.col + d[0]
		row = self.rowInMap + d[1]
		if game.level.tile(col, row) != "." then continue
		e = (new self.spawnKind).init((col + 0.5) * T, (row + 0.5) * T).setLevel(self.level)
		if e.blockerAt(e.x, e.y) != null then continue
		e.claimCells
		game.enemies.push e
		made += 1
	end for
	if made then self.spawned made
end function

// Called after spawning `n` monsters (for effects).
Generator.spawned = function(n); end function

Generator.hit = function(damage, attacker)
	before = self.level
	self.hp -= damage
	if self.hp > 0 then
		pts = awardLevelPoints(self, before, attacker)
		if pts then addFloatText self.x, self.y - 10, str(pts), [255, 255, 120, 255]
		audio.playAt "hitGenerator", self.x, 0.5
		return
	end if
	self.dead = true
	game.level.setTile self.col, self.rowInMap, "."
	pts = awardLevelPoints(self, before, attacker)
	addPoof self.x, self.y
	if pts then addFloatText self.x, self.y - 10, str(pts), [255, 255, 120, 255]
	audio.playAt "generatorDie", self.x
end function

Generator.draw = function
	sprites.draw "generators", self.level - 1, self.row, self.x, self.y
end function

TrashPile = new Generator
TrashPile.row = sprites.GENERATOR_NAMES.indexOf("trashPile")
TrashPile.spawnKind = Bug
TrashPile.interval = 2.5

GingerbreadHouse = new Generator
GingerbreadHouse.row = sprites.GENERATOR_NAMES.indexOf("gingerbreadHouse")
GingerbreadHouse.spawnKind = Gingerbread
GingerbreadHouse.interval = 3

GrinchCave = new Generator
GrinchCave.row = sprites.GENERATOR_NAMES.indexOf("grinchCave")
GrinchCave.spawnKind = Grinch
GrinchCave.interval = 4.5
GrinchCave.hpPerLevel = 5
GrinchCave.points = 100

ToyChest = new Generator
ToyChest.row = sprites.GENERATOR_NAMES.indexOf("toyChest")
ToyChest.spawnKind = Nutcracker
ToyChest.interval = 5
ToyChest.hpPerLevel = 5
ToyChest.points = 100

SnowPile = new Generator
SnowPile.row = sprites.GENERATOR_NAMES.indexOf("snowPile")
SnowPile.spawnKind = SnowGoon
SnowPile.interval = 4

ToyFort = new Generator
ToyFort.row = sprites.GENERATOR_NAMES.indexOf("toyFort")
ToyFort.spawnKind = ToySoldier
ToyFort.interval = 4.5
ToyFort.hpPerLevel = 4
ToyFort.points = 80

MutantSnowPile = new Generator
MutantSnowPile.row = sprites.GENERATOR_NAMES.indexOf("mutantSnowPile")
MutantSnowPile.spawnKind = MutantSnowGoon
MutantSnowPile.interval = 4
MutantSnowPile.hpPerLevel = 4
MutantSnowPile.points = 60

SpiderNest = new Generator
SpiderNest.row = sprites.GENERATOR_NAMES.indexOf("spiderNest")
SpiderNest.spawnKind = Spider
SpiderNest.interval = 4

// Tangled Christmas lights: spits out gremlins in bursts of 2 or 3, with a
// crackle of sparks, then rests a while.  Its bulbs blink, and fewer stay
// lit as it takes damage.
TangledLights = new Generator
TangledLights.row = sprites.GENERATOR_NAMES.indexOf("tangledLights")
TangledLights.spawnKind = Gremlin
TangledLights.interval = 5         // seconds between bursts
TangledLights.burstSize = function
	return 2 + floor(rnd * 2)
end function
TangledLights.spawned = function(n)
	addSparkle self.x, self.y
	audio.playAt "spark", self.x, 0.6
end function
TangledLights.draw = function
	super.draw
	// light up some bulbs (2 per level), each blinking at its own pace
	t = raylib.GetTime
	bulbs = sprites.LIGHT_BULBS
	for i in range(0, min(self.level * 2, bulbs.len) - 1, 1)
		b = bulbs[i]
		if (t * (1.3 + i * 0.37) + i * 0.6) % 1 < 0.3 then continue
		c = b[2]
		raylib.DrawCircle self.x - 16 + b[0], self.y - 16 + b[1], 2.5, [c[0], c[1], c[2], 90]
		raylib.DrawCircle self.x - 16 + b[0], self.y - 16 + b[1], 1.5, c
	end for
end function

HazardSnowPile = new Generator     // spawns Exploding Snow Goons, slowly
HazardSnowPile.row = sprites.GENERATOR_NAMES.indexOf("hazardSnowPile")
HazardSnowPile.spawnKind = ExplodingSnowGoon
HazardSnowPile.interval = 9
HazardSnowPile.points = 60

//======================================================================
// Shots
//======================================================================
Shot = new Actor
Shot.radius = 5
Shot.vx = 0
Shot.vy = 0
Shot.damage = 1
Shot.row = 0
Shot.owner = null
Shot.age = 0

Shot.update = function(dt)
	self.age += dt
	self.x += self.vx * dt
	self.y += self.vy * dt
	lv = game.level
	col = floor(self.x / T)
	row = floor(self.y / T)
	t = lv.tile(col, row)
	if t == "G" then
		gen = game.generatorAt(col, row)
		if gen then gen.hit self.damage, self.owner
		self.finish
		return
	else if t == "%" then
		lv.shimmer col, row
		breakWall col, row
		self.finish
		return
	else if dungeon.SOLID.hasIndex(t) then
		lv.shimmer col, row
		self.finish
		return
	end if
	// shots vanish when they leave the screen
	if not game.inView(self.x, self.y, 0) then
		self.finish
		return
	end if
	// hit an enemy?  (look up who holds the cells around the shot)
	r = self.radius
	for row in range(floor((self.y - r) / T), floor((self.y + r) / T))
		for col in range(floor((self.x - r) / T), floor((self.x + r) / T))
			other = game.occupant(col, row)
			if other == null or other.dead or not other isa Enemy then continue
			reach = other.body + r
			if abs(other.x - self.x) < reach and abs(other.y - self.y) < reach then
				other.hit self.damage, self.owner
				self.finish
				return
			end if
		end for
	end for
	// shootable items (food and potions)
	for item in game.items
		if item.shootable and not item.dead and self.touches(item) then
			item.shot self.owner
			self.finish
			return
		end if
	end for
end function

Shot.finish = function
	if self.dead then return
	self.dead = true
	if self.owner then self.owner.shotsOut -= 1
end function

Shot.draw = function
	frame = floor(self.age * 20) % sprites.SHOT_FRAMES
	sprites.draw "shots", frame, self.row, self.x, self.y
end function

//----------------------------------------------------------------------
// Monsters' missiles.  They live in game.shots alongside the heroes' shots,
// but only ever hurt players.

// A musket ball flies straight until it hits a player, a wall (of any
// kind, including doors and generators), or the edge of the screen.
MusketBall = new Actor
MusketBall.radius = 4
MusketBall.vx = 0
MusketBall.vy = 0
MusketBall.damage = 10
MusketBall.age = 0
MusketBall.update = function(dt)
	self.age += dt
	self.x += self.vx * dt
	self.y += self.vy * dt
	col = floor(self.x / T)
	row = floor(self.y / T)
	if game.level.isSolid(col, row) then game.level.shimmer col, row
	if game.level.isSolid(col, row) or not game.inView(self.x, self.y, 0) then
		self.dead = true
		return
	end if
	for p in game.players
		if p.state != "alive" then continue
		reach = p.body + self.radius
		if abs(p.x - self.x) < reach and abs(p.y - self.y) < reach then
			p.takeDamage self.damage
			self.dead = true
			return
		end if
	end for
end function
MusketBall.draw = function
	frame = floor(self.age * 20) % sprites.SHOT_FRAMES
	sprites.draw "shots", frame, sprites.ENEMY_SHOT_ROWS.musketBall, self.x, self.y
end function

// A snowball flies in an arc (over walls, monsters, anything) from the
// thrower to a spot on the ground, and splashes everyone near where it lands.
Snowball = new Actor
Snowball.fromX = 0
Snowball.fromY = 0
Snowball.toX = 0
Snowball.toY = 0
Snowball.flightTime = 1
Snowball.peak = 30
Snowball.age = 0
Snowball.damage = 8
Snowball.splash = 18     // hits players whose box is within this of the landing spot
Snowball.height = 0
Snowball.update = function(dt)
	self.age += dt
	u = min(1, self.age / self.flightTime)
	self.x = self.fromX + (self.toX - self.fromX) * u
	self.y = self.fromY + (self.toY - self.fromY) * u
	self.height = 4 * self.peak * u * (1 - u)
	if u < 1 then return
	self.dead = true
	for p in game.players
		if p.state != "alive" then continue
		reach = p.body + self.splash
		if abs(p.x - self.x) < reach and abs(p.y - self.y) < reach then p.takeDamage self.damage
	end for
	addPoof self.x, self.y
	audio.playAt "splat", self.x, 0.6
end function
Snowball.draw = function
	raylib.DrawEllipse self.x, self.y + 2, 5, 2, [0, 0, 0, 90]   // shadow on the ground
	frame = floor(self.age * 12) % sprites.SHOT_FRAMES
	sprites.draw "shots", frame, sprites.ENEMY_SHOT_ROWS.snowball, self.x, self.y - self.height
end function

//======================================================================
// Items
//======================================================================
Item = new Actor
Item.radius = 10
Item.col = 0             // column in the items sprite sheet
Item.shootable = false

Item.pickUp = function(player)
	self.dead = true
end function

Item.shot = function(shooter)
	self.dead = true
	addPoof self.x, self.y
end function

Item.draw = function
	sprites.draw "items", self.col, 0, self.x, self.y
end function

Food = new Item
Food.col = sprites.ITEM_NAMES.indexOf("food")
Food.shootable = true
Food.pickUp = function(player)
	self.dead = true
	player.health += config.FOOD_HEALTH
	game.stats.food += config.FOOD_HEALTH
	addFloatText self.x, self.y - 10, "+" + config.FOOD_HEALTH, [120, 255, 120, 255]
	audio.playAt "food", self.x
end function
Food.shot = function(shooter)
	super.shot shooter
	if not shooter then return
	if rnd < 0.5 then
		audio.say "shotFood", shooter.hero.name
	else
		audio.say "dontShootFood"
	end if
end function

Treasure = new Item
Treasure.col = sprites.ITEM_NAMES.indexOf("treasure")
Treasure.pickUp = function(player)
	self.dead = true
	player.score += config.TREASURE_POINTS
	addFloatText self.x, self.y - 10, str(config.TREASURE_POINTS), [255, 255, 120, 255]
	audio.playAt "treasure", self.x
end function

Key = new Item
Key.col = sprites.ITEM_NAMES.indexOf("key")
Key.pickUp = function(player)
	self.dead = true
	player.keys += 1
	audio.playAt "key", self.x
end function

Potion = new Item
Potion.col = sprites.ITEM_NAMES.indexOf("potion")
Potion.shootable = true
Potion.pickUp = function(player)
	self.dead = true
	player.potions += 1
	audio.playAt "potion", self.x
end function
Potion.shot = function(shooter)
	// a shot potion goes off, but at reduced strength
	super.shot shooter
	if shooter then
		audio.say "shotPotion", shooter.hero.name, config.SHOT_POTION_VOICE_DELAY
		magicBlast max(1, shooter.hero.magic - config.SHOT_POTION_PENALTY), shooter
	end if
end function

// A lump of coal: Gauntlet II's "It".  It drifts slowly and aimlessly
// about the open floor (walls, doors and generators turn it aside, but
// nothing else does: shots pass through it and it ignores monsters).  A
// hero who touches it becomes It, and it vanishes; It passes over anyone
// who already is.
Coal = new Item
Coal.col = sprites.ITEM_NAMES.indexOf("coal")
Coal.body = 10            // half-size of the box that must stay clear of walls
Coal.heading = null       // compass direction (0-7) it's drifting
Coal.turnTimer = 0
Coal.phase = 0

Coal.update = function(dt)
	self.phase += dt
	self.turnTimer -= dt
	if self.heading == null or self.turnTimer <= 0 then self.pickHeading
	v = sprites.dirVectors[self.heading]
	step = config.COAL_SPEED * dt
	x = self.x + v[0] * step
	y = self.y + v[1] * step
	if self.canFloat(x, y) then
		self.x = x
		self.y = y
	else
		self.pickHeading
	end if
end function

// Could its box sit at (x, y) without overlapping anything solid?
Coal.canFloat = function(x, y)
	h = self.body
	lv = game.level
	for row in range(floor((y - h) / T), floor((y + h - 0.001) / T))
		for col in range(floor((x - h) / T), floor((x + h - 0.001) / T))
			if lv.isSolid(col, row) or lv.tile(col, row) == "X" then return false
		end for
	end for
	return true
end function

// Drift off in a new random direction (one that's open, if any is).
Coal.pickHeading = function
	self.turnTimer = config.COAL_TURN_MIN + rnd * (config.COAL_TURN_MAX - config.COAL_TURN_MIN)
	first = floor(rnd * 8)
	for i in range(0, 7)
		d = (first + i) % 8
		v = sprites.dirVectors[d]
		if self.canFloat(self.x + v[0] * 4, self.y + v[1] * 4) then
			self.heading = d
			return
		end if
	end for
	self.heading = first
end function

Coal.pickUp = function(player)
	if player.isIt then return
	self.dead = true
	addPoof self.x, self.y
	game.makeIt player
end function

Coal.draw = function
	y = self.y - 4 + sin(self.phase * 2.5) * 2     // it floats, bobbing gently
	glow = 0.5 + 0.5 * sin(self.phase * 4)
	raylib.DrawEllipse self.x, self.y + 9, 9, 3, [0, 0, 0, 90]   // shadow
	raylib.DrawCircle self.x, y, 14, [255, 90, 20, 25 + 30 * glow]    // a faint ember glow
	raylib.DrawCircle self.x, y, 10, [255, 120, 40, 25 + 30 * glow]
	sprites.draw "items", self.col, 0, self.x, y
end function

//======================================================================
// Mistletoe: a sprig hanging from the ceiling over its tile, drawn over
// everything and swaying a little.  Two heroes who meet face to face in
// the spot under it (the tile below, where it dangles over their heads)
// kiss: a heart floats up over them and the team gets one more life.  Each
// hero may kiss only once per level (game.kissed).  Nothing else touches
// mistletoe: it isn't on the occupancy grid, and shots pass under it.
//======================================================================
Mistletoe = new Actor
Mistletoe.TOP = 4          // its sheet cell hangs from this far below its tile's top
Mistletoe.phase = 0

Mistletoe.init = function(x, y)
	super.init x, y
	self.phase = rnd * 2 * pi
	return self
end function

// The spot under it, where heroes kiss.
Mistletoe.spotX = function; return self.x; end function
Mistletoe.spotY = function; return self.y + T; end function

Mistletoe.canKiss = function(p)
	if p.state != "alive" or game.kissed.hasIndex(p.heroIndex) then return false
	dx = p.x - self.spotX
	dy = p.y - self.spotY
	return dx * dx + dy * dy <= config.KISS_REACH * config.KISS_REACH
end function

// Is p facing q (within KISS_FACING)?
facingToward = function(p, q)
	dx = q.x - p.x
	dy = q.y - p.y
	d = sqrt(dx * dx + dy * dy)
	if d == 0 then return true
	return (p.facing[0] * dx + p.facing[1] * dy) / d >= config.KISS_FACING
end function

Mistletoe.update = function(dt)
	self.phase += dt
	here = []
	for p in game.players
		if self.canKiss(p) then here.push p
	end for
	if here.len < 2 then return
	for i in range(0, here.len - 2)
		p = here[i]
		for q in here[i + 1:]
			if not p.against(q, TAG_GAP) and not q.against(p, TAG_GAP) then continue
			if not facingToward(p, q) or not facingToward(q, p) then continue
			self.kiss p, q
			return
		end for
	end for
end function

Mistletoe.kiss = function(p, q)
	game.kissed[p.heroIndex] = true
	game.kissed[q.heroIndex] = true
	game.lives += 1
	game.stats.kisses += 1
	x = (p.x + q.x) / 2
	// over their heads, and over the mistletoe hanging there
	y = min(min(p.y, q.y) - sprites.CHAR_FOOT_OFFSET - 26, self.y - T / 2 - 2)
	addHeart x, y
	addFloatText x, y - 12, "+1 LIFE", [255, 150, 180, 255]
	audio.playAt "kiss", x
	audio.say "kiss"
end function

Mistletoe.draw = function
	sway = sin(self.phase * 1.3) * 3
	sprites.drawHanging "mistletoe", 0, 0, self.x, self.y - T / 2 + self.TOP, sway
end function

// Its faint shadow on the floor marks the spot (drawn under everyone).
Mistletoe.drawShadow = function
	raylib.DrawEllipse self.spotX, self.spotY + 6, 15, 5, [0, 0, 0, 50]
end function

// A heart, center (x, y) about s across each lobe, in color c.
drawHeart = function(x, y, s, c)
	r = s * 0.55
	raylib.DrawCircle x - s * 0.5, y, r, c
	raylib.DrawCircle x + s * 0.5, y, r, c
	raylib.DrawTriangle [x - s * 1.02, y + s * 0.2], [x, y + s * 1.25], [x + s * 1.02, y + s * 0.2], c
end function

//======================================================================
// Magic: knocks levels off every enemy and generator on screen (see config)
//======================================================================
magicBlast = function(power, user)
	audio.play "magic"
	game.flash = 0.4
	power = raylib.Clamp(round(power), 1, 4)
	monsterLevels = config.MAGIC_MONSTER_LEVELS[power]
	genLevels = config.MAGIC_GENERATOR_LEVELS[power]
	for e in game.enemies
		if e.dead or not game.inView(e.x, e.y, 0) then continue
		addSparkle e.x, e.y
		e.magicHit monsterLevels, user
	end for
	for g in game.generators
		if g.dead or not game.inView(g.x, g.y, 0) then continue
		if genLevels then addSparkle g.x, g.y
		knockLevels g, genLevels, user
	end for
	if power >= config.MAGIC_WEB_POWER then clearWebsInView
end function

// Sweep away every spiderweb on screen (freeing anyone stuck in one).
clearWebsInView = function
	lv = game.level
	for k in lv.webs.indexes
		x = (k % 10000 + 0.5) * T     // (see dungeon.webKey)
		y = (floor(k / 10000) + 0.5) * T
		if not game.inView(x, y, 0) then continue
		lv.webs.remove k
		addSparkle x, y
	end for
end function

// Take n levels off a monster or generator (destroying it if that's all
// it has), ignoring armor.
knockLevels = function(target, n, user)
	if n <= 0 then return
	newLevel = target.level - n
	damage = target.hp
	if newLevel > 0 then damage = target.hp - newLevel * target.hpPerLevel
	if damage <= 0 then return
	if target isa Enemy then damage += target.armor   // magic ignores armor
	target.hit damage, user
end function

//======================================================================
// Effects (purely visual)
//======================================================================
Effect = {}
Effect.age = 0
Effect.life = 0.5
Effect.dead = false
Effect.update = function(dt)
	self.age += dt
	if self.age >= self.life then self.dead = true
end function

SheetEffect = new Effect
SheetEffect.row = 0
SheetEffect.reverse = false   // play the frames backward
SheetEffect.scale = 1
SheetEffect.draw = function
	frame = min(floor(self.age / self.life * sprites.EFFECT_FRAMES), sprites.EFFECT_FRAMES - 1)
	if self.reverse then frame = sprites.EFFECT_FRAMES - 1 - frame
	if self.scale == 1 then
		sprites.draw "effects", frame, self.row, self.x, self.y
	else
		sprites.drawScaled "effects", frame, self.row, self.x, self.y, self.scale
	end if
end function

addPoof = function(x, y)
	e = new SheetEffect
	e.x = x
	e.y = y
	e.row = sprites.EFFECT_ROWS.poof
	e.life = 0.3
	game.effects.push e
end function

// A burst of snow (a teleporter departure), or with `inward`, snow
// gathering together (an arrival).
addSnowPuff = function(x, y, inward)
	e = new SheetEffect
	e.x = x
	e.y = y
	e.row = sprites.EFFECT_ROWS.snow
	e.reverse = inward
	e.scale = 1.75
	if inward then e.life = config.TELEPORT_IN_TIME else e.life = config.TELEPORT_OUT_TIME + 0.1
	game.effects.push e
end function

// An explosion filling a circle of the given radius.
addBoom = function(x, y, radius)
	e = new SheetEffect
	e.x = x
	e.y = y
	e.row = sprites.EFFECT_ROWS.boom
	e.scale = radius * 2 / sprites.CELL
	e.life = 0.4
	game.effects.push e
end function

addSparkle = function(x, y)
	e = new SheetEffect
	e.x = x
	e.y = y
	e.row = sprites.EFFECT_ROWS.magic
	e.life = 0.5
	game.effects.push e
end function

FloatText = new Effect
FloatText.draw = function
	f = self.age / self.life
	c = [self.color[0], self.color[1], self.color[2], 255 * (1 - f * f)]
	fonts.drawCentered fonts.text, self.text, self.x, self.y - f * 24, 10, c
end function

addFloatText = function(x, y, text, color)
	e = new FloatText
	e.x = x
	e.y = y
	e.text = text
	e.color = color
	e.life = 1.2
	game.effects.push e
end function

// A red heart that pops in over two heroes who kissed, then floats up,
// swaying, and fades.
HeartEffect = new Effect
HeartEffect.draw = function
	f = self.age / self.life
	grow = min(1, self.age / 0.25)
	s = 6 * grow * (1 + 0.15 * sin(self.age * 9) * (1 - f))   // a little throb
	x = self.x + sin(self.age * 2.5) * 4
	y = self.y - f * 56
	a = 255
	if f > 0.6 then a = 255 * (1 - f) / 0.4
	drawHeart x, y + 0.6, s + 1.2, [90, 0, 20, a * 0.8]   // dark outline
	drawHeart x, y, s, [230, 30, 60, a]
	raylib.DrawCircle x - s * 0.55, y - s * 0.15, s * 0.2, [255, 200, 210, a * 0.9]   // shine
end function

addHeart = function(x, y)
	e = new HeartEffect
	e.x = x
	e.y = y
	e.life = config.KISS_HEART_TIME
	game.effects.push e
end function

//======================================================================
// Creating things from level spawn points
//======================================================================
kinds = {"Bug":Bug, "Gremlin":Gremlin, "Gingerbread":Gingerbread, "Grinch":Grinch,
  "Nutcracker":Nutcracker, "TrashPile":TrashPile, "GingerbreadHouse":GingerbreadHouse,
  "GrinchCave":GrinchCave, "ToyChest":ToyChest, "SnowGoon":SnowGoon, "ToySoldier":ToySoldier,
  "SnowPile":SnowPile, "ToyFort":ToyFort, "MutantSnowGoon":MutantSnowGoon,
  "ExplodingSnowGoon":ExplodingSnowGoon, "MutantSnowPile":MutantSnowPile,
  "HazardSnowPile":HazardSnowPile, "Spider":Spider, "SpiderNest":SpiderNest,
  "TangledLights":TangledLights, "JackFrost":JackFrost, "Coal":Coal, "Mistletoe":Mistletoe, "Food":Food, "Treasure":Treasure,
  "Key":Key, "Potion":Potion}

// Make the object for a level spawn point, and add it to the right list.
// A shot hit a breakable wall: crack it, and if it falls, release
// whatever was hidden inside.
breakWall = function(col, row)
	lv = game.level
	x = (col + 0.5) * T
	y = (row + 0.5) * T
	if not lv.hitWall(col, row) then
		audio.playAt "hitWall", x, 0.6
		return
	end if
	audio.playAt "wallBreak", x
	addPoof x, y
	k = col + "," + row
	sp = lv.hidden.get(k)
	if sp then
		lv.hidden.remove k
		spawnFor sp
	end if
end function

spawnFor = function(sp)
	kind = kinds.get(sp.kind)
	if kind == null then
		print "Unknown kind in level legend: " + sp.kind
		return
	end if
	obj = (new kind).init(sp.x, sp.y)
	if obj isa Generator then
		obj.setLevel sp.level
		obj.col = sp.col
		obj.rowInMap = sp.row
		obj.timer = rnd * obj.interval
		game.generators.push obj
	else if obj isa Enemy then
		obj.setLevel sp.level
		obj.claimCells
		game.enemies.push obj
	else if obj isa Mistletoe then
		game.mistletoes.push obj
	else
		game.items.push obj
	end if
end function
