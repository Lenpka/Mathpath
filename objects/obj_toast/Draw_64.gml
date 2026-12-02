/// obj_toast - Draw GUI
var _a = min(1, life * 3);
draw_set_alpha(0.85 * _a);
draw_set_colour(c_black);
draw_rectangle(20, 262, 460, 306, false);
draw_set_alpha(_a);
draw_set_colour(c_white);
draw_rectangle(20, 262, 460, 306, true);
ui_text(28, 268, text, c_white, 1, 424);
draw_set_alpha(1);
