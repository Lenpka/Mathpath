# World: locations, portals, items, literature, abilities

## Controls (overworld)
| key | action |
|---|---|
| arrows / WASD | walk |
| hold **Shift** | run |
| **C** | menu: ITEMS / SKILLS / BOOKS / STATS (Q/E switch tabs, Z use/learn, C close) |
| F1 | battle test menu (X there = back) |
| F4 | fullscreen |
| M | mute music |

## Screen size
The window is the biggest whole multiple of 480 x 320 that fits your monitor (1080p: 1440 x 960),
and every room is scaled by a whole number and centred (`scr_display`, done by `obj_display`). Pixels stay square and
text stays sharp; F4 = fullscreen with black borders. A room without a view (like `Start_test`) automatically gets a
480 x 320 camera that follows `obj_player`, so you don't have to set views up in new rooms.

## Add a new location (room) and connect it
1. Duplicate `rm_math_dim` (right-click → Duplicate) or make a new room. Keep its **view** (480x320, follows `obj_player`, port 1152x768).
2. Paint floors/walls with a `ts_*` tileset (layout in `.claude/sprite_src/tilesets.py`; walls and prop bottoms block the hero automatically, empty cells too).
3. Put an **`obj_player`** in the room (it is moved to the arrival portal automatically).
4. Make a portal object for the new room: duplicate `obj_door_math`, rename it (e.g. `obj_door_physics`), and in its Create set `target = rm_physics_dim;`.
5. Place that new portal in the room you come FROM, and a portal pointing back (e.g. `obj_door_university`) in the new room.
   You always arrive just below the portal that leads back — no coordinates needed.

## Join rooms at their edges (walk off the side → next room)
Walking off the **up / right / down / left** side of a room takes the hero to the room listed for that side; he comes in at the **opposite** side there, at the same x (or y), moved along that side to the nearest floor.
1. In `scr_world` → `room_edges()` add a `case` for each room, listing both directions:
   ```gml
   case Start_test:  return { right: rm_math_dim };
   case rm_math_dim: return { left: Start_test };
   ```
2. Paint floor right up to the room's border on that side (the last column/row of tiles). Empty cells and walls block, so a room with walls all around can't be left this way.
3. Line the openings up: leaving at y = 400 on the right enters at y = 400 on the left of the next room (or the nearest floor along that side).

A side with no room listed (or a room that doesn't exist) is simply a wall. Edges and portals work together in the same room.

## Hidden portals (doors, vents, holes, stairs...)
`obj_warp` is a portal that is **not drawn** in the game. Draw the door / vent with tiles, then put an `obj_warp` over it:
1. Drag `obj_warp` into the room. In the editor it still shows the portal sprite, so you can see it.
2. **Stretch it** (scale handles) to cover the **floor in front of** the door/vent — the hero warps when his feet step inside that exact box. (Walls block him, so a box only over wall tiles is never reached.)
3. Double-click the instance → **Creation Code**:
   ```gml
   target = rm_vents;   // where it leads
   ```
4. In the target room put a way back: another `obj_warp` (or any visible portal) with `target = <this room>;`.
   You come out at the portal there that leads back, `arrive_dx, arrive_dy` px from its origin (bottom-middle of the box). Default `0, 30` = just below it (door in a north wall). For other walls set it in that portal's Creation Code:

| door / vent is in the... | `arrive_dx` | `arrive_dy` |
|---|---|---|
| north wall (default) | 0 | 30 |
| south wall | 0 | -60 |
| west wall | 30 | -10 |
| east wall | -30 | -10 |

   Make sure that spot is outside the box and on floor.
5. **Two portals between the same two rooms** (e.g. a door AND a vent to `rm_lab`): give each pair the same `tag` on both ends, e.g. `tag = "vent";` on the vent here and on the vent in `rm_lab`. Without tags you'd come out at whichever one is found.

Instead of Creation Code you can also make a named child (like `obj_door_math`): duplicate `obj_warp`, rename it (`obj_vent_lab`), and set `target` / `tag` / `arrive_*` in its Create after `event_inherited();`.
All of this works for visible portals too (`obj_door_*`): `tag`, `arrive_dx/dy`, and stretching (its zone is the lower part of the sprite).

## Loot
| object | what it does |
|---|---|
| `obj_pickup` | an item (which one depends on its position); goes into the bag (8 slots) |
| `obj_book_<id>` (e.g. `obj_book_estimation`, `obj_book_inertia`, `obj_book_catalyst` ... 12 books) | LITERATURE: walk into it, then STUDY NOW (a hard exam) or LATER; it stays in BOOKS (C) |
| `obj_enc_math` | a random math enemy (same creature every time you come back) |

Everything taken or beaten stays gone (until a new game).

## Items, levels, abilities (`scr_progress`)
- New item: add a `case` to `item_def()` (name, heal, text) and its name to `item_random_name()` / the list in `obj_pickup`.
- LV comes from EXP + INSIGHT; thresholds in `level_thresholds()`. Each LV: +4 HP, +2 ATK, +1 skill point.
- Abilities: `ability_list()` (3 branches x 4 tiers; each needs the one above). Effects:

| ability | effect | coded in |
|---|---|---|
| Estimation | one wrong quiz answer crossed out | `obj_battle` Create, `do_act` |
| Visualization | attack guides always on | `obj_battle` Create, `start_enemy_turn` |
| Rigor | right answers +50% MERCY | `obj_battle` Create, `answer_quiz` |
| Q.E.D. | spare at 75% MERCY | `spare_need()` in `obj_battle` Create |
| Inertia | soul 20% faster | `obj_soul` Create |
| Momentum | C = dash while dodging | `obj_soul` Step |
| Elasticity | longer invincibility after a hit | `obj_soul` Create |
| Conservation | first hit each turn blocked | `obj_soul` Create (`shield`) |
| Catalyst | items heal +50% | `obj_battle` Create, `use_item` |
| Titration | +10 max HP | `player_update_stats()` |
| Exothermic | FIGHT +30% damage | `obj_battle` Create, `deal_damage` |
| Synthesis | win → brew a random item | `obj_battle` Create, `finish_battle` |

## Literature (`scr_progress` + `scr_study`)
- **Place** any `obj_book_<id>` in a room (drag it in, move it freely). Each one is a specific book.
- **Studying** = an exam of questions from the book's branch (math: all math question types; physics / chemistry: `phys_quiz()` / `chem_quiz()` in `scr_study`). One mistake or a timeout fails; retry from BOOKS (C) with new questions.
- Default exam: `3 + tier` questions, `20 - 2*tier` seconds each (tier = 0..3 of the ability it teaches).
- A book for a higher ability can only be studied after the ability before it in that branch ("TOO ADVANCED").
- **Add a book:**
  1. In `book_list()` add `{ id: "my_book", branch: "physics", ability: "momentum", title: "...", text: "..." }`.
     Optional: `questions: 6, seconds: 10` for a custom exam. `ability: ""` makes a book that is only read.
  2. Duplicate any `obj_book_*` object, rename it `obj_book_my_book`, and in its Create set `book_id = "my_book";`.
  3. Place it in a room.
