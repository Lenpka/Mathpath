/// obj_encounter - Step
var _dt = 1 / game_get_speed(gamespeed_fps);
t += _dt;

if (is_undefined(enemy)) {
    enemy    = enemy_create(encounter);
    save_key = room_get_name(room) + ":" + object_get_name(object_index) + ":" + string(xstart) + "," + string(ystart);
    if (variable_global_exists("cleared") && variable_struct_exists(global.cleared, save_key)) {
        instance_destroy(); // already spared or defeated
        exit;
    }
}

depth = -y;

var _p = instance_nearest(x, y, obj_player);
if (_p != noone && _p.battle_cooldown <= 0 && point_distance(x, y, _p.x, _p.y) < 22) {
    // come back a step away from the enemy, so the battle doesn't restart at once
    var _a = point_direction(x, y, _p.x, _p.y);
    battle_start(encounter, _p.x + lengthdir_x(16, _a), _p.y + lengthdir_y(16, _a), save_key);
}
