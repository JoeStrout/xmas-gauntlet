// zoom_image.ms: save an enlarged copy of an image (or a piece of it), with
// hard pixel edges, for a close look at a sprite or tile sheet.
//
// Run from the project folder (no window needed):
//     ./raylib-miniscript gfx-work/zoom_image.ms IN.png OUT.png [SCALE] [X Y W H]
// SCALE defaults to 4; X Y W H crop to that rectangle first (in IN's pixels).
// Transparent areas are shown on a gray checkerboard.

args = shellArgs[1:]
if args.len < 2 then
	print "Usage: ./raylib-miniscript gfx-work/zoom_image.ms IN.png OUT.png [SCALE] [X Y W H]"
	exit 1
end if
img = raylib.LoadImage(args[0])
if img == null or img.width == 0 then
	print "Couldn't load " + args[0]
	exit 1
end if
scale = 4
if args.len > 2 then scale = args[2].val
if args.len > 6 then
	raylib.ImageCrop img, [args[3].val, args[4].val, args[5].val, args[6].val]
end if
w = img.width
h = img.height
// composite over a checkerboard, so transparency shows
out = raylib.GenImageChecked(w, h, 4, 4, [90, 90, 90, 255], [120, 120, 120, 255])
for y in range(0, h - 1)
	for x in range(0, w - 1)
		c = raylib.GetImageColor(img, x, y)
		if c.a == 0 then continue
		if c.a < 255 then
			d = raylib.GetImageColor(out, x, y)
			a = c.a / 255
			c = [round(c.r * a + d.r * (1 - a)), round(c.g * a + d.g * (1 - a)), round(c.b * a + d.b * (1 - a)), 255]
		else
			c = [c.r, c.g, c.b, 255]
		end if
		raylib.ImageDrawPixel out, x, y, c
	end for
end for
raylib.ImageResizeNN out, w * scale, h * scale
if raylib.ExportImage(out, args[1]) then print "Wrote " + args[1] else print "FAILED to write " + args[1]
exit
