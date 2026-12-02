// =====================================================================
//  MATHPATH ENGINE - Saving: NOTEBOOKS
// ---------------------------------------------------------------------
//  A student keeps his proofs in notebooks:
//    NOTEBOOK I, II, III   written at a BLACKBOARD (obj_save): Z next to it, pick a notebook.
//    SCRATCH PAPER         the game jots itself down every time an overworld room starts
//                          (so also right after a won battle). You can load it, not pick it.
//  Loading: when the game starts (if anything was ever written), from the C menu
//  (tab NOTES), and after GAME OVER (X = back to your notes).
//
//  What is kept: the player (LV, EXP, INSIGHT, abilities, books, items, skill points),
//  every cleared enemy / taken pickup / NPC that left (global.cleared), dialogue flags
//  (global.flags), the seed of the random enemies, play time, the room and the spot.
//  Rooms are kept by NAME, so reordering rooms never breaks a notebook.
//
//  Files (the game's save folder: %LOCALAPPDATA%\Mathpath on Windows):
//    notebook_1.sav .. notebook_3.sav, scratch.sav, each with a .bak (the page before)
//    settings.ini   mute and fullscreen (not part of any notebook)
//  A file is "<sha1 of the body>" + newline + "<body as JSON>". A new file is written
//  to .tmp and read back before it replaces the old one; the old one becomes the .bak.
//  A torn or hand-edited file fails the check and its .bak is used instead.
//  Every save has a version. save_migrate() upgrades old ones, and anything a notebook
//  doesn't have gets its new-game value - adding things to the game never breaks old saves.
//
//  New room?  Give it a name for the notebook list in room_title() below.
// =====================================================================

#macro SAVE_VERSION 1
#macro SAVE_SLOTS   3     // notebooks I..III; slot 0 is the scratch paper (autosave)

// ---------- names ----------

function save_file(_slot) {
    return (_slot == 0) ? "scratch.sav" : ("notebook_" + string(_slot) + ".sav");
}

function save_slot_title(_slot) {
    var _roman = ["SCRATCH PAPER", "NOTEBOOK I", "NOTEBOOK II", "NOTEBOOK III"];
    return (_slot >= 0 && _slot < array_length(_roman)) ? _roman[_slot] : ("NOTEBOOK " + string(_slot));
}

/// Name of a place for the notebook list. Add your rooms here.
function room_title(_room) {
    switch (_room) {
        case Start_test:  return "University";
        case rm_math_dim: return "Math Dimension";
    }
    return string_replace_all(room_get_name(_room), "_", " ");
}

/// Rooms you can be saved in: the overworld (not battles or the test menu).
function save_room_ok(_room) {
    return room_exists(_room) && _room != rm_battle && _room != rm_select;
}

/// 0:42 (hours:minutes)
function time_text(_seconds) {
    var _m = floor(max(0, _seconds) / 60);
    return string(_m div 60) + ":" + string_replace(string_format(_m mod 60, 2, 0), " ", "0");
}

/// 26.11 19:42
function save_date_text(_d) {
    if (!is_numeric(_d) || _d <= 0) return "";
    var _two = function(_v) { return string_replace(string_format(_v, 2, 0), " ", "0"); };
    return _two(date_get_day(_d)) + "." + _two(date_get_month(_d)) + " " + _two(date_get_hour(_d)) + ":" + _two(date_get_minute(_d));
}

// ---------- the state being saved ----------

/// Globals the save needs, with their new-game values if they don't exist yet.
function save_globals_ensure() {
    if (!variable_global_exists("cleared"))    global.cleared    = {};
    if (!variable_global_exists("flags"))      global.flags      = {};
    if (!variable_global_exists("world_seed")) global.world_seed = irandom(999999);
    if (!variable_global_exists("playtime"))   global.playtime   = 0;
}

/// Everything a notebook keeps, as plain data (no methods, items by name).
function save_collect() {
    save_globals_ensure();
    var _p = global.player;
    var _items = [];
    for (var _i = 0; _i < array_length(_p.items); _i++) array_push(_items, _p.items[_i].name);
    var _hero = instance_find(obj_player, 0);
    var _hx = (_hero != noone) ? round(_hero.x) : -1;
    var _hy = (_hero != noone) ? round(_hero.y) : -1;
    var _hf = (_hero != noone) ? _hero.facing : "s";
    var _room_name = room_get_name(room);
    var _place     = room_title(room);
    var _abilities = variable_struct_get_names(_p.abilities);
    // (only locals inside the { } below: there, x / y / self would mean the new struct)
    return {
        version: SAVE_VERSION,
        meta: {
            name:      _p.name,
            lv:        _p.lv,
            knowledge: _p.exp + _p.insight,
            abilities: array_length(_abilities),
            place:     _place,
            playtime:  global.playtime,
            date:      date_current_datetime()
        },
        player: {
            name:      _p.name,
            exp:       _p.exp,
            insight:   _p.insight,
            spent:     _p.spent,
            abilities: _abilities,
            books:     _p.books,
            items:     _items
        },
        world: {
            room:     _room_name,
            x:        _hx,
            y:        _hy,
            facing:   _hf,
            seed:     global.world_seed,
            cleared:  global.cleared,
            flags:    global.flags,
            playtime: global.playtime
        }
    };
}

// ---------- writing ----------

/// Write the game into a slot (0 = scratch paper). Returns true if it worked.
function save_write(_slot) {
    if (!variable_global_exists("player") || !save_room_ok(room)) return false;
    var _body = json_stringify(save_collect());
    var _text = sha1_string_utf8(_body) + "\n" + _body;
    var _file = save_file(_slot);
    var _tmp  = _file + ".tmp";
    var _buf  = buffer_create(string_byte_length(_text) + 1, buffer_fixed, 1);
    buffer_write(_buf, buffer_string, _text);
    buffer_save(_buf, _tmp);
    buffer_delete(_buf);
    // the new page must read back correctly before it replaces the old one
    if (is_undefined(save_read_file(_tmp))) {
        if (file_exists(_tmp)) file_delete(_tmp);
        show_debug_message("save_write: could not write " + _file);
        return false;
    }
    if (file_exists(_file)) {
        if (file_exists(_file + ".bak")) file_delete(_file + ".bak");
        file_rename(_file, _file + ".bak");
    }
    file_rename(_tmp, _file);
    save_cache_clear();
    return true;
}

/// SCRATCH PAPER: called by obj_player a moment after an overworld room starts.
function save_auto() {
    return save_write(0);
}

// ---------- reading ----------

/// The save in a file, or undefined if it is missing, torn or edited.
function save_read_file(_file) {
    if (!file_exists(_file)) return undefined;
    var _buf = buffer_load(_file);
    if (_buf < 0) return undefined;
    var _text = (buffer_get_size(_buf) > 0) ? buffer_read(_buf, buffer_string) : "";
    buffer_delete(_buf);
    var _nl = string_pos("\n", _text);
    if (_nl <= 1) return undefined;
    var _sum  = string_copy(_text, 1, _nl - 1);
    var _body = string_delete(_text, 1, _nl);
    if (sha1_string_utf8(_body) != _sum) return undefined;
    try {
        var _d = json_parse(_body);
        if (!is_struct(_d) || !is_numeric(_d[$ "version"])) return undefined;
        return save_migrate(_d);
    } catch (_e) {
        return undefined;
    }
}

/// Upgrade a save written by an older version of the game. When you change what is saved,
/// raise SAVE_VERSION and add a step here, e.g.
///     if (_d.version < 2) { _d.world.new_thing = 0; _d.version = 2; }
function save_migrate(_d) {
    return _d;
}

function save_cache_clear() {
    global.save_cache = {};
}

/// What is in a slot: { data, backup, broken } or undefined (empty).
///   backup: the notebook itself was damaged, this is the page before (the .bak)
/// Cached, because the notebook list is drawn every frame; writing clears the cache.
function save_peek(_slot) {
    if (!variable_global_exists("save_cache")) save_cache_clear();
    var _k = string(_slot);
    if (variable_struct_exists(global.save_cache, _k)) return global.save_cache[$ _k];
    var _file = save_file(_slot);
    var _r = undefined;
    var _d = save_read_file(_file);
    if (!is_undefined(_d)) {
        _r = { data: _d, backup: false };
    } else {
        _d = save_read_file(_file + ".bak");
        if (!is_undefined(_d)) _r = { data: _d, backup: true };
    }
    global.save_cache[$ _k] = _r;
    return _r;
}

/// Is anything written anywhere?
function save_any() {
    for (var _s = 0; _s <= SAVE_SLOTS; _s++) if (!is_undefined(save_peek(_s))) return true;
    return false;
}

/// The slot written most recently, or -1.
function save_latest() {
    var _best = -1, _when = -1;
    for (var _s = 0; _s <= SAVE_SLOTS; _s++) {
        var _r = save_peek(_s);
        if (is_undefined(_r)) continue;
        var _d = _r.data[$ "meta"];
        var _t = is_struct(_d) ? (_d[$ "date"] ?? 0) : 0;
        if (is_numeric(_t) && _t > _when) { _when = _t; _best = _s; }
    }
    return _best;
}

// ---------- loading ----------

function __save_num(_v, _def) { return is_numeric(_v) ? _v : _def; }

/// Load a slot and go to its room. Returns false if the slot is empty or unreadable.
function save_load(_slot) {
    var _r = save_peek(_slot);
    if (is_undefined(_r)) return false;
    var _target = save_apply(_r.data);
    save_cache_clear();   // the game now changes those structs: next time, read the file again
    with (obj_saveui) instance_destroy();
    with (obj_menu)   instance_destroy();
    if (room == _target) room_restart();
    else room_goto(_target);
    if (_r.backup) global.load_note = save_slot_title(_slot) + " was smudged - you read the page before it.";
    return true;
}

/// Put a save's data into the game. Anything missing keeps its new-game value,
/// anything the game doesn't know any more (a removed item or ability) is skipped.
/// Returns the room to go to.
function save_apply(_d) {
    player_init();                       // a new game first
    var _p  = global.player;
    var _sp = _d[$ "player"];
    if (!is_struct(_sp)) _sp = {};

    if (is_string(_sp[$ "name"])) _p.name = _sp.name;
    _p.exp     = max(0, __save_num(_sp[$ "exp"], 0));
    _p.insight = max(0, __save_num(_sp[$ "insight"], 0));

    _p.abilities = {};
    var _ab = _sp[$ "abilities"];
    if (is_array(_ab)) {
        for (var _i = 0; _i < array_length(_ab); _i++) {
            if (is_string(_ab[_i]) && !is_undefined(ability_get(_ab[_i]))) _p.abilities[$ _ab[_i]] = true;
        }
    }
    _p.books = [];
    var _bk = _sp[$ "books"];
    if (is_array(_bk)) {
        for (var _j = 0; _j < array_length(_bk); _j++) {
            if (is_string(_bk[_j]) && !is_undefined(book_get(_bk[_j])) && !array_contains(_p.books, _bk[_j])) array_push(_p.books, _bk[_j]);
        }
    }
    var _it = _sp[$ "items"];
    if (is_array(_it)) {                 // kept by name: item_def gives today's heal / text
        _p.items = [];
        for (var _k = 0; _k < array_length(_it) && array_length(_p.items) < bag_size(); _k++) {
            if (is_string(_it[_k])) array_push(_p.items, item_def(_it[_k]));
        }
    }
    player_update_stats();
    _p.spent = clamp(floor(__save_num(_sp[$ "spent"], 0)), 0, _p.lv - 1);
    _p.hp    = _p.maxhp;

    var _w = _d[$ "world"];
    if (!is_struct(_w)) _w = {};
    global.cleared    = is_struct(_w[$ "cleared"]) ? _w.cleared : {};
    global.flags      = is_struct(_w[$ "flags"])   ? _w.flags   : {};
    global.world_seed = __save_num(_w[$ "seed"], irandom(999999));
    global.playtime   = max(0, __save_num(_w[$ "playtime"], 0));

    // nothing from the moment before loading may leak into the loaded game
    global.warp_from         = -1;
    global.warp_tag          = "";
    global.edge_from         = undefined;
    global.return_room       = -1;
    global.pending_encounter = "";
    global.after_fight_talk  = "";
    global.pending_talk      = "";
    global.autosave_skip     = true;     // no need to jot down what was just read

    // the room (by name) and the spot in it (obj_player checks he can stand there)
    var _rn = is_string(_w[$ "room"]) ? _w.room : "";
    var _rm = (_rn != "") ? asset_get_index(_rn) : -1;
    if (_rm == -1 || asset_get_type(_rn) != asset_room || !save_room_ok(_rm)) _rm = room_first;
    var _lx = __save_num(_w[$ "x"], -1);
    var _ly = __save_num(_w[$ "y"], -1);
    var _lf = is_string(_w[$ "facing"]) ? _w.facing : "s";
    global.load_spot = { x: _lx, y: _ly, facing: _lf };
    return _rm;
}

// ---------- settings (one file for the whole game, not per notebook) ----------

function settings_get(_key, _default) {
    ini_open("settings.ini");
    var _v = ini_read_real("settings", _key, _default);
    ini_close();
    return _v;
}

function settings_set(_key, _value) {
    ini_open("settings.ini");
    ini_write_real("settings", _key, _value);
    ini_close();
}
