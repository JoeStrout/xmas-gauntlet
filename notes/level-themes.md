# A Very Gauntlet Christmas — Level Themes

The game follows a loose narrative arc: starting in a snowy Christmas village, travelling through increasingly fantastical environments, and culminating at the North Pole. Each level has a distinctive palette, architectural style, and gameplay emphasis.

| # | Level theme (`;theme:` name) | Background music | Environmental graphics | Featured monsters | Special features |
|---:|---|---|---|---|---|
| 1 | **Christmas Village** (`village`) | Jingle Bells | Cobblestones, brick cottages, wreaths, snowy rooftops | Bugs, Gremlins | Introductory level; straightforward rooms and corridors |
| 2 | **Candy Cane Lane** (`candyLane`) | Deck the Halls | Peppermint walls, gumdrops, candy-striped floors | Gingerbread Men, Gremlins | Twisting maze with more food than most |
| 3 | **The Enchanted Forest** (`forest`) | O Tannenbaum | Snow-covered evergreens, decorated trees, woodland paths | Christmas Spiders, Grinches | Ambushes, narrow winding passages |
| 4 | **Snowman Uprising** (`snowmen`) | Frosty the Snowman | Snowbanks, frozen ponds, scattered carrots and hats | All Snow Goon variants | Large open areas with scattered generators |
| 5 | **Santa's Workshop** (`workshop`) | Up on the Housetop | Wooden floors, workbenches, toys, colorful machinery | Nutcrackers, Gremlins | Numerous trap-triggered doors |
| 6 | **The Gingerbread Kingdom** (`gingerbread`) | Dance of the Sugar Plum Fairy | Cookie walls, frosting, chocolate tiles | Gingerbread Men, Nutcrackers | Large swarms of weak enemies |
| 7 | **The Ice Caverns** (`iceCaves`) | Carol of the Bells | Blue crystals, translucent ice, dark frozen floors | Snow Goons, Christmas Spiders | Extensive destructible walls and hidden treasures |
| 8 | **The Grinch's Lair** (`grinchLair`) | You're a Mean One, Mr. Grinch | Rocky green caverns, stolen decorations, overflowing trash | Grinches, Bugs | Heavily guarded treasure vaults |
| 9 | **The Haunted Christmas Attic** (`attic`) | God Rest Ye Merry, Gentlemen | Dusty floorboards, cobwebs, old ornaments, abandoned toys, invisible walls | Christmas Spiders, Nutcrackers, Bugs | Dark, claustrophobic rooms; invisible walls; frequent ambushes |
| 10 | **The Christmas Express** (`express`) | Sleigh Ride | Railway platforms, tracks, ornate train carriages | Gremlins, Gingerbread Men, Exploding Snow Goons | Long linear sections with dangerous bottlenecks |
| 11 | **The Aurora Labyrinth** (`aurora`) | Silent Night | Purple and turquoise ice, glowing stars, magical runes | Mutant Snow Goons, Grinches, Gremlins | Extensive teleporter networks; surreal layout |
| 12 | **The North Pole Citadel** (`northPole`) | Joy to the World | Red velvet, gold trim, marble, enormous Christmas trees | All monster types | Grand finale combining all previous mechanics |

Each theme has its own tile set (`assets/sprites/tiles_NAME.png`, drawn by `gfx-work/tiles/NAME.ms`). A level picks one with a `;theme: NAME` line; levels can use any theme, in any order.

## Overarching design suggestions

- **Music:** Give each song a looping instrumental arrangement that matches the environment — spooky music-box sounds in the attic, military percussion in the workshop, ethereal synths in the labyrinth, triumphant orchestration in the finale.
- **Visual identity:** Give each level its own wall and floor textures, dominant color palette, and two or three decorative props. That should produce considerable variety without an enormous art workload.
- **Pacing:** Alternate claustrophobic mazes with spacious combat arenas, and treasure-rich levels with more punishing ones.
- **It:** a drifting lump of coal (`c`) makes whoever touches it "It". It's on levels 4, 8, 10, 11 and 12 (see below).
- **Mistletoe:** `V` hangs mistletoe; two heroes kissing under it earn a life. Level 2: in the room with two presents, mid-maze; level 6: in the middle of the great hall below the castle wall; level 10: in the station, just before the first train car.
- **Finale:** Make the last exit lead to a celebratory Christmas victory screen, with each hero's score and the number of shared lives remaining.

The level gimmicks are deliberately kept within the existing or planned mechanics, so no level requires its own gameplay subsystem.

## Level designs (2026-12-12)

The 12 maps in `assets/levels/`. Difficulty climbs mostly through generator levels, less food, and more ways to get ambushed. Level 1 (for learning the game) has only level-1 generators; after that the average generator level climbs about 1.4 (level 2), 1.7 (levels 3–5), 1.9 (level 6), 1.5 (level 7, a breather), then 2–2.4 for levels 8–12. Within a level, the stronger generators are mostly the ones farther from the start. Jack Frost first appears on level 4, and coal ("It") on level 4 too.

Where the coal is: level 4, out in the middle of the snowfield (snowmen's coal); level 8, in the open cavern south of the central hoard (the Grinch's stolen coal); level 10, in the coal car, among the exploding goons; level 11, on the exit island; level 12, in the great hall below the throne room wings.

On levels 3, 8, 11 and 12, `z` (not `c`) marks the level's stronger Grinch Caves, since `c` is the coal.

| # | Size | Layout | Mechanics introduced or featured |
|---:|---|---|---|
| 1 | 32×32 | Village streets around cottages; start NW, exit SE | Keys and doors (optional cottages), one breakable wall with a hidden present. Bugs and gremlins at level 1 only. Food (4) |
| 2 | 34×34 | Twisting 2-wide maze; a candy vault with two locked entrances | Plenty of food (6). Gingerbread and gremlins |
| 3 | 37×37 | Winding forest maze with trees narrowing the paths here and there | First traps: a glade whose four thickets drop open (spiders and grinches) when the plate in the middle is stepped on; a closet of grinches over the exit. First teleporter: a fairy ring to a sealed glade of treasure. Locked woodcutter's hut |
| 4 | 44×40 | Open snowfield with snowbanks | 17 snow-goon generators of every kind, scattered; igloos; a frozen pond ringed with breakable ice; Jack Frost alone in a locked yard of presents |
| 5 | 37×37 | 3×3 grid of workshop rooms | Three trap groups open the way room by room (and release closets of nutcrackers and toy soldiers); conveyor belts of lights; Jack Frost in a locked stockroom; a key can buy a shortcut to the exit instead |
| 6 | 40×36 | Gingerbread town below a castle; start south, exit in the keep | About 50 gingerbread men placed in swarms, plus 12 gingerbread houses (up to level 3). Plenty of potions. The gate is locked, but cookie walls on either side can be shot through. Food and potions hidden in the town blocks |
| 7 | 38×38 | Nine ice caverns | Most connections are breakable ice; 18 hidden things frozen into the walls (presents, food, potions, a key, and spiders); a secret grotto; Jack Frost |
| 8 | 40×40 | Rocky caverns around four vaults | Each vault is locked and guarded by level-3 Grinch caves; 4 keys for 4 vaults; Jack Frost minds the central hoard. Hidden treasure in heaps of trash |
| 9 | 34×34 | Cramped attic maze; start SW, exit NE | Five ambush closets (five trap groups); a storeroom that looks open but is a maze of invisible walls; little food |
| 10 | 98×16 | A train: station, five cars and the engine. Everything fits on screen vertically, so it scrolls only sideways | Bottleneck couplings (lights, a locked door, breakable coal); a mail car of hidden parcels; a car of toy soldiers; a coal car of exploding goons. Walkways outside the train bypass some of it, past electrified rails and exploding goons |
| 11 | 40×40 | Six sealed islands, linked only by teleporters (all 10 pads) | Two routes to the exit: A→B→D→E (pad 4 leads on to D, whose pad 8 is hidden in a maze of invisible walls) or A→C→E (C's pad 6 is locked in a cage). A star chamber to break into. Gremlins, mutants and grinches at levels 2–3 |
| 12 | 48×48 | Courtyard, three wings, antechamber, throne room | All of it. A trap gate (either corner plate opens it); a hall of lights; a gallery of invisible walls, whose plate opens the throne room's side passages and the treasure vault; the great tree; a teleporter to a sealed vault; locked doors; two Jack Frosts; generators at level 3 |

Not done yet:

- Level 9 plays Carol of the Bells slowed down (`bells 0.8`), since there is no God Rest Ye Merry, Gentlemen in `assets/bgm` yet.
- Finishing level 12 wraps back to level 1; there's no victory screen yet.
