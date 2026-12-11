// dungeon.ms: loading, querying, and drawing a level's tile map.
//
// Level files are plain text, one character per tile.  Fixed characters:
//   #  wall              .  floor (a space is floor too)
//   D  door (a key opens the whole connected door)
//   X  exit to the next level
//   1-4  player start positions
// Every other character is looked up in the legend (defaultLegend below,
// plus any ";define" lines in the file) to find what to spawn there.
//
// Lines starting with ";" are metadata:
//   ;name: Santa's Workshop
//   ;define t = TrashPile 3      (char = kind level)

T = config.TILE

SOLID = {"#":1, "D":1, "G":1}   // G marks a tile occupied by a generator

defaultLegend = {}
defaultLegend.b = ["Bug", 1]
defaultLegend.m = ["Gremlin", 1]
defaultLegend.g = ["Gingerbread", 1]
defaultLegend.r = ["Grinch", 1]
defaultLegend.n = ["Nutcracker", 1]
defaultLegend.T = ["TrashPile", 1]
defaultLegend.H = ["GingerbreadHouse", 1]
defaultLegend.C = ["GrinchCave", 1]
defaultLegend.N = ["ToyChest", 1]
defaultLegend.F = ["Food", 1]
defaultLegend["$"] = ["Treasure", 1]
defaultLegend.K = ["Key", 1]
defaultLegend.P = ["Potion", 1]

GENERATOR_KINDS = {"TrashPile":1, "GingerbreadHouse":1, "GrinchCave":1, "ToyChest":1}

Level = {}
Level.name = ""
Level.cols = 0
Level.rows = 0
Level.tiles = null    // list of rows; each row is a list of 1-character strings
Level.starts = null   // list of [x, y] world positions, in player-number order
Level.spawns = null   // list of maps: {kind, level, x, y, col, row}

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
	lvl = 1
	if words.len > 1 then lvl = words[-1].val
	legend[ch] = [words[0], lvl]
end function

load = function(path)
	lines = file.readLines(path)
	if not lines isa list then return null
	lv = new Level
	lv.tiles = []
	lv.spawns = []
	starts = {}
	legend = defaultLegend + {}
	mapLines = []
	for line in lines
		if line and line[-1] == char(13) then line = line[:-1]
		if line and line[0] == ";" then
			if line.indexOf(";name:") == 0 then lv.name = strip(line[6:])
			if line.indexOf(";define") == 0 then parseDefine line, legend
			continue
		end if
		mapLines.push line
	end for
	while mapLines and strip(mapLines[-1]) == ""
		mapLines.pop
	end while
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
			if c >= "1" and c <= "4" then
				starts[c.val] = [x, y]
				c = "."
			else if c == " " then
				c = "."
			else if "#.DX".indexOf(c) == null then
				def = mapGet(legend, c)
				if def == null then
					print "Unknown map character '" + c + "' at " + col + "," + row
				else
					lv.spawns.push {"kind":def[0], "level":def[1], "x":x, "y":y, "col":col, "row":row}
					if GENERATOR_KINDS.hasIndex(def[0]) then c = "G"
				end if
				if c != "G" then c = "."
			end if
			rowTiles.push c
		end for
		lv.tiles.push rowTiles
	end for
	lv.starts = []
	for i in starts.indexes.sort
		lv.starts.push starts[i]
	end for
	if not lv.starts then lv.starts.push [1.5 * T, 1.5 * T]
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

Level.isSolid = function(col, row)
	return SOLID.hasIndex(self.tile(col, row))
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

Level.wallMask = function(col, row)
	m = 0
	if self.tile(col, row - 1) == "#" then m += 1
	if self.tile(col + 1, row) == "#" then m += 2
	if self.tile(col, row + 1) == "#" then m += 4
	if self.tile(col - 1, row) == "#" then m += 8
	return m
end function

Level.draw = function(camX, camY, viewW, viewH)
	c0 = floor(camX / T)
	c1 = floor((camX + viewW) / T)
	r0 = floor(camY / T)
	r1 = floor((camY + viewH) / T)
	tc = sprites.TILE_COLS
	for row in range(r0, r1)
		y = row * T
		for col in range(c0, c1)
			t = self.tile(col, row)
			x = col * T
			if t == "#" then
				sprites.drawAt "tiles", self.wallMask(col, row), sprites.WALL_ROW, x, y
			else if t == "D" then
				sprites.drawAt "tiles", tc.door, 0, x, y
			else if t == "X" then
				sprites.drawAt "tiles", tc.exit, 0, x, y
			else
				sprites.drawAt "tiles", (col * 7 + row * 13) % 4, 0, x, y
			end if
		end for
	end for
end function
