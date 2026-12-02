/// obj_npc - Draw
if (!hidden) draw_self();
if (!near) exit;

// a small speech bubble with three dots above them, bobbing
var _bx = round(x);
var _by = round(bbox_top) - 5 + ((frac(anim_t * 1.2) < 0.5) ? 0 : -1);
draw_set_colour(c_black);
draw_rectangle(_bx - 8, _by - 9, _bx + 8, _by, false);
draw_rectangle(_bx - 2, _by, _bx + 2, _by + 3, false);
draw_set_colour(c_white);
draw_rectangle(_bx - 7, _by - 8, _bx + 7, _by - 1, false);
draw_rectangle(_bx - 1, _by - 1, _bx + 1, _by + 2, false);
draw_set_colour(c_black);
for (var _i = -1; _i <= 1; _i++) draw_rectangle(_bx + _i * 4 - 1, _by - 5, _bx + _i * 4, _by - 4, false);
