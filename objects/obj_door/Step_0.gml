/// obj_door - Step
if (target == -1 || game_paused()) exit;
var _p = instance_nearest(x, y, obj_player);
if (_p == noone || _p.warp_grace) exit;
if (touches(_p.x, _p.y)) {
    global.warp_from   = room;  // the new room places the hero at its portal back to here
    global.warp_tag    = tag;   // ...the one with the same tag, if there are several
    global.return_room = -1;
    fade_to(target);
}
