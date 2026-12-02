/// obj_music - Create
// Persistent music player (created by music_ensure). See scr_music for the track names.
if (!variable_global_exists("music_volume")) global.music_volume = 0.8;

current   = -1;    // sound asset playing now (-1 = none)
voices    = {};    // string(asset) -> sound instance; paused tracks stay here to resume later
fading    = [];    // [{ inst, t }]: tracks fading out; paused when t runs out
jingle    = -1;    // one-shot sound instance (victory / game over)
muted     = settings_get("muted", 0) == 1;   // M; remembered in settings.ini (scr_save)
last_room = -1;    // the Step event notices room changes and picks that room's track

/// Crossfade to _snd (-1 = silence). The old track is paused, not stopped.
play = function(_snd, _fade_ms) {
    if (jingle != -1 && _snd != -1) { audio_stop_sound(jingle); jingle = -1; }
    if (_snd == current) return;
    if (current != -1) {
        var _old = voices[$ string(current)];
        if (!is_undefined(_old)) {
            audio_sound_gain(_old, 0, _fade_ms);
            array_push(fading, { inst: _old, t: _fade_ms / 1000 });
        }
    }
    current = _snd;
    if (_snd == -1) return;

    var _v = voices[$ string(_snd)];
    if (!is_undefined(_v)) {
        // it may still be fading out: keep it alive
        for (var _i = array_length(fading) - 1; _i >= 0; _i--) {
            if (fading[_i].inst == _v) array_delete(fading, _i, 1);
        }
    }
    if (!is_undefined(_v) && audio_is_paused(_v) && room == rm_battle) {
        audio_stop_sound(_v);                 // battle music always starts from the beginning
        _v = undefined;
    }
    if (!is_undefined(_v) && audio_is_paused(_v)) {
        audio_resume_sound(_v);               // overworld music continues where it stopped
    } else if (is_undefined(_v) || !audio_is_playing(_v)) {
        _v = audio_play_sound(_snd, 10, true, 0);
        voices[$ string(_snd)] = _v;
    }
    audio_sound_gain(_v, muted ? 0 : global.music_volume, _fade_ms);
};
