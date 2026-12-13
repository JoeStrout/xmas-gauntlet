// inputCheck.ms: watches every gamepad, and reports each button press and
// each axis push (stick, d-pad on pads that report it as an axis, trigger)
// with the gamepad's index and the button or axis number and name.
// It installs the game's gamepad mappings (input.GAMEPAD_MAPPINGS) first,
// so it shows what the game will see.
// Reports go both to the window and to the terminal.  The window also
// shows each pad's live axis values and held buttons.
//
// Run from the project folder:
//     ./raylib-miniscript tools/inputCheck.ms
// Esc (or closing the window) quits.

env.MS_IMPORT_PATH = env.MS_IMPORT_PATH + ":" + file.child(file.curdir, "assets")
import "util"
import "fonts"
import "mapUtil"
import "config"
import "input"   // (for its gamepad mappings)

MAX_PADS = 8
MAX_BUTTONS = 32
MAX_AXES = 8
AXIS_THRESHOLD = 0.5   // how far from its resting value an axis must move
LOG_LINES = 18

W = 1280
H = 800

// Names for button and axis numbers, from raylib's own constants.
buttonNames = {}
axisNames = {}
for kv in raylib
	if kv.key isa string and kv.key.indexOf("GAMEPAD_BUTTON_") == 0 then
		buttonNames[kv.value] = kv.key[15:]
	else if kv.key isa string and kv.key.indexOf("GAMEPAD_AXIS_") == 0 then
		axisNames[kv.value] = kv.key[13:]
	end if
end for

buttonName = function(b)
	return buttonNames.get(b, "?")
end function
axisName = function(a)
	return axisNames.get(a, "?")
end function

// Per-pad state: was it connected, frames left before reporting starts,
// each axis's resting value (learned in those frames), and which axes
// are pushed.
SETTLE_FRAMES = 30
connected = [false] * MAX_PADS
settleFrames = [0] * MAX_PADS
restValue = []
axisPushed = []
for i in range(0, MAX_PADS - 1)
	restValue.push [0] * MAX_AXES
	axisPushed.push [0] * MAX_AXES
end for

logLines = []
report = function(s)
	print s
	logLines.push s
	if logLines.len > LOG_LINES then logLines.remove 0
end function

fmt = function(x)
	s = str(round(x, 2))
	if x >= 0 then s = "+" + s
	return s
end function

checkPad = function(i)
	if not raylib.IsGamepadAvailable(i) then
		if connected[i] then report "Gamepad " + i + " disconnected"
		connected[i] = false
		return
	end if
	axisCount = min(raylib.GetGamepadAxisCount(i), MAX_AXES)
	if not connected[i] then
		connected[i] = true
		settleFrames[i] = SETTLE_FRAMES
		report "Gamepad " + i + " connected: """ + raylib.GetGamepadName(i).trim + """, " + axisCount + " axes"
	end if
	if settleFrames[i] > 0 then
		// Still learning where the axes rest (the first readings can be 0
		// before the pad is polled, though triggers rest at -1).
		settleFrames[i] -= 1
		for a in range(0, axisCount - 1, 1)
			restValue[i][a] = round(raylib.GetGamepadAxisMovement(i, a))
			axisPushed[i][a] = 0
		end for
		return
	end if
	for b in range(1, MAX_BUTTONS - 1)
		if raylib.IsGamepadButtonPressed(i, b) then
			report "Gamepad " + i + ": button " + b + " (" + buttonName(b) + ")"
		end if
	end for
	for a in range(0, axisCount - 1, 1)
		d = raylib.GetGamepadAxisMovement(i, a) - restValue[i][a]
		dir = 0
		if d > AXIS_THRESHOLD then dir = 1
		if d < -AXIS_THRESHOLD then dir = -1
		if dir != 0 and dir != axisPushed[i][a] then
			sign = "+"
			if dir < 0 then sign = "-"
			report "Gamepad " + i + ": axis " + a + sign + " (" + axisName(a) + ")"
		end if
		axisPushed[i][a] = dir
	end for
end function

drawPadStatus = function(i, x, y)
	if not connected[i] then
		fonts.draw fonts.text, i + ": (none)", x, y, 22, raylib.GRAY
		return
	end if
	s = i + ":"
	for a in range(0, min(raylib.GetGamepadAxisCount(i), MAX_AXES) - 1, 1)
		s += "  " + a + "=" + fmt(raylib.GetGamepadAxisMovement(i, a))
	end for
	held = []
	for b in range(1, MAX_BUTTONS - 1)
		if raylib.IsGamepadButtonDown(i, b) then held.push b
	end for
	if held then s += "   buttons: " + held.join(", ")
	fonts.draw fonts.text, s, x, y, 22, raylib.WHITE
end function

// string.trim doesn't exist; this one is just for pad names.
string.trim = function
	s = self
	while s and s[0] == " "
		s = s[1:]
	end while
	while s and s[-1] == " "
		s = s[:-1]
	end while
	return s
end function

raylib.SetConfigFlags raylib.FLAG_WINDOW_RESIZABLE
raylib.InitWindow W, H, "Gamepad input check"
raylib.SetTargetFPS 60
raylib.SetExitKey raylib.KEY_ESCAPE
input.installMappings
fonts.load file.child(file.curdir, "assets")
print "Watching gamepads.  Press buttons; Esc quits."

while not raylib.WindowShouldClose
	for i in range(0, MAX_PADS - 1)
		checkPad i
	end for

	raylib.BeginDrawing
	raylib.ClearBackground [20, 24, 40, 255]
	fonts.draw fonts.text, "Gamepad input check (Esc quits)", 30, 20, 30, raylib.GOLD
	fonts.draw fonts.text, "Live axis values and held buttons:", 30, 70, 22, raylib.LIGHTGRAY
	for i in range(0, MAX_PADS - 1)
		drawPadStatus i, 50, 100 + i * 28
	end for
	y = 100 + MAX_PADS * 28 + 20
	fonts.draw fonts.text, "Presses:", 30, y, 22, raylib.LIGHTGRAY
	for j in logLines.indexes
		fonts.draw fonts.text, logLines[j], 50, y + 30 + j * 26, 22, raylib.WHITE
	end for
	raylib.EndDrawing
end while

raylib.CloseWindow
exit
