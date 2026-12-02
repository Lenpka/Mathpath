/// obj_player - Create
// The hero in the overworld. Arrows / WASD to walk, hold Shift to run, C opens the menu.
// Walls and the bottom halves of props block him (see scr_world).
if (!variable_global_exists("player")) {
    randomize();
    player_init();
}
music_ensure();
display_ensure();
save_globals_ensure();

// SCRATCH PAPER (scr_save): jot the game down a moment after the room starts
// (not right after loading or at the start screen - nothing new to write)
autosave_t = 0.5;
if (variable_global_exists("autosave_skip") && global.autosave_skip) autosave_t = 0;
global.autosave_skip = false;

// The very first room of a run: settings, and the notebooks if anything was ever written
if (!variable_global_exists("boot_done")) {
    global.boot_done = true;
    if (settings_get("fullscreen", 0) == 1) window_set_fullscreen(true);
    if (save_any()) {
        instance_create_depth(0, 0, -12000, obj_saveui, { mode: "title" });
        autosave_t = 0;
    }
}

move_speed      = 110; // pixels per second, walking
run_speed       = 190; // pixels per second, running (Shift)
moving          = false;
battle_cooldown = 0.6; // seconds before an enemy can start a battle (after spawning / returning)
tilemaps        = world_tilemaps();

// Sprites for the 8 directions; he keeps facing the last direction he walked.
sprites = {
    idle: { s: spr_young_man_idle_s, se: spr_young_man_idle_se, e: spr_young_man_idle_e, ne: spr_young_man_idle_ne,
            n: spr_young_man_idle_n, nw: spr_young_man_idle_nw, w: spr_young_man_idle_w, sw: spr_young_man_idle_sw },
    walk: { s: spr_young_man_walk_s, se: spr_young_man_walk_se, e: spr_young_man_walk_e, ne: spr_young_man_walk_ne,
            n: spr_young_man_walk_n, nw: spr_young_man_walk_nw, w: spr_young_man_walk_w, sw: spr_young_man_walk_sw },
    run:  { s: spr_young_man_run_s, se: spr_young_man_run_se, e: spr_young_man_run_e, ne: spr_young_man_run_ne,
            n: spr_young_man_run_n, nw: spr_young_man_run_nw, w: spr_young_man_run_w, sw: spr_young_man_run_sw }
};
facing       = "s";
anim         = "idle"; // "idle", "walk" or "run" last step
sprite_index = sprites.idle.s;
// Four texture pixels per room pixel for the overworld character.
image_xscale = 0.25;
image_yscale = 0.25;
image_speed  = 1;

// Came through a portal? The first Step puts him in front of the portal that leads back.
arrive_from = variable_global_exists("warp_from") ? global.warp_from : -1;
arrive_tag  = variable_global_exists("warp_tag") ? global.warp_tag : "";
global.warp_from = -1;
global.warp_tag  = "";
warp_grace  = false; // true while still standing on the arrival portal

// Walked off a side of the last room? (see room_edges in scr_world)
var _edge = variable_global_exists("edge_from") ? global.edge_from : undefined;
global.edge_from = undefined;

/// Can the hero's feet stand at (_x, _y)?
can_stand = function(_x, _y) {
    var _l = _x - 7, _r = _x + 7, _t = _y - 6, _b = _y - 1;
    if (_l < 0 || _t < 0 || _r >= room_width || _b >= room_height) return false;
    return !tile_blocks(tilemaps, _l, _t) && !tile_blocks(tilemaps, _r, _t)
        && !tile_blocks(tilemaps, _l, _b) && !tile_blocks(tilemaps, _r, _b)
        && !npc_blocks(_x, _y);
};

/// Walking toward a side of the room that has a room next to it (room_edges)? Go there.
/// (_dx, _dy) is this step's movement. Returns true if the room change started.
edge_exit = function(_dx, _dy) {
    var _sides = [];
    if (_dx > 0 && x + 7 + _dx >= room_width)  array_push(_sides, "right");
    if (_dx < 0 && x - 7 + _dx < 0)            array_push(_sides, "left");
    if (_dy > 0 && y - 1 + _dy >= room_height) array_push(_sides, "down");
    if (_dy < 0 && y - 6 + _dy < 0)            array_push(_sides, "up");
    if (array_length(_sides) == 0) return false;
    var _edges = room_edges(room);
    for (var _i = 0; _i < array_length(_sides); _i++) {
        var _to = _edges[$ _sides[_i]];
        if (_to == undefined || !room_exists(_to)) continue;
        var _side = _sides[_i], _ex = x, _ey = y; // locals: inside { } x / y could mean the struct's own
        global.edge_from   = { side: _side, x: _ex, y: _ey };
        global.warp_from   = -1;
        global.return_room = -1;
        fade_to(_to);
        return true;
    }
    return false;
};

// Came in over an edge: enter at the opposite side, at the same x (or y),
// sliding along that side to the nearest spot he can stand on.
if (is_struct(_edge)) {
    var _in = 10; // pixels inside the border, so he doesn't bounce straight back
    var _side = _edge.side;
    var _facing = "s";
    var _px = clamp(_edge.x, 8, room_width - 9);
    var _py = clamp(_edge.y, 7, room_height - 1);
    switch (_side) {
        case "right": _px = 7 + _in;                _facing = "e"; break; // left the old room on its right...
        case "left":  _px = room_width - 8 - _in;   _facing = "w"; break; // ...so come in on the left here
        case "down":  _py = 6 + _in;                _facing = "s"; break;
        default:      _py = room_height - 1 - _in;  _facing = "n"; break; // "up"
    }
    var _along_x = (_side == "up" || _side == "down");
    var _len = _along_x ? room_width : room_height;
    x = _px;
    y = _py;
    for (var _o = 0; _o <= _len; _o += 2) {
        if (_along_x) {
            if (can_stand(_px + _o, _py)) { x = _px + _o; break; }
            if (can_stand(_px - _o, _py)) { x = _px - _o; break; }
        } else {
            if (can_stand(_px, _py + _o)) { y = _py + _o; break; }
            if (can_stand(_px, _py - _o)) { y = _py - _o; break; }
        }
    }
    facing       = _facing;
    sprite_index = sprites.idle[$ facing];
    warp_grace   = true; // landed on a portal by the edge? don't take it until he steps off
}

// Back from a battle that started in this room: stand where we were.
came_back = false; // (obj_npc: an auto zone he stands in doesn't start again)
if (variable_global_exists("return_room") && global.return_room == room && variable_global_exists("return_x")) {
    if (can_stand(global.return_x, global.return_y)) {
        x = global.return_x;
        y = global.return_y;
    }
    came_back = true;
}

// Loaded from a notebook (scr_save): stand where it was written
if (variable_global_exists("load_spot") && is_struct(global.load_spot)) {
    var _ls = global.load_spot;
    global.load_spot = undefined;
    if (can_stand(_ls.x, _ls.y)) {
        x = _ls.x;
        y = _ls.y;
    }
    if (variable_struct_exists(sprites.idle, _ls.facing)) facing = _ls.facing;
    sprite_index = sprites.idle[$ facing];
    came_back    = true;   // an auto talk zone he was saved in doesn't start again at once
    warp_grace   = true;   // saved standing on a portal? don't take it until he steps off
}
if (variable_global_exists("load_note") && global.load_note != "") {
    toast(global.load_note);
    global.load_note = "";
}
depth = -y;

// Won a fight that a dialogue started (start_fight with `after`)? That dialogue plays now.
dialogue_after_battle();
