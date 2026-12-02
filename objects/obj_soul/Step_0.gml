/// obj_soul - Step
if (!variable_global_exists("box")) exit;
var _dt = 1 / game_get_speed(gamespeed_fps);
var _b  = global.box;

var _h = (keyboard_check(vk_right) || keyboard_check(ord("D"))) - (keyboard_check(vk_left) || keyboard_check(ord("A")));
var _v = (keyboard_check(vk_down)  || keyboard_check(ord("S"))) - (keyboard_check(vk_up)   || keyboard_check(ord("W")));

switch (mode) {
    case "gravity":
        x += _h * move_speed * _dt;
        var _jump_held    = keyboard_check(vk_up) || keyboard_check(ord("W"));
        var _jump_pressed = keyboard_check_pressed(vk_up) || keyboard_check_pressed(ord("W"));
        if (on_floor && _jump_pressed) {
            vy = -jump_speed;
            on_floor = false;
        }
        vy += grav * _dt;
        if (!_jump_held && vy < 0) vy += grav * 2 * _dt; // short hop when released
        y += vy * _dt;
        break;

    default: // "free"
        var _slow = keyboard_check(ord("X")) ? 0.5 : 1;
        x += _h * move_speed * _slow * _dt;
        y += _v * move_speed * _slow * _dt;
        break;
}

// Momentum: C dashes in the held direction (briefly invincible)
if (dash_cd > 0) dash_cd -= _dt;
if (can_dash && dash_cd <= 0 && keyboard_check_pressed(ord("C"))) {
    var _dv = (mode == "gravity") ? 0 : _v;   // the blue soul dashes sideways only
    var _dl = point_distance(0, 0, _h, _dv);
    if (_dl > 0) {
        dash_dx = _h / _dl * 380;
        dash_dy = _dv / _dl * 380;
        dash_t  = 0.12;
        dash_cd = 1.0;
        iframes = max(iframes, 0.2);
    }
}
if (dash_t > 0) {
    dash_t -= _dt;
    x += dash_dx * _dt;
    y += dash_dy * _dt;
}

// Stay inside the box
var _m = 7;
x = clamp(x, _b.x1 + _m, _b.x2 - _m);
on_floor = false;
if (y >= _b.y2 - _m) { y = _b.y2 - _m; if (vy > 0) vy = 0; on_floor = true; }
if (y <= _b.y1 + _m) { y = _b.y1 + _m; if (vy < 0) vy = 0; }

if (iframes > 0) iframes -= _dt;
