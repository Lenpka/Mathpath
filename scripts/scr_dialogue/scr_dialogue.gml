// =====================================================================
//  MATHPATH ENGINE - Dialogue constructor
// ---------------------------------------------------------------------
//  Write conversations in a few lines (yours go in scr_my_dialogues):
//
//      speaker("PROF. LEMMA", { portrait: spr_npc_professor, colour: c_aqua });
//
//      dialogue("professor", [
//          say("PROF. LEMMA", "Welcome to the university!"),
//          ask_player("PROF. LEMMA", "Ready for a little test?", [
//              reply("Yes!",    [ start_fight("sinus", { after: "professor_after" }) ]),
//              reply("Not yet", [ say("PROF. LEMMA", "Come back when you are.") ])
//          ])
//      ]);
//
//  Then put an obj_npc (or obj_sign) in a room with Creation Code
//      talk = "professor";
//  and press Z next to it in the game.
//
//  Steps (a dialogue is a list of them, done in order):
//      say(who, text, [options])     a text box. text: a string or an array (one box each).
//                                    who = "" is a narrator ("* ..."). options: portrait, colour
//      narrate(text)                 the same as say("", text)
//      ask_player(who, text, [reply(label, [steps]), ...])   the player chooses an answer
//      set_flag(name, [value])       remember something (value default true)
//      if_flag(name, [yes steps], [no steps], [value])  is the flag set (or equal to value)?
//      if_check(function() { return ...; }, [yes steps], [no steps])  any condition
//      give_item(name)               put an item into the bag (scr_progress item_def)
//      start_fight(id, [options])    ends the talk and starts that fight (scr_my_fights)
//                                    options: after: "dialogue id" (plays after a win),
//                                             remove: true (the NPC is gone after a win)
//      jump_to(id)                   continue with another dialogue
//      npc_leave()                   the NPC you talk to disappears for good
//      run_code(function(npc) { ... })   your own code; return a string to show it as narration
//      end_talk()                    stop here
//  Inside run_code / if_check functions use only _npc and global.* (e.g. global.player.lv):
//  they are not attached to any instance.
//
//  Flags set by the game itself:
//      "talked_<id>"   true after dialogue <id> was finished once
//      "won_<fight>"   "spared" or "defeated" after a fight (e.g. "won_sinus")
//  Controls: Z / Enter next, X finishes the typing, UP / DOWN choose an answer.
// =====================================================================

// ---------- steps ----------

function say(_who, _text, _o = {}) {
    var _pages = is_array(_text) ? _text : [_text];
    return { kind: "say", who: string(_who), pages: _pages, o: _o };
}

function narrate(_text) { return say("", _text); }

/// ask_player(who, question, [reply("Yes", [steps]), reply("No", [steps]), ...])
function ask_player(_who, _text, _replies) {
    return { kind: "ask", who: string(_who), text: string(_text), replies: _replies, o: {} };
}

function reply(_label, _steps = []) {
    return { label: string(_label), steps: is_array(_steps) ? _steps : [_steps] };
}

function set_flag(_name, _value = true) { return { kind: "flag", name: _name, value: _value }; }

/// Without _value: is the flag set (and not false / 0 / "")? With _value: is it equal to _value?
function if_flag(_name, _yes = [], _no = [], _value = undefined) {
    return { kind: "if", name: _name, value: _value, test: undefined,
             yes: is_array(_yes) ? _yes : [_yes], no: is_array(_no) ? _no : [_no] };
}

function if_check(_test, _yes = [], _no = []) {
    return { kind: "if", name: "", value: undefined, test: method(undefined, _test),
             yes: is_array(_yes) ? _yes : [_yes], no: is_array(_no) ? _no : [_no] };
}

function give_item(_name) { return { kind: "item", name: string(_name) }; }

function start_fight(_fight_id, _o = {}) { return { kind: "fight", id: _fight_id, o: _o }; }

function jump_to(_id) { return { kind: "goto", id: _id }; }

function npc_leave() { return { kind: "leave" }; }

function run_code(_fn) {
    // unbind it: my_dialogues() first runs inside whatever instance asked for it
    return { kind: "code", fn: method(undefined, _fn) };
}

function end_talk() { return { kind: "end" }; }

// ---------- speakers, dialogues, flags ----------

/// The portrait (any sprite; the top square of it is shown) and name colour of a speaker.
function speaker(_name, _o) {
    if (!variable_global_exists("speakers")) global.speakers = {};
    global.speakers[$ _name] = _o;
}

/// Define (or redefine) a dialogue. Call it inside my_dialogues() in scr_my_dialogues.
function dialogue(_id, _steps) {
    if (!variable_global_exists("dialogues")) global.dialogues = {};
    global.dialogues[$ _id] = _steps;
}

/// All dialogues { id: steps }, loading my_dialogues() the first time.
function dialogues_registry() {
    if (!variable_global_exists("dialogues_loaded")) {
        global.dialogues_loaded = true;
        if (!variable_global_exists("dialogues")) global.dialogues = {};
        if (!variable_global_exists("speakers"))  global.speakers  = {};
        my_dialogues();
    }
    return global.dialogues;
}

/// The steps of a dialogue, or undefined.
function dialogue_get(_id) {
    var _all = dialogues_registry();
    return _all[$ _id];
}

/// { portrait, colour } of a speaker (missing fields are filled in).
function speaker_get(_name) {
    dialogues_registry();
    var _s = global.speakers[$ _name] ?? {};
    return { portrait: _s[$ "portrait"] ?? -1, colour: _s[$ "colour"] ?? c_yellow };
}

function flag_get(_name, _default = false) {
    if (!variable_global_exists("flags")) global.flags = {};
    return global.flags[$ _name] ?? _default;
}

function flag_set(_name, _value = true) {
    if (!variable_global_exists("flags")) global.flags = {};
    global.flags[$ _name] = _value;
}

// ---------- running ----------

/// Start a dialogue. _npc: the instance you talk to (or noone). Returns false if it doesn't exist.
function dialogue_open(_id, _npc = noone) {
    if (instance_exists(obj_dialogue)) return false;
    var _steps = dialogue_get(_id);
    if (is_undefined(_steps)) {
        show_debug_message("dialogue_open: no dialogue \"" + string(_id) + "\" in my_dialogues()");
        return false;
    }
    var _d = instance_create_depth(0, 0, -9600, obj_dialogue);
    _d.talk_id = _id;
    _d.npc     = _npc;
    _d.stack   = [{ steps: _steps, i: 0 }];
    return true;
}

/// True for a moment after a dialogue closed, so the key that closed it doesn't open it again.
function dialogue_locked() {
    return variable_global_exists("talk_lock") && current_time < global.talk_lock;
}

/// A dialogue saved for after the battle (start_fight's `after`)? Play it now.
/// Called by obj_player when it appears.
function dialogue_after_battle() {
    if (!variable_global_exists("pending_talk") || global.pending_talk == "") return;
    var _id = global.pending_talk;
    global.pending_talk = "";
    dialogue_open(_id, noone);
}

/// Text cut to its first _n characters for typing, never stopping inside $...$ (LaTeX).
function text_typed(_s, _n) {
    var _len = string_length(_s);
    if (_n >= _len) return _s;
    var _cut = string_copy(_s, 1, _n);
    if (string_count("$", _cut) mod 2 == 1) {       // inside a formula: show it whole
        var _end = _len;
        for (var _i = _n + 1; _i <= _len; _i++) {
            if (string_char_at(_s, _i) == "$") { _end = _i; break; }
        }
        _cut = string_copy(_s, 1, _end);
    }
    return _cut;
}

/// Draws the top square of a sprite (head and shoulders of a 32x56 character, a whole 64x52 enemy)
/// as big as fits in a _size x _size box at (_x, _y), with whole-number scaling.
function draw_portrait(_spr, _img, _x, _y, _size) {
    if (_spr == -1 || !sprite_exists(_spr)) return;
    var _w = sprite_get_width(_spr);
    var _h = min(sprite_get_height(_spr), _w);
    var _g = display_gui_scale();                              // whole SCREEN pixels per sprite pixel
    var _k = max(1, floor(_size * _g / max(_w, _h))) / _g;     // (the GUI scale may be a fraction)
    var _ox = _x + round((_size - _w * _k) / 2 * _g) / _g;
    var _oy = _y + round((_size - _h * _k) / 2 * _g) / _g;
    var _filter = gpu_get_texfilter();
    gpu_set_texfilter(false);
    draw_sprite_part_ext(_spr, _img, 0, 0, _w, _h, _ox, _oy, _k, _k, c_white, 1);
    gpu_set_texfilter(_filter);
}

/// Can the hero's feet not stand at (_x, _y) because an NPC is there? (obj_player can_stand)
function npc_blocks(_x, _y) {
    var _hit = false;
    with (obj_npc) {
        if (!variable_instance_exists(id, "blocks")) continue;   // its Create hasn't run yet (room start)
        if (blocks && !hidden && !auto && abs(_x - x) < 10 && _y > y - 8 && _y < y + 4) { _hit = true; break; }
    }
    return _hit;
}
