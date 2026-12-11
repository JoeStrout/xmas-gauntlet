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
| shotFood | {hero} shot the cookies! | a player shoots food |
| shotPotion | {hero} shot a potion! | a player shoots a potion |
| continue | {hero}, will you continue? | a player dies with lives left |
| levelStart | Let's see you get out of this one! | each level after the first |
| doorsOpen | All doors are now open! | 4 minutes into a level, every door opens |
| wallsToExits | All walls are now exits! | 8 minutes into a level |
| gameOver | Game over. Merry Christmas! | everyone is out |

Hero names for file names: `warrior`, `valkyrie`, `wizard`, `elf`.
The captions live in `VOICE_LINES` in `audio.ms`; edit them there to match the
recordings.

## Music: `assets/music/<track>.ogg` (or .mp3, .wav)

| Track | When |
|-------|------|
| title | title and game-over screens |
| level | during play |
