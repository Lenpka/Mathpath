/// obj_select - Step
t += 1 / game_get_speed(gamespeed_fps);
var _n = array_length(encounters);
// X / Shift: back to the overworld room that opened this menu (F1 there)
if ((keyboard_check_pressed(ord("X")) || keyboard_check_pressed(vk_shift)) && variable_global_exists("menu_from") && room_exists(global.menu_from)) {
    global.return_room = global.menu_from;
    room_goto(global.menu_from);
    exit;
}
if (keyboard_check_pressed(vk_up))   index = (index + _n - 1) mod _n;
if (keyboard_check_pressed(vk_down)) index = (index + 1) mod _n;
if (keyboard_check_pressed(ord("Z")) || keyboard_check_pressed(vk_enter)) {
    // test battles come back to this menu
    global.return_room       = room;
    global.pending_encounter = "";
    global.after_fight_talk  = "";   // test battles never start a dialogue afterwards
    player_refresh();
    var _key = encounters[index].key;
    if (string_pos("math:", _key) == 1) _key += ":" + string(irandom(999999)); // a fresh random enemy
    global.encounter = _key;
    room_goto(rm_battle);
}
