// input.ms: one Controls object per hero, plus one per gamepad.
//
// The gamepads can't be told apart (all report the same name and GUID, and
// raylib's index for each depends on plug-in order), so no pad belongs to
// a hero in advance: a player claims a hero with any pad (see joining.ms),
// and bindHero ties that pad to that hero until the pad is unbound or
// disconnects.  Each hero also has a fixed set of keyboard keys, for
// testing without gamepads (config.KEYBOARD_CONTROLS).
//
// Controls interface:
//   stick         -- [dx, dy], each in -1..1
//   fireDown      -- fire button held
//   firePressed   -- fire pressed this frame (also used to join and to continue)
//   magicPressed  -- magic pressed this frame (also declines a continue)
//   anyPressed    -- fire or magic pressed this frame

//----------------------------------------------------------------------
// Gamepad mappings (SDL_GameControllerDB format) for pads GLFW's built-in
// database doesn't cover.  Without a mapping, raylib sees such a pad as
// connected but reports no buttons or axes at all (raylib-miniscript
// issue #17).  The GUID is what GLFW builds from the USB vendor, product
// and version; mappings name buttons by position, Xbox-style (a = bottom
// face button, b = right, x = left, y = top).
//
// "USB Gamepad" (0810:0001, version 0106): SNES-style, d-pad on a0/a1.
//   Raw: X (top) b0, A (right) b1, B (bottom) b2, Y (left) b3,
//   Select b4, Start b5, L b8, R b9.  The d-pad is mapped both as the
//   left stick and as d-pad buttons.
GAMEPAD_MAPPINGS = [
  "03000000100800000100000006010000,USB Gamepad,a:b2,b:b1,x:b3,y:b0," +
  "back:b4,start:b5,leftshoulder:b8,rightshoulder:b9,leftx:a0,lefty:a1," +
  "dpleft:-a0,dpright:+a0,dpup:-a1,dpdown:+a1,platform:Mac OS X,",
]

// Call once the window is open.
installMappings = function
	raylib.SetGamepadMappings GAMEPAD_MAPPINGS.join(char(10))
end function

MAX_PADS = 4   // (raylib's limit)

Controls = {}
Controls.gamepad = -1    // raylib gamepad index, or -1 for none
Controls.keys = null     // map with up, down, left, right, fire, magic (or null)
Controls.deadZone = 0.3
Controls.lastStep = 0    // (for stepPressed)

Controls.make = function(gamepad, keys)
	c = new Controls
	c.gamepad = gamepad
	if config.KEYBOARD_CONTROLS then c.keys = keys
	return c
end function

Controls.padReady = function
	return self.gamepad >= 0 and raylib.IsGamepadAvailable(self.gamepad)
end function

Controls.stick = function
	x = 0
	y = 0
	if self.padReady then
		i = self.gamepad
		x = raylib.GetGamepadAxisMovement(i, raylib.GAMEPAD_AXIS_LEFT_X)
		y = raylib.GetGamepadAxisMovement(i, raylib.GAMEPAD_AXIS_LEFT_Y)
		if abs(x) < self.deadZone then x = 0
		if abs(y) < self.deadZone then y = 0
		x += raylib.IsGamepadButtonDown(i, raylib.GAMEPAD_BUTTON_LEFT_FACE_RIGHT)
		x -= raylib.IsGamepadButtonDown(i, raylib.GAMEPAD_BUTTON_LEFT_FACE_LEFT)
		y += raylib.IsGamepadButtonDown(i, raylib.GAMEPAD_BUTTON_LEFT_FACE_DOWN)
		y -= raylib.IsGamepadButtonDown(i, raylib.GAMEPAD_BUTTON_LEFT_FACE_UP)
	end if
	k = self.keys
	if k then
		x += raylib.IsKeyDown(k.right) - raylib.IsKeyDown(k.left)
		y += raylib.IsKeyDown(k.down) - raylib.IsKeyDown(k.up)
	end if
	return [raylib.Clamp(x, -1, 1), raylib.Clamp(y, -1, 1)]
end function

// Gamepad buttons, by position (on the SNES-style pads: A, B and Y fire,
// X is magic; L and R are unused).  Start also counts as fire for joining
// and continuing.
FIRE_BUTTONS = [raylib.GAMEPAD_BUTTON_RIGHT_FACE_RIGHT,
  raylib.GAMEPAD_BUTTON_RIGHT_FACE_DOWN, raylib.GAMEPAD_BUTTON_RIGHT_FACE_LEFT]
MAGIC_BUTTONS = [raylib.GAMEPAD_BUTTON_RIGHT_FACE_UP]

Controls.anyPadButtonDown = function(buttons)
	if not self.padReady then return false
	for b in buttons
		if raylib.IsGamepadButtonDown(self.gamepad, b) then return true
	end for
	return false
end function

Controls.anyPadButtonPressed = function(buttons)
	if not self.padReady then return false
	for b in buttons
		if raylib.IsGamepadButtonPressed(self.gamepad, b) then return true
	end for
	return false
end function

Controls.fireDown = function
	if self.anyPadButtonDown(FIRE_BUTTONS) then return true
	if self.keys == null then return false
	return raylib.IsKeyDown(self.keys.fire)
end function

Controls.firePressed = function
	if self.anyPadButtonPressed(FIRE_BUTTONS) then return true
	if self.anyPadButtonPressed([raylib.GAMEPAD_BUTTON_MIDDLE_RIGHT]) then return true
	if self.keys == null then return false
	return raylib.IsKeyPressed(self.keys.fire)
end function

Controls.magicPressed = function
	if self.anyPadButtonPressed(MAGIC_BUTTONS) then return true
	if self.keys == null then return false
	return raylib.IsKeyPressed(self.keys.magic)
end function

Controls.anyPressed = function
	return self.firePressed or self.magicPressed
end function

// Left or right on the gamepad (stick or d-pad) this frame: -1 or 1 when
// it was just pushed that way, else 0.  Call it every frame, or a push
// held since the last call counts as new.
Controls.stepPressed = function
	dir = 0
	if self.padReady then
		i = self.gamepad
		x = raylib.GetGamepadAxisMovement(i, raylib.GAMEPAD_AXIS_LEFT_X)
		dir = (x > 0.5) - (x < -0.5)
		dir += raylib.IsGamepadButtonDown(i, raylib.GAMEPAD_BUTTON_LEFT_FACE_RIGHT)
		dir -= raylib.IsGamepadButtonDown(i, raylib.GAMEPAD_BUTTON_LEFT_FACE_LEFT)
		dir = raylib.Clamp(dir, -1, 1)
	end if
	result = 0
	if dir != self.lastStep then result = dir
	self.lastStep = dir
	return result
end function

// Keyboard only (for claiming a hero by keyboard on the title screen).
Controls.keyFirePressed = function
	return self.keys != null and raylib.IsKeyPressed(self.keys.fire)
end function
Controls.keyMagicPressed = function
	return self.keys != null and raylib.IsKeyPressed(self.keys.magic)
end function

//----------------------------------------------------------------------
// One Controls per hero, in hero order (Warrior, Valkyrie, Wizard, Elf),
// with its keyboard keys and the gamepad bound to it (if any); and one per
// gamepad, by raylib index, with no keys.

keySets = []
keySets.push {"label":"WASD, Space, Left Shift", "up":raylib.KEY_W, "down":raylib.KEY_S,
  "left":raylib.KEY_A, "right":raylib.KEY_D, "fire":raylib.KEY_SPACE, "magic":raylib.KEY_LEFT_SHIFT}
keySets.push {"label":"Arrows, Enter, Right Shift", "up":raylib.KEY_UP, "down":raylib.KEY_DOWN,
  "left":raylib.KEY_LEFT, "right":raylib.KEY_RIGHT, "fire":raylib.KEY_ENTER, "magic":raylib.KEY_RIGHT_SHIFT}
keySets.push {"label":"IJKL, H, Y", "up":raylib.KEY_I, "down":raylib.KEY_K,
  "left":raylib.KEY_J, "right":raylib.KEY_L, "fire":raylib.KEY_H, "magic":raylib.KEY_Y}
keySets.push {"label":"Numpad 8456, 0, period", "up":raylib.KEY_KP_8, "down":raylib.KEY_KP_5,
  "left":raylib.KEY_KP_4, "right":raylib.KEY_KP_6, "fire":raylib.KEY_KP_0, "magic":raylib.KEY_KP_DECIMAL}

heroControls = []
for i in range(0, 3)
	heroControls.push Controls.make(-1, keySets[i])
end for

padControls = []
for i in range(0, MAX_PADS - 1)
	padControls.push Controls.make(i, null)
end for

// The hero each pad last played (for starting its cursor there next time).
padLastHero = [null] * MAX_PADS

// The hero bound to gamepad pad, or null.
heroForPad = function(pad)
	for i in heroControls.indexes
		if heroControls[i].gamepad == pad then return i
	end for
	return null
end function

padForHero = function(heroIndex)
	return heroControls[heroIndex].gamepad
end function

bindHero = function(heroIndex, pad)
	heroControls[heroIndex].gamepad = pad
	heroControls[heroIndex].lastStep = padControls[pad].lastStep
	padLastHero[pad] = heroIndex
end function

unbindHero = function(heroIndex)
	heroControls[heroIndex].gamepad = -1
end function

unbindAll = function
	for c in heroControls
		c.gamepad = -1
	end for
end function

// Call every frame: releases heroes whose gamepad was unplugged.
update = function
	for c in heroControls
		if c.gamepad >= 0 and not raylib.IsGamepadAvailable(c.gamepad) then c.gamepad = -1
	end for
end function

// Fire pressed on any gamepad or any hero's keys (to leave a screen).
anyFirePressed = function
	for c in padControls + heroControls
		if c.firePressed then return true
	end for
	return false
end function

// Any button pressed on any gamepad, or fire or magic on any hero's keys
// (to leave the How to Play screen).
anyButtonPressed = function
	for c in padControls
		if not c.padReady then continue
		for b in range(1, raylib.GAMEPAD_BUTTON_RIGHT_THUMB)
			if raylib.IsGamepadButtonPressed(c.gamepad, b) then return true
		end for
	end for
	for c in heroControls
		if c.keyFirePressed or c.keyMagicPressed then return true
	end for
	return false
end function
