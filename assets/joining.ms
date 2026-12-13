// joining.ms: players claiming heroes, on the title screen and mid-game.
//
// The gamepads can't be told apart, so any pad can claim any free hero:
//
// Title screen.  Pressing a button on a pad that has no hero gives it a
// cursor, on the hero that pad played last if that one's free, else on the
// first free hero.  Left/right moves the cursor among the free heroes (each
// player can tell which cursor is theirs by moving it), fire claims the hero,
// binding the pad to it, and magic takes the cursor away.  Magic on a pad
// that has claimed a hero un-claims it, leaving the cursor there.  Keyboard
// keys (for testing) claim and un-claim their own hero.  Once some hero is
// claimed and no cursors are left, a countdown (config.START_COUNTDOWN)
// runs, starting over with each new claim; the game starts when it runs
// out, or at once when all four heroes are claimed.
//
// Mid-game.  A pad with no hero gets the same cursor, shown in the status
// panel, and fire joins its hero at once (taking a life).  A hero whose pad
// is still bound (after being knocked out), or who has keyboard keys, just
// presses fire, as before.
//
// Claims (pad bindings) last until the players go back to the title screen.

cursors = {}                  // gamepad index -> hero index it's on
keyClaimed = [false] * 4      // heroes claimed by keyboard, on the title screen
countdown = null              // seconds left before the game starts, or null

// Cursor colors, by gamepad index (unlike the heroes' red, blue, yellow
// and green).
CURSOR_COLORS = [[255, 255, 255, 255], [255, 140, 220, 255], [110, 230, 255, 255], [255, 160, 50, 255]]

// Back to nobody joined (on entering the title screen).
reset = function
	outer.cursors = {}
	outer.keyClaimed = [false] * 4
	outer.countdown = null
	input.unbindAll
end function

// On the title screen: has hero i been claimed (by a pad or by its keys)?
heroClaimed = function(i)
	return input.padForHero(i) >= 0 or keyClaimed[i]
end function

claimedHeroes = function
	result = []
	for i in range(0, 3)
		if heroClaimed(i) then result.push i
	end for
	return result
end function

// Can a cursor sit on (and claim) hero i?
isFree = function(i)
	if input.padForHero(i) >= 0 then return false
	if game.state == "title" then return not keyClaimed[i]
	return game.playerFor(i) == null
end function

// The first free hero, trying i, then i + step, and so on (wrapping), or null.
firstFree = function(i, step=1)
	for k in range(0, 3)
		h = (i + k * step + 8) % 4
		if isFree(h) then return h
	end for
	return null
end function

// The gamepads whose cursors are on hero i.
cursorsOn = function(i)
	result = []
	for pad in cursors.indexes
		if cursors[pad] == i then result.push pad
	end for
	result.sort
	return result
end function

// Drop cursors whose pad is gone or has a hero, and move any cursor on a
// hero that's been taken (by someone else's claim, or a keyboard player).
fixCursors = function
	for pad in cursors.indexes
		if not input.padControls[pad].padReady or input.heroForPad(pad) != null then
			cursors.remove pad
		else if not isFree(cursors[pad]) then
			h = firstFree(cursors[pad])
			if h == null then cursors.remove pad else cursors[pad] = h
		end if
	end for
end function

// A pad with no hero: open, move, use or drop its cursor.  Returns the hero
// claimed this frame, or null.
updateCursor = function(pad, step)
	ctl = input.padControls[pad]
	if not cursors.hasIndex(pad) then
		if ctl.firePressed or ctl.magicPressed then
			start = input.padLastHero[pad]
			if start == null then start = 0
			h = firstFree(start)
			if h != null then cursors[pad] = h
		end if
		return null
	end if
	if ctl.magicPressed then
		cursors.remove pad
	else if ctl.firePressed then
		h = cursors[pad]
		cursors.remove pad
		input.bindHero h, pad
		return h
	else if step != 0 then
		h = firstFree(cursors[pad] + step, step)
		if h != null then cursors[pad] = h
	end if
	return null
end function

greet = function(heroIndex)
	audio.play "join"
	audio.say "welcome", actors.heroes[heroIndex].name
end function

// Call every frame on the title screen.  Returns true when it's time to
// start the game (with claimedHeroes as the players).
updateTitle = function(dt)
	input.update
	newClaim = false
	for pad in range(0, input.MAX_PADS - 1)
		ctl = input.padControls[pad]
		step = ctl.stepPressed    // (every frame, to keep track of the stick)
		if not ctl.padReady then continue
		hero = input.heroForPad(pad)
		if hero != null then
			if ctl.magicPressed then
				input.unbindHero hero
				cursors[pad] = hero
			end if
			continue
		end if
		h = updateCursor(pad, step)
		if h != null then
			greet h
			newClaim = true
		end if
	end for
	for i in range(0, 3)
		ctl = input.heroControls[i]
		if ctl.keyFirePressed and not heroClaimed(i) then
			keyClaimed[i] = true
			greet i
			newClaim = true
		else if ctl.keyMagicPressed and keyClaimed[i] then
			keyClaimed[i] = false
		end if
	end for
	fixCursors

	n = claimedHeroes.len
	if n == 4 then return true
	if n == 0 or cursors then
		outer.countdown = null
		return false
	end if
	if newClaim or countdown == null then
		outer.countdown = config.START_COUNTDOWN
	else
		outer.countdown = countdown - dt
	end if
	return countdown <= 0
end function

// The game has started: the claims have become players.
started = function
	outer.cursors = {}
	outer.keyClaimed = [false] * 4
	outer.countdown = null
end function

// Call every frame while playing.
updatePlaying = function(dt)
	input.update
	for pad in range(0, input.MAX_PADS - 1)
		ctl = input.padControls[pad]
		step = ctl.stepPressed
		if not ctl.padReady or input.heroForPad(pad) != null or game.lives <= 0 then
			cursors.remove pad
			continue
		end if
		h = updateCursor(pad, step)
		if h != null then game.joinHero h
	end for
	fixCursors
	// heroes with a bound pad (knocked out earlier) or keyboard keys
	for i in range(0, 3)
		if game.lives <= 0 then break
		if game.playerFor(i) != null then continue
		if input.heroControls[i].firePressed then game.joinHero i
	end for
end function
