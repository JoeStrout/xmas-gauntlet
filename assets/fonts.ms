// fonts.ms: the game's two fonts, and helpers for drawing text with them.
// (Nothing should use raylib's built-in font: always draw text through here.)
//
//   fonts.title  Luminari: big, decorative text (the game's title, "Level 1",
//                level names, "Game Over").  Looks best in mixed case.
//   fonts.text   MiniMicroFont: plain, legible text (scores, prompts,
//                captions, labels).
//
// Call fonts.load once the window is open, then:
//   fonts.draw font, s, x, y, size, color          (x, y: top left)
//   fonts.drawCentered font, s, cx, y, size, color (cx: center)
//   fonts.width(font, s, size)

TITLE_FILE = "fonts/Luminari.ttf"
TEXT_FILE = "fonts/MiniMicroFont.ttf"
TITLE_LOAD_SIZE = 128   // glyph size in the atlas; drawing scales from this
TEXT_LOAD_SIZE = 64

title = null
text = null

loadOne = function(path, size)
	f = raylib.LoadFontEx(path, size)
	if f == null then
		print "Missing font: " + path
		return null
	end if
	// Mipmaps plus trilinear filtering keep small sizes smooth, too.
	raylib.GenTextureMipmaps f.texture
	raylib.SetTextureFilter f.texture, raylib.TEXTURE_FILTER_TRILINEAR
	return f
end function

load = function(assetsDir)
	outer.title = loadOne(file.child(assetsDir, TITLE_FILE), TITLE_LOAD_SIZE)
	outer.text = loadOne(file.child(assetsDir, TEXT_FILE), TEXT_LOAD_SIZE)
end function

width = function(font, s, size)
	return raylib.MeasureTextEx(font, s, size, 0).x
end function

draw = function(font, s, x, y, size, color)
	raylib.DrawTextEx font, s, [x, y], size, 0, color
end function

drawCentered = function(font, s, cx, y, size, color)
	raylib.DrawTextEx font, s, [cx - width(font, s, size) / 2, y], size, 0, color
end function
