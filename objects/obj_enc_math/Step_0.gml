/// obj_enc_math - Step
// Creation Code may have changed math_class after Create: rebuild the key once.
if (is_undefined(enemy)) {
    encounter = "math:" + math_class + ":" + string(global.world_seed + floor(xstart) * 73 + floor(ystart) * 151);
}
event_inherited();
