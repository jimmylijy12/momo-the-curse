# Momo: The Curse

A 2D top-down psychological horror roguelike built in Godot. You investigate rumours of a cursed clan deep in a Southeast Asian cave system: gather batteries and fuel, light torches, power the generator, and find the exit before Momo finds you.

[**Play free in your browser on itch.io**](https://j12-j12.itch.io/momo-the-curse) · [Full write-up on jimmylijunyu.com](https://jimmylijunyu.com/projects/momo-the-curse)

![Gameplay screenshot](docs/1-screenshot.png)

## Highlights

**Procedural levels.** [`LevelGenerator.gd`](scripts/level/LevelGenerator.gd) places a random set of non-overlapping rooms and carves a corridor between each pair of consecutive room centres. It then marks every empty tile touching a floor tile as a wall. Godot's terrain matching reads each wall's neighbours to choose edge and corner sprites, so every run is a different, properly enclosed cave.

**Seven hand-tuned levels.** Each level is a row in a config table that sets map size, room count, item counts and number of monsters. Level 2 lets the monster hear you, level 3 adds the generator objective, and level 4 adds fuel canisters to power it. By level 7, four monsters roam a 53 × 53 map.

**Placement that can't break the level:**
- Items spawn from a shuffled pool of valid floor tiles, and nothing lands within 5 tiles of the exit.
- The generator spawns as far from the exit as possible.
- The monster retries up to 200 times to find a tile at least 10 tiles from the player's spawn.

**An inverse-kinematics monster.** Momo drags itself along on a two-bone IK arm rig ([`momo.gd`](scripts/momo.gd)). Each hand has a planted position. A new target eases in over a fifth of a second, and the elbow angle is solved with the law of cosines. The body follows the midpoint of the hands, and every hand-plant triggers a camera shake and a drag sound.

**A sight, sound and distraction AI.** The monster is a three-state machine: patrol, chase and investigate.
- **Sight:** it chases when a raycast to the player is clear and in range. The range for losing you is wider than the range for spotting you, so it doesn't flicker between states.
- **Sound:** from level 2, your noise level can draw it to you.
- **Distraction:** a thrown rock sends any monster within earshot to investigate where it lands.

**One base class for pickups.** Torches, rocks, batteries, fuel and the generator all extend a shared `Interactable` with hold-to-interact logic. Each item overrides only what's unique to it.

![Cave room lit by torches](docs/2-screenshot.png)

## Tech

Godot 4 · GDScript · Skeleton2D / Bone2D IK · TileMap terrains · HTML5 web export

Pixel art was hand-drawn in Pixilart, Piskel and Aseprite. Sound effects come from [freesound.org](https://freesound.org).

## Running it

Open `project.godot` in Godot 4 and press **F5**.

---

Built solo by [Jimmy (Junyu) Li](https://jimmylijunyu.com).
