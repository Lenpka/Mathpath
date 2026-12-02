/// obj_select - Create
// Test menu: pick an enemy to fight.
randomize();
if (!variable_global_exists("player")) player_init();
music_ensure();
display_ensure();

encounters = [
    { key: "polynomius", name: "POLYNOMIUS", sub: "Math - derivatives and the power rule",         col: make_colour_rgb(190, 90, 255) },
    { key: "heavy_myth", name: "HEAVY MYTH", sub: "Physics - free fall and projectiles (blue soul)", col: make_colour_rgb(160, 160, 180) },
    // random math enemies: a new one every time (see scr_math_enemies)
    { key: "math:statistics", name: "RANDOM STATISTICS", sub: "Mean, median, probability",           col: make_colour_rgb(255, 170, 90) },
    { key: "math:logic",      name: "RANDOM LOGIC",      sub: "Truth values, De Morgan, truth tables", col: make_colour_rgb(120, 220, 255) },
    { key: "math:linalg",     name: "RANDOM LIN. ALGEBRA", sub: "Determinants, A*v, eigenvalues",     col: make_colour_rgb(120, 255, 160) },
    { key: "math:analysis",   name: "RANDOM ANALYSIS",   sub: "Partial derivatives, integrals, grad", col: make_colour_rgb(255, 120, 200) },
    { key: "math:complex",    name: "RANDOM COMPLEX",    sub: "|z|, products, powers of i",            col: make_colour_rgb(200, 150, 255) },
    { key: "math:calculus",   name: "RANDOM CALCULUS",   sub: "Derivatives, limits, series",           col: make_colour_rgb(255, 230, 110) },
    { key: "math:any",        name: "RANDOM MATH",       sub: "Any class - surprise!",                 col: c_white }
];
// your own fights (scr_my_fights) come after these
var _fights = fights_registry();
for (var _f = 0; _f < array_length(global.fight_ids); _f++) {
    var _id = global.fight_ids[_f];
    var _o  = _fights[$ _id];
    var _cs = _o[$ "colours"];
    array_push(encounters, {
        key:  _id,
        name: _o[$ "name"] ?? string_upper(_id),
        sub:  _o[$ "sub"] ?? "My fight (scr_my_fights)",
        col:  (is_array(_cs) && array_length(_cs) > 0) ? _cs[0] : c_white
    });
}
index = 0;
rows  = 9; // visible lines; the list scrolls
t = 0;
