// audio.ms: sound effects, "dungeon master" voice clips, and music.
//
// All audio files are optional; anything missing is simply silent (and
// voice lines are still shown as captions).  See notes/audio-spec.md.
//
//   sfx/<name>.wav            -- sound effects (names in SFX_NAMES)
//   voice/<line>_<hero>.wav   -- hero-specific voice clip, e.g. needsFood_elf.wav
//   voice/<line>.wav          -- generic voice clip, used if no hero-specific one
//   music/<track>.ogg|mp3|wav -- recorded background music (tracks: title, level)
//   bgm/<track>.mid           -- chiptune music, played by bgm.ms if there's no
//                                recorded track of that name

SFX_NAMES = ["shoot", "hitEnemy", "enemyDie", "hitGenerator", "generatorDie",
  "playerHurt", "playerDie", "food", "treasure", "key", "potion", "door",
  "magic", "exit", "join", "continue", "hitWall", "wallBreak", "musket", "throw", "splat", "teleport", "teleportIn",
  "mutate", "fuse", "explode", "stuck", "webHit", "webBreak", "spark", "trap",
  "frostDrain", "frostClink", "frostShatter", "frostGone", "zap", "tagged", "kiss"]

// Voice lines: id -> caption.  "{hero}" is replaced by the hero's name.
VOICE_LINES = {}
VOICE_LINES.welcome = "Welcome, {hero}!"
VOICE_LINES.needsFood = "{hero} needs cookies, badly!"
VOICE_LINES.aboutToDie = "{hero} is about to die!"
VOICE_LINES.shotFood = "{hero} shot the cookies!"
VOICE_LINES.dontShootFood = "Don't shoot the cookies!"
VOICE_LINES.shotPotion = "{hero} shot a potion!"
VOICE_LINES["continue"] = "{hero}, will you continue?"
VOICE_LINES.levelStart = "Let's see you get out of this one!"
VOICE_LINES.doorsOpen = "All doors are now open!"
VOICE_LINES.wallsToExits = "All walls are now exits!"
VOICE_LINES.gameOver = "Game over. Merry Christmas!"
VOICE_LINES.nowIt = "{hero} is now It!"
VOICE_LINES.kiss = "A kiss under the mistletoe! Extra life!"

// Heroes that may have their own clip of a line (voice/<line>_<hero>.wav).
VOICE_HEROES = ["warrior", "valkyrie", "wizard", "elf"]

import "bgm"

ALIASES_PER_SOUND = 4   // how many copies of one sound may overlap

assetsDir = "."
sfx = {}            // name -> {"sounds":[...], "next":0}
voiceCache = {}     // file path -> Sound (or 0 if missing)
voiceQueue = []     // pending lines: {sound, caption}
currentVoice = null // the line now playing: {sound, caption, timeLeft}
music = null
musicName = ""

init = function(dir)
	outer.assetsDir = dir
	bgm.defaultDir = file.child(dir, "bgm")
	bgm.setVolume 0.6
	checkVoiceFiles
	for name in SFX_NAMES
		path = file.child(dir, "sfx/" + name + ".wav")
		if not file.exists(path) then continue
		snd = raylib.LoadSound(path)
		if snd == null then continue
		pool = [snd]
		for i in range(2, ALIASES_PER_SOUND, 1)
			pool.push raylib.LoadSoundAlias(snd)
		end for
		sfx[name] = {"sounds":pool, "next":0}
	end for
end function

// Play a sound effect.  pan: -1 (left) to 1 (right).
play = function(name, volume=1, pan=0)
	entry = mapGet(sfx, name)
	if entry == null then return
	snd = entry.sounds[entry.next]
	entry.next = (entry.next + 1) % entry.sounds.len
	raylib.SetSoundVolume snd, volume
	raylib.SetSoundPan snd, 0.5 - pan * 0.5   // raylib: 1 = left, 0 = right
	raylib.PlaySound snd
end function

// Play a sound effect for something at world position x, panned by where
// it is on screen.
playAt = function(name, x, volume=1)
	pan = ((x - game.camX) / config.WORLD_VIEW_W) * 2 - 1
	play name, volume, raylib.Clamp(pan, -1, 1) * 0.6
end function

// Quit with a list of any .wav file in voice/ that no voice line would ever
// play (usually a typo in its name).
checkVoiceFiles = function
	dir = file.child(assetsDir, "voice")
	if not file.exists(dir) then return
	known = {}
	for lineId in VOICE_LINES.indexes
		known[lineId + ".wav"] = 1
		for hero in VOICE_HEROES
			known[lineId + "_" + hero + ".wav"] = 1
		end for
	end for
	bad = []
	for name in file.children(dir)
		if name.lower[-4:] == ".wav" and not known.hasIndex(name) then bad.push name
	end for
	if not bad then return
	print "Unrecognized voice files in " + dir + ":"
	for name in bad
		print "  " + name
	end for
	print "Each must be <line>.wav or <line>_<hero>.wav, with a line from VOICE_LINES"
	print "and a hero from VOICE_HEROES (see audio.ms)."
	exit 1
end function

loadVoice = function(path)
	if voiceCache.hasIndex(path) then return voiceCache[path]
	snd = 0
	if file.exists(path) then snd = raylib.LoadSound(path)
	if snd == null then snd = 0
	voiceCache[path] = snd
	return snd
end function

// Queue a dungeon-master voice line.  heroName may be null.  Lines play
// one at a time, in order; delay is a pause (in seconds) before this one
// starts, after any line ahead of it has finished.
say = function(lineId, heroName=null, delay=0)
	caption = mapGet(VOICE_LINES, lineId, lineId)
	snd = 0
	if heroName then
		caption = caption.replace("{hero}", heroName)
		snd = loadVoice(file.child(assetsDir, "voice/" + lineId + "_" + heroName.lower + ".wav"))
	end if
	if not snd then snd = loadVoice(file.child(assetsDir, "voice/" + lineId + ".wav"))
	// don't let the queue pile up, or repeat what's already coming
	for q in voiceQueue
		if q.caption == caption then return
	end for
	if currentVoice and currentVoice.caption == caption then return
	if voiceQueue.len >= 3 then voiceQueue.pull
	voiceQueue.push {"sound":snd, "caption":caption, "delay":delay, "started":false}
end function

caption = function
	if currentVoice and currentVoice.started then return currentVoice.caption
	return ""
end function

playMusic = function(trackName)
	if trackName == musicName then return
	stopMusic
	outer.musicName = trackName
	for ext in [".ogg", ".mp3", ".wav"]
		path = file.child(assetsDir, "music/" + trackName + ext)
		if file.exists(path) then
			outer.music = raylib.LoadMusicStream(path)
			if music then
				raylib.SetMusicVolume music, 0.6
				raylib.PlayMusicStream music
			end if
			return
		end if
	end for
	if bgm.exists(trackName) then bgm.play trackName
end function

// The beat of the music now playing (see bgm.beatInfo).  For recorded
// music, or none, it is a steady 120 bpm in 4/4.
musicBeat = function
	info = bgm.beatInfo
	if info then return info
	beat = time * 2
	return {"beat":beat, "measure":floor(beat / 4), "beatInMeasure":beat % 4, "perMeasure":4}
end function

stopMusic = function
	if music then
		raylib.StopMusicStream music
		raylib.UnloadMusicStream music
	end if
	outer.music = null
	outer.musicName = ""
	bgm.stop
end function

// Pause and resume the music (for the game's pause).
pause = function
	if music then raylib.PauseMusicStream music
	bgm.pause
end function

resume = function
	if music then raylib.ResumeMusicStream music
	bgm.resume
end function

update = function(dt)
	if music then raylib.UpdateMusicStream music
	bgm.update
	if currentVoice == null and voiceQueue then
		v = voiceQueue.pull
		v.timeLeft = 2.5
		outer.currentVoice = v
	end if
	if currentVoice == null then return
	v = currentVoice
	if not v.started then
		// wait out the line's delay; no sound or caption until it starts
		v.delay -= dt
		if v.delay > 0 then return
		v.started = true
		if v.sound then raylib.PlaySound v.sound
	end if
	v.timeLeft -= dt
	stillPlaying = false
	if v.sound then stillPlaying = raylib.IsSoundPlaying(v.sound)
	if v.timeLeft <= 0 and not stillPlaying then outer.currentVoice = null
end function
