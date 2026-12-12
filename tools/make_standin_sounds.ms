// make_standin_sounds.ms: synthesizes simple retro stand-in sound effects
// and saves them as assets/sfx/<name>.wav, one for each name in
// audio.SFX_NAMES.  Replace any of them with real sounds any time.
//
// Run from the project folder (no window needed):
//     ./raylib-miniscript tools/make_standin_sounds.ms [NAME ...]
// With names, only those sounds are written (so real sounds you've put in
// place of other stand-ins are left alone).

RATE = 22050

// Build a sound from a generator function f(t, u) returning -1..1, where
// t is time in seconds and u is the fraction of the way through (0..1).
// The volume fades out over the last part of the sound.
synth = function(duration, f, volume=0.6)
	n = floor(duration * RATE)
	samples = [0] * n
	for i in range(0, n - 1)
		t = i / RATE
		u = i / n
		env = 1
		if u > 0.7 then env = (1 - u) / 0.3
		if i < 50 then env *= i / 50
		v = f(t, u) * env * volume
		samples[i] = round(128 + 127 * raylib.Clamp(v, -1, 1))
	end for
	return samples
end function

ONLY = shellArgs[1:]

save = function(name, samples)
	if ONLY and ONLY.indexOf(name) == null then return
	wave = raylib.CreateWave(samples.len, RATE, 8, 1, samples)
	path = "assets/sfx/" + name + ".wav"
	if raylib.ExportWave(wave, path) then print "Wrote " + path else print "FAILED: " + path
	raylib.UnloadWave wave
end function

// Oscillators take a phase in cycles.
square = function(phase)
	if phase % 1 < 0.5 then return 1 else return -1
end function
saw = function(phase)
	return (phase % 1) * 2 - 1
end function
tri = function(phase)
	p = phase % 1
	return 4 * abs(p - 0.5) - 1
end function
noise = function
	return rnd * 2 - 1
end function

// For sweeps, we need to integrate frequency to get phase, so these
// generators keep their own running phase.
Sweep = {}
Sweep.make = function(f0, f1, wave)
	s = new Sweep
	s.f0 = f0
	s.f1 = f1
	s.wave = @wave
	s.phase = 0
	return s
end function
Sweep.sample = function(u)
	freq = self.f0 + (self.f1 - self.f0) * u
	self.phase += freq / RATE
	w = @self.wave
	return w(self.phase)
end function

// Notes in sequence: list of [frequency, duration]
notes = function(seq, wave)
	result = []
	for note in seq
		freq = note[0]
		f = function(t, u)
			return wave(t * freq) * (1 - u * 0.5)
		end function
		result += synth(note[1], @f, 0.5)
	end for
	return result
end function

//----------------------------------------------------------------------
s = Sweep.make(1200, 400, @square)
save "shoot", synth(0.08, function(t, u); return s.sample(u); end function, 0.35)

save "hitEnemy", synth(0.05, function(t, u); return noise; end function, 0.4)

s2 = Sweep.make(500, 100, @square)
save "enemyDie", synth(0.15, function(t, u); return s2.sample(u) * 0.5 + noise * 0.5; end function, 0.5)

save "hitGenerator", synth(0.08, function(t, u); return square(t * 110); end function, 0.5)

s3 = Sweep.make(300, 40, @saw)
save "generatorDie", synth(0.6, function(t, u); return s3.sample(u) * 0.4 + noise * 0.6 * (1 - u); end function, 0.7)

save "playerHurt", synth(0.12, function(t, u); return square(t * (140 + sin(t * 200) * 30)); end function, 0.4)

s4 = Sweep.make(700, 60, @tri)
save "playerDie", synth(0.9, function(t, u); return s4.sample(u); end function, 0.7)

save "food", notes([[523, 0.07], [659, 0.07], [784, 0.12]], @square)
save "treasure", notes([[1319, 0.08], [1760, 0.2]], @tri)
save "key", synth(0.35, function(t, u); return sin(t * 2 * pi * 2093) * (0.5 + 0.5 * sin(t * 2 * pi * 18)); end function, 0.5)

s5 = Sweep.make(300, 900, @tri)
save "potion", synth(0.35, function(t, u); return s5.sample(u) * (0.6 + 0.4 * square(t * 25)); end function, 0.5)

save "door", synth(0.45, function(t, u); return saw(t * (70 + 25 * sin(t * 30))); end function, 0.45)

save "hitWall", synth(0.06, function(t, u); return noise * 0.6 + square(t * 80) * 0.4; end function, 0.45)

s7 = Sweep.make(180, 50, @square)
save "wallBreak", synth(0.45, function(t, u); return s7.sample(u) * 0.3 + noise * 0.7 * (1 - u); end function, 0.6)

s8 = Sweep.make(900, 120, @square)
save "musket", synth(0.25, function(t, u); return noise * (1 - u) * 0.8 + s8.sample(u) * 0.2 * (1 - u); end function, 0.6)

s9 = Sweep.make(300, 700, @tri)
save "throw", synth(0.18, function(t, u); return noise * 0.5 * sin(u * pi) + s9.sample(u) * 0.2; end function, 0.4)

save "splat", synth(0.2, function(t, u); return noise * (1 - u) * (1 - u); end function, 0.5)

s6 = Sweep.make(200, 2000, @tri)
save "magic", synth(0.8, function(t, u); return s6.sample(u) * 0.6 + noise * 0.4 * u; end function, 0.6)

s10 = Sweep.make(300, 1800, @tri)
save "teleport", synth(0.4, function(t, u); return s10.sample(u) * 0.4 * (1 - u) + noise * 0.5 * sin(u * pi); end function, 0.5)
s11 = Sweep.make(1800, 300, @tri)
save "teleportIn", synth(0.35, function(t, u); return s11.sample(u) * 0.4 * u + noise * 0.5 * sin(u * pi); end function, 0.5)
s12 = Sweep.make(120, 600, @square)
save "mutate", synth(0.5, function(t, u); return s12.sample(u) * 0.4 * (0.5 + 0.5 * square(t * 30)) + noise * 0.3 * (1 - u); end function, 0.5)
save "fuse", synth(0.6, function(t, u); return noise * (0.5 + 0.5 * square(t * 40)) * (0.4 + 0.6 * u); end function, 0.35)
s13 = Sweep.make(160, 30, @square)
save "explode", synth(0.8, function(t, u); return noise * (1 - u) * 0.8 + s13.sample(u) * 0.4; end function, 0.9)
s14 = Sweep.make(900, 250, @tri)
save "stuck", synth(0.3, function(t, u); return s14.sample(u) * (0.5 + 0.5 * sin(t * 2 * pi * 30)); end function, 0.5)
save "webHit", synth(0.07, function(t, u); return noise * 0.5 + saw(t * 600) * 0.3; end function, 0.35)
s15 = Sweep.make(1200, 300, @saw)
save "webBreak", synth(0.3, function(t, u); return noise * (1 - u) * 0.6 + s15.sample(u) * 0.3; end function, 0.5)
save "spark", synth(0.25, function(t, u); return noise * (0.5 + 0.5 * square(t * 55)) * (rnd < 0.6); end function, 0.5)
// trap: a heavy clunk, then stone grinding away
s16 = Sweep.make(90, 40, @saw)
save "trap", synth(0.7, function(t, u); return (u < 0.08) * square(t * 60) * 0.8 + s16.sample(u) * 0.35 * (u >= 0.08) + noise * 0.35 * (u >= 0.08) * (0.6 + 0.4 * sin(t * 2 * pi * 13)); end function, 0.6)
// Jack Frost: an icy crackle while he drains someone; a glassy clink when
// something glances off him; a shatter when magic destroys him; and a
// falling shimmer when he's had his fill and melts away.
save "frostDrain", synth(0.25, function(t, u); return sin(t * 2 * pi * (2200 + 400 * sin(t * 90))) * 0.4 + noise * 0.4 * (rnd < 0.3); end function, 0.4)
save "frostClink", synth(0.15, function(t, u); return (sin(t * 2 * pi * 3100) * 0.6 + sin(t * 2 * pi * 4650) * 0.4) * (1 - u) ^ 2; end function, 0.5)
s17 = Sweep.make(2600, 500, @tri)
save "frostShatter", synth(0.7, function(t, u); return noise * (1 - u) * 0.6 * (rnd < 0.5) + s17.sample(u) * 0.35 + sin(t * 2 * pi * 3700) * 0.25 * (1 - u); end function, 0.6)
s18 = Sweep.make(1600, 350, @tri)
save "frostGone", synth(0.6, function(t, u); return s18.sample(u) * (0.5 + 0.5 * sin(t * 2 * pi * 22)) * 0.6 + noise * 0.15 * (1 - u); end function, 0.5)
// zap: an electric buzz with a crackle, for a hero on a lit light strand
save "zap", synth(0.3, function(t, u); return square(t * 120) * 0.35 * (0.6 + 0.4 * square(t * 23)) + noise * 0.45 * (rnd < 0.35); end function, 0.5)
// tagged: someone is now "It" -- a playground "nyah-nyah" taunt
save "tagged", notes([[784, 0.14], [659, 0.1], [880, 0.12], [784, 0.24]], @square)
// kiss: a "mwah" (a hum swooping up, then a little smack), and a twinkle
s19 = Sweep.make(220, 520, @tri)
mwah = synth(0.22, function(t, u); return s19.sample(u) * (0.3 + 0.7 * sin(u * pi)) * 0.6 + (u > 0.82) * noise * 0.9; end function, 0.6)
save "kiss", mwah + [128] * 1500 + notes([[1319, 0.07], [1568, 0.07], [2093, 0.22]], @tri)
save "exit", notes([[392, 0.08], [523, 0.08], [659, 0.08], [784, 0.08], [1047, 0.3]], @square)
save "join", notes([[1568, 0.1], [1568, 0.1], [1568, 0.25]], @tri)
save "continue", notes([[523, 0.1], [784, 0.2]], @square)

print "Done."
exit
