// howto.ms: the How to Play screen, shown when the title screen has been
// idle for config.HOWTO_IDLE_TIME (see game.update in main.ms).  It gives
// the basic controls, then a table of the monsters (each at its three
// levels) and one of the pickups and special items.
//
// main.ms draws the background and snow, then calls howto.draw.

gold = [255, 220, 120, 255]
white = [255, 255, 255, 255]
gray = [170, 180, 190, 255]
panelColor = [255, 255, 255, 16]

// The basic instructions: icon (sheet, col, row, scale) and text.
TIPS = []
TIPS.push {"text":"Press FIRE to shoot", "sheet":"shots", "col":0, "row":0, "scale":1.6}
TIPS.push {"text":"Push into monsters to fight hand to hand", "sheet":"warrior", "col":sprites.HERO_ATTACK_COL, "row":2, "scale":1.2}
TIPS.push {"text":"Press MAGIC to use a potion", "sheet":"items", "col":sprites.ITEM_NAMES.indexOf("potion"), "row":0, "scale":1.6}
TIPS.push {"text":"Destroy generators to stop monsters", "sheet":"generators", "col":2, "row":0, "scale":1.6}
TIPS.push {"text":"Eat cookies to regain health", "sheet":"items", "col":sprites.ITEM_NAMES.indexOf("food"), "row":0, "scale":1.6}

// Monsters, in two columns: sprite sheet, name, and a short hint.
MONSTERS = [
  {"sprite":"bug", "name":"Bug", "hint":"slow and weak"},
  {"sprite":"gremlin", "name":"Gremlin", "hint":"fast and jittery"},
  {"sprite":"gingerbread", "name":"Gingerbread Man", "hint":"fast but weak"},
  {"sprite":"grinch", "name":"Grinch", "hint":"tough; hits hard"},
  {"sprite":"nutcracker", "name":"Nutcracker", "hint":"slow, armored, very tough"},
  {"sprite":"toysoldier", "name":"Toy Soldier", "hint":"shoots in straight lines"},
  {"sprite":"snowgoon", "name":"Snow Goon", "hint":"lobs snowballs over walls"},
  {"sprite":"mutantgoon", "name":"Mutant Snow Goon", "hint":"fast and tough"},
  {"sprite":"boomgoon", "name":"Exploding Snow Goon", "hint":"blows up! shoot from afar", "scale":1.6},
  {"sprite":"spider", "name":"Christmas Spider", "hint":"spins sticky webs"},
  {"sprite":"jackfrost", "name":"Jack Frost", "hint":"only magic can stop him", "levels":1}]
MONSTER_ROWS = 6     // per column

// Pickups and special items: icon, name, and what it does.
ITEMS = [
  {"col":sprites.ITEM_NAMES.indexOf("food"), "name":"Cookies & Milk", "text":"+" + config.FOOD_HEALTH + " health.  Don't shoot them!"},
  {"col":sprites.ITEM_NAMES.indexOf("treasure"), "name":"Present", "text":config.TREASURE_POINTS + " points"},
  {"col":sprites.ITEM_NAMES.indexOf("key"), "name":"Key", "text":"Walk into a door to open it"},
  {"col":sprites.ITEM_NAMES.indexOf("potion"), "name":"Potion", "text":"Press MAGIC to blast every monster on screen"},
  {"col":sprites.ITEM_NAMES.indexOf("coal"), "name":"Lump of Coal: ""It""", "text":"Become It: all monsters chase you!  Tag a friend to pass it on", "coal":true},
  {"name":"Mistletoe", "text":"Two heroes face to face under it kiss for an extra life", "mistletoe":true}]

// Split s into lines no wider than maxW at this font size.
wrap = function(font, s, size, maxW)
	lines = []
	line = ""
	for word in s.split(" ")
		if word == "" then
			if line != "" then line += " "   // (keep double spaces after periods)
			continue
		end if
		if line == "" then
			trial = word
		else
			trial = line + " " + word
		end if
		if line != "" and fonts.width(font, trial, size) > maxW then
			lines.push line
			line = word
		else
			line = trial
		end if
	end for
	if line != "" then lines.push line
	return lines
end function

// Draw s at (x, y), shrunk if need be to fit in maxW.
drawFit = function(font, s, x, y, size, maxW, color)
	w = fonts.width(font, s, size)
	if w > maxW then size = size * maxW / w
	fonts.draw font, s, x, y, size, color
end function

drawTips = function(t)
	x0 = [190, 1050]
	y = 150
	for i in TIPS.indexes
		tip = TIPS[i]
		x = x0[floor(i / 3)]
		ty = y + (i % 3) * 52
		sprites.drawScaled tip.sheet, tip.col, tip.row, x, ty + 16, tip.scale
		fonts.draw fonts.text, tip.text, x + 40, ty, 32, white
	end for
end function

drawMonsters = function(t)
	left = 50
	top = 320
	raylib.DrawRectangleRounded [left, top, 1150, 740], 0.03, 8, panelColor
	fonts.drawCentered fonts.title, "Monsters", left + 575, top + 6, 44, gold
	colW = 575
	rowH = 108
	frame = floor(t * 6) % sprites.ENEMY_WALK_FRAMES
	for i in MONSTERS.indexes
		m = MONSTERS[i]
		cx = left + 20 + floor(i / MONSTER_ROWS) * colW
		cy = top + 115 + (i % MONSTER_ROWS) * rowH
		if i % MONSTER_ROWS == 0 then
			for lv in range(1, 3)
				fonts.drawCentered fonts.text, "Lv " + lv, cx + 45 + (lv - 1) * 76, top + 62, 18, gray
			end for
		end if
		if m.get("levels", 3) == 1 then
			a = 215 + 40 * sin(t * 5)    // (his icy shimmer)
			sprites.drawScaled m.sprite, frame, 4, cx + 121, cy, 2, [255, 255, 255, a]
		else
			for lv in range(1, 3)
				col = (lv - 1) * sprites.ENEMY_WALK_FRAMES + frame
				sprites.drawScaled m.sprite, col, 4, cx + 45 + (lv - 1) * 76, cy, m.get("scale", 2)
			end for
		end if
		drawFit fonts.text, m.name, cx + 250, cy - 30, 30, 300, white
		drawFit fonts.text, m.hint, cx + 250, cy + 8, 20, 300, gray
	end for
end function

drawItems = function(t)
	left = 1240
	top = 320
	w = 630
	raylib.DrawRectangleRounded [left, top, w, 740], 0.03, 8, panelColor
	fonts.drawCentered fonts.title, "Pickups", left + w / 2, top + 6, 44, gold
	rowH = 108
	for i in ITEMS.indexes
		item = ITEMS[i]
		cx = left + 65
		cy = top + 115 + i * rowH
		if item.get("mistletoe") then
			sprites.drawRotated "mistletoe", 0, 0, cx, cy, 1.9, sin(t * 1.3) * 3
		else
			if item.get("coal") then
				glow = 0.5 + 0.5 * sin(t * 4)
				raylib.DrawCircle cx, cy, 36, [255, 90, 20, 25 + 30 * glow]
				raylib.DrawCircle cx, cy, 26, [255, 120, 40, 25 + 30 * glow]
			end if
			sprites.drawScaled "items", item.col, 0, cx, cy, 2.5
		end if
		tx = cx + 65
		lines = wrap(fonts.text, item.text, 20, left + w - 20 - tx)
		y = cy - 14 - lines.len * 12
		fonts.draw fonts.text, item.name, tx, y, 28, white
		y += 34
		for line in lines
			fonts.draw fonts.text, line, tx, y, 20, gray
			y += 24
		end for
	end for
end function

draw = function
	t = raylib.GetTime
	cx = config.SCREEN_W / 2
	fonts.drawCentered fonts.title, "How to Play", cx, 20, 96, [220, 40, 50, 255]
	drawTips t
	drawMonsters t
	drawItems t
end function
