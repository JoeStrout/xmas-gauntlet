# A Very Gauntlet Christmas

A Christmas-themed Gauntlet-style game for 1–4 players on gamepads, written in
MiniScript 2 for raylib-miniscript. Design notes: `notes/gd-notes.md`.

## Running

From this folder:

- `./raylib-miniscript`: run the game (it loads `assets/main.ms`)
- `./raylib-miniscript assets/main.ms --level N --theme NAME`: the game, starting on level N and/or drawing every level in one tile-set theme (either option alone is fine; the headless test accepts them too)
- `./raylib-miniscript tools/headless_test.ms [frames] [seed]`: run game logic with no window, using stubbed drawing and scripted/random input. Run this after code changes.
- `./raylib-miniscript tools/headless_test.ms 1600 1 --visual DIR`: the same scripted input, but with a real window, saving 1920×1080 screenshots to DIR (use the scratchpad). Use this to check rendering.
- `./raylib-miniscript tools/check_levels.ms [level]`: check that no level can trap the players, whatever doors they spend their keys on. Run this after editing a level.
- `./raylib-miniscript tools/inputCheck.ms`: watch all gamepads and report each button press or axis push (gamepad index, button/axis number and raylib name), in the window and the terminal
- `./raylib-miniscript gfx-work/make_standin_art.ms`: regenerate stand-in sprite sheets for characters, items, shots and effects (no window needed)
- `./raylib-miniscript gfx-work/tiles/THEME.ms`: regenerate one theme's tile sheet, `assets/sprites/tiles_THEME.png` (themes: `sprites.THEME_NAMES`; shared code in `gfx-work/tilekit.ms`)
- `./raylib-miniscript gfx-work/preview_tiles.ms THEME OUT.png` (or `all OUTDIR`): draw a test map in a theme's tiles, with some characters for scale (use the scratchpad)
- `./raylib-miniscript gfx-work/zoom_image.ms IN.png OUT.png [SCALE] [X Y W H]`: save an enlarged (and optionally cropped) copy of an image, for a close look at a sheet (no window needed)
- `./raylib-miniscript tools/make_standin_sounds.ms [NAME ...]`: regenerate stand-in sound effects (all of them, or just the ones named)
- `./raylib-miniscript assets/bgm.ms`: chiptune jukebox for the MIDI songs in `assets/bgm` (`--info` prints song stats with no window; `--wav NAME OUT.wav [SECONDS]` renders a song to a file)

`raylib-miniscript` is a symlink to the engine build in `../raylib-miniscript`;
its API is in `../raylib-miniscript/API_DOC.md`.

## Code layout (`assets/`)

- `main.ms`: the `game` global (state, lists of actors, camera, spatial grid), main loop, rendering to a 1920×1080 canvas
- `config.ms`: tunable constants
- `util.ms`: installs `min`, `max` as globals, and imports `mapUtil` (`map.get(key, default)`)
- `sprites.ms`: sprite sheet layouts (shared with the art tool) and drawing
- `input.ms`: per-hero controls (the gamepad bound to that hero, plus optional keyboard), per-gamepad controls, and gamepad mappings for pads GLFW doesn't know
- `joining.ms`: players claiming heroes with any gamepad (title-screen cursors and start countdown, mid-game joining)
- `howto.ms`: the How to Play screen (controls, monster and pickup tables), shown after the title screen sits idle (`config.HOWTO_IDLE_TIME`)
- `audio.ms`: sound effects, voice lines with captions, music
- `bgm.ms`: background music synthesized live from MIDI files (`bgm.play name`, then `bgm.update` every frame); runs on its own as a jukebox
- `dungeon.ms`: level file parsing, tile queries, tile drawing (each level's `;theme:` picks its tile sheet)
- `actors.ms`: players, enemies, generators, shots, items, effects. Collision uses a Gauntlet-style occupancy grid (`Actor.blockerAt`, `claimCells`, `tryMove`): always move actors with `tryMove` or `place`, and call `releaseCells` when one leaves play, or the grid goes stale. The headless test checks the grid's invariants.
- `hud.ms`: status panel and on-screen messages
- `fonts.ms`: the two fonts (`fonts.title`, Luminari, for titles and headings, in mixed case; `fonts.text`, MiniMicroFont, for everything else) and `fonts.draw`/`drawCentered`/`width`. Never use raylib's built-in font (`DrawText`, `MeasureText`); the headless test fails if anything does.
- `lib/`: modules copied from the engine's standard library (`../raylib-miniscript/assets/lib`), e.g. `dateTime` (clock: `dateTime.now(format)`) and `mapUtil`; copy in others as needed. `import` finds them here because the `raylib-miniscript` symlink makes `$MS_EXE_DIR/assets/lib` this folder.
- `levels/levelNN.txt`: ASCII maps (the legend, including `;define`, `;trap` and teleporter links, is in the header of `dungeon.ms`)

## MiniScript 2 gotchas found so far

- No built-in `min`, `max`, `map.get` (use `mapUtil`'s), `map.clear` or `string.trim`.
- `continue` is a keyword, so `map.continue` doesn't parse; use `map["continue"]`.
- `print a, b` treats `b` as the line delimiter, not a second value.
- End scripts with `exit` so the window closes cleanly. A module that can also run on its own checks `refEquals(locals, globals)` and exits only in that branch.
- Colors are lists, `[r, g, b, a]`; there is no `raylib.Color` constructor.
- Opening a window needs the command to start with `./raylib-miniscript` (it's in `sandbox.excludedCommands` in `.claude/settings.local.json`); don't wrap it in `cd` or `timeout`, and don't pipe or redirect its output (any of those makes it run sandboxed, and the window hangs). Image-only drawing (`ImageDraw*`) works even inside the sandbox.
