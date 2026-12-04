# big-and-small-
game jam oyunumuz marajel takimi

**Giant & Fairy**: a 2-player co-op 3D puzzle game. Kaya the Giant and Lira the Fairy, from two races at war, are locked in Mavren's villa and must work together to escape and end the war.

Full plan (story, 9 stages + final, roles, 40-hour schedule, per-person task lists): https://claude.ai/artifact/Vo4p1ajKkFG7Lci8U4U2kt

## Setup (everyone)

1. Install **Godot 4.7.2** (standard version, not .NET), all of us on this **same** version: https://godotengine.org/download
2. `git clone https://github.com/ahmedsdesigntr/big-and-small-.git`
3. Godot Project Manager → **Import** → pick `project.godot` in the cloned folder.
4. Press **F5**. The test room opens.

## Test room controls

| | Kaya, the Giant (3D model) | Lira, the Fairy (blue) |
| --- | --- | --- |
| Controller | 1st PS controller | 2nd PS controller |
| Move | Left stick / WASD | Left stick / arrow keys |
| Jump | Cross / Space | Cross / Enter |
| Spirit walk | | Circle / `.` : spirit out, steer it with the stick; press again: body jumps there |
| Spirit back | | R1 / `,` : spirit returns, body stays |

What to try in the test room:
- The grey block is 1.5 m tall: Lira can jump onto it, Kaya can't.
- The fence in the middle: wooden **bars** stop both bodies, but Lira's spirit flies through them. The dark **iron** wall stops the spirit too.
- A glowing tile on Kaya's side is only visible while Lira's spirit is out (spirit sight).
- The spirit lasts 4 seconds and reaches 8 m. Her body won't jump into a wall.

If Steam is open, Steam Input may grab the controllers: close Steam while testing.

## Physics layers (for anyone building pieces)

| Layer | Used for |
| --- | --- |
| 1 | Everything solid for bodies (floor, walls, bars, crates) |
| 3 | Iron: also blocks Lira's spirit. Iron pieces use layers 1 + 3 |

Nodes in the group `spirit_only` start hidden and appear only while Lira's spirit is out.

## Pieces (scenes/parts/)

| Piece | How to use |
| --- | --- |
| `bars.tscn` | 3 m wide, 2.5 m high. Bodies can't pass, Lira's spirit can |
| `iron_wall.tscn` | 3 m wide, 2.5 m high. Blocks bodies and the spirit |

## Tests

Lira's spirit walk has an automatic check. From the project folder:
`<path to Godot_v4.7.2-stable_win64_console.exe> --headless --path . --script res://tests/test_spirit.gd`
It prints PASS/FAIL for each check. Run it after changing `player.gd` or `lira.gd`.

## Who touches what (avoids Git conflicts)

| Folder | Owner |
| --- | --- |
| `scripts/player.gd`, `scripts/lira.gd`, `scenes/characters/` | Person 1: player programmer |
| `scenes/parts/`, other `scripts/` | Person 2: world programmer |
| `art/characters/` | Person 3: character artist |
| `scenes/rooms/`, `art/environment/` | Person 4: level builder and tester |
| `story/`, `ui/`, `audio/` | Person 5: story, UI and sound |

Rules: pull before you start, commit small and often, never commit the `.godot/` folder (it's ignored).
One room = one scene file (`room_01.tscn`, `room_02.tscn`...), so two people never edit the same room.

## Scale

1 Godot unit = 1 metre. Kaya 3 m tall, Lira 1 m, Mavren 2 m. A room is about 16 × 9 m of floor, seen by a fixed camera about 50° down.
