// =====================================================================
//  MATHPATH ENGINE - Fight constructor
// ---------------------------------------------------------------------
//  Build a whole fight in a few lines (write yours in scr_my_fights):
//
//      fight("sinus", {
//          name: "SINUS WRAITH", hp: 60, sprite: spr_me_bell, colours: [c_orange, c_aqua],
//          attacks: [
//              plot("sin(2x)"),                                  // bullets ride the graph
//              pen("x^2/2 - 1"),                                 // a pen draws it, then it hurts
//              combo(plot("sin(x)"), plot(f_neg("sin(x)")))      // both at once
//          ],
//          questions: [ question("d/dx sin(x) = ?", "cos(x)", "-cos(x)", "sin(x)") ]
//      });
//
//  Attack recipes (a new attack is built from them every turn):
//      plot(f, options)       bullets ride y = f(x)            options: see AttackGraphStream
//      pen(f, options)        a pen draws y = f(x), then the line hurts   see AttackPlotPen
//      math_attack(pattern, options)   a pattern of the random math enemies (AttackMath):
//                     "bell_rain" "hist_columns" "bits" "bits_side" "rotate" "vectors"
//                     "radial" "spiral" "roots" "series"     options: n (arms / roots / bins)
//      poly_attack(coeffs, patterns, options)   Polynomius's attacks (AttackPoly) on a polynomial;
//                     coeffs by power: [0, -3, 0, 1] = x^3 - 3x
//                     patterns: "band" "tangents" "stream", or an array of them (all at once)
//      physics_attack(options)   falling (and thrown) masses (AttackPhysics):
//                     g, drop_every, launch_every (0 = no throws), masses: [1, 10]
//      field_attack(options)     two + charges; stand on the moving Coulomb null (AttackField)
//      wave_attack(options)      standing wave; vertical nodes are safe (AttackWave)
//                     modes: [2, 3, 4]   the sequence of n
//      orbital_attack(options)   2p lobes; the rotating nodal plane is empty (AttackOrbital)
//      equilibrium_attack(options) Le Chatelier: the side that grows fills up (AttackEquilibrium)
//      combo(a, b, ..., [options])   several recipes at the same time (one box)
//      custom(function(level) { return new AttackMyDance({}); })   any attack you wrote yourself
//  Options every recipe understands: box_w, box_h (the box in pixels, up to about 600 x 144;
//      it is centred at 320, 318 - obj_battle start_enemy_turn), duration (seconds),
//      damage, colour, label (the line above the box; poly_attack always writes its own).
//  Functions can be combined with f_add, f_mul, f_comp, f_shift ... (scr_plot).
//  The turns go through `attacks` in order, then start again.
//
//  Fight options (all optional except attacks):
//      name, hp, atk (damage of its attacks), insight (reward for sparing)
//      sprite         any sprite with its origin in the middle (it is drawn 2x in battle)
//      colours        [main, accent] for the layered spr_me_* sprites (variant: which drawing, default 0)
//      soul           "free" (red) or "gravity" (blue: falls, UP jumps)
//      box_w, box_h, duration, colour   defaults for ALL its attacks (a recipe's own options win)
//      intro, spare_text, defeat_text, hint (shown by Check), formula (line under the enemy)
//      flavor         a string or an array of strings (one per turn) shown on your turn
//      speech         what it SAYS in a speech bubble before each attack: a string or an
//                     array (one per turn, "" = silent that turn)
//      spare_speech   what it says once it can be spared (default: nothing)
//      questions      question(text, right answer, wrong answer, wrong answer, ...)
//                     each one becomes an ACT. Right: + MERCY and its attacks become visible.
//                     Wrong: it gets angrier and faster. No questions: SPARE after every
//                     attack was survived once.
//      act_names      names for the question ACTs, e.g. ["Derive", "Integrate"]
//      sub            the line next to it in the F1 test menu
//  A fight is used like any enemy: in the F1 test menu, or with an obj_encounter whose
//  Creation Code says  encounter = "sinus";
// =====================================================================

// ---------- recipes ----------

function plot(_f, _o = {}) { return { kind: "plot", f: string(_f), o: _o }; }

function pen(_f, _o = {}) { return { kind: "pen", f: string(_f), o: _o }; }

/// combo(recipe, recipe, ...) - the last argument may be an options struct
function combo() {
    var _parts = [], _o = {};
    for (var _i = 0; _i < argument_count; _i++) {
        var _a = argument[_i];
        if (is_struct(_a) && variable_struct_exists(_a, "kind")) array_push(_parts, _a);
        else if (is_struct(_a)) _o = _a;
    }
    return { kind: "combo", parts: _parts, o: _o };
}

/// math_attack("spiral", { n: 4 }) - see AttackMath (scr_math_attacks) for the patterns
function math_attack(_pattern, _o = {}) { return { kind: "math", pattern: string(_pattern), o: _o }; }

/// poly_attack([0, -3, 0, 1], ["band", "tangents"]) - see AttackPoly (scr_attacks)
function poly_attack(_coeffs, _patterns = "band", _o = {}) {
    return { kind: "poly", coeffs: _coeffs, patterns: is_array(_patterns) ? _patterns : [_patterns], o: _o };
}

/// physics_attack({ launch_every: 1, masses: [1, 50] }) - see AttackPhysics (scr_attacks)
function physics_attack(_o = {}) { return { kind: "physics", o: _o }; }

/// field_attack() - Coulomb null between two positive charges (AttackField)
function field_attack(_o = {}) { return { kind: "field", o: _o }; }

/// wave_attack({ modes: [2, 3, 4] }) - standing-wave nodes (AttackWave)
function wave_attack(_o = {}) { return { kind: "wave", o: _o }; }

/// orbital_attack() - 2p lobes and a rotating nodal plane (AttackOrbital)
function orbital_attack(_o = {}) { return { kind: "orbital", o: _o }; }

/// equilibrium_attack() - Le Chatelier shift (AttackEquilibrium)
function equilibrium_attack(_o = {}) { return { kind: "eq", o: _o }; }

/// _make(level) must return a new attack, e.g. function(_lv) { return new AttackPhysics({}); }
function custom(_make) {
    // unbind it: my_fights() first runs inside the test menu, which is gone by battle time
    return { kind: "custom", make: method(undefined, _make) };
}

/// question(text, right, wrong1, wrong2, ...)
function question(_text, _right) {
    var _wrong = [];
    for (var _i = 2; _i < argument_count; _i++) array_push(_wrong, string(argument[_i]));
    return { text: _text, right: string(_right), wrongs: _wrong };
}

// ---------- building attacks from recipes ----------

function __struct_copy(_s) {
    var _o = {};
    var _k = variable_struct_get_names(_s);
    for (var _i = 0; _i < array_length(_k); _i++) _o[$ _k[_i]] = _s[$ _k[_i]];
    return _o;
}

/// defaults, then the recipe's own options, then the forced ones
function __opts_merge(_defaults, _own, _force) {
    var _o = __struct_copy(_defaults);
    var _k = variable_struct_get_names(_own);
    for (var _i = 0; _i < array_length(_k); _i++) _o[$ _k[_i]] = _own[$ _k[_i]];
    var _f = variable_struct_get_names(_force);
    for (var _j = 0; _j < array_length(_f); _j++) _o[$ _f[_j]] = _force[$ _f[_j]];
    return _o;
}

/// The line above the box for each math_attack pattern (when the recipe gives no label).
function __math_attack_label(_pat, _n) {
    var _ns = string(_n);
    switch (_pat) {
        case "bell_rain":    return "$X \\sim N(\\mu, \\sigma^2)$: most values land near the mean";
        case "hist_columns": return "Histogram: find the empty bin!";
        case "bits":         return "Truth values rain down. Find the gap!";
        case "bits_side":    return "Bit streams: p XOR q";
        case "rotate":       return "$R(\\theta) = \\begin{bmatrix} \\cos & -\\sin \\\\ \\sin & \\cos \\end{bmatrix}$";
        case "vectors":      return "v = target - origin: the vectors aim at you";
        case "radial":       return "$\\nabla f$ points away from the source";
        case "spiral":       return "$z(t) = r(t) \\cdot e^{i \\omega t}$";
        case "roots":        return "$z^{" + _ns + "} = 1$: " + _ns + " roots on a circle";
        case "series":       return "$\\sum (1/2)^k \\to 1$: the drops converge";
    }
    return "";
}

/// Build a fresh attack from a recipe.
///   _lv:       difficulty (0 = as written; each level is faster)
///   _defaults: options used when the recipe doesn't set them (e.g. damage)
///   _force:    options that always win (e.g. box size inside a combo, guide)
/// Also usable in any enemy's make_attack:  return attack_make(pen("sin(x)"));
function attack_build(_spec, _lv = 0, _defaults = {}, _force = {}) {
    switch (_spec.kind) {
        case "plot":
        case "pen":
            var _o = __struct_copy(_defaults);
            var _k = variable_struct_get_names(_spec.o);
            for (var _i = 0; _i < array_length(_k); _i++) _o[$ _k[_i]] = _spec.o[$ _k[_i]];
            var _f = variable_struct_get_names(_force);
            for (var _j = 0; _j < array_length(_f); _j++) _o[$ _f[_j]] = _force[$ _f[_j]];
            if (_spec.kind == "plot") {
                _o.speed   = (_o[$ "speed"] ?? 1.4) * (1 + 0.15 * _lv);
                _o.gap_off = max(3, (_o[$ "gap_off"] ?? 6) - floor(_lv / 2));
                return new AttackGraphStream(_spec.f, _o);
            }
            _o.draw_time = (_o[$ "draw_time"] ?? 1.1) / (1 + 0.12 * _lv);
            _o.warn      = (_o[$ "warn"] ?? 0.5) * max(0.6, 1 - 0.08 * _lv);
            return new AttackPlotPen(_spec.f, _o);

        case "math":
            var _om = __opts_merge(_defaults, _spec.o, _force);
            _om.pattern = _spec.pattern;
            _om.level   = (_om[$ "level"] ?? 0) + _lv;
            if (_spec.pattern == "hist_columns" && !variable_struct_exists(_spec.o, "n")) _om.n = 7;
            _om.label   = _om[$ "label"] ?? __math_attack_label(_spec.pattern, _om[$ "n"] ?? 5);
            return new AttackMath(_om);

        case "poly":
            var _op = __opts_merge(_defaults, _spec.o, _force);
            _op.patterns = _spec.patterns;
            _op.level    = (_op[$ "level"] ?? 0) + _lv;
            return new AttackPoly(_spec.coeffs, _op);   // its label is its own (it says which side is safe)

        case "physics":
            var _oy = __opts_merge(_defaults, _spec.o, _force);
            _oy.drop_every = (_oy[$ "drop_every"] ?? 0.6) * max(0.5, 1 - 0.1 * _lv);
            if ((_oy[$ "launch_every"] ?? 0) > 0) _oy.launch_every *= max(0.5, 1 - 0.1 * _lv);
            return new AttackPhysics(_oy);

        case "field":
            var _ofi = __opts_merge(_defaults, _spec.o, _force);
            _ofi.level = (_ofi[$ "level"] ?? 0) + _lv;
            return new AttackField(_ofi);

        case "wave":
            var _owv = __opts_merge(_defaults, _spec.o, _force);
            _owv.level = (_owv[$ "level"] ?? 0) + _lv;
            return new AttackWave(_owv);

        case "orbital":
            var _oor = __opts_merge(_defaults, _spec.o, _force);
            _oor.level = (_oor[$ "level"] ?? 0) + _lv;
            return new AttackOrbital(_oor);

        case "eq":
            var _oeq = __opts_merge(_defaults, _spec.o, _force);
            _oeq.level = (_oeq[$ "level"] ?? 0) + _lv;
            return new AttackEquilibrium(_oeq);

        case "combo":
            // one box for all parts: the biggest any part asks for
            var _bw = _force[$ "box_w"] ?? (_spec.o[$ "box_w"] ?? 0);
            var _bh = _force[$ "box_h"] ?? (_spec.o[$ "box_h"] ?? 0);
            if (_bw == 0 || _bh == 0) {
                for (var _m = 0; _m < array_length(_spec.parts); _m++) {
                    var _po = _spec.parts[_m][$ "o"] ?? {};
                    _bw = max(_bw, _po[$ "box_w"] ?? (_defaults[$ "box_w"] ?? 300));
                    _bh = max(_bh, _po[$ "box_h"] ?? (_defaults[$ "box_h"] ?? 130));
                }
            }
            var _f2 = __struct_copy(_force);
            _f2.box_w = _bw;
            _f2.box_h = _bh;
            var _built = [];
            for (var _n = 0; _n < array_length(_spec.parts); _n++) array_push(_built, attack_build(_spec.parts[_n], _lv, _defaults, _f2));
            return new AttackCombo(_built, _spec.o);

        case "custom":
            return _spec.make(_lv);
    }
    show_debug_message("attack_build: unknown recipe kind " + string(_spec[$ "kind"]));
    return new AttackGraphStream("sin(2x)", {});
}

/// Shortcut for using a recipe in a hand-written enemy.
function attack_make(_spec) { return attack_build(_spec, 0, {}, {}); }

// ---------- the registry ----------

/// Define (or redefine) a fight. Call it inside my_fights() in scr_my_fights.
function fight(_id, _o) {
    if (!variable_global_exists("fights")) { global.fights = {}; global.fight_ids = []; }
    if (!variable_struct_exists(global.fights, _id)) array_push(global.fight_ids, _id);
    global.fights[$ _id] = _o;
}

/// All fights { id: options }, loading my_fights() the first time.
function fights_registry() {
    if (!variable_global_exists("fights_loaded")) {
        global.fights_loaded = true;
        if (!variable_global_exists("fights")) { global.fights = {}; global.fight_ids = []; }
        my_fights();
    }
    return global.fights;
}

// ---------- the enemy made from a fight ----------

function FightEnemy(_id, _o) : Enemy() constructor {
    fight_id       = _id;
    name           = _o[$ "name"]        ?? string_upper(_id);
    hp             = _o[$ "hp"]          ?? 60;
    maxhp          = hp;
    atk            = _o[$ "atk"]         ?? 3;
    soul_mode      = _o[$ "soul"]        ?? "free";
    insight_reward = _o[$ "insight"]     ?? 15;
    intro          = _o[$ "intro"]       ?? (name + " appears!");
    spare_text     = _o[$ "spare_text"]  ?? (name + " is understood and lets you pass.");
    defeat_text    = _o[$ "defeat_text"] ?? (name + " falls apart.");
    formula        = _o[$ "formula"]     ?? "";
    flavors        = _o[$ "flavor"]      ?? [];
    if (!is_array(flavors)) flavors = [flavors];
    speeches       = _o[$ "speech"]      ?? [];
    if (!is_array(speeches)) speeches = [speeches];
    spared_speech  = _o[$ "spare_speech"] ?? "";
    attacks        = _o[$ "attacks"]     ?? [plot("sin(2x)")];
    if (array_length(attacks) == 0) attacks = [plot("sin(2x)")];
    questions      = _o[$ "questions"]   ?? [];
    hint           = _o[$ "hint"] ?? ((array_length(questions) > 0) ? "Answer its questions to SPARE it."
                                                                     : "Survive each of its attacks once to SPARE it.");
    act_names      = _o[$ "act_names"]   ?? [];
    // defaults for all its attacks (a recipe's own options win)
    attack_defaults = { damage: atk };
    var _dk = ["box_w", "box_h", "duration", "colour"];
    for (var _d = 0; _d < array_length(_dk); _d++) {
        if (variable_struct_exists(_o, _dk[_d])) attack_defaults[$ _dk[_d]] = _o[$ _dk[_d]];
    }
    solved         = array_create(array_length(questions), false);
    revealed       = false;

    // sprite: plain, or layered (spr_me_*) tinted with colours
    spr      = _o[$ "sprite"];
    colours  = _o[$ "colours"];
    variant  = _o[$ "variant"] ?? 0;
    variants = 1;
    layered  = false;   // spr_me_* sprites: 3 tinted sub-images per frame
    if (!is_array(colours) || array_length(colours) == 0) colours = [make_colour_rgb(255, 150, 90), make_colour_rgb(120, 220, 255)];
    if (!is_undefined(spr) && sprite_exists(spr)) {
        var _sn = sprite_get_name(spr);
        if (string_pos("spr_me_", _sn) == 1) {
            layered  = true;
            variants = math_sprite_variant_count(string_delete(_sn, 1, 7));
        }
    } else {
        spr = undefined;
    }

    // ACTs: Check, then one per question
    acts = [{ name: "Check", run: function(_e) { return _e.check_text(); } }];
    for (var _i = 0; _i < array_length(questions); _i++) {
        var _nm = (_i < array_length(act_names)) ? act_names[_i] : ("Question " + string(_i + 1));
        array_push(acts, { name: _nm, run: method({ qi: _i }, function(_e) { return _e.ask(qi); }) });
    }

    static check_text = function() {
        return [name + " - ATK " + string(atk) + ", HP " + string(maxhp) + ".", hint];
    };

    static ask = function(_qi) {
        if (solved[_qi]) return "You already solved that one.";
        var _q   = questions[_qi];
        var _ex  = "The answer is " + _q.right + ".";
        var _opt = [[_q.right, true, _ex]];
        for (var _w = 0; _w < array_length(_q.wrongs); _w++) array_push(_opt, [_q.wrongs[_w], false, _ex]);
        return make_quiz(_q.text, _opt, method({ qi: _qi }, function(_e, _ok) { return _e.on_answer(qi, _ok); }));
    };

    static on_answer = function(_qi, _ok) {
        if (_ok) {
            solved[_qi] = true;
            var _gain = ceil(100 / max(1, array_length(questions)));
            add_mercy(_gain);
            revealed = true;
            return "MERCY +" + string(_gain) + "%. Now you can see where its attacks go!";
        }
        rage += 1;
        return name + " gets angrier. Its attacks speed up!";
    };

    /// No questions: it can be spared once every attack was survived.
    static update_mercy = function() {
        if (array_length(questions) == 0) mercy = max(mercy, min(100, turns / array_length(attacks) * 100));
    };

    static flavor = function() {
        update_mercy();
        if (mercy >= 100) return name + " is understood. (It can be SPARED.)";
        if (array_length(flavors) > 0) return flavors[turns mod array_length(flavors)];
        return name + " is waiting.";
    };

    static formula_text = function() { return formula; };

    static speech_line = function() {
        if (mercy >= (has_ability("qed") ? 75 : 100)) return spared_speech;
        if (array_length(speeches) == 0) return "";
        return string(speeches[turns mod array_length(speeches)]);
    };

    static make_attack = function() {
        update_mercy();
        var _spec  = attacks[turns mod array_length(attacks)];
        var _force = revealed ? { guide: true } : {};
        attack_defaults.damage = atk;
        return attack_build(_spec, rage, attack_defaults, _force);
    };

    static sprite_frame = function(_t) {
        if (is_undefined(spr)) return undefined;
        var _s   = spr;
        var _fps = sprite_get_speed(_s);
        if (layered) {
            var _per = max(1, sprite_get_number(_s) div (3 * variants));
            var _v   = clamp(variant, 0, variants - 1);
            var _img = (_v * _per + (floor(_t * _fps) mod _per)) * 3;
            var _c1  = (mercy >= 100) ? c_yellow : colours[0];
            var _c2  = (array_length(colours) > 1) ? colours[1] : colours[0];
            return { spr: _s, img: _img, layered: true, c1: _c1, c2: _c2 };
        }
        var _img2 = floor(_t * _fps) mod max(1, sprite_get_number(_s));
        return { spr: _s, img: _img2, layered: false, c1: c_white, c2: c_white };
    };
}
