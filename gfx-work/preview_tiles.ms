// preview_tiles.ms: draws a test map (gfx-work/preview_map.txt) in a
// theme's tile set, at the game's 2x zoom, with some characters and items
// on it for scale and contrast, and saves it as a PNG.
//
// Run from the project folder:
//     ./raylib-miniscript gfx-work/preview_tiles.ms THEME OUT.png
//     ./raylib-miniscript gfx-work/preview_tiles.ms all OUTDIR
// (the second makes OUTDIR/preview_THEME.png for every theme).  Make the
// theme's sheet first: ./raylib-miniscript gfx-work/tiles/THEME.ms

env.MS_IMPORT_PATH = env.MS_IMPORT_PATH + ":" + file.child(file.curdir, "assets")
import "util"
import "config"
import "sprites"
import "dungeon"

args = shellArgs[1:]
if args.len < 2 then
	print "Usage: ./raylib-miniscript gfx-work/preview_tiles.ms THEME|all OUT.png|OUTDIR"
	exit 1
end if
if args[0] == "all" then
	themes = sprites.THEME_NAMES
else if sprites.THEME_NAMES.indexOf(args[0]) == null then
	print "Unknown theme '" + args[0] + "' (themes: " + sprites.THEME_NAMES.join(", ") + ")"
	exit 1
else
	themes = [args[0]]
end if

lv = dungeon.load("gfx-work/preview_map.txt")
lv.webs[5 + 10 * 10000] = config.WEB_HP   // a web at column 5, row 10
W = lv.cols * config.TILE
H = lv.rows * config.TILE

raylib.SetConfigFlags raylib.FLAG_WINDOW_HIDDEN
raylib.InitWindow W, H, "tile preview"
sprites.loadAll "assets"
rt = raylib.LoadRenderTexture(W, H)

// things to show on the map: [sheet, col, row, map column, map row]
props = [["warrior", 0, 4, 3, 1], ["elf", 1, 2, 11, 8], ["valkyrie", 0, 6, 21, 10],
  ["gremlin", 0, 4, 5, 6], ["grinch", 3, 3, 13, 4], ["gingerbread", 0, 5, 17, 1],
  ["generators", 0, 1, 19, 7], ["items", 0, 0, 2, 12], ["items", 1, 0, 9, 10],
  ["items", 2, 0, 23, 1], ["items", 3, 0, 13, 12]]

for theme in themes
	if sprites.textures["tiles_" + theme] == null then
		print "No sheet for " + theme + "; skipping (run gfx-work/tiles/" + theme + ".ms)"
		continue
	end if
	config.THEME = theme
	raylib.BeginTextureMode rt
	raylib.ClearBackground raylib.BLACK
	// the same blending as the game: keeps the canvas opaque
	raylib.rlSetBlendFactorsSeparate raylib.RL_SRC_ALPHA, raylib.RL_ONE_MINUS_SRC_ALPHA,
	  raylib.RL_ONE, raylib.RL_ONE, raylib.RL_FUNC_ADD, raylib.RL_MAX
	raylib.BeginBlendMode raylib.BLEND_CUSTOM_SEPARATE
	lv.draw 0, 0, W - 1, H - 1
	lv.drawWebs 0, 0, W - 1, H - 1
	for p in props
		x = (p[3] + 0.5) * config.TILE
		y = (p[4] + 0.5) * config.TILE
		if sprites.sheets[p[0]].cell > config.TILE then y -= sprites.CHAR_FOOT_OFFSET
		sprites.draw p[0], p[1], p[2], x, y
	end for
	raylib.EndBlendMode
	raylib.EndTextureMode
	img = raylib.LoadImageFromTexture(rt.texture)
	raylib.ImageFlipVertical img
	raylib.ImageResizeNN img, W * 2, H * 2
	if args[0] == "all" then out = file.child(args[1], "preview_" + theme + ".png") else out = args[1]
	raylib.ExportImage img, out
	raylib.UnloadImage img
	print "Wrote " + out
end for
exit
