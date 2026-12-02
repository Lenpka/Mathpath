/// obj_dialogue - Create
// A conversation on screen (see scr_dialogue). dialogue_open() makes it and sets
// talk_id, npc and stack. The world stops while it is open (game_paused()).
// (the GUI is a 480 x 320 grid, set up by obj_display)
talk_id    = "";
npc        = noone;      // the instance we talk to (or noone)
stack      = [];         // [{ steps, i }]: the step lists being worked through, innermost last
seen       = [];         // dialogue ids visited (jump_to); all get "talked_<id>" at the end
phase      = "next";     // "next": find the next box, "type": a text box, "choose": answers
line       = undefined;  // the say / ask step on screen (undefined: a message from give_item / run_code)
page       = 0;          // which text of a say step
text_full  = "";
text_pos   = 0;
sel        = 0;          // the answer under the cursor
who        = "";
look       = { portrait: -1, colour: c_yellow };
anim_t     = 0;
type_speed = 45;         // characters per second
wait       = 1;          // ignore the key press that opened this window
closed     = false;

/// Put text in the box; typing starts.
show_page = function(_text) {
    text_full = string(_text);
    text_pos  = 0;
    phase     = "type";
};

/// Name, portrait and name colour for the next box.
set_speaker = function(_who, _o) {
    who = _who;
    var _sp = speaker_get(_who);
    var _pt = _o[$ "portrait"] ?? _sp.portrait;
    var _cl = _o[$ "colour"] ?? _sp.colour;
    look = { portrait: _pt, colour: _cl };
};

/// A message without a speaker (give_item, run_code).
show_note = function(_text) {
    line = undefined;
    set_speaker("", {});
    show_page(_text);
};

/// Close the window. _done: the talk got to its end (or into a fight), so set "talked_<id>".
finish = function(_done) {
    if (closed) return;
    closed = true;
    if (_done) {
        flag_set("talked_" + talk_id, true);
        for (var _i = 0; _i < array_length(seen); _i++) flag_set("talked_" + seen[_i], true);
    }
    global.talk_lock = current_time + 250;
    instance_destroy();
};

/// Same value? (never compares a string with a number, which GML doesn't like)
same_value = function(_a, _b) {
    if (is_string(_a) && is_string(_b)) return _a == _b;
    if (is_numeric(_a) && is_numeric(_b)) return _a == _b;
    return is_undefined(_a) && is_undefined(_b);
};

/// Is a flag value "yes"? (set, and not false / 0 / "")
truthy = function(_v) {
    if (is_string(_v)) return _v != "";
    if (is_numeric(_v)) return _v != 0;
    return !is_undefined(_v);
};

/// Run steps until one needs the screen (a text box or a choice) or the talk ends.
advance = function() {
    var _guard = 0;
    while (!closed) {
        _guard += 1;
        if (_guard > 5000) {
            show_debug_message("obj_dialogue: \"" + talk_id + "\" never shows anything (a jump_to loop?)");
            finish(false);
            return;
        }
        var _n = array_length(stack);
        if (_n == 0) { finish(true); return; }
        var _top = stack[_n - 1];
        if (_top.i >= array_length(_top.steps)) { array_delete(stack, _n - 1, 1); continue; }
        var _s = _top.steps[_top.i];
        _top.i += 1;
        if (!is_struct(_s) || !variable_struct_exists(_s, "kind")) {
            show_debug_message("obj_dialogue: \"" + talk_id + "\" has something that is not a step: " + string(_s));
            continue;
        }

        switch (_s.kind) {
            case "say":
                if (array_length(_s.pages) == 0) break;
                line = _s;
                page = 0;
                set_speaker(_s.who, _s.o);
                show_page(_s.pages[0]);
                return;

            case "ask":
                line = _s;
                sel  = 0;
                set_speaker(_s.who, _s.o);
                show_page(_s.text);
                return;

            case "flag":
                flag_set(_s.name, _s.value);
                break;

            case "if":
                var _yes;
                if (!is_undefined(_s.test))       _yes = _s.test();
                else if (is_undefined(_s.value))  _yes = truthy(flag_get(_s.name, undefined));
                else                              _yes = same_value(flag_get(_s.name, undefined), _s.value);
                var _branch = _yes ? _s.yes : _s.no;
                if (array_length(_branch) > 0) array_push(stack, { steps: _branch, i: 0 });
                break;

            case "item":
                var _def = item_def(_s.name);
                if (item_add(_s.name)) show_note("You got the " + _s.name + "!  (+" + string(_def.heal) + " HP in battle)");
                else                   show_note("You can't take the " + _s.name + ": your bag is full.");
                return;

            case "fight":
                var _o     = _s.o;
                var _after = _o[$ "after"] ?? "";
                var _key   = "";
                if ((_o[$ "remove"] ?? false) && instance_exists(npc) && variable_instance_exists(npc, "save_key")) _key = npc.save_key;
                var _p  = instance_find(obj_player, 0);
                var _px = (_p != noone) ? _p.x : 0;
                var _py = (_p != noone) ? _p.y : 0;
                finish(true);
                battle_start(_s.id, _px, _py, _key, _after);   // _after plays when the fight is won
                return;

            case "goto":
                var _to = dialogue_get(_s.id);
                if (is_undefined(_to)) {
                    show_debug_message("obj_dialogue: jump_to(\"" + string(_s.id) + "\"): no such dialogue");
                    break;
                }
                if (!array_contains(seen, _s.id)) array_push(seen, _s.id);
                stack = [{ steps: _to, i: 0 }];
                break;

            case "leave":
                if (instance_exists(npc)) {
                    if (variable_instance_exists(npc, "save_key") && npc.save_key != "") {
                        if (!variable_global_exists("cleared")) global.cleared = {};
                        global.cleared[$ npc.save_key] = true;
                    }
                    instance_destroy(npc);
                }
                npc = noone;
                break;

            case "code":
                var _r = _s.fn(npc);
                if (closed) return;                       // the code closed the talk itself
                if (is_string(_r) && _r != "") { show_note(_r); return; }
                break;

            case "end":
                finish(true);
                return;

            default:
                show_debug_message("obj_dialogue: unknown step kind " + string(_s.kind));
                break;
        }
    }
};
