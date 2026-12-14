// config.ms: tunable constants for A Very Gauntlet Christmas.
// Gameplay numbers live here so they are easy to tweak in one place.

// The game draws to a 1920x1080 (HDTV) canvas, which is then scaled to fit
// the actual window or screen.
SCREEN_W = 1920
SCREEN_H = 1080
HUD_W = 480                     // status panel on the right side
VIEW_W = SCREEN_W - HUD_W       // the dungeon view, in screen pixels
VIEW_H = SCREEN_H
ZOOM = 2                        // screen pixels per sprite pixel
FULLSCREEN = false              // start fullscreen? (F11 or Alt+Enter toggles)

TILE = 32                       // world units (sprite pixels) per map tile
WORLD_VIEW_W = VIEW_W / ZOOM    // the view, in world units (22.5 tiles)
WORLD_VIEW_H = VIEW_H / ZOOM    // (16.9 tiles)
BODY_HALF = 12                  // half-size of a character's collision box
                                // (24x24, in 32x32 grid cells)

// Players claim heroes with any gamepad on the title screen (see joining.ms).
KEYBOARD_CONTROLS = true        // also allow keyboard control (for testing)
START_COUNTDOWN = 10            // seconds the title screen waits for more players,
                                // once everyone choosing a hero has claimed one
HOWTO_IDLE_TIME = 15            // seconds of nobody joining on the title screen
                                // before it shows How to Play (see howto.ms)
HOWTO_SHOW_TIME = 15            // seconds How to Play stays up (any button ends it)

START_LIVES = 12        // shared pool of lives, regardless of player count
START_HEALTH = 700      // health on joining or continuing
HEALTH_DECAY = 1        // health lost per second, just for being alive
CONTINUE_TIME = 10      // seconds to answer the "Continue?" prompt
CONTINUE_DELAY = 3      // seconds after dying before that prompt appears (so a
                        // player still pounding fire doesn't continue by accident)
LOW_HEALTH = 200        // "needs food" warning threshold
VERY_LOW_HEALTH = 100   // "about to die" warning threshold

FOOD_HEALTH = 200       // health from cookies & milk
TREASURE_POINTS = 100   // points for picking up a present
MAX_ENEMIES = 200       // generators stop spawning at this many enemies
ACTIVE_MARGIN = 64      // things this far (world units) outside the view still act

// Difficulty.  Tuned so a team loses about one life per level on average
// (12 shared lives, whatever the number of players).
ENEMY_DAMAGE_SCALE = 3    // multiplies every monster hit on a player (before armor)
DAMAGE_RAMP = 0.06        // ...increased by this much on each later level
SPAWN_RAMP = 0.05         // generators spawn this much faster on each later level
DIFFICULTY_LOG = true     // log health, food and damage at the end of each level
                          //    (to the terminal, and to assets/difficulty-log.txt)

FIRST_LEVEL = 1                 // (or start elsewhere: main.ms --level N)
THEME = null                    // a theme name here (or main.ms --theme NAME)
                                // overrides every level's own ;theme
// Magic (potions), by power 1-4 (Warrior 1, Valkyrie 2, Elf 3, Wizard 4):
// how many levels every monster and generator on screen loses.  Monsters
// and generators are level 1-3, so 3 destroys anything.
MAGIC_MONSTER_LEVELS = [0, 1, 2, 3, 3]     // index = power
MAGIC_GENERATOR_LEVELS = [0, 0, 1, 2, 3]
SHOT_POTION_PENALTY = 2   // a shot potion goes off this much weaker (min power 1)
SHOT_POTION_VOICE_DELAY = 0.7  // seconds; lets the magic sound die down first
MAGIC_WEB_POWER = 2       // magic this strong or stronger clears spiderwebs on screen

MUTANT_PILE_CHANCE = 0.1  // chance a dying Mutant Snow Goon leaves a new snow pile

// Spiderwebs: a player who steps into one is stuck until they tear it
// apart by "shooting" (each try does their shot damage to the web).
WEB_HP = 8              // damage it takes to tear a web away
WEB_TEAR_DELAY = 0.25   // seconds between tries
MAX_WEBS = 40           // spiders stop spinning webs when a level has this many

// Jack Frost (Gauntlet's Death): only magic can destroy him.
FROST_DRAIN_RATE = 50     // health per second he drains from a player he touches (armor doesn't help)
FROST_DRAIN_TOTAL = 200   // he melts away after draining this much in all
FROST_POINTS = [1000, 2000, 1000, 4000, 2000, 6000, 8000]  // for each one killed with magic, in turn

// "It" (Gauntlet II): a lump of coal (c in a level map) drifts about; the
// hero who touches it is It, and every monster goes after them alone.
COAL_SPEED = 20           // world units per second it drifts
COAL_TURN_MIN = 1.5       // it wanders off in a new direction every this-many...
COAL_TURN_MAX = 4.0       // ...to this-many seconds (or when it meets a wall)
IT_HOLD_TIME = 2          // seconds a new It must keep it before they can tag anyone

// Mistletoe (V in a level map): it hangs from its tile, and two heroes who
// meet face to face in the spot under it (the tile below) kiss, for one
// more shared life.  Each hero may kiss once per level.
KISS_REACH = 40           // both heroes' centers must be this close to the spot
KISS_FACING = 0.8         // how squarely they must face each other (cosine of the angle)
KISS_HEART_TIME = 4       // seconds the heart floats up over their heads

// Strands of Christmas lights (Gauntlet II's force fields; * in a level
// map): they all blink together, and shock any player standing on one
// while it's lit.  Armor doesn't help.  Monsters are unaffected.
LIGHTS_OFF_TIME = 2.0     // seconds dark (safe) in each cycle...
LIGHTS_WARN_TIME = 0.5    // ...flickering for the last this-many of them
LIGHTS_ON_TIME = 1.5      // seconds lit
LIGHTS_DAMAGE = 60        // health per second lost while standing on a lit strand

// Invisible walls (? in a level map, or every wall on a level with
// ";walls: invisible"): a wall shimmers into view for a moment when a
// player bumps into it or a shot hits it.
INVISIBLE_SHIMMER_TIME = 0.8   // seconds a shimmer takes to fade

WALL_HITS = 3           // shots it takes to knock down a breakable wall

// Gauntlet's safety valve, so a team that wasted its keys can't get stuck:
DOORS_OPEN_TIME = 240   // seconds on a level before every door opens
WALLS_EXIT_TIME = 480   // seconds on a level before every wall becomes an exit

// Teleporter pads: seconds to vanish from one pad, and to reappear at the other
TELEPORT_OUT_TIME = 0.35
TELEPORT_IN_TIME = 0.35

// Music for the title and game-over screens: a song in assets/bgm, or a
// recorded track in assets/music (levels choose theirs with ";music:").
// A bgm song may be followed by a tempo: "peanuts 0.9" plays it 10% slower.
TITLE_MUSIC = "peanuts 0.9"
