// =====================================================================
//  MATHPATH ENGINE - Music
// ---------------------------------------------------------------------
//  Import your track as a Sound, give it one of these names AND add one line
//  for it to music_tracks() below. Then it plays automatically, loops, and
//  crossfades when the scene changes.
//
//    mus_<RoomName>           a specific room, e.g. mus_Start_test  (checked first)
//    mus_overworld            any other overworld room
//    mus_menu                 the test menu (rm_select)
//    mus_battle_<enemy key>   one story enemy: mus_battle_polynomius, mus_battle_heavy_myth
//    mus_battle_<class>       random math enemies of a class: mus_battle_statistics,
//                             mus_battle_logic, mus_battle_linalg, mus_battle_analysis,
//                             mus_battle_complex, mus_battle_calculus
//    mus_battle_math          any random math enemy (if its class has no track)
//    mus_battle               every other battle
//    mus_victory              played once when a battle is won (optional)
//    mus_gameover             played once on GAME OVER (optional)
//
//  Missing tracks are fine: the next name in the list is tried, then silence.
//  Leaving a battle resumes the overworld music where it paused.
//  Press M to mute / unmute. Volume: global.music_volume (0..1).
//
//  From code you can also call:
//    music_play(music_find("mus_boss"))   play a track now (crossfade)
//    music_stop()                         fade to silence
//    music_jingle("mus_victory")          play once over silence
// =====================================================================

/// Make sure the (persistent) music player exists.
function music_ensure() {
    if (!instance_exists(obj_music)) instance_create_depth(0, 0, 0, obj_music);
}

/// YOUR TRACKS: add one line per imported track, like the examples below
/// (name: name, with a comma between lines, none after the last one).
/// (The game option "Automatically remove unused assets" deletes sounds that the
///  code only finds by name - a track listed here is kept in the game.)
function music_tracks() {
    return {
        // mus_overworld: mus_overworld,
        // mus_battle:    mus_battle
    };
}

/// Sound asset with this name, or -1 if there is none.
function music_find(_name) {
    if (!variable_global_exists("music_track_list")) global.music_track_list = music_tracks();
    var _snd = global.music_track_list[$ _name];
    if (!is_undefined(_snd)) return _snd;
    if (asset_get_type(_name) != asset_sound) return -1;
    return asset_get_index(_name);
}

/// First existing track from a list of names, or -1.
function music_first(_names) {
    for (var _i = 0; _i < array_length(_names); _i++) {
        var _snd = music_find(_names[_i]);
        if (_snd != -1) return _snd;
    }
    return -1;
}

/// The track for the current room (see the names above).
function music_room_track() {
    var _names = ["mus_" + room_get_name(room)];
    if (room == rm_battle) {
        if (variable_global_exists("battle_enemy")) {
            var _e = global.battle_enemy;
            if (variable_struct_exists(_e, "cls")) {
                array_push(_names, "mus_battle_" + _e.cls, "mus_battle_math");
            } else if (variable_global_exists("encounter")) {
                array_push(_names, "mus_battle_" + string(global.encounter));
            }
        }
        array_push(_names, "mus_battle");
    } else if (room == rm_select) {
        array_push(_names, "mus_menu");
    } else {
        array_push(_names, "mus_overworld");
    }
    return music_first(_names);
}

/// Crossfade to a track (-1 = silence).
function music_play(_snd, _fade_ms = 700) {
    music_ensure();
    with (obj_music) play(_snd, _fade_ms);
}

function music_stop(_fade_ms = 700) {
    music_play(-1, _fade_ms);
}

/// Play a short piece once (victory, game over). Does nothing if the track is missing.
function music_jingle(_name) {
    var _snd = music_find(_name);
    if (_snd == -1) return;
    music_ensure();
    with (obj_music) {
        play(-1, 300);
        jingle = audio_play_sound(_snd, 20, false, muted ? 0 : global.music_volume);
    }
}
