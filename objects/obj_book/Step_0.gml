/// obj_book - Step
if (save_key == "") {
    if (pickup_taken(id)) { instance_destroy(); exit; }
    var _b = book_get(book_id);
    if (is_undefined(_b)) {
        show_debug_message("obj_book: no book with id \"" + book_id + "\" in book_list()");
        instance_destroy();
        exit;
    }
    image_index = max(0, array_get_index(branch_names(), _b.branch));
}
if (game_paused()) exit;
var _p = instance_nearest(x, y, obj_player);
if (_p != noone && point_distance(x, y, _p.x, _p.y) < 14) {
    global.cleared[$ save_key] = true;
    book_take(book_id);
    instance_destroy();
}
