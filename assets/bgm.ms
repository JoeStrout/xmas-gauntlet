// bgm.ms: chiptune background music, synthesized live from MIDI files.
//
// Songs are standard MIDI files (assets/bgm/*.mid).  Each note is played by
// a simple synthesized voice (by default a 25% pulse wave for the melody and
// a stepped, NES-style triangle wave for the other parts),
// and the General MIDI drum channel (channel 10) becomes noise bursts and
// pitch-swept "thumps".  The samples are made in MiniScript and fed to a
// raylib audio stream, a buffer at a time.
//
// Use from the game:
//
//     import "bgm"
//     bgm.play "jngbell1"        // a name in assets/bgm, a path, or a Song
//     ...
//     bgm.update                 // call once per frame
//
//   bgm.load(pathOrName)  parse a MIDI file into a Song (cached)
//   bgm.play song, loop=true, restart=false, tempo=null
//                         start a song; if it is already playing, it carries
//                         on (unless restart is true).  A song name may end
//                         with a tempo: "peanuts 0.9" plays 10% slower
//   bgm.setTempo t        change the playback speed (1 = as written)
//   bgm.exists(spec)      whether a song name (with or without tempo) is found
//   bgm.update            keep the audio stream fed; call every frame
//   bgm.stop / bgm.pause / bgm.resume
//   bgm.setVolume v       master volume, 0 to 1
//   bgm.isPlaying         true while a song plays (and is not paused)
//   bgm.position          seconds into the current song (as heard)
//   bgm.beatInfo          the beat being heard: {beat, measure,
//                         beatInMeasure, perMeasure}, or null
//   bgm.songNames(dir)    names of the .mid files in a folder
//
// Run on its own, it is a jukebox for trying the songs:
//
//     ./raylib-miniscript assets/bgm.ms                 (window with a menu)
//     ./raylib-miniscript assets/bgm.ms --info          (song stats; no window)
//     ./raylib-miniscript assets/bgm.ms --wav NAME OUT.wav [SECONDS]
//                                                       (render to a file)

import "mapUtil"   // map.get

SAMPLE_RATE = 22050
BUFFER_FRAMES = 2048    // samples per stream buffer (raylib keeps two)
SAMPLES_PER_UPDATE = 512  // samples made ahead on each update call
MAX_VOICES = 16         // notes that can sound at once
CHUNK = 64              // envelopes and events are updated every CHUNK samples
VOICE_GAIN = 0.18       // loudness of one full-velocity note
DRUM_CHANNEL = 9        // MIDI channel 10, counting from 0
BEND_RANGE = 2          // pitch-bend range, in semitones

// Waveforms for melodic notes: "mixed" (pulse for the highest-pitched channel
// in the song, triangle for the rest), "triangle" (stepped, like the NES), or
// "pulse" (25% duty square).
waveMode = "mixed"
WAVE_MODES = ["mixed", "triangle", "pulse"]

// Envelope for melodic notes
ATTACK_TIME = 0.005     // seconds from silence to full
DECAY_TIME = 0.4        // seconds (time constant) to fall toward SUSTAIN_LEVEL
SUSTAIN_LEVEL = 0.6
RELEASE_TIME = 0.06     // seconds from full to silence after note-off

defaultDir = file.child(env.MS_SCRIPT_DIR, "bgm")

// 32-step triangle, levels 0-15 (like the NES triangle channel), as -1 to 1
TRI_TABLE = []
for i in range(0, 31)
	if i < 16 then lvl = 15 - i else lvl = i - 16
	TRI_TABLE.push lvl / 7.5 - 1
end for

//======================================================================
// MIDI file parsing
//======================================================================

// A Song: events (each [seconds, kind, channel, data1, data2]) in time order,
// plus some facts about it.  kind: "on", "off", "cc", "bend", "prog".
Song = {}
Song.name = ""
Song.path = ""
Song.events = null
Song.length = 0        // seconds to the last event
Song.channels = null   // channel -> number of notes
Song.topChannel = -1   // melodic channel with the highest average pitch
Song.maxPolyphony = 0
Song.trackNames = null
Song.division = 96     // ticks per quarter note
Song.tempoMap = null   // [seconds, tick, secondsPerTick] at each tempo change
Song.meters = null     // time signatures: {tick, perMeasure, ticksPerBeat,
                       //   beat, measure} (where each starts, counted from 0)

// Record the time signatures (4/4 if the file gives none), working out
// the beat and measure number where each one starts.
Song.setMeters = function(meters)
	if not meters or meters[0].tick > 0 then
		meters.insert 0, {"tick":0, "perMeasure":4, "ticksPerBeat":self.division}
	end if
	meters[0].beat = 0
	meters[0].measure = 0
	for i in range(1, meters.len - 1, 1)
		prev = meters[i - 1]
		m = meters[i]
		beats = (m.tick - prev.tick) / prev.ticksPerBeat
		m.beat = prev.beat + beats
		m.measure = prev.measure + ceil(beats / prev.perMeasure - 0.001)
	end for
	self.meters = meters
end function

// Where we are in the music at a given time (in song seconds): a map with
//   beat         beats since the start (fractional)
//   measure      measure number, from 0
//   beatInMeasure  beat within the measure, from 0 (fractional)
//   perMeasure   beats in this measure
Song.beatAt = function(seconds)
	if seconds < 0 then seconds = 0
	seg = self.tempoMap[0]
	for t in self.tempoMap
		if t[0] > seconds then break
		seg = t
	end for
	tick = seg[1] + (seconds - seg[0]) / seg[2]
	m = self.meters[0]
	for mm in self.meters
		if mm.tick > tick then break
		m = mm
	end for
	beats = (tick - m.tick) / m.ticksPerBeat
	measures = floor(beats / m.perMeasure)
	info = {}
	info.beat = m.beat + beats
	info.measure = m.measure + measures
	info.beatInMeasure = beats - measures * m.perMeasure
	info.perMeasure = m.perMeasure
	return info
end function

songCache = {}

Reader = {}
Reader.data = null
Reader.pos = 0
Reader.byte = function
	b = self.data.byte(self.pos)
	self.pos += 1
	return b
end function
Reader.u16 = function
	return self.byte * 256 + self.byte
end function
Reader.u32 = function
	return self.u16 * 65536 + self.u16
end function
Reader.vlq = function
	result = 0
	while true
		b = self.byte
		result = result * 128 + (b % 128)
		if b < 128 then return result
	end while
end function
Reader.tag = function
	s = ""
	for i in range(1, 4)
		s += char(self.byte)
	end for
	return s
end function
Reader.text = function(n)
	s = ""
	for i in range(1, n, 1)
		b = self.byte
		if b >= 32 and b < 127 then s += char(b)
	end for
	return s
end function

// Find a song file from a name ("deck"), file name ("deck.mid") or path.
resolvePath = function(pathOrName)
	if file.exists(pathOrName) then return pathOrName
	p = file.child(defaultDir, pathOrName)
	if file.exists(p) then return p
	if file.exists(p + ".mid") then return p + ".mid"
	return null
end function

load = function(pathOrName)
	path = resolvePath(pathOrName)
	if path == null then
		print "bgm: no such song: " + pathOrName
		return null
	end if
	if songCache.hasIndex(path) then return songCache[path]
	song = parseMidi(path)
	if song then songCache[path] = song
	return song
end function

parseMidi = function(path)
	data = file.loadRaw(path)
	if data == null then
		print "bgm: can't read " + path
		return null
	end if
	r = new Reader
	r.data = data
	if r.tag != "MThd" then
		print "bgm: not a MIDI file: " + path
		return null
	end if
	hdrLen = r.u32
	format = r.u16
	trackCount = r.u16
	division = r.u16
	r.pos = 8 + hdrLen

	// Collect raw events from every track: [tick, priority, kind, a, b, c].
	// priority orders events at the same tick: tempo, controls, offs, ons.
	raw = []
	trackNames = []
	for t in range(1, trackCount, 1)
		if r.pos + 8 > data.len then break
		tag = r.tag
		trackLen = r.u32
		trackEnd = r.pos + trackLen
		if tag != "MTrk" then
			r.pos = trackEnd
			continue
		end if
		tick = 0
		status = 0
		while r.pos < trackEnd
			tick += r.vlq
			b = r.byte
			if b < 128 then
				// running status: b is the first data byte
				r.pos -= 1
				b = status
			end if
			if b == 255 then
				metaType = r.byte
				n = r.vlq
				if metaType == 81 and n == 3 then
					usPerQuarter = r.byte * 65536 + r.byte * 256 + r.byte
					raw.push [tick, 0, "tempo", usPerQuarter, 0, 0]
				else if metaType == 88 and n >= 2 then
					// time signature: beats per measure, beat unit (2^d)
					num = r.byte
					den = 2 ^ r.byte
					r.pos += n - 2
					raw.push [tick, 0, "timesig", num, den, 0]
				else if metaType == 3 then
					trackNames.push r.text(n)
				else if metaType == 47 then
					r.pos += n
					break
				else
					r.pos += n
				end if
				continue
			end if
			if b == 240 or b == 247 then
				r.pos += r.vlq     // sysex: skip
				continue
			end if
			status = b
			kind = floor(b / 16)
			chan = b % 16
			if kind == 12 or kind == 13 then
				d1 = r.byte
				if kind == 12 then raw.push [tick, 1, "prog", chan, d1, 0]
				continue
			end if
			d1 = r.byte
			d2 = r.byte
			if kind == 9 and d2 > 0 then
				raw.push [tick, 3, "on", chan, d1, d2]
			else if kind == 8 or kind == 9 then
				raw.push [tick, 2, "off", chan, d1, 0]
			else if kind == 11 then
				raw.push [tick, 1, "cc", chan, d1, d2]
			else if kind == 14 then
				raw.push [tick, 1, "bend", chan, d2 * 128 + d1 - 8192, 0]
			end if
		end while
		r.pos = trackEnd
	end for

	// Sort by tick, then priority (stable enough: ties keep file order mostly)
	for i in raw.indexes
		raw[i].push i
	end for
	keyed = []
	for e in raw
		keyed.push {"k": e[0] * 4 + e[1] + e[6] / (raw.len + 1), "e": e}
	end for
	keyed.sort "k"

	// Convert ticks to seconds through the tempo changes
	smpte = division >= 32768
	if smpte then
		fps = 256 - floor(division / 256)
		secPerTick = 1 / (fps * (division % 256))
	else
		secPerTick = 0.5 / division      // 120 bpm until told otherwise
	end if
	lastTick = 0
	seconds = 0
	song = new Song
	song.name = file.name(path) - ".mid"
	song.path = path
	song.events = []
	song.channels = {}
	song.trackNames = trackNames
	song.tempoMap = [[0, 0, secPerTick]]
	if smpte then division = 0.5 / secPerTick   // no beats in the file: call it 120 bpm
	song.division = division
	meters = []
	pitchSum = {}
	held = 0
	for item in keyed
		e = item.e
		seconds += (e[0] - lastTick) * secPerTick
		lastTick = e[0]
		if e[2] == "tempo" then
			if not smpte then secPerTick = e[3] / 1000000 / division
			if song.tempoMap[-1][1] == e[0] then song.tempoMap.pop
			song.tempoMap.push [seconds, e[0], secPerTick]
			continue
		end if
		if e[2] == "timesig" then
			if meters and meters[-1].tick == e[0] then meters.pop
			meters.push {"tick":e[0], "perMeasure":e[3], "ticksPerBeat":division * 4 / e[4]}
			continue
		end if
		song.events.push [seconds, e[2], e[3], e[4], e[5]]
		if e[2] == "on" then
			c = e[3]
			song.channels[c] = song.channels.get(c, 0) + 1
			pitchSum[c] = pitchSum.get(c, 0) + e[4]
			held += 1
			if held > song.maxPolyphony then song.maxPolyphony = held
		else if e[2] == "off" then
			if held > 0 then held -= 1
		end if
	end for
	song.length = seconds
	song.setMeters meters
	best = -1
	for c in song.channels.indexes
		if c == DRUM_CHANNEL then continue
		avg = pitchSum[c] / song.channels[c]
		if avg > best then
			best = avg
			song.topChannel = c
		end if
	end for
	return song
end function

//======================================================================
// Synthesizer
//======================================================================

noteFreq = function(note)
	return 440 * 2 ^ ((note - 69) / 12)
end function

// One sounding note.  stage: "attack", "decay", "release", or "done".
Voice = {}
Voice.chan = 0
Voice.note = 0
Voice.wave = "triangle"   // "triangle", "pulse", "noise", or "thump"
Voice.phase = 0
Voice.inc = 0             // phase step per sample
Voice.baseInc = 0         // inc before pitch bend
Voice.velGain = 1
Voice.level = 0           // envelope level, 0 to 1
Voice.stage = "attack"
Voice.held = true         // key still down (or sustained by the pedal)
Voice.age = 0             // samples since note-on
Voice.decayPerChunk = 1   // drums: level multiplier per chunk
Voice.sweep = 1           // thump: inc multiplier per chunk
Voice.hold = 1            // noise: samples per random value
Voice.noiseVal = 0
Voice.noiseCount = 0
Voice.gain = 0            // last output gain (for smooth ramps)

// Channel state
Channel = {}
Channel.volume = 100/127
Channel.expression = 1
Channel.bend = 1          // frequency multiplier
Channel.sustain = false

synth = {}
synth.voices = []
synth.channels = []
synth.song = null
synth.eventIndex = 0
synth.sample = 0          // song position, in samples at the song's own tempo
synth.tempo = 1           // playback speed: 0.9 is 10% slower
synth.endSample = 0
synth.loop = true
synth.done = false

synth.reset = function
	self.voices = []
	self.channels = []
	for i in range(0, 15)
		self.channels.push new Channel
	end for
	self.eventIndex = 0
	self.sample = 0
	self.done = false
end function

synth.start = function(song, loop)
	self.reset
	self.song = song
	self.loop = loop
	self.endSample = round((song.length + 1) * SAMPLE_RATE)
end function

synth.waveFor = function(chan)
	if waveMode == "pulse" then return "pulse"
	if waveMode == "mixed" and chan == self.song.topChannel then return "pulse"
	return "triangle"
end function

synth.addVoice = function(v)
	if self.voices.len >= MAX_VOICES then
		// steal: the oldest released note, else the oldest note
		victim = -1
		for i in self.voices.indexes
			if self.voices[i].stage == "release" then
				victim = i
				break
			end if
		end for
		if victim < 0 then victim = 0
		self.voices.remove victim
	end if
	self.voices.push v
end function

synth.noteOn = function(chan, note, vel)
	v = new Voice
	v.chan = chan
	v.note = note
	v.velGain = (vel / 127) * VOICE_GAIN
	if chan == DRUM_CHANNEL then
		self.setupDrum v, note
	else
		// a repeated note on the same channel replaces the old one
		for i in range(self.voices.len - 1, 0, -1)
			old = self.voices[i]
			if old.chan == chan and old.note == note then self.voices.remove i
		end for
		v.wave = self.waveFor(chan)
		v.baseInc = noteFreq(note) / SAMPLE_RATE
		v.inc = v.baseInc * self.channels[chan].bend
		if v.wave == "pulse" then v.velGain *= 0.55   // pulses sound louder
	end if
	self.addVoice v
end function

// Drum sounds, by General MIDI drum note
synth.setupDrum = function(v, note)
	v.level = 1
	v.stage = "decay"
	v.held = false
	decayTime = 0.1
	if note == 35 or note == 36 then
		// kick: a fast downward sweep
		v.wave = "thump"
		v.baseInc = 120 / SAMPLE_RATE
		v.sweep = 0.93
		decayTime = 0.12
		v.velGain *= 1.6
	else if note == 41 or note == 43 or note == 45 or note == 47 or note == 48 or note == 50 then
		// toms: sweeps pitched by the note
		v.wave = "thump"
		v.baseInc = (80 + (note - 41) * 18) / SAMPLE_RATE
		v.sweep = 0.97
		decayTime = 0.15
		v.velGain *= 1.3
	else if note == 38 or note == 40 or note == 37 or note == 39 then
		// snare, side stick, clap
		v.wave = "noise"
		v.hold = 2
		decayTime = 0.09
		v.velGain *= 0.8
	else if note == 42 or note == 44 then
		// closed / pedal hi-hat
		v.wave = "noise"
		v.hold = 1
		decayTime = 0.025
		v.velGain *= 0.45
	else if note == 46 then
		v.wave = "noise"
		v.hold = 1
		decayTime = 0.12
		v.velGain *= 0.4
	else if note == 49 or note == 52 or note == 55 or note == 57 then
		// crashes
		v.wave = "noise"
		v.hold = 1
		decayTime = 0.4
		v.velGain *= 0.35
	else if note == 51 or note == 53 or note == 59 then
		// rides
		v.wave = "noise"
		v.hold = 1
		decayTime = 0.15
		v.velGain *= 0.3
	else
		// everything else (bells, shakers, woodblocks...): a short tick
		v.wave = "noise"
		v.hold = 1
		decayTime = 0.04
		v.velGain *= 0.4
	end if
	v.inc = v.baseInc
	v.decayPerChunk = exp(-CHUNK / (decayTime * SAMPLE_RATE))
end function

exp = function(x)
	return 2.718281828459045 ^ x
end function

synth.noteOff = function(chan, note)
	if chan == DRUM_CHANNEL then return
	sustained = self.channels[chan].sustain
	for v in self.voices
		if v.chan == chan and v.note == note and v.held then
			v.held = false
			if not sustained then v.stage = "release"
		end if
	end for
end function

synth.allNotesOff = function(chan)
	for v in self.voices
		if v.chan == chan and v.chan != DRUM_CHANNEL then
			v.held = false
			v.stage = "release"
		end if
	end for
end function

synth.controlChange = function(chan, num, value)
	ch = self.channels[chan]
	if num == 7 then
		ch.volume = value / 127
	else if num == 11 then
		ch.expression = value / 127
	else if num == 64 then
		ch.sustain = value >= 64
		if not ch.sustain then
			// pedal up: release notes whose keys are already up
			for v in self.voices
				if v.chan == chan and not v.held and v.stage != "release" and v.wave != "noise" and v.wave != "thump" then
					v.stage = "release"
				end if
			end for
		end if
	else if num == 120 or num == 123 then
		self.allNotesOff chan
	else if num == 121 then
		ch.volume = 100/127
		ch.expression = 1
		ch.bend = 1
		ch.sustain = false
	end if
end function

synth.pitchBend = function(chan, amount)
	ch = self.channels[chan]
	ch.bend = 2 ^ (amount / 8192 * BEND_RANGE / 12)
	for v in self.voices
		if v.chan == chan and v.wave != "noise" and v.wave != "thump" then v.inc = v.baseInc * ch.bend
	end for
end function

synth.handleEvent = function(e)
	kind = e[1]
	if kind == "on" then
		self.noteOn e[2], e[3], e[4]
	else if kind == "off" then
		self.noteOff e[2], e[3]
	else if kind == "cc" then
		self.controlChange e[2], e[3], e[4]
	else if kind == "bend" then
		self.pitchBend e[2], e[3]
	end if
end function

// Advance a voice's envelope by one chunk; return its new output gain.
synth.envelope = function(v, ch)
	if v.wave == "noise" or v.wave == "thump" then
		v.level *= v.decayPerChunk
		if v.wave == "thump" then v.inc *= v.sweep
		if v.level < 0.002 then v.stage = "done"
	else if v.stage == "attack" then
		v.level += CHUNK / (ATTACK_TIME * SAMPLE_RATE)
		if v.level >= 1 then
			v.level = 1
			v.stage = "decay"
		end if
	else if v.stage == "decay" then
		v.level = SUSTAIN_LEVEL + (v.level - SUSTAIN_LEVEL) * exp(-CHUNK / (DECAY_TIME * SAMPLE_RATE))
	else if v.stage == "release" then
		v.level -= CHUNK / (RELEASE_TIME * SAMPLE_RATE)
		if v.level <= 0 then
			v.level = 0
			v.stage = "done"
		end if
	end if
	return v.level * v.velGain * ch.volume * ch.expression
end function

// Add n samples of voice v into buf, starting at index start, with the
// gain ramping smoothly from its last value to newGain.
renderVoice = function(v, buf, start, n, newGain)
	g = v.gain
	dg = (newGain - g) / n
	ph = v.phase
	inc = v.inc
	if v.wave == "triangle" then
		tbl = TRI_TABLE
		for i in range(start, start + n - 1)
			ph += inc
			if ph >= 1 then ph -= 1
			g += dg
			buf[i] += tbl[ph * 32] * g
		end for
	else if v.wave == "pulse" then
		for i in range(start, start + n - 1)
			ph += inc
			if ph >= 1 then ph -= 1
			g += dg
			if ph < 0.25 then buf[i] += g else buf[i] -= g
		end for
	else if v.wave == "thump" then
		tbl = TRI_TABLE
		for i in range(start, start + n - 1)
			ph += inc
			if ph >= 1 then ph -= 1
			g += dg
			buf[i] += tbl[ph * 32] * g
		end for
	else
		// noise: a new random value every v.hold samples
		val = v.noiseVal
		count = v.noiseCount
		hold = v.hold
		for i in range(start, start + n - 1)
			count -= 1
			if count <= 0 then
				val = rnd * 2 - 1
				count = hold
			end if
			g += dg
			buf[i] += val * g
		end for
		v.noiseVal = val
		v.noiseCount = count
	end if
	v.phase = ph
	v.gain = newGain
end function

// Make n samples of the song.  Returns a list of floats.
synth.render = function(n)
	buf = [0] * n
	if self.song == null or self.done then return buf
	events = self.song.events
	pos = 0
	while pos < n
		// handle events that are due
		while self.eventIndex < events.len
			e = events[self.eventIndex]
			if e[0] * SAMPLE_RATE > self.sample then break
			self.handleEvent e
			self.eventIndex += 1
		end while
		if self.sample >= self.endSample then
			if self.loop then
				song = self.song
				self.start song, true
			else
				self.done = true
				return buf
			end if
		end if
		len = CHUNK
		if pos + len > n then len = n - pos
		// render each voice; drop those that have finished
		i = 0
		while i < self.voices.len
			v = self.voices[i]
			g = self.envelope(v, self.channels[v.chan])
			renderVoice v, buf, pos, len, g
			if v.stage == "done" then
				self.voices.remove i
			else
				i += 1
			end if
		end while
		pos += len
		self.sample += len * self.tempo
	end while
	return buf
end function

synth.position = function
	return self.sample / SAMPLE_RATE
end function

//======================================================================
// Playback API
//======================================================================

stream = null
volume = 0.8
playing = false
paused = false
current = null      // the Song now playing (or paused)
pending = []        // samples made ahead for the next stream buffer
pendingStart = 0    // song position (samples) where the pending buffer begins
queued = []         // song positions where each buffer given to the stream begins
playingSince = 0    // time the oldest of those started being heard
pausedAt = 0
OUTPUT_LATENCY = 0.03   // seconds from stream to speaker (a guess)

initStream = function
	if stream != null then return
	raylib.SetAudioStreamBufferSizeDefault BUFFER_FRAMES
	outer.stream = raylib.LoadAudioStream(SAMPLE_RATE, 32, 1)
	raylib.SetAudioStreamVolume stream, volume
end function

// Split a song spec such as "peanuts 0.9" into [name, tempo].
parseSpec = function(spec)
	parts = spec.split(" ")
	tempo = 1
	if parts.len > 1 and parts[-1].val > 0 then tempo = parts.pop.val
	return [parts.join(" "), tempo]
end function

// Whether spec ("name" or "name tempo") names a song we can find.
exists = function(spec)
	return resolvePath(parseSpec(spec)[0]) != null
end function

play = function(song, loop=true, restart=false, tempo=null)
	if song isa string then
		spec = parseSpec(song)
		song = load(spec[0])
		if tempo == null then tempo = spec[1]
	end if
	if song == null then return
	if tempo == null then tempo = 1
	if refEquals(song, current) and playing and not restart then
		synth.tempo = tempo
		if paused then resume
		return
	end if
	initStream
	raylib.StopAudioStream stream
	synth.start song, loop
	synth.tempo = tempo
	outer.pending = []
	outer.queued = []
	outer.current = song
	outer.playing = true
	outer.paused = false
	update
	raylib.PlayAudioStream stream
	outer.playingSince = time
end function

stop = function
	if stream != null then raylib.StopAudioStream stream
	outer.playing = false
	outer.paused = false
	outer.current = null
	outer.pending = []
	synth.song = null
end function

pause = function
	if not playing or paused then return
	raylib.PauseAudioStream stream
	outer.paused = true
	outer.pausedAt = time
end function

resume = function
	if not playing or not paused then return
	raylib.ResumeAudioStream stream
	outer.paused = false
	outer.playingSince += time - pausedAt
end function

setTempo = function(t)
	synth.tempo = t
end function

setVolume = function(v)
	outer.volume = v
	if stream != null then raylib.SetAudioStreamVolume stream, v
end function

isPlaying = function
	return playing and not paused
end function

// The song position (in song seconds) that is being heard right now.  The
// synth runs ahead of this, by the audio waiting in the stream's buffers.
position = function
	if current == null then return 0
	if not queued then return synth.position
	now = time
	if paused then now = pausedAt
	ahead = (now - playingSince - OUTPUT_LATENCY) * synth.tempo * SAMPLE_RATE
	if ahead < 0 then ahead = 0
	if ahead > BUFFER_FRAMES * synth.tempo then ahead = BUFFER_FRAMES * synth.tempo
	return (queued[0] + ahead) / SAMPLE_RATE
end function

// The beat being heard now (see Song.beatAt), or null if nothing is playing.
beatInfo = function
	if current == null then return null
	return current.beatAt(position)
end function

// Keep the stream fed.  Call once per frame.
update = function
	if not playing or paused or stream == null then return
	// make a slice of samples every frame, so the work is spread out evenly
	if pending.len == 0 then outer.pendingStart = synth.sample
	if pending.len < BUFFER_FRAMES then
		n = BUFFER_FRAMES - pending.len
		if n > SAMPLES_PER_UPDATE then n = SAMPLES_PER_UPDATE
		outer.pending += synth.render(n)
	end if
	for i in range(1, 2)
		if not raylib.IsAudioStreamProcessed(stream) then break
		// the stream wants a buffer: finish this one (catching up if needed)
		if pending.len < BUFFER_FRAMES then outer.pending += synth.render(BUFFER_FRAMES - pending.len)
		buf = pending
		for j in buf.indexes
			if buf[j] > 1 then
				buf[j] = 1
			else if buf[j] < -1 then
				buf[j] = -1
			end if
		end for
		raylib.UpdateAudioStream stream, buf
		outer.pending = []
		// a buffer was used up, so the next queued one is being heard now
		// (the first two fills, at the start, just prime the stream)
		if queued.len >= 2 then
			queued.pull
			outer.playingSince = time
		end if
		queued.push pendingStart
		outer.pendingStart = synth.sample
	end for
	if synth.done then outer.playing = false
end function

songNames = function(dir=null)
	if dir == null then dir = defaultDir
	names = []
	for f in file.children(dir)
		if f.len > 4 and f[-4:].lower == ".mid" then names.push f[:-4]
	end for
	names.sort
	return names
end function

//======================================================================
// Stand-alone jukebox
//======================================================================

printInfo = function
	for name in songNames
		s = load(name)
		if s == null then continue
		mins = floor(s.length / 60)
		secs = floor(s.length % 60)
		if secs < 10 then secs = "0" + secs
		chans = []
		for c in s.channels.indexes
			if c == DRUM_CHANNEL then chans.push "drums" else chans.push c + 1
		end for
		print name + ": " + mins + ":" + secs + ", " + s.events.len + " events, " + "channels " + chans.join(",") + ", max " + s.maxPolyphony + " notes at once"
	end for
end function

// Render seconds of a song into a WAV file (and report timing and levels).
renderToWav = function(name, outPath, seconds)
	s = load(name)
	if s == null then return
	if seconds == null then seconds = s.length + 1
	synth.start s, false
	total = round(seconds * SAMPLE_RATE)
	samples = []
	t0 = time
	peak = 0
	clipped = 0
	while samples.len < total and not synth.done
		buf = synth.render(BUFFER_FRAMES)
		for j in buf.indexes
			x = buf[j]
			if abs(x) > peak then peak = abs(x)
			if x > 1 then
				buf[j] = 1
				clipped += 1
			else if x < -1 then
				buf[j] = -1
				clipped += 1
			end if
		end for
		samples += buf
	end while
	elapsed = time - t0
	samples = samples[:total]
	print name + ": rendered " + round(samples.len / SAMPLE_RATE, 1) + " s in " + round(elapsed, 2) + " s (" + round(100 * elapsed / (samples.len / SAMPLE_RATE), 1) + "% of real time); peak " + round(peak, 2) + ", " + clipped + " samples clipped"
	if outPath then
		w = raylib.CreateWave(samples.len, SAMPLE_RATE, 32, 1, samples)
		raylib.WaveFormat w, SAMPLE_RATE, 16, 1
		if raylib.ExportWave(w, outPath) then print "  wrote " + outPath
		raylib.UnloadWave w
	end if
end function

formatTime = function(t)
	m = floor(t / 60)
	s = floor(t % 60)
	if s < 10 then s = "0" + s
	return m + ":" + s
end function

jukebox = function
	names = songNames
	raylib.SetConfigFlags raylib.FLAG_WINDOW_RESIZABLE + raylib.FLAG_VSYNC_HINT
	raylib.InitWindow 900, 640, "bgm jukebox"
	raylib.SetTargetFPS 60
	import "fonts"
	fonts.load env.MS_SCRIPT_DIR
	sel = 0
	peakList = []
	bg = [20, 30, 48, 255]
	hi = [60, 90, 140, 255]
	snow = [230, 240, 255, 255]
	dim = [140, 160, 190, 255]
	red = [220, 60, 60, 255]
	green = [80, 200, 110, 255]
	while not raylib.WindowShouldClose
		pad = 0
		up = raylib.IsKeyPressed(raylib.KEY_UP) or raylib.IsGamepadButtonPressed(pad, raylib.GAMEPAD_BUTTON_LEFT_FACE_UP)
		down = raylib.IsKeyPressed(raylib.KEY_DOWN) or raylib.IsGamepadButtonPressed(pad, raylib.GAMEPAD_BUTTON_LEFT_FACE_DOWN)
		if up then sel = (sel + names.len - 1) % names.len
		if down then sel = (sel + 1) % names.len
		if raylib.IsKeyPressed(raylib.KEY_ENTER) or raylib.IsKeyPressed(raylib.KEY_SPACE) or raylib.IsGamepadButtonPressed(pad, raylib.GAMEPAD_BUTTON_RIGHT_FACE_DOWN) then
			s = load(names[sel])
			if refEquals(s, current) and playing then
				if paused then resume else pause
			else
				play s
			end if
		end if
		if raylib.IsKeyPressed(raylib.KEY_S) or raylib.IsGamepadButtonPressed(pad, raylib.GAMEPAD_BUTTON_RIGHT_FACE_RIGHT) then stop
		if raylib.IsKeyPressed(raylib.KEY_R) and current then play current, true, true
		if raylib.IsKeyPressed(raylib.KEY_W) or raylib.IsGamepadButtonPressed(pad, raylib.GAMEPAD_BUTTON_RIGHT_FACE_UP) then
			outer.waveMode = WAVE_MODES[(WAVE_MODES.indexOf(waveMode) + 1) % WAVE_MODES.len]
		end if
		if raylib.IsKeyPressed(raylib.KEY_RIGHT_BRACKET) then setTempo round(synth.tempo + 0.05, 2)
		if raylib.IsKeyPressed(raylib.KEY_LEFT_BRACKET) then setTempo max2(round(synth.tempo - 0.05, 2), 0.25)
		if raylib.IsKeyPressed(raylib.KEY_EQUAL) or raylib.IsKeyPressed(raylib.KEY_RIGHT) then setVolume min2(volume + 0.1, 1)
		if raylib.IsKeyPressed(raylib.KEY_MINUS) or raylib.IsKeyPressed(raylib.KEY_LEFT) then setVolume max2(volume - 0.1, 0)

		t0 = time
		update
		synthMs = (time - t0) * 1000
		// show the slowest update of the last second (buffers are filled in bursts)
		peakList.push synthMs
		if peakList.len > 60 then peakList.pull

		raylib.BeginDrawing
		raylib.ClearBackground bg
		fonts.draw fonts.text, "Christmas Chiptune Jukebox", 30, 20, 30, snow
		fonts.draw fonts.text, "Up/Down: choose   Enter/A: play or pause   S/B: stop   R: restart   W/Y: waveform   -/+: volume   [/]: tempo   Esc: quit", 30, 58, 10, dim
		top = 90
		rowH = 32
		for i in names.indexes
			y = top + i * rowH
			if i == sel then raylib.DrawRectangle 20, y - 4, 400, rowH - 2, hi
			col = snow
			mark = "   "
			if current and current.name == names[i] then
				col = green
				if paused then mark = "|| " else mark = ">  "
			end if
			fonts.draw fonts.text, mark + names[i], 30, y, 22, col
		end for
		x = 450
		fonts.draw fonts.text, "Waveform: " + waveMode, x, top, 20, snow
		fonts.draw fonts.text, "Volume: " + round(volume * 100) + "%      Tempo: " + round(synth.tempo * 100) + "%", x, top + 30, 20, snow
		if current then
			fonts.draw fonts.text, "Now playing: " + current.name, x, top + 80, 20, green
			fonts.draw fonts.text, formatTime(position) + " / " + formatTime(current.length), x, top + 110, 18, snow
			barW = 400
			raylib.DrawRectangle x, top + 140, barW, 8, hi
			raylib.DrawRectangle x, top + 140, barW * min2(position / current.length, 1), 8, red
			bi = beatInfo
			fonts.draw fonts.text, "Measure " + (bi.measure + 1) + ", beat " + (floor(bi.beatInMeasure) + 1) + " of " + bi.perMeasure, x + 140, top + 111, 16, snow
			for b in range(0, bi.perMeasure - 1)
				c = hi
				if b == floor(bi.beatInMeasure) then c = raylib.ColorAlpha(green, 1 - (bi.beatInMeasure % 1) * 0.7)
				raylib.DrawRectangle x + 400 + b * 22, top + 112, 16, 16, c
			end for
			fonts.draw fonts.text, "Voices: " + synth.voices.len + " / " + MAX_VOICES + "   (song max " + current.maxPolyphony + ")", x, top + 165, 16, dim
			fonts.draw fonts.text, "Worst synth time (last second): " + round(maxOf(peakList), 2) + " ms", x, top + 190, 16, dim
			// active notes, as bars on a keyboard-like strip
			stripY = top + 240
			raylib.DrawRectangle x, stripY, barW, 160, [10, 16, 28, 255]
			for v in synth.voices
				if v.chan == DRUM_CHANNEL then
					nx = x + 4 + (v.note % 20) * 19
					raylib.DrawRectangle nx, stripY + 140, 14, 14, raylib.ColorAlpha(red, v.level)
				else
					nx = x + (v.note - 24) * barW / 84
					h = 120 * v.level
					raylib.DrawRectangle nx, stripY + 130 - h, 5, h, raylib.ColorAlpha(snow, 0.4 + 0.6 * v.level)
				end if
			end for
			names2 = []
			for tn in current.trackNames
				if tn and names2.indexOf(tn) == null then names2.push tn
			end for
			if names2 then fonts.draw fonts.text, names2.join(" / ")[:50], x, stripY + 175, 14, dim
		end if
		raylib.EndDrawing
		yield
	end while
	stop
end function

maxOf = function(list)
	m = 0
	for x in list
		if x > m then m = x
	end for
	return m
end function

min2 = function(a, b)
	if a < b then return a else return b
end function
max2 = function(a, b)
	if a > b then return a else return b
end function

if refEquals(locals, globals) then
	args = shellArgs[1:]
	if args and args[0] == "--info" then
		printInfo
	else if args and args[0] == "--wav" then
		secs = null
		if args.len > 3 then secs = args[3].val
		outPath = null
		if args.len > 2 then outPath = args[2]
		renderToWav args[1], outPath, secs
	else
		jukebox
	end if
	exit
end if
