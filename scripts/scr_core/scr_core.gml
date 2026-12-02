// =====================================================================
//  MATHPATH ENGINE - Core: player data, bullets, drawing helpers
// =====================================================================

// ---------- Player ----------

function player_init() {
    global.player = {
        name:    "STUDENT",
        lv:      1,
        hp:      20,
        maxhp:   20,
        atk:     10,
        insight: 0,   // gained by SPARING (understanding) enemies
        exp:     0,   // gained by FIGHTING them
        items:   [],
        abilities: {},  // learned ability ids (scr_progress)
        books:   [],    // titles of literature found
        spent:   0      // skill points spent
    };
    array_push(global.player.items, item_def("Coffee"), item_def("Energy Bar"), item_def("Cheat Sheet"));
    global.encounter = "polynomius";
    player_refresh();
}

/// Full HP before every battle (the bag is kept: items are found in the world)
function player_refresh() {
    player_update_stats();
    global.player.hp = global.player.maxhp;
}

// ---------- Bullets ----------

/// Spawn a bullet. _props sets its variables before Create runs:
///   kind: "graph"   -> rides y = f(u) inside the box (needs expr, attack, u, du, u_end, xs, ys)
///   kind: "physics" -> vx, vy, ax, ay (pixels/second), kill_floor
function bullet_spawn(_x, _y, _props) {
    return instance_create_depth(_x, _y, -10, obj_bullet, _props);
}

function bullet_clear() {
    with (obj_bullet) instance_destroy();
}

/// Use in a Create event: keeps values passed through instance_create_depth's struct.
function default_var(_name, _value) {
    if (!variable_instance_exists(id, _name)) variable_instance_set(id, _name, _value);
}

/// Add a string or an array of strings to a list of text lines.
function lines_append(_lines, _extra) {
    if (is_undefined(_extra)) return _lines;
    if (is_array(_extra)) {
        for (var _i = 0; _i < array_length(_extra); _i++) array_push(_lines, _extra[_i]);
    } else if (_extra != "") {
        array_push(_lines, _extra);
    }
    return _lines;
}

// ---------- Drawing ----------

function draw_soul(_x, _y, _col, _s = 1) {
    draw_set_colour(_col);
    draw_circle(_x - 3 * _s, _y - 2 * _s, 3.3 * _s, false);
    draw_circle(_x + 3 * _s, _y - 2 * _s, 3.3 * _s, false);
    draw_triangle(_x - 6.2 * _s, _y - 1 * _s, _x + 6.2 * _s, _y - 1 * _s, _x, _y + 6 * _s, false);
}

/// Black box with a thick white border (the battle box)
function draw_frame(_x1, _y1, _x2, _y2, _t = 3) {
    draw_set_colour(c_black);
    draw_rectangle(_x1, _y1, _x2, _y2, false);
    draw_set_colour(c_white);
    for (var _i = 0; _i < _t; _i++) draw_rectangle(_x1 - _i, _y1 - _i, _x2 + _i, _y2 + _i, true);
}

function draw_bar(_x, _y, _w, _h, _frac, _fg, _bg) {
    draw_set_colour(_bg);
    draw_rectangle(_x, _y, _x + _w, _y + _h, false);
    if (_frac > 0) {
        draw_set_colour(_fg);
        draw_rectangle(_x, _y, _x + _w * clamp(_frac, 0, 1), _y + _h, false);
    }
}

/// Centred text. _scale 1 = normal text size (see room_text_px in scr_text).
function draw_text_c(_x, _y, _s, _col = c_white, _scale = 1) {
    text_draw(_x, _y, _s, _col, room_text_px(_scale), 0, fa_center);
}

/// Draws an enemy with its hand-drawn sprite (64x52, origin in the middle) at (_x, _y).
///   _scale: 1 = battle size (2 room pixels per sprite pixel), ~0.3 overworld (1 room pixel, like the hero)
///   _px:    kept for old calls, not used any more
/// An enemy without a sprite (e.g. your own fight with no `sprite`) shows a "?" placeholder.
function draw_enemy_pixel(_enemy, _x, _y, _t, _scale, _px = 1) {
    if (enemy_draw_sprite(_enemy, _x, _y, _t, _scale)) return;
    var _k = max(1, round(_scale * 2));
    draw_set_colour(c_white);
    draw_circle(_x, _y, 18 * _k, true);
    draw_text_c(_x, _y - 7 * _k, "?", c_white, _k);
}

/// Draws the enemy's sprite, if it has one; false if it has none.
/// enemy.sprite_frame(t) returns undefined (no sprite) or
///   { spr, img, layered, c1, c2 }: layered sprites keep 3 sub-images per frame:
///   img = main part (tinted c1), img+1 = accent (tinted c2), img+2 = fixed colours.
function enemy_draw_sprite(_enemy, _x, _y, _t, _scale) {
    var _f = _enemy.sprite_frame(_t);
    if (is_undefined(_f)) return false;
    var _k  = max(1, round(_scale * 2));
    var _dx = floor(_x), _dy = floor(_y);
    var _filter = gpu_get_texfilter();
    gpu_set_texfilter(false);
    if (_f.layered) {
        draw_sprite_ext(_f.spr, _f.img,     _dx, _dy, _k, _k, 0, _f.c1, 1);
        draw_sprite_ext(_f.spr, _f.img + 1, _dx, _dy, _k, _k, 0, _f.c2, 1);
        draw_sprite_ext(_f.spr, _f.img + 2, _dx, _dy, _k, _k, 0, c_white, 1);
    } else {
        draw_sprite_ext(_f.spr, _f.img, _dx, _dy, _k, _k, 0, c_white, 1);
    }
    gpu_set_texfilter(_filter);
    return true;
}

/// A sprite by name, or -1 if the project has no such sprite.
/// The enemy sprites are listed here BY REFERENCE on purpose: the game option
/// "Automatically remove unused assets" strips sprites that code only finds by
/// name (asset_get_index), and the enemies would show the "?" placeholder.
/// A new enemy sprite must be added to this list too.
function enemy_sprite_find(_name) {
    if (!variable_global_exists("enemy_sprites")) {
        global.enemy_sprites = {
            spr_enemy_polynomius: spr_enemy_polynomius, spr_enemy_heavy_myth: spr_enemy_heavy_myth,
            spr_me_bell: spr_me_bell, spr_me_histogram: spr_me_histogram, spr_me_boxplot: spr_me_boxplot,
            spr_me_scatter: spr_me_scatter, spr_me_pie: spr_me_pie,
            spr_me_gate: spr_me_gate, spr_me_venn: spr_me_venn, spr_me_table: spr_me_table,
            spr_me_quantifier: spr_me_quantifier,
            spr_me_matrix: spr_me_matrix, spr_me_vectors: spr_me_vectors,
            spr_me_parallelogram: spr_me_parallelogram, spr_me_eigen: spr_me_eigen,
            spr_me_surface: spr_me_surface, spr_me_contour: spr_me_contour, spr_me_integral: spr_me_integral,
            spr_me_field: spr_me_field,
            spr_me_spiral: spr_me_spiral, spr_me_roots: spr_me_roots, spr_me_cardioid: spr_me_cardioid,
            spr_me_imag: spr_me_imag,
            spr_me_tangent: spr_me_tangent, spr_me_limit: spr_me_limit, spr_me_series: spr_me_series,
            spr_me_slope: spr_me_slope
        };
    }
    var _spr = global.enemy_sprites[$ _name];
    if (!is_undefined(_spr)) return _spr;
    if (asset_get_type(_name) == asset_sprite) return asset_get_index(_name); // only if kept in the build
    return -1;
}

/// Faint graph-paper background
function draw_graph_paper(_col, _step) {
    draw_set_colour(_col);
    for (var _gx = 0; _gx <= room_width; _gx += _step) draw_line(_gx, 0, _gx, room_height);
    for (var _gy = 0; _gy <= room_height; _gy += _step) draw_line(0, _gy, room_width, _gy);
}
