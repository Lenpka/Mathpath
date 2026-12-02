/// obj_dialogue - Step
var _dt = min(delta_time / 1000000, 1 / 30); // (the first frame after loading a room is long)
anim_t += _dt;
if (phase == "next") advance();
if (closed) exit;

var _len = string_length(text_full);
if (phase == "type" && text_pos < _len) text_pos = min(_len, text_pos + type_speed * _dt);
if (phase == "type" && text_pos >= _len && is_struct(line) && line.kind == "ask") {
    phase = "choose";                       // the question is typed: show the answers
    if (array_length(line.replies) == 0) phase = "next";
}

if (wait > 0) { wait -= 1; exit; }
var _ok   = keyboard_check_pressed(ord("Z")) || keyboard_check_pressed(vk_enter);
var _skip = keyboard_check_pressed(ord("X")) || keyboard_check_pressed(vk_shift);
var _up   = keyboard_check_pressed(vk_up)   || keyboard_check_pressed(ord("W"));
var _down = keyboard_check_pressed(vk_down) || keyboard_check_pressed(ord("S"));

switch (phase) {
    case "type":
        if (text_pos < _len) {
            if (_ok || _skip) text_pos = _len;   // show the rest at once
        } else if (_ok) {
            if (is_struct(line) && line.kind == "say" && page + 1 < array_length(line.pages)) {
                page += 1;
                show_page(line.pages[page]);
            } else {
                phase = "next";
                advance();
            }
        }
        break;

    case "choose":
        var _n = array_length(line.replies);
        if (_up)   sel = (sel + _n - 1) mod _n;
        if (_down) sel = (sel + 1) mod _n;
        if (_ok) {
            var _r = line.replies[sel];
            if (array_length(_r.steps) > 0) array_push(stack, { steps: _r.steps, i: 0 });
            phase = "next";
            advance();
        }
        break;
}
