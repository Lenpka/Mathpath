# Adding your music

You write the music — the game only needs it **imported with the right name**. Nothing to code.

## 1. Import a track

1. In GameMaker's Asset Browser, drag your file (`.ogg`, `.wav` or `.mp3`) onto the **Sounds** group
   (or right-click → Create → Sound, then load the file).
2. **Rename** the sound to one of the names below.
3. For long tracks, open the sound and set **Attributes → Compressed - Streamed** (saves memory).
4. Run the game. Done.

## 2. The names

The first name that exists wins; missing names are skipped, and if nothing fits there is silence.

| name | plays in |
|---|---|
| `mus_<RoomName>` | that one room, e.g. `mus_Start_test` — checked first, for every room |
| `mus_overworld` | every other overworld room |
| `mus_menu` | the test menu (F1) |
| `mus_battle_polynomius` | the POLYNOMIUS battle |
| `mus_battle_heavy_myth` | the HEAVY MYTH battle |
| `mus_battle_statistics` | random STATISTICS enemies |
| `mus_battle_logic` | random LOGIC enemies |
| `mus_battle_linalg` | random LINEAR ALGEBRA enemies |
| `mus_battle_analysis` | random ANALYSIS enemies |
| `mus_battle_complex` | random COMPLEX ANALYSIS enemies |
| `mus_battle_calculus` | random CALCULUS enemies |
| `mus_battle_math` | any random math enemy whose class has no own track |
| `mus_battle` | every other battle |
| `mus_victory` | once, when you win or spare (optional) |
| `mus_gameover` | once, on GAME OVER (optional) |

So you can start with just `mus_overworld` and `mus_battle`, and add the special ones later.

## 3. How it behaves

- Tracks **loop** and **crossfade** (0.7 s) when the scene changes.
- Entering a battle **pauses** the overworld music; leaving the battle **resumes it where it stopped**.
- Battle music always starts from the beginning.
- **M** mutes / unmutes. The volume is `global.music_volume` (0 to 1, default 0.8), e.g. set it in `player_init()`.

Tip for seamless loops: make the last beat flow into the first one, and export without silence at the end.
If a track has an **intro that shouldn't repeat**, tell me — I'll add intro + loop support.

## 4. From code (optional)

```gml
music_play(music_find("mus_boss"));   // switch to any track now (crossfade)
music_stop();                         // fade to silence
music_jingle("mus_level_up");         // play once over silence
```

The system lives in `scr_music` (track names, functions) and `obj_music` (the player; created automatically).
