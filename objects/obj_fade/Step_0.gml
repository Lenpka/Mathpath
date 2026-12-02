/// obj_fade - Step
var _dt = delta_time / 1000000;
if (phase == 0) {
    alpha = min(1, alpha + _dt / 0.25);
    if (alpha >= 1) {
        phase = 1;
        if (target != -1 && room_exists(target)) room_goto(target);
    }
} else {
    alpha = max(0, alpha - _dt / 0.3);
    if (alpha <= 0) instance_destroy();
}
