# big-and-small-
game jam oyunumuz marajel takimi

**Big and Small**: a 2-player co-op 3D puzzle game. A Giant and a Minion escape rooms that neither can clear alone.

Full plan (mechanics, rooms, roles, 40-hour schedule): https://claude.ai/artifact/Vo4p1ajKkFG7Lci8U4U2kt

## Setup (everyone)

1. Install **Godot 4.7.2** (standard version, not .NET), all of us on this **same** version: https://godotengine.org/download
2. `git clone https://github.com/ahmedsdesigntr/big-and-small-.git`
3. Godot Project Manager → **Import** → pick `project.godot` in the cloned folder.
4. Press **F5**. The test room opens.

## Test room controls

| | Giant (orange) | Minion (blue) |
| --- | --- | --- |
| Controller | 1st PS controller | 2nd PS controller |
| Move | Left stick / WASD | Left stick / arrow keys |
| Jump | Cross / Space | Cross / Enter |

The grey block is 1.5 m tall: the Minion can jump onto it, the Giant can't.
If Steam is open, Steam Input may grab the controllers: close Steam while testing.

## Who touches what (avoids Git conflicts)

| Folder | Owner |
| --- | --- |
| `scripts/player.gd`, `scenes/characters/` | Person 1: player programmer |
| `scenes/parts/`, other `scripts/` | Person 2: world programmer |
| `art/` | Person 3: 3D artist |
| `scenes/rooms/`, `audio/` | Person 4: levels, sound, testing |

Rules: pull before you start, commit small and often, never commit the `.godot/` folder (it's ignored).
One room = one scene file (`room_01.tscn`, `room_02.tscn`...), so two people never edit the same room.

## Scale

1 Godot unit = 1 metre. Giant 3 m tall, Minion 1 m. A room is about 16 × 9 m of floor, seen by a fixed camera about 50° down.
