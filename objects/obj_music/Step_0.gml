/// obj_music - Step
// New room: play its track (runs after the room's Create events, so the battle enemy is known).
if (room != last_room) {
    last_room = room;
    play(music_room_track(), 700);
}

// Finished fade-outs: pause them, so they can resume later.
var _dt = delta_time / 1000000;
for (var _i = array_length(fading) - 1; _i >= 0; _i--) {
    fading[_i].t -= _dt;
    if (fading[_i].t <= 0) {
        audio_pause_sound(fading[_i].inst);
        array_delete(fading, _i, 1);
    }
}

// M: mute / unmute
if (keyboard_check_pressed(ord("M"))) {
    muted = !muted;
    settings_set("muted", muted ? 1 : 0);
    if (current != -1) {
        var _v = voices[$ string(current)];
        if (!is_undefined(_v)) audio_sound_gain(_v, muted ? 0 : global.music_volume, 200);
    }
    if (jingle != -1) audio_sound_gain(jingle, muted ? 0 : global.music_volume, 200);
}
