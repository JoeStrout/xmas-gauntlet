// check_levels.ms: checks that no level can trap the players, however they
// spend their keys.  (The 4- and 8-minute safety valve will always rescue
// them eventually, but a good level shouldn't need it.)
//
// For each level, it tries every order in which the team could open doors
// (a key opens one whole connected door), and looks for a "dead end": a set
// of opened doors that leaves no exit reachable and no keys left to spend.
// Generators count as passable, since they can be destroyed, teleporter
// pads lead to their destinations, and reaching a trap plate opens its
// trap's walls.
//
// Run from the project folder (no window needed):
//     ./raylib-miniscript tools/check_levels.ms [levelNumber]

env.MS_IMPORT_PATH = env.MS_IMPORT_PATH + ":" + file.child(file.curdir, "assets")
import "util"
import "config"
import "sprites"   // (dungeon needs it)
import "dungeon"

T = config.TILE

// Label each connected door (a group of touching D tiles) with an index.
// Returns {"groupAt": map "col,row" -> index, "where": list of [col,row]}
findDoorGroups = function(lv)
	groupAt = {}
	where = []
	for row in range(0, lv.rows - 1, 1)
		for col in range(0, lv.cols - 1, 1)
			if lv.tile(col, row) != "D" or groupAt.hasIndex(col + "," + row) then continue
			idx = where.len
			where.push [col, row]
			stack = [[col, row]]
			while stack
				p = stack.pop
				k = p[0] + "," + p[1]
				if groupAt.hasIndex(k) or lv.tile(p[0], p[1]) != "D" then continue
				groupAt[k] = idx
				stack.push [p[0] + 1, p[1]]
				stack.push [p[0] - 1, p[1]]
				stack.push [p[0], p[1] + 1]
				stack.push [p[0], p[1] - 1]
			end while
		end for
	end for
	return {"groupAt": groupAt, "where": where}
end function

// Flood-fill from the start with the given doors open (and any traps that
// can be reached sprung).  Returns
// {"exit": true/false, "keys": keys reachable, "doors": closed door groups
// touching the reachable area (as a map index -> 1)}
explore = function(lv, info, keyCells, opened)
	// spring every trap whose plate can be reached, until nothing changes
	sprung = {}
	while true
		r = exploreOnce(lv, info, keyCells, opened, sprung)
		more = false
		for plate in r.plates.indexes
			if not sprung.hasIndex(plate) then
				sprung[plate] = 1
				more = true
			end if
		end for
		if not more then return r
	end while
end function

// One flood fill, with the given doors open and traps sprung.  The result
// also has "plates": trap plates reached (as a map plate -> 1).
exploreOnce = function(lv, info, keyCells, opened, sprung)
	trapWallAt = {}
	for plate in sprung.indexes
		for w in mapGet(lv.trapWalls, plate, [])
			trapWallAt[w[0] + "," + w[1]] = 1
		end for
	end for
	s = lv.starts[0]
	stack = [[floor(s[0] / T), floor(s[1] / T)]]
	seen = {}
	result = {"exit": false, "keys": 0, "doors": {}, "plates": {}}
	while stack
		p = stack.pop
		k = p[0] + "," + p[1]
		if seen.hasIndex(k) then continue
		t = lv.tile(p[0], p[1])
		if t == "#" and not trapWallAt.hasIndex(k) then continue
		if t == "D" then
			g = info.groupAt[k]
			if not opened.hasIndex(g) then
				result.doors[g] = 1
				continue
			end if
		end if
		seen[k] = 1
		if t == "X" then result.exit = true
		if dungeon.isPad(t) then
			dest = lv.padDestination(t)
			if dest then stack.push dest
		end if
		if keyCells.hasIndex(k) then result.keys += 1
		plate = lv.trapAt(p[0], p[1])
		if plate then result.plates[plate] = 1
		stack.push [p[0] + 1, p[1]]
		stack.push [p[0] - 1, p[1]]
		stack.push [p[0], p[1] + 1]
		stack.push [p[0], p[1] - 1]
	end while
	return result
end function

setKey = function(opened)
	return opened.indexes.sort.join(",")
end function

checkLevel = function(num)
	path = file.child("assets", "levels/level" + ("0" + num)[-2:] + ".txt")
	lv = dungeon.load(path)
	if lv == null then return false
	info = findDoorGroups(lv)
	keyCells = {}
	for sp in lv.spawns
		if sp.kind == "Key" then keyCells[sp.col + "," + sp.row] = 1
	end for
	print "Level " + num + " (" + lv.name + "): " + info.where.len + " doors, " + keyCells.len + " keys"

	visited = {}
	deadEnds = []
	canWin = false
	// depth-first search over sets of opened doors
	search = function(opened, order)
		k = setKey(opened)
		if visited.hasIndex(k) then return
		visited[k] = 1
		r = explore(lv, info, keyCells, opened)
		if r.exit then
			outer.canWin = true
			return
		end if
		keysLeft = r.keys - opened.len
		if keysLeft <= 0 or not r.doors then
			deadEnds.push order
			return
		end if
		for g in r.doors.indexes
			o = opened + {}
			o[g] = 1
			search o, order + [g]
		end for
	end function
	search {}, []

	if not canWin then
		print "  PROBLEM: no exit can be reached at all"
	else if deadEnds then
		print "  PROBLEM: the team can get stuck (" + deadEnds.len + " ways); for example, opening:"
		for g in deadEnds[0]
			w = info.where[g]
			print "    the door at column " + w[0] + ", row " + w[1]
		end for
		print "  ...leaves no keys and no way to an exit."
	else
		print "  OK: an exit is always reachable"
	end if
	return true
end function

if shellArgs.len > 1 then
	checkLevel shellArgs[1].val
else
	num = 1
	while checkLevel(num)
		num += 1
	end while
end if
exit
