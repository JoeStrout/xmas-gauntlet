# A Very Gauntlet Christmas — Level Themes

The game follows a loose narrative arc: starting in a snowy Christmas village, travelling through increasingly fantastical environments, and culminating at the North Pole. Each level has a distinctive palette, architectural style, and gameplay emphasis.

| # | Level theme (`;theme:` name) | Background music | Environmental graphics | Featured monsters | Special features |
|---:|---|---|---|---|---|
| 1 | **Christmas Village** (`village`) | Jingle Bells | Cobblestones, brick cottages, wreaths, snowy rooftops | Bugs, Gremlins | Introductory level; straightforward rooms and corridors |
| 2 | **Candy Cane Lane** (`candyLane`) | Deck the Halls | Peppermint walls, gumdrops, candy-striped floors | Gingerbread Men, Gremlins | Twisting maze with plentiful food |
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
- **Naughty List:** Use this as the Christmas-themed equivalent of *It*, particularly on levels 8, 11, and 12.
- **Finale:** Make the last exit lead to a celebratory Christmas victory screen, with each hero's score and the number of shared lives remaining.

The level gimmicks are deliberately kept within the existing or planned mechanics, so no level requires its own gameplay subsystem.
