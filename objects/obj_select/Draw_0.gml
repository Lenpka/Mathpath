/// obj_select - Draw
var _px = room_text_px();
draw_graph_paper(make_colour_rgb(14, 20, 40), 20);

// Title riding a sine wave
var _title = "MATHPATH";
var _len = string_length(_title);
for (var _i = 1; _i <= _len; _i++) {
    var _cx = 320 + (_i - (_len + 1) / 2) * 40;
    var _cy = 60 + sin(t * 3 + _i * 0.6) * 6;
    draw_text_c(_cx, _cy, string_char_at(_title, _i), c_yellow, 4);
}
draw_text_c(320, 110, "Science RPG engine  -  battle test", c_aqua, 1);

// Encounter list (scrolls when it is longer than `rows`)
var _n     = array_length(encounters);
var _first = clamp(index - floor(rows / 2), 0, max(0, _n - rows));
if (_first > 0) draw_text_c(40, 126, "^", c_gray, 1);
if (_first + rows < _n) draw_text_c(40, 140 + rows * 25 - 8, "v", c_gray, 1);
for (var _j = _first; _j < min(_n, _first + rows); _j++) {
    var _e = encounters[_j];
    var _y = 140 + (_j - _first) * 25;
    var _sel = (_j == index);
    if (_sel) draw_soul(40, _y + 8, c_red, 1.1);
    text_draw(60, _y, _e.name, _sel ? c_yellow : _e.col, _px);
    text_draw(260, _y, _e.sub, _sel ? c_white : c_gray, _px);
}

text_draw(30, 372, "INSIGHT: " + string(global.player.insight) + "     EXP: " + string(global.player.exp), c_white, _px);
text_draw(30, 400, "Arrows: move    Z / Enter: confirm    X / Shift: back", c_ltgray, _px);
text_draw(30, 420, "In battle: ACT to understand the enemy, solve it to SPARE it.", c_ltgray, _px);
text_draw(30, 440, "Red soul: hold X to move slowly.   Blue soul: UP to jump.", c_ltgray, _px);
