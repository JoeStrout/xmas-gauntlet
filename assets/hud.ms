// hud.ms: the status panel on the right side of the screen, plus on-screen
// messages over the dungeon view (level banner, voice captions).

X0 = config.VIEW_W
W = config.HUD_W
BOX_TOP = 250
BOX_H = (config.SCREEN_H - BOX_TOP) / 4

panelColor = [18, 30, 22, 255]
labelColor = [170, 180, 190, 255]
white = [255, 255, 255, 255]
red = [220, 40, 50, 255]
green = [60, 190, 80, 255]

blink = function(rate=2)
	return floor(raylib.GetTime * rate) % 2 == 0
end function

draw = function
	raylib.DrawRectangle X0, 0, W, config.SCREEN_H, panelColor
	raylib.DrawRectangle X0, 0, 4, config.SCREEN_H, [90, 20, 25, 255]
	cx = X0 + W / 2
	fonts.drawCentered fonts.title, "A Very Gauntlet", cx, 18, 40, red
	fonts.drawCentered fonts.title, "Christmas", cx, 62, 48, green
	fonts.drawCentered fonts.title, "Level " + game.levelNum, cx, 130, 36, white
	name = game.level.name
	if name then fonts.drawCentered fonts.title, name, cx, 166, 28, labelColor
	livesColor = white
	if game.lives == 0 then livesColor = red
	fonts.drawCentered fonts.text, "LIVES LEFT: " + game.lives, cx, 205, 28, livesColor
	for i in range(0, 3)
		drawHeroBox i, BOX_TOP + i * BOX_H
	end for
end function

drawHeroBox = function(heroIndex, y)
	hero = actors.heroes[heroIndex]
	c = hero.color
	x = X0 + 20
	raylib.DrawRectangle X0 + 8, y + 4, W - 16, BOX_H - 8, [c[0] / 6, c[1] / 6, c[2] / 6, 255]
	raylib.DrawRectangleLines X0 + 8, y + 4, W - 16, BOX_H - 8, c
	fonts.draw fonts.title, hero.name, x, y + 10, 40, c
	p = game.playerFor(heroIndex)
	if p != null and p.isIt then drawItBadge X0 + W - 24, y + 14
	if p == null then
		if game.lives <= 0 then
			fonts.draw fonts.text, "NO LIVES LEFT", x, y + 70, 30, labelColor
			return
		end if
		// a frame for each joining player's cursor on this hero (joining.ms)
		pads = joining.cursorsOn(heroIndex)
		for k in pads.indexes
			inset = 4 + k * 7
			r = [X0 + 8 + inset, y + 4 + inset, W - 16 - inset * 2, BOX_H - 8 - inset * 2]
			raylib.DrawRectangleLinesEx r, 4, joining.CURSOR_COLORS[pads[k]]
		end for
		if blink then fonts.draw fonts.text, "PRESS FIRE TO JOIN", x, y + 70, 30, white
		if pads then
			fonts.draw fonts.text, "LEFT/RIGHT TO CHOOSE", x, y + 120, 18, labelColor
		else if input.heroControls[heroIndex].keys then
			fonts.draw fonts.text, "Keys: " + input.heroControls[heroIndex].keys.label, x, y + 120, 18, labelColor
		end if
		return
	end if
	fonts.draw fonts.text, "SCORE", x, y + 58, 20, labelColor
	fonts.draw fonts.text, "HEALTH", x + 230, y + 58, 20, labelColor
	fonts.draw fonts.text, str(p.score), x, y + 80, 36, white
	if p.state == "continue" then
		if p.continueDelay > 0 then return
		if blink(3) then fonts.draw fonts.text, "CONTINUE? " + ceil(p.continueTimer), x, y + 124, 36, white
		fonts.draw fonts.text, "FIRE = YES      MAGIC = NO", x, y + 166, 20, labelColor
		return
	end if
	hc = white
	if p.health < config.LOW_HEALTH and blink(4) then hc = red
	fonts.draw fonts.text, str(ceil(p.health)), x + 230, y + 80, 36, hc
	if p.state == "exiting" or p.state == "exited" then
		fonts.draw fonts.text, "WAITING AT THE EXIT", x, y + 170, 20, labelColor
	end if
	// inventory: keys and potions
	ix = x + 16
	for k in range(1, p.keys, 1)
		sprites.drawScaled "items", sprites.ITEM_NAMES.indexOf("key"), 0, ix, y + 150, 1.5
		ix += 34
	end for
	for k in range(1, p.potions, 1)
		sprites.drawScaled "items", sprites.ITEM_NAMES.indexOf("potion"), 0, ix, y + 150, 1.5
		ix += 34
	end for
end function

// "IT" in a badge, right-aligned at (right, y): marks the hero who is It.
drawItBadge = function(right, y)
	w = fonts.width(fonts.text, "IT", 32)
	raylib.DrawRectangleRounded [right - w - 20, y - 2, w + 20, 40], 0.3, 6, actors.IT_COLOR
	fonts.draw fonts.text, "IT", right - w - 10, y + 2, 32, [40, 20, 0, 255]
end function

// Messages drawn over the dungeon view (in screen coordinates).
// The "PAUSED" screen, over the dungeon view.
drawPaused = function
	cx = config.VIEW_W / 2
	raylib.DrawRectangle 0, 0, config.VIEW_W, config.VIEW_H, [0, 0, 20, 140]
	fonts.drawCentered fonts.title, "Paused", cx, config.VIEW_H / 2 - 80, 110, [255, 255, 255, 255]
	fonts.drawCentered fonts.text, "Tab to resume   (Esc ends the game)", cx, config.VIEW_H / 2 + 50, 32, [200, 210, 230, 255]
end function

drawOverlay = function
	cx = config.VIEW_W / 2
	if game.flash > 0 then
		raylib.DrawRectangle 0, 0, config.VIEW_W, config.VIEW_H, [255, 255, 255, 255 * game.flash]
	end if
	if game.bannerTime > 0 then
		a = min(1, game.bannerTime) * 255
		raylib.DrawRectangle 0, 380, config.VIEW_W, 200, [0, 0, 0, a * 0.6]
		fonts.drawCentered fonts.title, "Level " + game.levelNum, cx, 400, 72, [255, 255, 255, a]
		fonts.drawCentered fonts.title, game.level.name, cx, 490, 48, [255, 220, 120, a]
	end if
	cap = audio.caption
	if cap then
		w = fonts.width(fonts.text, cap, 40)
		raylib.DrawRectangle cx - w / 2 - 20, config.VIEW_H - 110, w + 40, 64, [0, 0, 0, 170]
		fonts.drawCentered fonts.text, cap, cx, config.VIEW_H - 98, 40, [255, 240, 150, 255]
	end if
end function
