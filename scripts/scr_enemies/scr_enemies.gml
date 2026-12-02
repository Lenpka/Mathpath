// =====================================================================
//  MATHPATH ENGINE - Enemies
// ---------------------------------------------------------------------
//  Every enemy is a struct built from Enemy(). Override what you need:
//      acts[]          ACT options: { name, run: function(enemy) }
//                      run() returns a string, an array of strings,
//                      or a quiz (see make_quiz below)
//      make_attack()   returns an Attack struct (scr_attacks)
//      flavor()        text shown in the box on your turn
//      speech_line()   what it SAYS (speech bubble) before it attacks; "" = nothing
//      formula_text()  the line shown under the enemy
//      sprite_frame(t) picks a frame of its hand-drawn sprite (see enemy_draw_sprite);
//                      sprites come from .claude/sprite_src/enemies.py
//  Your own fights don't need any of this: see scr_fights and scr_my_fights.
//  SPARE works when mercy reaches 100. Solving things should raise mercy.
//  To add an enemy: write a constructor, then add it to enemy_create().
// =====================================================================

function enemy_create(_key) {
    // your own fights (scr_my_fights) - an id there wins over the built-in enemies
    var _fights = fights_registry();
    if (variable_struct_exists(_fights, _key)) return new FightEnemy(_key, _fights[$ _key]);
    // random math enemies: "math:<class>:<seed>"  (class may be "any"; see scr_math_enemies)
    if (string_pos("math:", _key) == 1 || _key == "math") {
        var _parts = string_split(_key, ":");
        var _cls   = (array_length(_parts) > 1) ? _parts[1] : "any";
        var _seed  = (array_length(_parts) > 2) ? real(_parts[2]) : irandom(999999);
        return new MathEnemy(_cls, _seed);
    }
    switch (_key) {
        case "polynomius": return new EnemyPolynomius();
        case "heavy_myth": return new EnemyHeavyMyth();
    }
    return new EnemyPolynomius();
}

/// Build a multiple-choice quiz for an ACT.
///   _options: [ [text, is_correct, explanation], ... ]
///   _on_answer: function(enemy, correct) -> string or array of extra lines
function make_quiz(_question, _options, _on_answer) {
    var _opts = [];
    for (var _i = 0; _i < array_length(_options); _i++) {
        var _o = _options[_i];
        array_push(_opts, { text: _o[0], correct: _o[1], explain: _o[2] });
    }
    array_shuffle_inplace(_opts);
    return { question: _question, options: _opts, on_answer: _on_answer };
}

function Enemy() constructor {
    name           = "ENEMY";
    hp             = 50;
    maxhp          = 50;
    atk            = 3;
    mercy          = 0;   // 0..100, SPARE at 100
    rage           = 0;   // wrong answers make attacks harder
    turns          = 0;
    soul_mode      = "free"; // "free" (red) or "gravity" (blue)
    insight_reward = 10;
    intro          = "Something appears!";
    spare_text     = "";
    defeat_text    = "";
    acts           = [];

    static add_mercy    = function(_v) { mercy = clamp(mercy + _v, 0, 100); };
    static flavor       = function() { return name + " is waiting."; };
    static speech_line  = function() { return ""; };
    static formula_text = function() { return ""; };
    static hurt_line    = function() { return "Brute force works... but you aren't learning anything."; };
    static make_attack  = function() { return new AttackGraphStream("sin(2x)", { label: "y = sin(2x)" }); };
    static sprite_frame = function(_t) { return undefined; };
}

// =====================================================================
//  POLYNOMIUS (Math) - a wild cubic. Its bullets ride its own graph.
//  Differentiate it correctly -> lower degree -> simpler attacks.
//  At degree 0 (a constant) it is calm and can be SPARED.
// =====================================================================
function EnemyPolynomius() : Enemy() constructor {
    name           = "POLYNOMIUS";
    hp             = 60;
    maxhp          = 60;
    atk            = 3;
    coeffs         = [0, -3, 0, 1]; // x^3 - 3x
    start_degree   = 3;
    guide          = false;
    insight_reward = 15;
    intro          = "POLYNOMIUS slithers in, tracing its own graph!";
    spare_text     = "POLYNOMIUS settles into a calm, constant line. It thanks you for the derivatives.";
    defeat_text    = "POLYNOMIUS shatters into scattered points... Was that really the only solution?";

    calm_next      = false; // a correct side question: the next attack is gentler
    tangent_known  = false; // ACT Slope answered: tangent lasers warn longer
    extrema_known  = false; // ACT Turning Pts answered: the curve slides less
    flattered      = false;

    // ACTs. Differentiate lowers the degree (-> SPARE at degree 0). The other
    // questions make the next attack gentler (and calm its rage); a wrong answer
    // enrages it. Add more here - the ACT menu has pages, any number fits.
    acts = [
        { name: "Check", run: function(_e) {
            return ["POLYNOMIUS - ATK " + string(_e.atk) + " DEF 0. A wild polynomial: f(x) = " + poly_pretty(_e.coeffs) + ".",
                    "Its attacks are made of its own graph. DIFFERENTIATE it to lower its degree - at degree 0 it can be SPARED.",
                    "The other questions calm its next attack. Wrong answers make it angrier."];
        }},
        { name: "Plot", run: function(_e) {
            if (_e.guide) return "You already sketched its graph. Its curve glows brighter in battle and warnings last longer.";
            _e.guide = true;
            return ["You sketch the graph of f(x) on scratch paper.",
                    "Now its curve glows brighter in battle, and every warning lasts a bit longer."];
        }},
        { name: "Differentiate", run: function(_e) { return _e.make_derivative_quiz(); } },
        { name: "Integrate", run: function(_e) {
            if (poly_degree(_e.coeffs) >= 5) return "POLYNOMIUS is already huge. It refuses to grow any further.";
            _e.coeffs = poly_integral(_e.coeffs);
            _e.rage += 1;
            _e.update_mercy();
            return ["You integrated POLYNOMIUS!",
                    "It grows into f(x) = " + poly_pretty(_e.coeffs) + "  (+C, but who's counting).",
                    "One more degree, and its attacks get wilder. That was the opposite of helpful!"];
        }},
        { name: "Evaluate", run: function(_e) {
            var _c = _e.coeffs;
            var _a = choose(-2, -1, 1, 2);
            var _v = poly_eval(_c, _a);
            var _pw = 0; // x^n read as n*x - a classic slip
            for (var _i = 0; _i < array_length(_c); _i++) _pw += _c[_i] * ((_i == 0) ? 1 : _i * _a);
            return _e.side_quiz("f(x) = " + poly_pretty(_c) + "\nWhat is f(" + string(_a) + ")?",
                num_fmt(_v), "f(" + string(_a) + ") = " + num_fmt(_v) + ".",
                [[num_fmt(poly_eval(_c, -_a)), "That's f(" + string(-_a) + "). Watch the sign of x."],
                 [num_fmt(_pw),                "x^n means x times itself n times, not n*x."],
                 [num_fmt(_v + 2),             "Close - check your arithmetic."],
                 [num_fmt(_v - 3),             "Close - check your arithmetic."]], "calm");
        }},
        { name: "Find Root", run: function(_e) {
            var _c = _e.coeffs;
            if (poly_degree(_c) <= 0) return "A constant (not 0) never touches the x-axis. No roots to find!";
            var _roots = poly_int_roots(_c, -4, 4);
            if (array_length(_roots) == 0) return "You hunt for a root of f(x) = " + poly_pretty(_c) + "... but none of its roots is a whole number.";
            var _r = _roots[irandom(array_length(_roots) - 1)];
            var _w = [];
            var _cand = [_r + 1, _r - 1, _r + 2, _r - 2, 3];
            for (var _i = 0; _i < array_length(_cand); _i++) {
                var _fk = poly_eval(_c, _cand[_i]);
                if (abs(_fk) > 0.0001) array_push(_w, ["x = " + string(_cand[_i]), "f(" + string(_cand[_i]) + ") = " + num_fmt(_fk) + ", not 0."]);
            }
            return _e.side_quiz("f(x) = " + poly_pretty(_c) + "\nWhich x is a root (f(x) = 0)?",
                "x = " + string(_r), "f(" + string(_r) + ") = 0: the graph crosses the x-axis there.", _w, "calm");
        }},
        { name: "Slope", run: function(_e) {
            var _c = _e.coeffs;
            if (poly_degree(_c) <= 0) return "A constant is flat: its slope is 0 everywhere.";
            var _d = poly_derivative(_c);
            var _a = choose(-2, -1, 1, 2);
            var _s = poly_eval(_d, _a);
            return _e.side_quiz("f(x) = " + poly_pretty(_c) + "\nSlope of the tangent at x = " + string(_a) + "?",
                num_fmt(_s), "f'(x) = " + poly_pretty(_d) + ", so f'(" + string(_a) + ") = " + num_fmt(_s) + ".",
                [[num_fmt(poly_eval(_c, _a)),                             "That's the height f(" + string(_a) + "), not the slope f'(" + string(_a) + ")."],
                 [num_fmt(poly_eval(poly_wrong_no_multiply(_c), _a)),     "Power rule: multiply by the exponent, d/dx x^n = n*x^(n-1)."],
                 [num_fmt(poly_eval(_d, -_a)),                            "That's the slope at x = " + string(-_a) + ". Watch the sign."],
                 [num_fmt(_s + 1),                                        "Close - check your arithmetic."]], "tangent");
        }},
        { name: "Turning Pts", run: function(_e) {
            var _c = _e.coeffs;
            var _deg = poly_degree(_c);
            if (_deg == 1) return "A straight line never turns around. No turning points!";
            if (_deg <= 0) return "A constant is perfectly flat. Nothing turns.";
            var _d  = poly_derivative(_c);
            var _dd = poly_derivative(_d);
            var _all = poly_int_roots(_d, -4, 4), _tp = [];
            for (var _i = 0; _i < array_length(_all); _i++) if (abs(poly_eval(_dd, _all[_i])) > 0.0001) array_push(_tp, _all[_i]);
            if (array_length(_tp) == 0) return "Its turning points aren't at whole numbers - too slippery to pin down.";
            var _r = _tp[irandom(array_length(_tp) - 1)];
            var _w = [];
            var _fr = poly_int_roots(_c, -4, 4); // roots of f itself: the classic mix-up
            for (var _j = 0; _j < array_length(_fr); _j++) {
                if (abs(poly_eval(_d, _fr[_j])) > 0.0001) array_push(_w, ["x = " + string(_fr[_j]), "f(" + string(_fr[_j]) + ") = 0 - that's a ROOT of f. Turning points are where f'(x) = 0."]);
            }
            var _cand = [_r + 1, _r - 1, _r + 2, 1 - _r];
            for (var _k = 0; _k < array_length(_cand); _k++) {
                var _sk = poly_eval(_d, _cand[_k]);
                if (abs(_sk) > 0.0001) array_push(_w, ["x = " + string(_cand[_k]), "f'(" + string(_cand[_k]) + ") = " + num_fmt(_sk) + ", not 0: the graph is still climbing or falling there."]);
            }
            return _e.side_quiz("f(x) = " + poly_pretty(_c) + "\nWhere does the graph turn around?",
                "x = " + string(_r), "f'(x) = " + poly_pretty(_d) + " and f'(" + string(_r) + ") = 0: the slope is zero, the graph turns.", _w, "extrema");
        }},
        { name: "Concavity", run: function(_e) {
            var _c = _e.coeffs;
            if (poly_degree(_c) < 2) return "Lines and constants are straight: they don't bend at all.";
            var _dd = poly_derivative(poly_derivative(_c));
            var _a  = irandom_range(-2, 2);
            var _v  = poly_eval(_dd, _a);
            var _sg = (abs(_v) < 0.0001) ? 0 : sign(_v);
            var _up = "Bends up, like a cup", _dn = "Bends down, like a cap", _no = "Neither: f''(" + string(_a) + ") = 0";
            var _ex = "f''(x) = " + poly_pretty(_dd) + ", so f''(" + string(_a) + ") = " + num_fmt(_v) + ".";
            var _correct = (_sg > 0) ? _up : ((_sg < 0) ? _dn : _no);
            var _w = [];
            if (_sg != 1)  array_push(_w, [_up, "Bending up needs f''(" + string(_a) + ") > 0. " + _ex]);
            if (_sg != -1) array_push(_w, [_dn, "Bending down needs f''(" + string(_a) + ") < 0. " + _ex]);
            if (_sg != 0)  array_push(_w, [_no, "f''(" + string(_a) + ") isn't 0 here. " + _ex]);
            return _e.side_quiz("f(x) = " + poly_pretty(_c) + "\nAt x = " + string(_a) + ", how does the graph bend?",
                _correct, _ex, _w, "calm");
        }},
        { name: "End Behavior", run: function(_e) {
            var _c   = poly_trim(_e.coeffs);
            var _deg = poly_degree(_c);
            if (_deg <= 0) return "A constant stays the same forever, at both ends.";
            var _right = choose(true, false);
            var _lt = array_create(_deg + 1, 0);
            _lt[_deg] = _c[_deg];
            var _sg  = sign(_c[_deg]) * ((_right || (_deg mod 2) == 0) ? 1 : -1);
            var _up  = "f(x) -> +\\infty", _dn = "f(x) -> -\\infty";
            var _why = "For huge |x| the leading term " + poly_pretty(_lt) + " wins"
                     + (_right ? "." : ((_deg mod 2 == 0) ? ": an even power is positive for negative x." : ": an odd power flips the sign for negative x."));
            return _e.side_quiz("f(x) = " + poly_pretty(_c) + "\nAs x -> " + (_right ? "+\\infty" : "-\\infty") + ", what does f(x) do?",
                (_sg > 0) ? _up : _dn, _why,
                [[(_sg > 0) ? _dn : _up, "Check the sign of the leading term and its power. " + _why],
                 ["f(x) -> 0",           "Only things like 1/x die out. A polynomial's ends run away to infinity."]], "calm");
        }},
        { name: "Flatter", run: function(_e) {
            if (_e.flattered) return "You compliment its curves again. POLYNOMIUS has heard that one already.";
            _e.flattered = true;
            _e.calm_next = true;
            return ["You tell POLYNOMIUS it is smooth and continuous everywhere.",
                    "POLYNOMIUS blushes purple. Its next attack is gentler."];
        }}
    ];

    /// A multiple-choice side question: the right answer + up to 2 different wrong ones.
    ///   _wrongs: [[text, explanation], ...]   _reward: "calm", "tangent" or "extrema"
    static side_quiz = function(_question, _correct, _explain, _wrongs, _reward) {
        var _opts = [[_correct, true, _explain]];
        var _seen = [_correct];
        for (var _i = 0; _i < array_length(_wrongs) && array_length(_opts) < 3; _i++) {
            if (array_contains(_seen, _wrongs[_i][0])) continue;
            array_push(_opts, [_wrongs[_i][0], false, _wrongs[_i][1]]);
            array_push(_seen, _wrongs[_i][0]);
        }
        return make_quiz(_question, _opts, method({ reward: _reward }, function(_e, _ok) { return _e.side_answer(_ok, reward); }));
    };

    static side_answer = function(_ok, _reward) {
        if (!_ok) {
            rage += 1;
            return "POLYNOMIUS cackles at the mistake. Its attacks speed up!";
        }
        if (rage > 0) rage -= 1;
        calm_next = true;
        if (_reward == "tangent") {
            tangent_known = true;
            return "Now you can read its tangent lines: their warnings last longer. Its next attack is gentler.";
        }
        if (_reward == "extrema") {
            extrema_known = true;
            return "You pinned down its turning points! Its curve slides less from now on. Its next attack is gentler.";
        }
        return "POLYNOMIUS loses its rhythm. Its next attack is gentler.";
    };

    static update_mercy = function() {
        var _deg = poly_degree(coeffs);
        if (_deg <= 0) mercy = 100;
        else mercy = clamp((start_degree - _deg) / start_degree * 100, 0, 100);
    };

    static make_derivative_quiz = function() {
        if (poly_degree(coeffs) <= 0) {
            return "POLYNOMIUS is already constant. Its derivative is 0 - it has nothing left to change.";
        }
        var _f       = poly_pretty(coeffs);
        var _correct = poly_derivative(coeffs);
        var _cs      = poly_pretty(_correct);

        // Wrong answers = typical student mistakes
        var _cands = [
            [poly_pretty(poly_wrong_no_multiply(coeffs)), "That forgets to multiply by the exponent. Power rule: d/dx x^n = n*x^(n-1)."],
            [poly_pretty(poly_wrong_keep_power(coeffs)),  "You multiplied by n but forgot to lower the power by 1."],
            [poly_pretty(poly_scale(_correct, 2)),        "Close, but every coefficient is doubled."],
            [_f,                                          "That's just f(x) again, unchanged!"],
            ["0",                                         "Only a constant has derivative 0."]
        ];

        var _options = [["f'(x) = " + _cs, true, "d/dx (" + _f + ") = " + _cs + ". Power rule: n*x^(n-1)."]];
        var _seen    = [_cs];
        for (var _i = 0; _i < array_length(_cands) && array_length(_options) < 3; _i++) {
            var _s = _cands[_i][0];
            if (!array_contains(_seen, _s)) {
                array_push(_options, ["f'(x) = " + _s, false, _cands[_i][1]]);
                array_push(_seen, _s);
            }
        }

        return make_quiz("f(x) = " + _f + "\nWhat is f'(x)?", _options, function(_e, _ok) {
            if (_ok) {
                _e.coeffs = poly_derivative(_e.coeffs);
                _e.update_mercy();
                return "POLYNOMIUS becomes f(x) = " + poly_pretty(_e.coeffs) + ". Its attacks simplify!";
            }
            _e.rage += 1;
            return "POLYNOMIUS is offended by the wrong derivative. Its attacks speed up!";
        });
    };

    static flavor = function() {
        var _deg = poly_degree(coeffs);
        if (_deg > 3)  return "POLYNOMIUS is bloated with extra degrees. Integrating didn't help...";
        if (_deg == 3) return "POLYNOMIUS twists back and forth. Two turning points, zero chill.";
        if (_deg == 2) return "POLYNOMIUS is a parabola now. Less twisty, still pointy.";
        if (_deg == 1) return "POLYNOMIUS is a straight line. It seems almost reasonable.";
        return "POLYNOMIUS is constant and calm. (It can be SPARED.)";
    };

    static speech_line = function() {
        var _deg = poly_degree(coeffs);
        if (_deg > 3)  return "MORE DEGREES! MORE POWER! Thank you for the integral!";
        if (_deg == 3) return choose("Ssss... follow my curve if you can!", "Two turning points! Which way will I go?");
        if (_deg == 2) return "My vertex... you lowered my degree!";
        if (_deg == 1) return "A straight line... I can see where I'm going now.";
        return "";
    };

    static formula_text = function() { return "f(x) = " + poly_pretty(coeffs); };

    // spr_enemy_polynomius: 5 forms x 4 frames - cubic, quartic (or more), parabola, line, constant (calm, gold)
    static sprite_frame = function(_t) {
        var _spr = enemy_sprite_find("spr_enemy_polynomius");
        if (_spr == -1) return undefined;
        var _deg  = poly_degree(coeffs);
        var _form = (_deg >= 4) ? 1 : ((_deg == 3) ? 0 : ((_deg == 2) ? 2 : ((_deg == 1) ? 3 : 4)));
        var _img  = _form * 4 + (floor(_t * sprite_get_speed(_spr)) mod 4);
        return { spr: _spr, img: _img, layered: false, c1: c_white, c2: c_white };
    };

    // Its attacks come from its own graph (AttackPoly in scr_attacks). Which patterns
    // depends on the degree and the turn; rage makes them faster, calm_next gentler.
    static make_attack = function() {
        var _deg = max(0, poly_degree(coeffs));
        var _sets;
        if (_deg >= 4)      _sets = [["band", "tangents"], ["tangents", "stream"], ["band", "tangents"]];
        else if (_deg == 3) _sets = [["band"], ["tangents"], ["stream"], ["band", "tangents"]];
        else if (_deg == 2) _sets = [["band"], ["tangents"], ["stream"]];
        else if (_deg == 1) _sets = [["band"], ["stream"]];   // every tangent of a line is the line itself
        else                _sets = [["stream"]];             // a calm constant
        var _lvl = rage + ((_deg >= 4) ? 1 : 0);
        if (calm_next) {
            _lvl -= 1.5;
            calm_next = false;
        }
        return new AttackPoly(coeffs, {
            patterns:     _sets[turns mod array_length(_sets)],
            level:        _lvl,
            damage:       atk,
            guide:        guide,
            duration:     7,
            shift_amp:    extrema_known ? 0.15 : 0.3,
            shift_speed:  0.3 + 0.05 * _deg + 0.08 * rage,
            warn_extra:   tangent_known ? 0.3 : 0,
            stream_speed: 1.1 + 0.1 * _deg + 0.3 * max(0, _lvl),
            box_w:        300,
            box_h:        130
        });
    };
}

// =====================================================================
//  HEAVY MYTH (Physics) - the misconception "heavier objects fall faster".
//  The SOUL is in GRAVITY mode (blue): it falls, UP jumps.
//  Each physics question answered correctly cracks its certainty.
// =====================================================================
function EnemyHeavyMyth() : Enemy() constructor {
    name           = "HEAVY MYTH";
    hp             = 70;
    maxhp          = 70;
    atk            = 4;
    soul_mode      = "gravity";
    insight_reward = 15;
    intro          = "HEAVY MYTH rolls in, insisting heavier things fall faster!";
    spare_text     = "HEAVY MYTH lets go of its false belief. Galileo would be proud.";
    defeat_text    = "HEAVY MYTH crumbles... but the misconception lives on in someone else's head.";
    solved         = { drop: false, calc: false, air: false };

    acts = [
        { name: "Check", run: function(_e) {
            return ["HEAVY MYTH - ATK " + string(_e.atk) + " DEF 1. A misconception with a lot of mass.",
                    "Your SOUL is BLUE here: gravity pulls it down. Press UP to jump."];
        }},
        { name: "Drop Test", run: function(_e) {
            if (_e.solved.drop) return "You already proved that one. HEAVY MYTH pretends not to remember.";
            return make_quiz(
                "A 1 kg ball and a 10 kg ball are dropped together from the same height (no air). Which lands first?",
                [
                    ["They land at the same time", true,  "Gravity gives every mass the same acceleration: a = F/m = mg/m = g."],
                    ["The 10 kg ball",             false, "That's exactly HEAVY MYTH's mistake! More mass means more force, but also more inertia."],
                    ["The 1 kg ball",              false, "Lighter isn't faster either. Both accelerate at g."]
                ],
                function(_e, _ok) { return _e.on_quiz(_ok, "drop"); });
        }},
        { name: "Calculate", run: function(_e) {
            if (_e.solved.calc) return "You already calculated the fall time. The numbers don't change.";
            return make_quiz(
                "A ball is dropped from h = 20 m (g = 10 m/s^2, no air). How long until it lands?",
                [
                    ["2 s",   true,  "h = g*t^2/2, so t = sqrt(2h/g) = sqrt(4) = 2 s."],
                    ["4 s",   false, "That's 2h/g. You forgot the square root."],
                    ["1.4 s", false, "That's sqrt(h/g). You dropped the factor of 2."]
                ],
                function(_e, _ok) { return _e.on_quiz(_ok, "calc"); });
        }},
        { name: "Air Drag", run: function(_e) {
            if (_e.solved.air) return "You already explained air drag. HEAVY MYTH is still thinking about it.";
            return make_quiz(
                "In air, a feather falls much slower than a hammer. Why?",
                [
                    ["Air drag is big compared to the feather's weight", true,  "Drag depends on shape, area and speed. For a feather it almost cancels gravity. On the Moon (no air) they fall together!"],
                    ["Gravity pulls light things less strongly",          false, "Gravity gives every object the same acceleration g. Only the drag is different."],
                    ["A feather has no mass",                             false, "It does have mass, just very little compared to its large area."]
                ],
                function(_e, _ok) { return _e.on_quiz(_ok, "air"); });
        }}
    ];

    static on_quiz = function(_ok, _key) {
        if (_ok) {
            solved[$ _key] = true;
            add_mercy(34);
            return "HEAVY MYTH's certainty cracks! (MERCY +34%)";
        }
        rage += 1;
        return "HEAVY MYTH feels validated and gets heavier!";
    };

    static flavor = function() {
        if (mercy >= 100) return "HEAVY MYTH realizes everything falls the same. (It can be SPARED.)";
        if (mercy > 0)    return "HEAVY MYTH looks less sure of itself.";
        return "HEAVY MYTH flexes its mass. \"Heavier = faster!\" it shouts.";
    };

    static speech_line = function() {
        if (mercy >= (has_ability("qed") ? 75 : 100)) return "";
        if (mercy > 0)    return "W-wait... the feather and the hammer... on the Moon...?";
        if (rage >= 2)    return "SEE? HEAVIER! FASTER! I'M ALWAYS RIGHT!";
        return choose("Heavier things fall FASTER. Everybody knows that!", "Feel my MASS!");
    };

    static formula_text = function() { return "$F = m \\cdot g \\quad \\to \\quad a = \\frac{F}{m} = g$"; };

    // spr_enemy_heavy_myth: for each rage 0..3 (10..40 kg): 6 frames angry hop, then 4 frames calm (gold)
    static sprite_frame = function(_t) {
        var _spr = enemy_sprite_find("spr_enemy_heavy_myth");
        if (_spr == -1) return undefined;
        var _img = min(max(rage, 0), 3) * 10;
        if (mercy >= 100) _img += 6 + (floor(_t * 4) mod 4);
        else _img += floor(_t * sprite_get_speed(_spr)) mod 6;
        return { spr: _spr, img: _img, layered: false, c1: c_white, c2: c_white };
    };

    static make_attack = function() {
        var _proj = ((turns mod 2) == 1) || rage >= 2;
        return new AttackPhysics({
            label:        _proj ? "Projectile: $x = v_{0x} t, \\quad y = v_{0y} t + \\frac{g t^2}{2}$" : "Free fall: every mass gets the same g",
            g:            420,
            drop_every:   max(0.3, 0.65 - 0.08 * rage) * (_proj ? 1.6 : 1),
            launch_every: _proj ? max(0.6, 1.2 - 0.15 * rage) : 0,
            masses:       [1, 5, 10, 50],
            damage:       atk,
            duration:     7,
            box_w:        280,
            box_h:        130
        });
    };
}
