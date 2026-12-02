/// obj_npc - Step
if (save_key == "") {
    if (pickup_taken(id)) { instance_destroy(); exit; }   // left for good earlier
    // back from a battle and standing in this auto zone: don't start it again at once
    var _p0 = instance_nearest(x, y, obj_player);
    if (auto && _p0 != noone && _p0.came_back && touches(_p0.x, _p0.y)) inside = true;
}
depth  = -y;
anim_t += delta_time / 1000000;
near   = false;
if (game_paused()) { was_paused = true; exit; }
if (was_paused) { was_paused = false; exit; }
if (talk == "") exit;
var _p = instance_nearest(x, y, obj_player);
if (_p == noone) exit;

if (auto) {
    var _in = touches(_p.x, _p.y);
    if (_in && !inside && !(once && flag_get("talked_" + talk))) {
        if (!dialogue_open(talk, id)) _in = false;   // couldn't start now: try again next step
    }
    inside = _in;
    exit;
}

near = in_reach(_p.x, _p.y);
if (near && !dialogue_locked() && (keyboard_check_pressed(ord("Z")) || keyboard_check_pressed(vk_enter))) {
    near = false;
    dialogue_open(talk, id);
}
