# Audio Spec

All audio is optional: any missing file is simply silent. The code is in
`assets/audio.ms`.

## Sound effects: `assets/sfx/<name>.wav`

Stand-ins are synthesized by `tools/make_standin_sounds.ms`. Replace any of
them with a real sound of the same name.

| Name | When it plays |
|------|---------------|
| shoot | a player fires |
| hitEnemy | a monster is wounded but not killed |
| enemyDie | a monster is killed |
| hitGenerator | a generator is damaged |
| generatorDie | a generator is destroyed |
| hitWall | a shot hits a breakable wall |
| wallBreak | a breakable wall falls |
| musket | a Toy Soldier fires |
| throw | a Snow Goon throws a snowball |
| splat | a snowball lands |
| teleport | a player vanishes from a teleporter pad |
| teleportIn | a player reappears at a teleporter pad |
| mutate | a dying Mutant Snow Goon leaves a new snow pile |
| fuse | an Exploding Snow Goon lights its fuse (about 0.6 s before it blows) |
| explode | an Exploding Snow Goon blows up |
| stuck | a player is caught in a spiderweb |
| webHit | a stuck player tears at the web |
| webBreak | the web gives way and the player is free |
| spark | tangled lights spit out a burst of gremlins |
| frostDrain | Jack Frost drains a player's health (repeats about every 0.3 s while he does) |
| frostClink | a shot or a blow glances off Jack Frost |
| frostShatter | magic destroys Jack Frost |
| frostGone | Jack Frost has drained his fill and melts away |
| tagged | a player becomes "It" (touching coal, or tagged by a teammate) |
| kiss | two heroes kiss under the mistletoe (a "mwah", then a twinkle) |
| playerHurt | a player takes damage |
| playerDie | a player's health runs out |
| food | cookies & milk picked up |
| treasure | present picked up |
| key | key picked up |
| potion | potion picked up |
| door | a door opens |
| magic | a potion is used (or shot) |
| exit | the team leaves the level |
| join | a player joins |
| continue | a player continues after dying |

Sounds are panned left or right by where they happen on screen. Up to four
copies of the same sound can play at once.

## Dungeon-master voice: `assets/voice/`

Voice lines play one at a time from a short queue, and are **always shown as a
caption** at the bottom of the dungeon view. So the game works before any
lines are recorded.

For each line, the game first looks for a hero-specific file,
`voice/<line>_<hero>.wav` (e.g. `needsFood_elf.wav`), then for a generic
`voice/<line>.wav`.

| Line id | Caption (placeholder wording) | When |
|---------|-------------------------------|------|
| welcome | Welcome, {hero}! | a player joins |
| needsFood | {hero} needs cookies, badly! | health drops below 200 |
| aboutToDie | {hero} is about to die! | health drops below 100 |
| shotFood | {hero} shot the cookies! | a player shoots food (half the time) |
| dontShootFood | Don't shoot the cookies! | a player shoots food (the other half; generic only) |
| shotPotion | {hero} shot a potion! | a player shoots a potion |
| continue | {hero}, will you continue? | a player dies with lives left |
| levelStart | Let's see you get out of this one! | each level after the first |
| doorsOpen | All doors are now open! | 4 minutes into a level, every door opens |
| wallsToExits | All walls are now exits! | 8 minutes into a level |
| gameOver | Game over. Merry Christmas! | everyone is out |
| nowIt | {hero} is now It! | a player becomes "It" |
| kiss | A kiss under the mistletoe! Extra life! | two heroes kiss under the mistletoe (generic only) |

Hero names for file names: `warrior`, `valkyrie`, `wizard`, `elf` (`VOICE_HEROES` in `audio.ms`).
At launch the game lists any `.wav` in `voice/` that matches no line and hero, and quits
(exit status 1), so a misspelled file name is caught right away.
The captions live in `VOICE_LINES` in `audio.ms`; edit them there to match the
recordings.

## Music: `assets/music/<track>.ogg` (or .mp3, .wav)

| Track | When |
|-------|------|
| title | title and game-over screens (the name is `config.TITLE_MUSIC`, now "peanuts 0.9" from `assets/bgm`) |
| level | during play |

## Chiptune music: `assets/bgm/<name>.mid`

`bgm.ms` plays standard MIDI files live, as chiptune. Each level chooses its
song with a `;music: NAME` line, for example `;music: deck`. A level with no such
line plays the "level" track. `audio.playMusic` uses a recorded track from
`assets/music` if there is one with that name, and otherwise the bgm song.
The same song carries on, without restarting, from one level to the next.
A bgm song name can end with a tempo factor, for example `;music: deck 0.9`
(10% slower) or `"peanuts 0.9"` in `config.TITLE_MUSIC`. Only the speed changes,
not the pitch. In the jukebox, `[` and `]` change the tempo in 5% steps, so
you can try settings out.

- **Melodic channels:** a 32-step NES-style triangle wave. A short attack, a gentle decay to 60%, and a 60 ms release.
- **Drum channel (MIDI channel 10):**
  - kick and toms are pitch-swept triangle thumps;
  - snare, hi-hats and cymbals are noise bursts;
  - other percussion is a short tick.
- **MIDI messages used:** velocity, volume (CC7), expression (CC11), sustain pedal (CC64), pitch bend (±2 semitones), and all-notes-off. Program changes are ignored.
- **Limits:** up to 16 notes at once. Over that, the oldest released note gives way, or else the oldest note.
- **Output:** 22050 Hz mono. Synthesis takes about 3% of real time.
- **Waveform:** `bgm.waveMode` is `"mixed"` by default: the highest-pitched channel gets a pulse wave and the other parts get triangles. It can also be `"triangle"` or `"pulse"`. Press W in the jukebox to try them.

**Beat tracking:** `bgm.beatInfo` gives the beat being heard as a map: `{beat, measure, beatInMeasure, perMeasure}`.
- It allows for the audio still waiting in the buffers, about 0.1 to 0.2 s.
- The beat comes from the file's own tempo and time signature, and is 4/4 if the file has none.
- The title-screen dance uses it, through `audio.musicBeat`.
- Some files were played in live, without a click track. For those, the file's beat grid has nothing to do with what you hear. The worst are bells, deck, jngbell1 and silentnight; grinch, tannenbaum and spfairies are partly off.
