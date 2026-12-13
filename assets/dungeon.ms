// dungeon.ms: loading, querying, and drawing a level's tile map.
//
// Level files are plain text, one character per tile.  Fixed characters:
//   #  wall              .  floor (a space is floor too)
//   D  door (a key opens the whole connected door)
//   %  breakable wall: players can shoot it down (config.WALL_HITS shots)
//   X  exit to the next level (one tile is enough: exits aren't used up)
//   @  where the players start (they're placed on free tiles around it)
//   0-9  teleporter pads (see below)
//   ^  trap: a pressure plate that makes every = wall vanish when a player
//      steps on it (more trap groups: see ;trap below)
//   =  trap wall: looks and acts like a wall until its trap is sprung
//   *  a strand of Christmas lights (Gauntlet II's force field): safe to
//      walk across while dark, but it shocks players while lit.  Every
//      strand blinks together (LIGHTS_* in config.ms); monsters don't mind.
//   ?  invisible wall: acts like a wall, but looks like floor.  It
//      shimmers into view for a moment when a player bumps into it or a
//      shot hits it.
//   V  mistletoe (from the legend): it hangs from this tile, and two heroes
//      kiss in the tile below it, so leave room there for two side by side.
// Every other character is looked up in the legend (defaultLegend below,
// plus any ";define" lines in the file) to find what to spawn there.
//
// Lines starting with ";" are metadata:
//   ;name: Santa's Workshop
//   ;music: jngbell1             (a song in assets/bgm, or a track in assets/music)
//   ;music: deck 0.9             (a bgm song can have a tempo: 0.9 = 10% slower)
//   ;theme: workshop             (the look: one of sprites.THEME_NAMES)
//   ;walls: invisible            (every wall on the level, breakable ones and
//                                 trap walls included, is invisible like ?)
//   ;define t = TrashPile 3      (char = kind level)
//   ;define & = Treasure 1 hidden   (a breakable wall with this hidden inside;
//                                   revealed when the wall is shot down)
//   ;trap ! opens ~              (another trap group: a player stepping on any
//                                 ! makes every ~ wall vanish; ^ opens = is
//                                 built in.  A trap works once, and all of its
//                                 plates disappear when it's sprung.)
//   ;exit Y to 5                 (a shortcut: each Y is an exit to level 5.
//                                 It's labeled with the level number.  When
//                                 the first player goes down any exit, every
//                                 exit that leads somewhere else vanishes.)
//
// Teleporter links go above the map too (the ";" is optional):
//   3 -> 7     pad 3 sends you to pad 7 (one way)
//   3 <-> 7    pads 3 and 7 send you to each other
// A pad with no link sends you to the nearest other pad, as in Gauntlet.

T = config.TILE

SOLID = {"#":1, "%":1, "D":1, "G":1}   // G marks a tile occupied by a generator

defaultLegend = {}
defaultLegend.b = ["Bug", 1]
defaultLegend.m = ["Gremlin", 1]
defaultLegend.g = ["Gingerbread", 1]
defaultLegend.r = ["Grinch", 1]
defaultLegend.n = ["Nutcracker", 1]
defaultLegend.s = ["SnowGoon", 1]
defaultLegend.y = ["ToySoldier", 1]
defaultLegend.w = ["Spider", 1]
defaultLegend.u = ["MutantSnowGoon", 1]
defaultLegend.e = ["ExplodingSnowGoon", 1]
defaultLegend.j = ["JackFrost", 1]
defaultLegend.c = ["Coal", 1]      // "It": tags the hero who touches it
defaultLegend.V = ["Mistletoe", 1] // hangs here; heroes kiss in the tile below
defaultLegend.T = ["TrashPile", 1]
defaultLegend.H = ["GingerbreadHouse", 1]
defaultLegend.C = ["GrinchCave", 1]
defaultLegend.N = ["ToyChest", 1]
defaultLegend.S = ["SnowPile", 1]
defaultLegend.B = ["ToyFort", 1]
defaultLegend.W = ["SpiderNest", 1]
defaultLegend.M = ["TangledLights", 1]
defaultLegend.U = ["MutantSnowPile", 1]
defaultLegend.E = ["HazardSnowPile", 1]
defaultLegend.F = ["Food", 1]
defaultLegend["$"] = ["Treasure", 1]
defaultLegend.K = ["Key", 1]
defaultLegend.P = ["Potion", 1]

GENERATOR_KINDS = {"TrashPile":1, "GingerbreadHouse":1, "GrinchCave":1, "ToyChest":1,
  "SnowPile":1, "ToyFort":1, "MutantSnowPile":1, "HazardSnowPile":1, "SpiderNest":1, "TangledLights":1}

Level = {}
Level.name = ""
Level.trapPlates = null  // "col,row" -> trap (its plate character), for unsprung plates
Level.trapWalls = null   // trap (plate character) -> list of [col, row] walls it opens
Level.theme = sprites.DEFAULT_THEME
Level.music = ""      // background music (see audio.playMusic); "" for the default
Level.cols = 0
Level.rows = 0
Level.tiles = null    // list of rows; each row is a list of 1-character strings
Level.starts = null   // list of [x, y] world positions, in player-number order
Level.spawns = null   // list of maps: {kind, level, x, y, col, row}
Level.hidden = null   // "col,row" -> spawn map, for things inside breakable walls
Level.wallHits = null // "col,row" -> shots a breakable wall has taken
Level.wallFlash = null // "col,row" -> time (GetTime) until which it flashes
Level.pads = null     // digit -> [col, row] of that teleporter pad
Level.links = null    // digit -> digit of the pad it sends you to
Level.webs = null     // webKey(col, row) -> damage the spiderweb there can still take
Level.webFlash = null // webKey(col, row) -> time (GetTime) until which it flashes
Level.lights = null   // webKey(col, row) -> 1, for each tile of light strand
Level.invisible = null // webKey(col, row) -> 1, for each ? (invisible) wall
Level.wallsInvisible = false  // ";walls: invisible": every wall is invisible
Level.wallShimmer = null // webKey(col, row) -> time (GetTime) when its shimmer ends
Level.exitDests = null  // webKey(col, row) -> level number, for shortcut exits
Level.exitLock = null   // once a player takes an exit: the level every exit leads to

strip = function(s)
	while s and (s[0] == " " or s[0] == char(9))
		s = s[1:]
	end while
	while s and (s[-1] == " " or s[-1] == char(9))
		s = s[:-1]
	end while
	return s
end function

// Parse ";define c = Kind level" into the legend.
parseDefine = function(line, legend)
	parts = line[7:].split("=")
	if parts.len != 2 then
		print "Bad define line: " + line
		return
	end if
	ch = strip(parts[0])
	words = strip(parts[1]).split(" ")
	hidden = words.len > 1 and words[-1] == "hidden"
	if hidden then words.pop
	lvl = 1
	if words.len > 1 then lvl = words[-1].val
	legend[ch] = [words[0], lvl, hidden]
end function

// If `line` is a teleporter link ("3 -> 7" or "3 <-> 7", with or without
// a leading ";"), add it to `links` and return true.
parseLink = function(line, links)
	s = strip(line)
	if s and s[0] == ";" then s = strip(s[1:])
	twoWay = s.indexOf("<->") != null
	if twoWay then parts = s.split("<->") else parts = s.split("->")
	if parts.len != 2 then return false
	a = strip(parts[0])
	b = strip(parts[1])
	if a.len != 1 or b.len != 1 or a < "0" or a > "9" or b < "0" or b > "9" then return false
	links[a] = b
	if twoWay then links[b] = a
	return true
end function

// Parse ";trap P opens W" into traps (plate character -> wall character).
parseTrap = function(line, traps, path)
	parts = strip(line[5:]).split(" ")
	words = []
	for w in parts
		if w then words.push w
	end for
	if words.len != 3 or words[1] != "opens" or words[0].len != 1 or words[2].len != 1 then
		print "Bad trap line in " + path + ": " + line + " (should be like ;trap ! opens ~)"
		return
	end if
	if "#.DX%@* ".indexOf(words[0]) != null or "#.DX%@* ".indexOf(words[2]) != null or isPad(words[0]) or isPad(words[2]) then
		print "Bad trap line in " + path + ": " + line + " (those characters are taken)"
		return
	end if
	traps[words[0]] = words[2]
end function

// Parse ";exit Y to 5" into exits (character -> level number).
parseExit = function(line, exits, path)
	parts = strip(line[5:]).split(" ")
	words = []
	for w in parts
		if w then words.push w
	end for
	if words.len != 3 or words[1] != "to" or words[0].len != 1 or words[2].val < 1 then
		print "Bad exit line in " + path + ": " + line + " (should be like ;exit Y to 5)"
		return
	end if
	if "#.DX%@*?^= ".indexOf(words[0]) != null or isPad(words[0]) then
		print "Bad exit line in " + path + ": " + line + " (that character is taken)"
		return
	end if
	exits[words[0]] = words[2].val
end function

isPad = function(t)
	return t >= "0" and t <= "9" and t.len == 1
end function

load = function(path)
	lines = file.readLines(path)
	if not lines isa list then return null
	lv = new Level
	lv.tiles = []
	lv.spawns = []
	lv.hidden = {}
	lv.wallHits = {}
	lv.wallFlash = {}
	lv.pads = {}
	lv.links = {}
	lv.webs = {}
	lv.webFlash = {}
	lv.lights = {}
	lv.invisible = {}
	lv.wallShimmer = {}
	lv.trapPlates = {}
	lv.trapWalls = {}
	lv.exitDests = {}
	starts = []
	exits = {}   // shortcut-exit character -> level number
	legend = defaultLegend + {}
	traps = {"^": "="}   // plate character -> trap-wall character
	mapLines = []
	for line in lines
		if line and line[-1] == char(13) then line = line[:-1]
		if not mapLines and parseLink(line, lv.links) then continue
		if line and line[0] == ";" then
			if line.indexOf(";name:") == 0 then lv.name = strip(line[6:])
			if line.indexOf(";music:") == 0 then lv.music = strip(line[7:])
			if line.indexOf(";theme:") == 0 then
				th = strip(line[7:])
				if sprites.THEME_NAMES.indexOf(th) == null then
					print "Unknown theme '" + th + "' in " + path + " (themes: " + sprites.THEME_NAMES.join(", ") + ")"
				else
					lv.theme = th
				end if
			end if
			if line.indexOf(";walls:") == 0 then
				w = strip(line[7:])
				if w == "invisible" then
					lv.wallsInvisible = true
				else if w != "" and w != "visible" then
					print "Unknown ;walls: setting '" + w + "' in " + path + " (use invisible)"
				end if
			end if
			if line.indexOf(";define") == 0 then parseDefine line, legend
			if line.indexOf(";trap") == 0 then parseTrap line, traps, path
			if line.indexOf(";exit") == 0 then parseExit line, exits, path
			continue
		end if
		mapLines.push line
	end for
	while mapLines and strip(mapLines[-1]) == ""
		mapLines.pop
	end while
	trapWallChars = {}   // trap-wall character -> its plate character
	for plate in traps.indexes
		trapWallChars[traps[plate]] = plate
		lv.trapWalls[plate] = []
	end for
	lv.rows = mapLines.len
	for line in mapLines
		if line.len > lv.cols then lv.cols = line.len
	end for
	for row in range(0, lv.rows - 1, 1)
		line = mapLines[row]
		rowTiles = []
		for col in range(0, lv.cols - 1, 1)
			c = "#"
			if col < line.len then c = line[col]
			x = (col + 0.5) * T
			y = (row + 0.5) * T
			if c == "@" then
				starts.push [x, y]
				c = "."
			else if isPad(c) then
				if lv.pads.hasIndex(c) then print "Teleporter " + c + " appears twice in " + path + "; using the first"
				if not lv.pads.hasIndex(c) then lv.pads[c] = [col, row]
			else if c == " " then
				c = "."
			else if exits.hasIndex(c) then
				lv.exitDests[webKey(col, row)] = exits[c]
				c = "X"
			else if c == "*" then
				lv.lights[webKey(col, row)] = 1
				c = "."
			else if c == "?" then
				lv.invisible[webKey(col, row)] = 1
				c = "#"
			else if traps.hasIndex(c) then
				lv.trapPlates[col + "," + row] = c
				c = "."
			else if trapWallChars.hasIndex(c) then
				lv.trapWalls[trapWallChars[c]].push [col, row]
				c = "#"
			else if "#.DX%".indexOf(c) == null then
				def = legend.get(c)
				if def == null then
					print "Unknown map character '" + c + "' at " + col + "," + row + " in " + path + " (built in: # wall, % breakable wall, D door, X exit, @ start, 0-9 teleporters, ^ = traps, * lights, ? invisible wall; anything else needs a ;define line)"
					c = "."
				else
					sp = {"kind":def[0], "level":def[1], "x":x, "y":y, "col":col, "row":row}
					if def.len > 2 and def[2] then
						lv.hidden[col + "," + row] = sp
						c = "%"
					else
						lv.spawns.push sp
						if GENERATOR_KINDS.hasIndex(def[0]) then c = "G" else c = "."
					end if
				end if
			end if
			rowTiles.push c
		end for
		lv.tiles.push rowTiles
	end for
	lv.starts = starts
	if not lv.starts then
		print "No @ start in " + path
		lv.starts.push [1.5 * T, 1.5 * T]
	end if
	for plate in traps.indexes
		hasPlate = lv.trapPlates.values.indexOf(plate) != null
		hasWalls = lv.trapWalls[plate].len > 0
		if hasPlate and not hasWalls then print "Trap " + plate + " has no " + traps[plate] + " walls to open in " + path
		if hasWalls and not hasPlate then print "Trap walls " + traps[plate] + " have no " + plate + " plate to open them in " + path
		if not hasWalls then lv.trapWalls.remove plate
	end for
	for a in lv.links.indexes
		if not lv.pads.hasIndex(a) then print "Teleporter link from " + a + ", but there's no pad " + a + " in " + path
		b = lv.links[a]
		if not lv.pads.hasIndex(b) then print "Teleporter link " + a + " -> " + b + ", but there's no pad " + b + " in " + path
	end for
	return lv
end function

Level.tile = function(col, row)
	if col < 0 or row < 0 or col >= self.cols or row >= self.rows then return "#"
	return self.tiles[row][col]
end function

Level.setTile = function(col, row, c)
	if col < 0 or row < 0 or col >= self.cols or row >= self.rows then return
	self.tiles[row][col] = c
end function

Level.tileAt = function(x, y)
	return self.tile(floor(x / T), floor(y / T))
end function

// The level number the exit at (col, row) leads to (nextLevel, unless it's a
// shortcut, or a player has already taken an exit).
Level.exitDest = function(col, row, nextLevel)
	if self.exitLock != null then return self.exitLock
	return self.exitDests.get(webKey(col, row), nextLevel)
end function

// A player has gone down an exit to level dest: from now on every exit leads
// there, and any exit that went somewhere else is gone.  Returns a list of
// [col, row] for the exits removed.
Level.lockExits = function(dest, nextLevel)
	removed = []
	if self.exitLock != null then return removed
	for row in range(0, self.rows - 1)
		for col in range(0, self.cols - 1)
			if self.tiles[row][col] != "X" then continue
			if self.exitDest(col, row, nextLevel) == dest then continue
			self.tiles[row][col] = "."
			removed.push [col, row]
		end for
	end for
	self.exitLock = dest
	return removed
end function

Level.isSolid = function(col, row)
	return SOLID.hasIndex(self.tile(col, row))
end function

//----------------------------------------------------------------------
// Spiderwebs, left by Christmas Spiders.  A web sits on a floor tile
// without changing it (shots fly right through), but it stops monsters
// other than spiders, and catches any player who steps in.

webKey = function(col, row)
	return row * 10000 + col
end function

Level.hasWeb = function(col, row)
	return self.webs.hasIndex(webKey(col, row))
end function

Level.addWeb = function(col, row)
	self.webs[webKey(col, row)] = config.WEB_HP
end function

// A stuck player tears at the web at (col, row).  Returns true if that
// cleared it away.
Level.hitWeb = function(col, row, damage)
	k = webKey(col, row)
	if not self.webs.hasIndex(k) then return true
	self.webs[k] -= damage
	self.webFlash[k] = raylib.GetTime + 0.12
	if self.webs[k] > 0 then return false
	self.webs.remove k
	return true
end function

//----------------------------------------------------------------------
// Strands of Christmas lights (our force fields).  Like webs, they lie on
// a floor tile without changing it.  All strands blink together: dark for
// LIGHTS_OFF_TIME (flickering for the last LIGHTS_WARN_TIME of that), then
// lit for LIGHTS_ON_TIME.  A level starts with them dark.

Level.hasLights = function(col, row)
	return self.lights.hasIndex(webKey(col, row))
end function

// "off", "warn" (about to light), or "on", at `time` seconds into the level.
lightsState = function(time)
	t = time % (config.LIGHTS_OFF_TIME + config.LIGHTS_ON_TIME)
	if t >= config.LIGHTS_OFF_TIME then return "on"
	if t >= config.LIGHTS_OFF_TIME - config.LIGHTS_WARN_TIME then return "warn"
	return "off"
end function

// Where teleporter pad `digit` sends you: the pad named in its link, or
// else the nearest other pad.  Returns [col, row], or null if nowhere.
Level.padDestination = function(digit)
	b = self.links.get(digit)
	if b != null and self.pads.hasIndex(b) then return self.pads[b]
	from = self.pads[digit]
	best = null
	bestD2 = 0
	for d in self.pads.indexes
		if d == digit then continue
		p = self.pads[d]
		d2 = (p[0] - from[0])^2 + (p[1] - from[1])^2
		if best == null or d2 < bestD2 or (d2 == bestD2 and d < bestDigit) then
			best = p
			bestD2 = d2
			bestDigit = d
		end if
	end for
	return best
end function

Level.pixelWidth = function; return self.cols * T; end function
Level.pixelHeight = function; return self.rows * T; end function

// Find a door tile touching the square of half-size r at (x, y), or null.
Level.doorNear = function(x, y, r)
	c0 = floor((x - r - 2) / T)
	c1 = floor((x + r + 2) / T)
	r0 = floor((y - r - 2) / T)
	r1 = floor((y + r + 2) / T)
	for row in range(r0, r1)
		for col in range(c0, c1)
			if self.tile(col, row) == "D" then return [col, row]
		end for
	end for
	return null
end function

// Open a door: every door tile connected to the given one disappears.
Level.openDoor = function(col, row)
	stack = [[col, row]]
	while stack
		p = stack.pop
		if self.tile(p[0], p[1]) != "D" then continue
		self.setTile p[0], p[1], "."
		stack.push [p[0] + 1, p[1]]
		stack.push [p[0] - 1, p[1]]
		stack.push [p[0], p[1] + 1]
		stack.push [p[0], p[1] - 1]
	end while
end function

// Change every tile of one kind into another (e.g. all doors to floor).
// Returns how many tiles changed.
Level.replaceAll = function(fromTile, toTile)
	count = 0
	for rowTiles in self.tiles
		for col in rowTiles.indexes
			if rowTiles[col] == fromTile then
				rowTiles[col] = toTile
				count += 1
			end if
		end for
	end for
	return count
end function

// The trap (its plate character) whose plate is at (col, row), or null.
Level.trapAt = function(col, row)
	return self.trapPlates.get(col + "," + row)
end function

// Spring a trap: its walls vanish (any still standing), and all of its
// plates go away.  Returns the list of [col, row] walls that vanished.
Level.springTrap = function(plate)
	for k in self.trapPlates.indexes
		if self.trapPlates[k] == plate then self.trapPlates.remove k
	end for
	opened = []
	for w in self.trapWalls.get(plate, [])
		if self.tile(w[0], w[1]) == "#" then
			self.setTile w[0], w[1], "."
			opened.push w
		end if
	end for
	if self.trapWalls.hasIndex(plate) then self.trapWalls.remove plate
	return opened
end function

// A shot hit the breakable wall at (col, row).  Returns true if that
// knocked it down (it's then floor, or a generator tile if one was hidden
// inside; the caller should spawn anything in self.hidden there).
Level.hitWall = function(col, row)
	k = col + "," + row
	self.wallHits[k] = self.wallHits.get(k, 0) + 1
	self.wallFlash[k] = raylib.GetTime + 0.12
	if self.wallHits[k] < config.WALL_HITS then return false
	self.wallHits.remove k
	sp = self.hidden.get(k)
	if sp and GENERATOR_KINDS.hasIndex(sp.kind) then
		self.setTile col, row, "G"
	else
		self.setTile col, row, "."
	end if
	return true
end function

// Find the center of an open floor tile near (x, y), spiraling outward;
// `isFree` is an optional function(x, y) for extra checks (e.g. actors).
Level.openSpotNear = function(x, y, isFree=null)
	col0 = floor(x / T)
	row0 = floor(y / T)
	for radius in range(0, 6)
		for dr in range(-radius, radius)
			for dc in range(-radius, radius)
				if abs(dr) != radius and abs(dc) != radius then continue
				col = col0 + dc
				row = row0 + dr
				if self.tile(col, row) != "." then continue
				px = (col + 0.5) * T
				py = (row + 0.5) * T
				if @isFree == null or isFree(px, py) then return [px, py]
			end for
		end for
	end for
	return [x, y]
end function

//----------------------------------------------------------------------
// Drawing (called inside BeginMode2D, so coordinates are world units)

// Webs are drawn on the floor, under everyone, a little bigger than their
// tile.  A web that's been hit flashes, and frays as it weakens.
Level.drawWebs = function(camX, camY, viewW, viewH)
	if not self.webs then return
	scale = 1.25
	now = raylib.GetTime
	sheet = self.sheet
	for k in self.webs.indexes
		col = k % 10000
		row = floor(k / 10000)
		x = (col + 0.5) * T
		y = (row + 0.5) * T
		if x < camX - T or x > camX + viewW + T or y < camY - T or y > camY + viewH + T then continue
		a = 120 + 135 * self.webs[k] / config.WEB_HP
		tint = [255, 255, 255, a]
		if self.webFlash.get(k, 0) > now then tint = [255, 255, 160, 255]
		sprites.drawScaled sheet, sprites.TILE_COLS.web, 0, x, y, scale, tint
	end for
end function

LIGHT_COLORS = [[255, 40, 40], [40, 230, 60], [60, 120, 255], [255, 200, 30], [240, 70, 230]]
WIRE_COLOR = [40, 105, 45, 255]

// One bulb hanging off the wire at (x, y), on the side (dx, dy) points to.
// `glow` is 0 (dark) to 1 (fully lit).
drawBulb = function(x, y, dx, dy, rgb, glow)
	raylib.DrawLineEx [x, y], [x + dx * 2, y + dy * 2], 1, WIRE_COLOR
	bx = x + dx * 3.5
	by = y + dy * 3.5
	if glow > 0 then
		raylib.DrawCircleV [bx, by], 7, [rgb[0], rgb[1], rgb[2], 60 * glow]
		raylib.DrawCircleV [bx, by], 4, [rgb[0], rgb[1], rgb[2], 110 * glow]
	end if
	k = 0.55 + 0.45 * glow
	raylib.DrawCircleV [bx, by], 2, [rgb[0] * k, rgb[1] * k, rgb[2] * k, 255]
	raylib.DrawCircleV [bx - 0.6, by - 0.6], 0.8, [255, 255, 255, 90 + 130 * glow]
end function

// Light strands are drawn on the floor: a thin wire through each strand
// tile (joining up with its neighbors), with a little bulb every half tile.
Level.drawLights = function(camX, camY, viewW, viewH, levelTime)
	if not self.lights then return
	state = lightsState(levelTime)
	glow = 0
	if state == "on" then
		glow = 1
	else if state == "warn" then
		glow = 0.4 * (floor(levelTime * 17) % 3 == 0)
	end if
	h = T / 2
	for k in self.lights.indexes
		col = k % 10000
		row = floor(k / 10000)
		x = (col + 0.5) * T
		y = (row + 0.5) * T
		if x < camX - T or x > camX + viewW + T or y < camY - T or y > camY + viewH + T then continue
		e = self.hasLights(col + 1, row)
		w = self.hasLights(col - 1, row)
		n = self.hasLights(col, row - 1)
		s = self.hasLights(col, row + 1)
		if not (e or w or n or s) then
			e = true   // a lone tile: a short horizontal strand
			w = true
		end if
		if e then raylib.DrawLineEx [x, y], [x + h, y], 1, WIRE_COLOR
		if w then raylib.DrawLineEx [x, y], [x - h, y], 1, WIRE_COLOR
		if n then raylib.DrawLineEx [x, y], [x, y - h], 1, WIRE_COLOR
		if s then raylib.DrawLineEx [x, y], [x, y + h], 1, WIRE_COLOR
		// bulbs hang off alternate sides of the wire, in a repeating
		// run of colors: one at the tile center (above or left of the
		// wire), and one on each tile edge the wire crosses to the east
		// or south (below or right)
		if e or w then
			drawBulb x, y, 0, -1, LIGHT_COLORS[(col * 2 + row * 3) % 5], glow
		else
			drawBulb x, y, -1, 0, LIGHT_COLORS[(row * 2 + col * 3) % 5], glow
		end if
		if e then drawBulb x + h, y, 0, 1, LIGHT_COLORS[(col * 2 + 1 + row * 3) % 5], glow
		if s then drawBulb x, y + h, 1, 0, LIGHT_COLORS[(row * 2 + 1 + col * 3) % 5], glow
	end for
end function

WALLISH = {"#":1, "%":1}   // tiles that join up with walls visually

// Is (col, row) a wall that can't be seen (a ? wall, or any wall on a
// ";walls: invisible" level)?
Level.isHiddenWall = function(col, row)
	if not WALLISH.hasIndex(self.tile(col, row)) then return false
	return self.wallsInvisible or self.invisible.hasIndex(webKey(col, row))
end function

// Does (col, row) look like a wall, so neighboring walls join up with it
// and it casts a shadow?  Invisible walls don't, unless seeHidden.
Level.isWallish = function(col, row, seeHidden=false)
	if not WALLISH.hasIndex(self.tile(col, row)) then return false
	return seeHidden or not self.isHiddenWall(col, row)
end function

// Something bumped into or hit the wall at (col, row): if it's
// invisible, let it shimmer into view for a moment.
Level.shimmer = function(col, row)
	if self.isHiddenWall(col, row) then
		self.wallShimmer[webKey(col, row)] = raylib.GetTime + config.INVISIBLE_SHIMMER_TIME
	end if
end function

// Shimmer every invisible wall under a box of half-size h centered at (x, y).
Level.shimmerBox = function(x, y, h)
	for row in range(floor((y - h) / T), floor((y + h - 0.001) / T))
		for col in range(floor((x - h) / T), floor((x + h - 0.001) / T))
			self.shimmer col, row
		end for
	end for
end function

// Which wall piece (see sprites.WALL_ROW) a quarter of a wall tile comes
// from, given whether its vertical neighbor, horizontal neighbor, and the
// diagonal between them are walls.
quarterPiece = function(v, h, d)
	if v and h then
		if d then return 4 else return 3
	end if
	if v then return 1
	if h then return 2
	return 0
end function

// Draw a wall tile (brick or ice) out of four quarter pieces.
// (A shimmering invisible wall is drawn with seeHidden, so it joins up
// with any invisible walls next to it.)
Level.drawWall = function(col, row, x, y, sheetRow, tint=null, seeHidden=false)
	sheet = self.sheet
	n = self.isWallish(col, row - 1, seeHidden)
	e = self.isWallish(col + 1, row, seeHidden)
	s = self.isWallish(col, row + 1, seeHidden)
	w = self.isWallish(col - 1, row, seeHidden)
	sprites.drawQuarter sheet, quarterPiece(n, w, self.isWallish(col - 1, row - 1, seeHidden)), sheetRow, 0, 0, x, y, tint
	sprites.drawQuarter sheet, quarterPiece(n, e, self.isWallish(col + 1, row - 1, seeHidden)), sheetRow, 1, 0, x, y, tint
	sprites.drawQuarter sheet, quarterPiece(s, w, self.isWallish(col - 1, row + 1, seeHidden)), sheetRow, 0, 1, x, y, tint
	sprites.drawQuarter sheet, quarterPiece(s, e, self.isWallish(col + 1, row + 1, seeHidden)), sheetRow, 1, 1, x, y, tint
end function

// The shadow that walls cast on a non-wall tile (see sprites.SHADOW_ROW).
Level.shadowMask = function(col, row)
	m = 0
	if self.isWallish(col - 1, row) then m += 1
	if self.isWallish(col - 1, row + 1) then m += 2
	if self.isWallish(col, row + 1) then m += 4
	return m
end function

// A door runs north-south if it continues (or meets a wall) only to the
// north or south; otherwise it runs east-west.
Level.doorIsVertical = function(col, row)
	ends = {"#":1, "%":1, "D":1}
	if ends.hasIndex(self.tile(col - 1, row)) or ends.hasIndex(self.tile(col + 1, row)) then return false
	return ends.hasIndex(self.tile(col, row - 1)) or ends.hasIndex(self.tile(col, row + 1))
end function

// The tile sheet for this level's theme (config.THEME, if set, overrides it).
Level.sheet = function
	if config.THEME then return sprites.tileSheet(config.THEME)
	return sprites.tileSheet(self.theme)
end function

// Label a shortcut exit (top left at x, y) with the level it leads to.
Level.drawExitLabel = function(dest, x, y)
	if not globals.hasIndex("fonts") or fonts.text == null then return
	s = str(dest)
	size = 18
	cx = x + T / 2
	ty = y + (T - size) / 2
	for d in [[-1,0], [1,0], [0,-1], [0,1], [-1,-1], [1,1], [-1,1], [1,-1]]
		fonts.drawCentered fonts.text, s, cx + d[0], ty + d[1], size, [20, 10, 30, 255]
	end for
	fonts.drawCentered fonts.text, s, cx, ty, size, [255, 230, 120, 255]
end function

Level.draw = function(camX, camY, viewW, viewH)
	c0 = floor(camX / T)
	c1 = floor((camX + viewW) / T)
	r0 = floor(camY / T)
	r1 = floor((camY + viewH) / T)
	tc = sprites.TILE_COLS
	sheet = self.sheet
	now = raylib.GetTime
	for row in range(r0, r1)
		y = row * T
		for col in range(c0, c1)
			t = self.tile(col, row)
			x = col * T
			hidden = WALLISH.hasIndex(t) and self.isHiddenWall(col, row)
			if hidden then
				// an invisible wall: draw floor, plus any shimmer
				sprites.drawAt sheet, (col * 7 + row * 13) % 4, 0, x, y
				m = self.shadowMask(col, row)
				if m then sprites.drawAt sheet, m, sprites.SHADOW_ROW, x, y
				left = self.wallShimmer.get(webKey(col, row), 0) - now
				if left > 0 then
					f = left / config.INVISIBLE_SHIMMER_TIME
					sheetRow = sprites.WALL_ROW
					if t == "%" then sheetRow = sprites.BREAKABLE_ROW
					self.drawWall col, row, x, y, sheetRow, [215, 240, 255, 255 * f], true
					raylib.DrawRectangle x, y, T, T, [220, 240, 255, 110 * f]
				end if
				continue
			else if t == "#" then
				self.drawWall col, row, x, y, sprites.WALL_ROW
				continue
			else if t == "%" then
				flash = self.wallFlash.get(col + "," + row, 0) > now
				tint = null
				if flash then tint = [255, 255, 160, 255]
				self.drawWall col, row, x, y, sprites.BREAKABLE_ROW, tint
				if flash then raylib.DrawRectangle x, y, T, T, [255, 255, 255, 140]
				continue
			end if
			if t == "X" then
				sprites.drawAt sheet, tc.exit, 0, x, y
				dest = self.exitDests.get(webKey(col, row))
				if dest != null then self.drawExitLabel dest, x, y
			else if isPad(t) then
				sprites.drawAt sheet, tc.teleporter, 0, x, y
			else
				sprites.drawAt sheet, (col * 7 + row * 13) % 4, 0, x, y
			end if
			m = self.shadowMask(col, row)
			if m then sprites.drawAt sheet, m, sprites.SHADOW_ROW, x, y
			if self.trapPlates.hasIndex(col + "," + row) then sprites.drawAt sheet, tc.trap, 0, x, y
			if t == "D" then
				if self.doorIsVertical(col, row) then
					sprites.drawAt sheet, tc.doorV, 0, x, y
				else
					sprites.drawAt sheet, tc.doorH, 0, x, y
				end if
			end if
		end for
	end for
end function
