// input.ms: one Controls object per hero.  Each hero is tied to one gamepad
// (see config.HERO_GAMEPAD), and optionally to a set of keyboard keys for
// testing without gamepads.
//
// Interface:
//   stick         -- [dx, dy], each in -1..1
//   fireDown      -- fire button held
//   firePressed   -- fire pressed this frame (also used to join and to continue)
//   magicPressed  -- magic pressed this frame (also declines a continue)
//   anyPressed    -- fire or magic pressed this frame

Controls = {}
Controls.gamepad = 0
Controls.keys = null     // map with up, down, left, right, fire, magic (or null)
Controls.deadZone = 0.3

Controls.make = function(gamepad, keys)
	c = new Controls
	c.gamepad = gamepad
	if config.KEYBOARD_CONTROLS then c.keys = keys
	return c
end function

Controls.padReady = function
	return raylib.IsGamepadAvailable(self.gamepad)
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

Controls.fireDown = function
	if self.padReady then
		if raylib.IsGamepadButtonDown(self.gamepad, raylib.GAMEPAD_BUTTON_RIGHT_FACE_DOWN) then return true
		if raylib.IsGamepadButtonDown(self.gamepad, raylib.GAMEPAD_BUTTON_RIGHT_TRIGGER_2) then return true
	end if
	if self.keys == null then return false
	return raylib.IsKeyDown(self.keys.fire)
end function

Controls.firePressed = function
	if self.padReady then
		if raylib.IsGamepadButtonPressed(self.gamepad, raylib.GAMEPAD_BUTTON_RIGHT_FACE_DOWN) then return true
		if raylib.IsGamepadButtonPressed(self.gamepad, raylib.GAMEPAD_BUTTON_RIGHT_TRIGGER_2) then return true
		if raylib.IsGamepadButtonPressed(self.gamepad, raylib.GAMEPAD_BUTTON_MIDDLE_RIGHT) then return true
	end if
	if self.keys == null then return false
	return raylib.IsKeyPressed(self.keys.fire)
end function

Controls.magicPressed = function
	if self.padReady then
		if raylib.IsGamepadButtonPressed(self.gamepad, raylib.GAMEPAD_BUTTON_RIGHT_FACE_RIGHT) then return true
		if raylib.IsGamepadButtonPressed(self.gamepad, raylib.GAMEPAD_BUTTON_RIGHT_FACE_LEFT) then return true
	end if
	if self.keys == null then return false
	return raylib.IsKeyPressed(self.keys.magic)
end function

Controls.anyPressed = function
	return self.firePressed or self.magicPressed
end function

Controls.describe = function
	s = "Gamepad " + (self.gamepad + 1)
	if self.keys then s += " or " + self.keys.label
	return s
end function

//----------------------------------------------------------------------
// One Controls per hero, in hero order (Warrior, Valkyrie, Wizard, Elf).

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
	heroControls.push Controls.make(config.HERO_GAMEPAD[i], keySets[i])
end for
