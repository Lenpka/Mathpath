/// obj_player - Step
var _dt = 1 / game_get_speed(gamespeed_fps);

// Just came through a portal: stand in front of the portal here that leads back.
// (Several portals back to that room? The one with the same `tag` wins.)
if (arrive_from != -1) {
    var _back = noone;
    with (obj_door) {
        if (target == other.arrive_from
            && (_back == noone || (tag == other.arrive_tag && _back.tag != other.arrive_tag))) _back = id;
    }
    if (_back != noone) {
        x = _back.x + _back.arrive_dx;
        y = _back.y + _back.arrive_dy;
        // face away from the portal
        if (abs(_back.arrive_dx) > abs(_back.arrive_dy)) facing = (_back.arrive_dx > 0) ? "e" : "w";
        else facing = (_back.arrive_dy < 0) ? "n" : "s";
        sprite_index = sprites.idle[$ facing];
    }
    arrive_from = -1;
    warp_grace  = true;
}
// SCRATCH PAPER: a moment after the room started (after the portal placement above), jot the game
// down - but not in the middle of a menu, a book or a talk: then a little later.
if (autosave_t > 0) {
    autosave_t -= _dt;
    if (autosave_t <= 0) {
        if (game_paused()) autosave_t = 0.25;
        else save_auto();
    }
}
// Stay "safe" while still standing in a portal's zone, so arriving inside one doesn't bounce you back.
if (warp_grace) {
    warp_grace = false;
    with (obj_door) {
        if (touches(other.x, other.y)) other.warp_grace = true;
    }
}

// Menu open or screen fading: the world stops.
if (game_paused()) {
    battle_cooldown = max(battle_cooldown, 0.3);
    image_speed = 0;
    exit;
}
image_speed = 1;
if (keyboard_check_pressed(ord("C"))) {
    instance_create_depth(0, 0, -9000, obj_menu);
    exit;
}

var _h = (keyboard_check(vk_right) || keyboard_check(ord("D"))) - (keyboard_check(vk_left) || keyboard_check(ord("A")));
var _v = (keyboard_check(vk_down)  || keyboard_check(ord("S"))) - (keyboard_check(vk_up)   || keyboard_check(ord("W")));
var _len = point_distance(0, 0, _h, _v);
var _run = keyboard_check(vk_shift);
moving = (_len > 0);

if (moving) {
    var _spd = _run ? run_speed : move_speed;
    var _dx = _h / _len * _spd * _dt;
    var _dy = _v / _len * _spd * _dt;
    if (edge_exit(_dx, _dy)) exit; // walked off a side that leads to another room
    var _free = !can_stand(x, y); // placed somewhere blocked: let him walk out
    if (_free || can_stand(x + _dx, y)) x += _dx;
    if (_free || can_stand(x, y + _dy)) y += _dy;
}

// Face the walking direction (8 ways); keep the last one when standing still.
if (moving) {
    var _names = [["nw", "n", "ne"], ["w", "", "e"], ["sw", "s", "se"]];
    facing = _names[_v + 1][_h + 1];
}
var _anim = moving ? (_run ? "run" : "walk") : "idle";
var _set  = sprites[$ _anim];
var _spr  = _set[$ facing];
if (sprite_index != _spr) {
    // turning keeps the step cycle going; starting, stopping or switching walk/run restarts it
    var _keep = (_anim == anim) && moving;
    sprite_index = _spr;
    if (!_keep) image_index = 0;
}
anim = _anim;

depth = -y; // things lower on screen are drawn in front
if (battle_cooldown > 0) battle_cooldown -= _dt;

if (keyboard_check_pressed(vk_f4)) {
    window_set_fullscreen(!window_get_fullscreen());
    settings_set("fullscreen", window_get_fullscreen() ? 1 : 0);   // remembered next time (scr_save)
}
if (keyboard_check_pressed(vk_f1)) { // test menu: try any enemy / attack quickly (X there = back here)
    global.menu_from   = room;
    global.return_room = room;
    global.return_x    = x;
    global.return_y    = y;
    room_goto(rm_select);
}
