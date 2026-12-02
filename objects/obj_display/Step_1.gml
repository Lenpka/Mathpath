/// obj_display - Begin Step
if (center_next) {
    center_next = false;
    window_center();
}
var _w = window_get_width(), _h = window_get_height();
if (room != last_room || _w != last_w || _h != last_h) {
    display_apply();
    last_room = room;
    last_w    = window_get_width();
    last_h    = window_get_height();
}

// play time for the notebooks (scr_save); the start screen doesn't count
if (variable_global_exists("playtime") && !(instance_exists(obj_saveui) && obj_saveui.mode == "title")) {
    global.playtime += min(delta_time / 1000000, 0.25);
}
