/// obj_saveui - Step
if (wait > 0) { wait -= 1; exit; }
var _dt = delta_time / 1000000;
anim_t += _dt;

if (msg_t > 0) {
    msg_t -= _dt;
    if (close_after) {
        if (msg_t <= 0) instance_destroy();
        exit;                                   // "Copied... Q.E.D." shows, then it closes
    }
}

var _up   = keyboard_check_pressed(vk_up)   || keyboard_check_pressed(ord("W"));
var _down = keyboard_check_pressed(vk_down) || keyboard_check_pressed(ord("S"));
var _ok   = keyboard_check_pressed(ord("Z")) || keyboard_check_pressed(vk_enter);
var _back = keyboard_check_pressed(ord("X")) || keyboard_check_pressed(ord("C")) || keyboard_check_pressed(vk_escape);

if (confirm) {
    if (_ok)        { confirm = false; act(); }
    else if (_back) { confirm = false; }
    exit;
}
if (_back && mode != "title") { instance_destroy(); exit; }

var _n = array_length(rows);
if (_up)   sel = (sel + _n - 1) mod _n;
if (_down) sel = (sel + 1) mod _n;
if (_ok)   pick();
