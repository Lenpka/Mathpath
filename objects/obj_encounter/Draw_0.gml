/// obj_encounter - Draw
// A small version of the battle drawing, standing on (x, y).
if (is_undefined(enemy)) exit;
var _s = variable_struct_exists(enemy, "overworld_scale") ? enemy.overworld_scale : ((encounter == "heavy_myth") ? 0.4 : 0.3);
draw_enemy_pixel(enemy, x, y - 26, t, _s, 1); // 1 art pixel = 1 room pixel, like the hero and tiles
