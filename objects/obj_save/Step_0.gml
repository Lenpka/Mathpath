/// obj_save - Step
// (replaces obj_npc's Step: Z opens the notebooks instead of a talk)
depth  = -y;
anim_t += delta_time / 1000000;
near   = false;
if (game_paused()) { was_paused = true; exit; }
if (was_paused) { was_paused = false; exit; }   // the key that closed a menu must not reopen it
var _p = instance_nearest(x, y, obj_player);
if (_p == noone) exit;

near = in_reach(_p.x, _p.y);
if (near && !dialogue_locked() && (keyboard_check_pressed(ord("Z")) || keyboard_check_pressed(vk_enter))) {
    near = false;
    instance_create_depth(0, 0, -12000, obj_saveui, { mode: "save" });
}
