// =====================================================================
//  MATHPATH ENGINE - Overworld: tile collision and battle transitions
// =====================================================================

// ---------- Tile collision ----------
// Every ts_* tileset uses the same layout, so one rule works in every world:
//   rows 1-2 (indices 8-23)  wall pieces          -> solid
//   row 4    (indices 32-39) bottom halves of props -> solid
// Floors, ceilings and prop tops are walkable. A spot with no tile on any
// tile layer is outside the map and counts as solid.

function tile_is_solid(_index) {
    return (_index >= 8 && _index <= 23) || (_index >= 32 && _index <= 39);
}

/// All tilemaps in the current room (call once, e.g. in a Create event).
function world_tilemaps() {
    var _out = [];
    var _layers = layer_get_all();
    for (var _i = 0; _i < array_length(_layers); _i++) {
        var _tm = layer_tilemap_get_id(_layers[_i]);
        if (_tm != -1) array_push(_out, _tm);
    }
    return _out;
}

/// True if the pixel can't be walked on.
function tile_blocks(_tilemaps, _px, _py) {
    var _n = array_length(_tilemaps);
    if (_n == 0) return false; // room without tiles: nothing blocks
    var _any = false;
    for (var _i = 0; _i < _n; _i++) {
        var _data = tilemap_get_at_pixel(_tilemaps[_i], _px, _py);
        if (_data == -1) continue;
        var _idx = tile_get_index(_data);
        if (_idx == 0) continue;
        _any = true;
        if (tile_is_solid(_idx)) return true;
    }
    return !_any;
}

// ---------- Rooms joined at their edges ----------
// Walking off a side of a room takes the hero to the room listed for that side,
// and he comes in at the opposite side there (at the same x or y, moved along
// the edge to the nearest floor). A side with no room listed is just a wall.
// The floor must reach the room's border on that side, or he can't get there.
// List BOTH directions: if A has right: B, give B left: A.
//
//     case rm_hall:   return { right: rm_garden, up: rm_attic };
//     case rm_garden: return { left: rm_hall };
//     case rm_attic:  return { down: rm_hall };

/// The rooms next to `_room`: a struct with any of up / right / down / left.
function room_edges(_room) {
    switch (_room) {
        // add your rooms here, see the example above
        default: break;
    }
    return {};
}

// ---------- Battles started from the overworld ----------

/// Start a battle against `_key`, remembering where to come back to.
/// _after_talk: a dialogue id to play after a win (a dialogue's start_fight passes it), or "".
function battle_start(_key, _return_x, _return_y, _save_key = "", _after_talk = "") {
    global.encounter         = _key;
    global.after_fight_talk  = _after_talk;
    global.return_room       = room;
    global.return_x          = _return_x;
    global.return_y          = _return_y;
    global.pending_encounter = _save_key;
    player_refresh();
    room_goto(rm_battle);
}

/// Room to go to when a battle ends.
function battle_return_room() {
    if (variable_global_exists("return_room") && room_exists(global.return_room)) return global.return_room;
    return rm_select;
}

/// Called when a battle is won (spared or defeated): that overworld enemy stays gone.
function battle_mark_cleared() {
    if (!variable_global_exists("cleared")) global.cleared = {};
    if (variable_global_exists("pending_encounter") && global.pending_encounter != "") {
        global.cleared[$ global.pending_encounter] = true;
        global.pending_encounter = "";
    }
}

/// Called when a battle is won: _how is "spared" or "defeated".
/// Sets the flag "won_<fight id>" and queues the dialogue for afterwards (start_fight's `after`).
function battle_won_talk(_how) {
    var _test = (battle_return_room() == rm_select);   // F1 test battles change no flags
    if (!_test && variable_global_exists("encounter")) flag_set("won_" + string(global.encounter), _how);
    var _after = variable_global_exists("after_fight_talk") ? global.after_fight_talk : "";
    global.after_fight_talk = "";
    global.pending_talk     = _after;   // obj_player plays it when the overworld room starts
}
