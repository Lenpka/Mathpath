/// obj_enc_math - Create
// A random math enemy (see scr_math_enemies). Set math_class in the instance's
// Creation Code to fix its class: "statistics", "logic", "linalg", "analysis",
// "complex", "calculus" - or leave "any".
// Its seed comes from the run seed and its position, so it is the same creature
// whenever you come back (until a new game).
event_inherited();
math_class = "any";
if (!variable_global_exists("world_seed")) global.world_seed = irandom(999999);
encounter = "math:" + math_class + ":" + string(global.world_seed + floor(x) * 73 + floor(y) * 151);
