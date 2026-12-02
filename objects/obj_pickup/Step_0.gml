/// obj_pickup - Step
if (save_key == "") {
    if (pickup_taken(id)) { instance_destroy(); exit; }
    if (!variable_global_exists("world_seed")) global.world_seed = irandom(999999);
    var _names = ["Coffee", "Energy Bar", "Sandwich", "Cheat Sheet", "Textbook Summary"];
    item = _names[(floor(xstart) * 7 + floor(ystart) * 13 + global.world_seed) mod array_length(_names)];
}
if (game_paused()) exit;
var _p = instance_nearest(x, y, obj_player);
if (_p == noone) exit;
if (point_distance(x, y, _p.x, _p.y) < 14) {
    if (item_add(item)) {
        var _d = item_def(item);
        toast("Found: " + item + "  (+" + string(_d.heal) + " HP in battle)\n" + _d.text);
        global.cleared[$ save_key] = true;
        instance_destroy();
    } else if (!full_warned) {
        toast("Your bag is full! (" + string(bag_size()) + " items)");
        full_warned = true;
    }
} else {
    full_warned = false;
}
