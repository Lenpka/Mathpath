// =====================================================================
//  MATHPATH ENGINE - Random math enemies
// ---------------------------------------------------------------------
//  new MathEnemy(class, seed) builds a whole enemy from a seed:
//  name, colours, shape (and its proportions), stats, ACTs and attacks.
//  The same seed always gives the same enemy, so an overworld enemy
//  is still the same creature when its battle starts.
//
//  Classes:  "statistics"  "logic"  "linalg"  "analysis"  "complex"  "calculus"
//            "any" picks one at random.
//  Keys for enemy_create():  "math:<class>:<seed>"   e.g. "math:logic:4711"
//
//  Gameplay: every ACT except Check asks a question with fresh random
//  numbers. Right answer: +34% MERCY and the attack pattern is revealed
//  (a guide is drawn). Wrong answer: rage +1, attacks get faster.
//  To add a shape: add its name to math_class_info(), give it parameters
//  in MathEnemy (switch on shape), draw spr_me_<shape> in
//  .claude/sprite_src/enemies.py, and list its variants in math_sprite_variant().
// =====================================================================

function math_classes() {
    return ["statistics", "logic", "linalg", "analysis", "complex", "calculus"];
}

function math_class_info(_cls) {
    switch (_cls) {
        case "statistics": return {
            title:    "STATISTICS",
            shapes:   ["bell", "histogram", "boxplot", "scatter", "pie"],
            roots:    ["SIGMA", "MEDIAN", "OUTLIER", "GAUSS", "BAYES", "VARIANCE", "QUARTILE", "POISSON", "P-VALUE", "HISTO", "STDEV", "MODE"],
            patterns: ["bell_rain", "hist_columns"],
            acts:     ["Average", "Median", "Probability"],
            intro:    " emerges from a pile of raw data!",
            hint:     "It feeds on data. Means, medians and probabilities calm it down.",
            flavor:   [" shuffles its samples nervously.", " recalculates its own average.", " is skewed to the left today."],
            spare:    " finds its true distribution and drifts away peacefully.",
            defeat:   " scatters into meaningless noise."
        };
        case "logic": return {
            title:    "LOGIC",
            shapes:   ["gate", "venn", "table", "quantifier"],
            roots:    ["TAUTO", "PARADOX", "SYLLOGISM", "MODUS", "NAND", "XOR", "QUANTI", "PREDICATE", "AXIOM", "LEMMA", "BOOLEAN", "CONTRA"],
            patterns: ["bits", "bits_side"],
            acts:     ["Evaluate", "Negate", "Truth Table"],
            intro:    " blocks the way. Its argument seems valid...",
            hint:     "Pure logic. Evaluate it, negate it, count its truths.",
            flavor:   [" insists that this statement is false.", " flips a bit, then flips it back.", " demands a proof."],
            spare:    " reaches a consistent conclusion and lets you pass. QED.",
            defeat:   " collapses into a contradiction."
        };
        case "linalg": return {
            title:    "LINEAR ALGEBRA",
            shapes:   ["matrix", "vectors", "parallelogram", "eigen"],
            roots:    ["EIGEN", "MATRIX", "VECTOR", "KERNEL", "SPAN", "TENSOR", "BASIS", "TRANSPOSE", "RANK", "ORTHO", "SCALAR", "DETERMI"],
            patterns: ["rotate", "vectors"],
            acts:     ["Determinant", "Transform", "Eigen"],
            intro:    " transforms into view!",
            hint:     "It lives in vector spaces. Compute its determinant, its products, its eigenvalues.",
            flavor:   [" rotates by an arbitrary angle.", " is spanning the whole room.", " stretches along its eigenvectors."],
            spare:    " finds its eigenbasis and becomes perfectly diagonal. Calm.",
            defeat:   " is projected onto the zero vector."
        };
        case "analysis": return {
            title:    "ANALYSIS",
            shapes:   ["surface", "contour", "integral", "field"],
            roots:    ["INTEGRAL", "GRADIENT", "LAPLACE", "JACOBI", "HESSIAN", "PARTIAL", "DIVERGENCE", "CURL", "STOKES", "FUBINI", "RIEMANN", "LEBESGUE"],
            patterns: ["graph", "radial"],
            acts:     ["Partial", "Integrate", "Gradient"],
            intro:    " flows in from an infinite domain!",
            hint:     "A function of many variables. Partial derivatives, integrals and gradients reveal it.",
            flavor:   [" changes in every direction at once.", " accumulates area under itself.", " points uphill, always uphill."],
            spare:    " is integrated into a peaceful constant.",
            defeat:   " diverges and vanishes at infinity."
        };
        case "complex": return {
            title:    "COMPLEX ANALYSIS",
            shapes:   ["spiral", "roots", "cardioid", "imag"],
            roots:    ["ARGAND", "EULER", "MOBIUS", "CAUCHY", "RESIDUE", "MODULUS", "CONJUGATE", "PHASOR", "JULIA", "MANDEL", "POLE", "IMAGINO"],
            patterns: ["spiral", "roots"],
            acts:     ["Modulus", "Multiply", "Rotate by i"],
            intro:    " rotates in from the imaginary axis!",
            hint:     "Half real, half imaginary. Measure it, multiply it, rotate it.",
            flavor:   [" spins around the origin.", " is imaginary... partly.", " squares itself and gets negative."],
            spare:    " returns to the real line, satisfied.",
            defeat:   " is sucked into its own pole."
        };
        default: return { // calculus
            title:    "CALCULUS",
            shapes:   ["tangent", "limit", "series", "slope"],
            roots:    ["TANGENT", "LIMIT", "EPSILON", "DELTA", "TAYLOR", "LEIBNIZ", "NEWTON", "SERIES", "DERIVO", "ASYMPTOTE", "MACLAURIN", "CHAIN"],
            patterns: ["tangent", "series"],
            acts:     ["Derive", "Limit", "Sum Series"],
            intro:    " approaches... but never quite arrives!",
            hint:     "It changes constantly. Derivatives, limits and series pin it down.",
            flavor:   [" approaches you asymptotically.", " is changing at a changing rate.", " adds infinitely many tiny terms."],
            spare:    " converges to a calm, finite value.",
            defeat:   " is differentiated into nothing."
        };
    }
}

function math_pick(_a) {
    return _a[irandom(array_length(_a) - 1)];
}

// =====================================================================
//  The enemy
// =====================================================================
function MathEnemy(_cls, _seed) : Enemy() constructor {
    random_set_seed(_seed);
    if (_cls == "any" || !array_contains(math_classes(), _cls)) _cls = math_pick(math_classes());
    cls  = _cls;
    seed = _seed;
    var _info = math_class_info(cls);
    class_title = _info.title;
    shape       = math_pick(_info.shapes);

    // colours: a random main hue and a contrasting second hue
    var _hue = irandom(255);
    col  = make_colour_hsv(_hue, irandom_range(140, 220), irandom_range(210, 255));
    col2 = make_colour_hsv((_hue + irandom_range(50, 130)) mod 256, irandom_range(120, 200), 255);
    bullet_col = merge_colour(col, c_white, 0.35);

    // name: [ADJECTIVE] ROOT CREATURE (short enough for the battle HUD)
    var _creatures = ["WRAITH", "GOLEM", "IMP", "SPECTER", "HOUND", "MIMIC", "DRAKE", "WISP", "SLIME",
                      "BEAST", "GHOUL", "SPRITE", "KNIGHT", "SERPENT", "TITAN", "GREMLIN"];
    var _adjs = ["SKEWED", "CHAOTIC", "LESSER", "GREATER", "FERAL", "HOLLOW", "ANCIENT", "TWISTED", "NOISY", "PRIME"];
    name = math_pick(_info.roots) + " " + math_pick(_creatures);
    if (random(1) < 0.35) {
        var _long = math_pick(_adjs) + " " + name;
        if (string_length(_long) <= 22) name = _long;
    }

    hp             = irandom_range(45, 80);
    maxhp          = hp;
    atk            = irandom_range(3, 5);
    insight_reward = irandom_range(12, 20);
    overworld_scale = 0.32;
    revealed       = false;       // a correct answer reveals the attack pattern
    pat_shift      = irandom(1);  // which of the two class patterns comes first
    n_sym          = irandom_range(3, 6);
    intro          = name + _info.intro;
    spare_text     = name + _info.spare;
    defeat_text    = name + _info.defeat;
    flavor_line    = name + math_pick(_info.flavor);
    hint           = _info.hint;

    // graphs used by analysis / calculus attacks: [label, expression for Expr (x, t)]
    var _graphs = [
        ["$f(x,y) = \\sin(1.5x + y), \\quad y = 2t$",                      "sin(1.5*x + 2*t)"],
        ["$f(x,y) = 2x \\cdot e^{-x^2/2} \\cdot \\cos y, \\quad y = 2t$",    "2*x*exp(0-x^2/2)*cos(2*t)"],
        ["$f(x,y) = 1.5\\cos x \\cdot \\cos y, \\quad y = 1.5t$",           "1.5*cos(x)*cos(1.5*t)"],
        ["$f(x,y) = |x| - 1 + \\frac{\\sin(3x + y)}{2}, \\quad y = 3t$",   "abs(x) - 1 + 0.5*sin(3*x + 3*t)"]
    ];
    graph = math_pick(_graphs);
    var _derivs = [ // [f shown to the player, f' that the bullets actually ride]
        ["$\\sin(2x)$",               "2*cos(2*x)"],
        ["$\\frac{x^3}{3} - x$",      "x^2 - 1"],
        ["$\\cos x + \\frac{x}{2}$",  "0.5 - sin(x)"],
        ["$\\frac{x^2}{2}$",          "x"],
        ["$2\\sin x$",                "2*cos(x)"]
    ];
    deriv = math_pick(_derivs);

    // ---------- shape parameters ----------
    p = { blink: random(1) };
    switch (shape) {
        case "bell":      p.w = irandom_range(60, 95); p.h = irandom_range(45, 70); p.sig = random_range(0.3, 0.55); break;
        case "histogram":
            p.n = irandom_range(5, 8); p.bw = irandom_range(13, 17); p.hs = [];
            for (var _i = 0; _i < p.n; _i++) array_push(p.hs, irandom_range(15, 65));
            break;
        case "boxplot":
            var _q = [irandom_range(-85, -60), irandom_range(-40, -25), irandom_range(-12, 12), irandom_range(25, 40), irandom_range(60, 85)];
            p.q = _q; p.bh = irandom_range(24, 34); p.out = irandom_range(1, 3);
            break;
        case "scatter":
            p.m = random_range(-0.5, 0.5); p.px = []; p.py = [];
            p.k = irandom_range(12, 22);
            for (var _j = 0; _j < p.k; _j++) {
                var _dx = random_range(-70, 70);
                array_push(p.px, _dx);
                array_push(p.py, -p.m * _dx + random_range(-18, 18));
            }
            break;
        case "pie":
            p.r = irandom_range(34, 46); p.fr = []; p.pop = 0;
            var _ns = irandom_range(3, 5), _tot = 0;
            for (var _a = 0; _a < _ns; _a++) { var _v = random_range(1, 3); array_push(p.fr, _v); _tot += _v; }
            for (var _a2 = 0; _a2 < _ns; _a2++) p.fr[_a2] /= _tot;
            p.pop = irandom(_ns - 1);
            break;
        case "gate":       p.type = math_pick(["AND", "OR", "XOR", "NOT"]); p.sz = random_range(0.95, 1.25); break;
        case "venn":       p.n = choose(2, 3); p.r = irandom_range(24, 30); p.sep = irandom_range(14, 20); p.spd = random_range(10, 30) * choose(-1, 1); break;
        case "table":      p.op = math_pick(["AND", "OR", "XOR", "=>", "NAND", "<=>"]); break;
        case "quantifier": p.glyph = choose("A", "E"); break;
        case "matrix":
            p.n = choose(2, 3); p.v = [];
            for (var _m = 0; _m < p.n * p.n; _m++) array_push(p.v, irandom_range(-9, 9));
            break;
        case "vectors":
            p.k = irandom_range(3, 6); p.ang = []; p.len = []; p.spd = random_range(15, 45) * choose(-1, 1);
            for (var _vv = 0; _vv < p.k; _vv++) { array_push(p.ang, random(360)); array_push(p.len, irandom_range(28, 55)); }
            break;
        case "parallelogram":
            p.ux = irandom_range(30, 45); p.uy = irandom_range(-15, 5); p.vx = irandom_range(-5, 25); p.vy = irandom_range(-50, -30);
            break;
        case "eigen":      p.a = irandom_range(36, 50); p.b = irandom_range(16, 26); p.rot = random(180); p.spd = random_range(10, 30); break;
        case "surface":    p.f = irandom(2); p.ht = irandom_range(14, 22); break;
        case "contour":    p.n = irandom_range(3, 5); p.ratio = random_range(0.5, 0.85); p.rot = random(180); break;
        case "integral":   p.amp = irandom_range(10, 18); p.base = irandom_range(18, 28); break;
        case "field":      p.curl = choose(true, false); p.spd = random_range(20, 60); break;
        case "spiral":     p.arms = irandom_range(1, 3); p.spd = random_range(0.8, 2.0) * choose(-1, 1); p.log = choose(true, false); break;
        case "roots":      p.n = irandom_range(3, 8); p.r = irandom_range(34, 44); p.spd = random_range(0.4, 1.2) * choose(-1, 1); break;
        case "cardioid":   p.a = irandom_range(12, 17); break;
        case "imag":       p.r = irandom_range(38, 46); break;
        case "tangent":    p.amp = irandom_range(16, 26); p.k = random_range(1.2, 2.2); break;
        case "limit":      p.amp = irandom_range(32, 42); break;
        case "series":     p.w = irandom_range(56, 70); p.h = irandom_range(24, 32); break;
        case "slope":      p.k = irandom_range(7, 10); p.amp = irandom_range(9, 14); break;
    }
    if (shape == "roots") n_sym = p.n;
    if (shape == "spiral") n_sym = max(2, p.arms + 1);

    // formula line under the enemy
    switch (cls) {
        // (LaTeX between $ signs, drawn by scr_text)
        case "statistics": formula = "$\\text{mean} = \\frac{x_1 + \\ldots + x_n}{n} \\qquad P(A) = \\frac{\\text{favourable}}{\\text{all}}$"; break;
        case "logic":      formula = "$(p \\Rightarrow q) \\Leftrightarrow (\\neg p \\vee q)$"; break;
        case "linalg":     formula = "$A v = \\lambda v \\qquad \\det \\begin{bmatrix} a & b \\\\ c & d \\end{bmatrix} = ad - bc$"; break;
        case "analysis":   formula = graph[0]; break;
        case "complex":    formula = "$e^{i\\theta} = \\cos\\theta + i\\sin\\theta$"; break;
        default:           formula = "$f'(x) = \\lim_{h \\to 0} \\frac{f(x+h) - f(x)}{h}$"; break;
    }

    // ---------- ACTs ----------
    var _acts = _info.acts;
    acts = [{ name: "Check", run: function(_e) { return _e.check_text(); } }];
    switch (cls) {
        case "statistics":
            array_push(acts, { name: _acts[0], run: function(_e) { return math_quiz(_e, "mean"); } });
            array_push(acts, { name: _acts[1], run: function(_e) { return math_quiz(_e, "median"); } });
            array_push(acts, { name: _acts[2], run: function(_e) { return math_quiz(_e, "prob"); } });
            break;
        case "logic":
            array_push(acts, { name: _acts[0], run: function(_e) { return math_quiz(_e, "eval"); } });
            array_push(acts, { name: _acts[1], run: function(_e) { return math_quiz(_e, "negate"); } });
            array_push(acts, { name: _acts[2], run: function(_e) { return math_quiz(_e, "table"); } });
            break;
        case "linalg":
            array_push(acts, { name: _acts[0], run: function(_e) { return math_quiz(_e, "det"); } });
            array_push(acts, { name: _acts[1], run: function(_e) { return math_quiz(_e, "matvec"); } });
            array_push(acts, { name: _acts[2], run: function(_e) { return math_quiz(_e, "eigen"); } });
            break;
        case "analysis":
            array_push(acts, { name: _acts[0], run: function(_e) { return math_quiz(_e, "partial"); } });
            array_push(acts, { name: _acts[1], run: function(_e) { return math_quiz(_e, "integral"); } });
            array_push(acts, { name: _acts[2], run: function(_e) { return math_quiz(_e, "gradient"); } });
            break;
        case "complex":
            array_push(acts, { name: _acts[0], run: function(_e) { return math_quiz(_e, "modulus"); } });
            array_push(acts, { name: _acts[1], run: function(_e) { return math_quiz(_e, "cmul"); } });
            array_push(acts, { name: _acts[2], run: function(_e) { return math_quiz(_e, "ipow"); } });
            break;
        default:
            array_push(acts, { name: _acts[0], run: function(_e) { return math_quiz(_e, "deriv"); } });
            array_push(acts, { name: _acts[1], run: function(_e) { return math_quiz(_e, "limit"); } });
            array_push(acts, { name: _acts[2], run: function(_e) { return math_quiz(_e, "series"); } });
            break;
    }

    randomize(); // the seed only shapes the enemy; battles stay unpredictable

    static check_text = function() {
        return [name + " - " + class_title + ". ATK " + string(atk) + ", HP " + string(maxhp) + ".",
                hint,
                "Each right answer: +34% MERCY and its attack pattern becomes visible. Wrong answers enrage it."];
    };

    static flavor = function() {
        if (mercy >= 100) return name + " is fully understood. (It can be SPARED.)";
        if (mercy > 0)    return name + " looks a little less chaotic.";
        return flavor_line;
    };

    static formula_text = function() { return formula; };

    static hurt_line = function() { return "Hitting math doesn't solve it... but it does dent it."; };

    static make_attack = function() {
        var _pats = math_class_info(cls).patterns;
        var _pat  = _pats[(turns + pat_shift) mod array_length(_pats)];
        var _lv   = rage + floor(turns / 2); // harder every other turn, and with every wrong answer
        switch (_pat) {
            case "graph":
                return new AttackGraphStream(graph[1], {
                    label: graph[0], speed: 1.2 + 0.3 * _lv, guide: revealed, colour: bullet_col,
                    damage: atk, duration: 6.5, box_w: 300, box_h: 130, shift_amp: 0.6,
                    gap_off: max(4, 6 - _lv)
                });
            case "tangent":
                return new AttackGraphStream(deriv[1], {
                    label: "f(x) = " + deriv[0] + "   ...but its bullets ride f'(x)!", speed: 1.2 + 0.3 * _lv,
                    guide: revealed, colour: bullet_col, damage: atk, duration: 6.5, box_w: 300, box_h: 130,
                    shift_amp: 0.55, gap_off: max(4, 6 - _lv)
                });
        }
        var _ns = string(n_sym);
        var _labels = {
            bell_rain:    "$X \\sim N(\\mu, \\sigma^2)$: most values land near the mean",
            hist_columns: "Histogram: find the empty bin!",
            bits:         "Truth values rain down. Find the gap!",
            bits_side:    "Bit streams: p XOR q",
            rotate:       "$R(\\theta) = \\begin{bmatrix} \\cos & -\\sin \\\\ \\sin & \\cos \\end{bmatrix}$",
            vectors:      "v = target - origin: the vectors aim at you",
            radial:       "$\\nabla f$ points away from the source",
            spiral:       "$z(t) = r(t) \\cdot e^{i \\omega t}$",
            roots:        "$z^{" + _ns + "} = 1$: " + _ns + " roots on a circle",
            series:       "$\\sum (1/2)^k \\to 1$: the drops converge"
        };
        return new AttackMath({
            pattern: _pat, label: _labels[$ _pat], level: _lv, guide: revealed, colour: bullet_col,
            damage: atk, n: (_pat == "hist_columns") ? 7 : n_sym, duration: 7, box_w: 290, box_h: 130
        });
    };

    // spr_me_<shape>: layered sprite (see enemy_draw_sprite), tinted with this enemy's colours
    static sprite_frame = function(_t) {
        var _spr = enemy_sprite_find("spr_me_" + shape);
        if (_spr == -1) return undefined;
        var _var = math_sprite_variant(shape, p);
        var _per = max(1, sprite_get_number(_spr) div (3 * _var[1])); // frames per variant
        var _img = (_var[0] * _per + (floor(_t * sprite_get_speed(_spr)) mod _per)) * 3;
        var _c1  = (mercy >= 100) ? c_yellow : col;
        var _c2  = col2;
        return { spr: _spr, img: _img, layered: true, c1: _c1, c2: _c2 };
    };

}

// =====================================================================
//  Answers
// =====================================================================
function math_on_answer(_e, _ok) {
    if (_ok) {
        _e.add_mercy(34);
        _e.revealed = true;
        return "You understand " + _e.name + " a bit better. Its attack pattern is now visible!";
    }
    _e.rage += 1;
    return _e.name + " grows more chaotic. Its attacks speed up!";
}

/// Multiple choice with up to 3 different options. _wrongs: [[text, why], ...]
function quiz_pick(_question, _right, _why, _wrongs) {
    var _opts = [[_right, true, _why]];
    var _seen = [_right];
    for (var _i = 0; _i < array_length(_wrongs) && array_length(_opts) < 3; _i++) {
        var _w = _wrongs[_i];
        if (!array_contains(_seen, _w[0])) {
            array_push(_opts, [_w[0], false, _w[1]]);
            array_push(_seen, _w[0]);
        }
    }
    return make_quiz(_question, _opts, math_on_answer);
}

function math_gcd(_a, _b) {
    _a = abs(_a);
    _b = abs(_b);
    while (_b != 0) { var _t = _b; _b = _a mod _b; _a = _t; }
    return _a;
}

/// "3/4", "-2", "5"
function math_frac(_n, _d) {
    if (_d < 0) { _n = -_n; _d = -_d; }
    var _g = math_gcd(_n, _d);
    if (_g == 0) _g = 1;
    _n = _n div _g;
    _d = _d div _g;
    if (_d == 1) return string(_n);
    return string(_n) + "/" + string(_d);
}

function math_list(_a) {
    var _s = "";
    for (var _i = 0; _i < array_length(_a); _i++) _s += (_i > 0 ? ", " : "") + string(_a[_i]);
    return _s;
}

/// "3 - 2i", "-i", "5", "4i"
function math_cplx(_re, _im) {
    if (_im == 0) return string(_re);
    var _ims = (abs(_im) == 1) ? "i" : string(abs(_im)) + "i";
    if (_re == 0) return ((_im < 0) ? "-" : "") + _ims;
    return string(_re) + ((_im < 0) ? " - " : " + ") + _ims;
}

/// Monomial c * x^xp * y^yp, e.g. "6x^{2}*y" - drawn as 6 x^2 . y: the x part and the y part are
/// separated by a dot (works in plain text and inside $...$, see scr_text)
function math_mono(_c, _xp, _yp) {
    var _s = (_c == 1 && _xp + _yp > 0) ? "" : string(_c);
    if (_xp > 0) _s += "x" + ((_xp > 1) ? "^{" + string(_xp) + "}" : "");
    if (_yp > 0) _s += ((_xp > 0) ? "*" : "") + "y" + ((_yp > 1) ? "^{" + string(_yp) + "}" : "");
    return _s;
}

/// "x^3", "x", "" for powers of x
function math_xpow(_n) {
    if (_n == 0) return "";
    if (_n == 1) return "x";
    return "x^" + string(_n);
}

function math_tf(_b) { return _b ? "T" : "F"; }

// =====================================================================
//  Questions (fresh random numbers every time)
// =====================================================================
function math_quiz(_e, _kind) {
    var _a, _b, _c, _d, _k, _n, _q, _r, _s, _i, _t;
    switch (_kind) {

        // ---------------- statistics ----------------
        case "mean":
            _d = []; _s = 0;
            for (_i = 0; _i < 5; _i++) { _a = irandom_range(1, 9); array_push(_d, _a); _s += _a; }
            _a = (5 - (_s mod 5)) mod 5;   // make the mean a whole number
            _d[4] += _a; _s += _a;
            _q = []; array_copy(_q, 0, _d, 0, 5); array_sort(_q, true);
            return quiz_pick("Data: " + math_list(_d) + "\nWhat is the MEAN (average)?",
                string(_s div 5), "Mean = sum / count = " + string(_s) + " / 5 = " + string(_s div 5) + ".",
                [[string(_q[2]), "That's the median (the middle value after sorting)."],
                 [string(_s),    "That's the sum. Divide it by the count, 5."],
                 [string(_s div 5 + 1), "Add the values again carefully, then divide by 5."]]);

        case "median":
            _d = []; _s = 0;
            for (_i = 0; _i < 7; _i++) { _a = irandom_range(1, 20); array_push(_d, _a); _s += _a; }
            _q = []; array_copy(_q, 0, _d, 0, 7); array_sort(_q, true);
            return quiz_pick("Data: " + math_list(_d) + "\nWhat is the MEDIAN?",
                string(_q[3]), "Sorted: " + math_list(_q) + ". The middle (4th) value is " + string(_q[3]) + ".",
                [[string(_d[3]), "That's the middle of the UNSORTED list. Sort first!"],
                 [string(round(_s / 7)), "That's (about) the mean, not the median."],
                 [string(_q[2]), "Count again: with 7 values the median is the 4th one."]]);

        case "prob":
            if (irandom(1) == 0) {
                _r = irandom_range(1, 6); _b = irandom_range(1, 6);
                return quiz_pick("A bag holds " + string(_r) + " red and " + string(_b) + " blue balls.\nP(drawing a red ball) = ?",
                    math_frac(_r, _r + _b), "P = red / all = " + string(_r) + "/" + string(_r + _b) + ".",
                    [[math_frac(_r, _b), "That compares red to blue. Divide by ALL the balls."],
                     [math_frac(_b, _r + _b), "That's the chance of BLUE."],
                     ["1/2", "Only if there were equally many of each colour."]]);
            }
            _s = irandom_range(3, 11);
            _n = 6 - abs(_s - 7);
            return quiz_pick("Two dice are rolled.\nP(the sum is " + string(_s) + ") = ?",
                math_frac(_n, 36), "There are 36 equally likely pairs and " + string(_n) + " of them add up to " + string(_s) + ".",
                [[math_frac(1, 11), "The 11 possible sums are not equally likely. Count pairs: 6 x 6 = 36."],
                 [math_frac(_n, 12), "Each die has 6 faces, so there are 6 x 6 = 36 pairs, not 12."],
                 [math_frac(1, 6),   "That's the chance for one die. Count pairs of dice."]]);

        // ---------------- logic ----------------
        case "eval":
            var _P = choose(true, false), _Q = choose(true, false), _R = choose(true, false);
            var _forms = [
                ["p AND NOT q",            _P && !_Q],
                ["NOT p OR q",             !_P || _Q],
                ["p => q",                 !_P || _Q],
                ["(p OR q) AND NOT r",     (_P || _Q) && !_R],
                ["(p XOR q) => r",         (_P == _Q) || _R],
                ["NOT (p AND q) OR r",     !(_P && _Q) || _R],
                ["(p => q) AND (q => r)",  (!_P || _Q) && (!_Q || _R)]
            ];
            _t = math_pick(_forms);
            return quiz_pick("p = " + math_tf(_P) + ",  q = " + math_tf(_Q) + ",  r = " + math_tf(_R) + "\nWhat is  " + _t[0] + " ?",
                _t[1] ? "TRUE" : "FALSE", "Step by step: NOT first, then AND, OR / XOR, then =>. (p => q is false only when p = T and q = F.)",
                [[_t[1] ? "FALSE" : "TRUE", "Evaluate again: NOT first, then AND, then OR, then =>. Remember: p => q is false only for T => F."],
                 ["It can't be decided", "All the values are given, so it always has exactly one truth value."]]);

        case "negate":
            var _negs = [
                ["NOT (p AND q)",            "NOT p OR NOT q",       [["NOT p AND NOT q", "De Morgan: NOT turns AND into OR."], ["p OR q", "The NOT has to reach both parts."]], "De Morgan: NOT (p AND q) = NOT p OR NOT q."],
                ["NOT (p OR q)",             "NOT p AND NOT q",      [["NOT p OR NOT q", "De Morgan: NOT turns OR into AND."], ["p AND q", "The NOT has to reach both parts."]], "De Morgan: NOT (p OR q) = NOT p AND NOT q."],
                ["NOT (p => q)",             "p AND NOT q",          [["NOT p => NOT q", "That's the inverse, not the negation."], ["NOT p AND q", "p => q fails only when p is true and q is false."]], "p => q is false exactly when p is true and q is false."],
                ["NOT (for all x: P(x))",    "exists x: NOT P(x)",   [["for all x: NOT P(x)", "Too strong. One counterexample is enough."], ["exists x: P(x)", "That doesn't deny anything."]], "To deny 'for all', one counterexample is enough."],
                ["NOT (exists x: P(x))",     "for all x: NOT P(x)",  [["exists x: NOT P(x)", "Too weak: NOTHING may have P."], ["for all x: P(x)", "That's the opposite direction."]], "If nothing has P, then everything lacks P."],
                ["p => q  (contrapositive)", "NOT q => NOT p",       [["q => p", "That's the converse. It is NOT equivalent."], ["NOT p => NOT q", "That's the inverse. It is NOT equivalent."]], "The contrapositive swaps and negates both sides. It is always equivalent."]
            ];
            _t = math_pick(_negs);
            return quiz_pick("Which statement is equivalent to\n" + _t[0] + " ?", _t[1], _t[3], _t[2]);

        case "table":
            var _ops = [["AND", 1, "only T AND T is true"], ["OR", 3, "only F OR F is false"], ["XOR", 2, "true when exactly one is true"],
                        ["=>", 3, "only T => F is false"], ["NAND", 3, "only T NAND T is false"], ["NOR", 1, "only F NOR F is true"],
                        ["<=>", 2, "true when both are equal"]];
            _t = math_pick(_ops);
            return quiz_pick("The truth table of  p " + _t[0] + " q  has 4 rows (TT, TF, FT, FF).\nHow many rows are TRUE?",
                string(_t[1]), "p " + _t[0] + " q: " + _t[2] + ", so " + string(_t[1]) + " of 4 rows are TRUE.",
                [[string((_t[1] + 1) mod 5), "Go through the 4 rows one by one: TT, TF, FT, FF."],
                 [string(4 - _t[1]), "That's the number of FALSE rows."],
                 [string((_t[1] + 2) mod 5), "Go through the 4 rows one by one: TT, TF, FT, FF."]]);

        // ---------------- linear algebra ----------------
        case "det":
            _a = irandom_range(-3, 6); _b = irandom_range(-3, 6); _c = irandom_range(-3, 6); _d = irandom_range(-3, 6);
            return quiz_pick("A = [ " + string(_a) + "  " + string(_b) + " ]\n    [ " + string(_c) + "  " + string(_d) + " ]\ndet A = ?",
                string(_a * _d - _b * _c), "det = ad - bc = " + string(_a * _d) + " - " + string(_b * _c) + " = " + string(_a * _d - _b * _c) + ".",
                [[string(_a * _d + _b * _c), "It's ad MINUS bc."],
                 [string(_a * _c - _b * _d), "Multiply along the diagonals: a*d and b*c."],
                 [string(_a * _d), "Don't forget to subtract b*c."]]);

        case "matvec":
            _a = irandom_range(-2, 4); _b = irandom_range(-2, 4); _c = irandom_range(-2, 4); _d = irandom_range(-2, 4);
            var _vx = irandom_range(-3, 3), _vy = irandom_range(1, 3);
            var _rx = _a * _vx + _b * _vy, _ry = _c * _vx + _d * _vy;
            return quiz_pick("A = [ " + string(_a) + "  " + string(_b) + " ],   v = (" + string(_vx) + ", " + string(_vy) + ")\n    [ " + string(_c) + "  " + string(_d) + " ]\nA v = ?",
                "(" + string(_rx) + ", " + string(_ry) + ")", "Row times column: (" + string(_a) + "*" + string(_vx) + " + " + string(_b) + "*" + string(_vy) + ", " + string(_c) + "*" + string(_vx) + " + " + string(_d) + "*" + string(_vy) + ").",
                [["(" + string(_a * _vx + _c * _vy) + ", " + string(_b * _vx + _d * _vy) + ")", "That uses the columns as rows (the transpose)."],
                 ["(" + string(_a * _vx) + ", " + string(_d * _vy) + ")", "Each row needs BOTH entries: a*x + b*y."],
                 ["(" + string(_rx + 1) + ", " + string(_ry - 1) + ")", "Check the products again."]]);

        case "eigen":
            _a = irandom_range(-3, 5); _d = irandom_range(-3, 5);
            if (_d == _a) _d += 2;
            _b = irandom_range(1, 6);
            var _lo = min(_a, _d), _hi = max(_a, _d);
            return quiz_pick("A = [ " + string(_a) + "  " + string(_b) + " ]\n    [ 0  " + string(_d) + " ]\nThe eigenvalues of A are...",
                string(_lo) + " and " + string(_hi), "A is triangular: det(A - L*I) = (" + string(_a) + " - L)(" + string(_d) + " - L), so the eigenvalues sit on the diagonal.",
                [[string(min(_a, _b)) + " and " + string(max(_a, _b)), "Those are the top row. Look at the DIAGONAL."],
                 [string(_a + _d) + " and " + string(_a * _d), "That's the trace and the determinant, not the eigenvalues."],
                 [string(min(_b, _d)) + " and " + string(max(_b, _d)), "Look at the DIAGONAL entries."]]);

        // ---------------- analysis ----------------
        case "partial":
            _a = irandom_range(1, 4); var _m = irandom_range(2, 3); _n = irandom_range(1, 2);
            _b = irandom_range(1, 5); _c = irandom_range(1, 5);
            var _f = math_mono(_a, _m, _n) + " + " + math_mono(_b, 1, 0) + " + " + math_mono(_c, 0, 1);
            var _fx = math_mono(_a * _m, _m - 1, _n) + " + " + string(_b);
            return quiz_pick("$f(x,y) = " + _f + "$\nThe partial derivative $\\frac{\\partial f}{\\partial x}$ = ?",
                _fx, "Differentiate in x and treat y as a constant: " + _fx + ".",
                [[math_mono(_a * _m, _m - 1, 0) + " + " + string(_b), "y is a constant factor here: it stays in the term."],
                 [math_mono(_a * _n, _m, _n - 1) + " + " + string(_c), "That's df/dy, the derivative in y."],
                 [_fx + " + " + string(_c), string(_c) + "y doesn't depend on x, so its x-derivative is 0."]]);

        case "integral":
            _a = choose(2, 4, 6); _b = irandom_range(1, 5); _k = irandom_range(1, 4);
            _r = _a * _k * _k div 2 + _b * _k;
            return quiz_pick("$\\int_0^{" + string(_k) + "} (" + math_mono(_a, 1, 0) + " + " + string(_b) + ")\\,dx$ = ?",
                string(_r), "Antiderivative: " + string(_a div 2) + "x^2 + " + string(_b) + "x. At x = " + string(_k) + " it is " + string(_r) + ", at 0 it is 0.",
                [[string(_a * _k * _k + _b * _k), "The antiderivative of " + string(_a) + "x is " + string(_a div 2) + "x^2: don't forget to divide by 2."],
                 [string(_a * _k + _b), "That's just f(" + string(_k) + "). You need the area: integrate first."],
                 [string(_a * _k * _k div 2), "The constant " + string(_b) + " integrates to " + string(_b) + "x, too."]]);

        case "gradient":
            _a = irandom_range(1, 4); _b = irandom_range(1, 4);
            var _px = irandom_range(-2, 3), _py = irandom_range(1, 3);
            return quiz_pick("$f(x,y) = " + math_mono(_a, 2, 0) + " + " + math_mono(_b, 0, 2) + "$\n$\\nabla f$ at (" + string(_px) + ", " + string(_py) + ") = ?",
                "(" + string(2 * _a * _px) + ", " + string(2 * _b * _py) + ")", "grad f = (df/dx, df/dy) = (" + string(2 * _a) + "x, " + string(2 * _b) + "y).",
                [["(" + string(_a * _px) + ", " + string(_b * _py) + ")", "d/dx of x^2 is 2x: don't forget the 2."],
                 ["(" + string(2 * _a) + ", " + string(2 * _b) + ")", "Now plug in the point (" + string(_px) + ", " + string(_py) + ")."],
                 ["(" + string(2 * _a * _py) + ", " + string(2 * _b * _px) + ")", "x goes with df/dx, y with df/dy."]]);

        // ---------------- complex ----------------
        case "modulus":
            var _trip = math_pick([[3, 4, 5], [4, 3, 5], [5, 12, 13], [12, 5, 13], [6, 8, 10], [8, 6, 10], [8, 15, 17]]);
            _a = _trip[0] * choose(-1, 1); _b = _trip[1] * choose(-1, 1);
            return quiz_pick("z = " + math_cplx(_a, _b) + "\n|z| = ?",
                string(_trip[2]), "|a + bi| = sqrt(a^2 + b^2) = sqrt(" + string(_a * _a + _b * _b) + ") = " + string(_trip[2]) + ".",
                [[string(abs(_a) + abs(_b)), "|z| is the length of the arrow (Pythagoras), not |a| + |b|."],
                 [string(_a * _a + _b * _b), "Don't forget the square root."],
                 [string(abs(_a - _b)), "Use Pythagoras: sqrt(a^2 + b^2)."]]);

        case "cmul":
            _a = irandom_range(-3, 4); _b = irandom_range(1, 3) * choose(-1, 1);
            _c = irandom_range(-3, 4); _d = irandom_range(1, 3) * choose(-1, 1);
            return quiz_pick("(" + math_cplx(_a, _b) + ") * (" + math_cplx(_c, _d) + ") = ?",
                math_cplx(_a * _c - _b * _d, _a * _d + _b * _c), "Expand and use i^2 = -1: (ac - bd) + (ad + bc)i.",
                [[math_cplx(_a * _c + _b * _d, _a * _d + _b * _c), "i * i = -1, so the bd term is SUBTRACTED."],
                 [math_cplx(_a * _c, _b * _d), "Multiply every part with every part (FOIL)."],
                 [math_cplx(_a * _c - _b * _d, _a * _d - _b * _c), "Both cross terms ad and bc are added."]]);

        case "ipow":
            if (irandom(1) == 0) {
                _n = irandom_range(5, 41);
                var _pw = ["1", "i", "-1", "-i"];
                return quiz_pick("i^" + string(_n) + " = ?", _pw[_n mod 4],
                    "Powers of i repeat every 4: i, -1, -i, 1. " + string(_n) + " mod 4 = " + string(_n mod 4) + ".",
                    [[_pw[(_n + 1) mod 4], "Find " + string(_n) + " mod 4: powers of i repeat every 4."],
                     [_pw[(_n + 2) mod 4], "Find " + string(_n) + " mod 4: powers of i repeat every 4."],
                     [_pw[(_n + 3) mod 4], "Find " + string(_n) + " mod 4: powers of i repeat every 4."]]);
            }
            _a = irandom_range(1, 5) * choose(-1, 1); _b = irandom_range(1, 5) * choose(-1, 1);
            return quiz_pick("z = " + math_cplx(_a, _b) + "\nMultiplying by i turns z by 90 degrees. i*z = ?",
                math_cplx(-_b, _a), "i(a + bi) = ai + bi^2 = -b + ai.",
                [[math_cplx(_b, _a), "i^2 = -1, so the b part changes sign."],
                 [math_cplx(_a, -_b), "That's the conjugate (a mirror), not a rotation."],
                 [math_cplx(-_a, -_b), "That's -z: a turn of 180 degrees."]]);

        // ---------------- calculus ----------------
        case "deriv":
            _k = irandom_range(2, 5); _n = irandom_range(3, 5);
            var _ks = string(_k), _ns = string(_n);
            switch (irandom(4)) {
                case 0: return quiz_pick("$\\frac{d}{dx} \\sin(" + _ks + "x)$ = ?", _ks + "cos(" + _ks + "x)", "Chain rule: cos(" + _ks + "x) times the inner derivative " + _ks + ".",
                    [["cos(" + _ks + "x)", "Chain rule: multiply by the inner derivative " + _ks + "."],
                     ["-" + _ks + "cos(" + _ks + "x)", "The minus sign belongs to the derivative of cos, not of sin."],
                     [_ks + "cos(x)", "The inside stays " + _ks + "x."]]);
                case 1: return quiz_pick("$\\frac{d}{dx} e^{" + _ks + "x}$ = ?", _ks + "e^(" + _ks + "x)", "Chain rule: e^(" + _ks + "x) times " + _ks + ".",
                    [["e^(" + _ks + "x)", "Chain rule: multiply by the inner derivative " + _ks + "."],
                     [_ks + "x*e^(" + string(_k - 1) + "x)", "e^(kx) is not a power of x. Its exponent stays."],
                     [_ks + "e^(x)", "The exponent stays " + _ks + "x."]]);
                case 2: return quiz_pick("$\\frac{d}{dx} x^{" + _ns + "}$ = ?", _ns + math_xpow(_n - 1), "Power rule: n*x^(n-1).",
                    [[math_xpow(_n - 1), "Power rule: also MULTIPLY by n."],
                     [_ns + math_xpow(_n), "Power rule: multiply by n AND lower the power by 1."],
                     [string(_n - 1) + math_xpow(_n), "Power rule: n*x^(n-1)."]]);
                case 3: return quiz_pick("$\\frac{d}{dx} \\ln(" + _ks + "x)$ = ?", "1/x", "ln(" + _ks + "x) = ln(" + _ks + ") + ln(x), and ln(" + _ks + ") is a constant.",
                    [[_ks + "/x", "Chain rule: (1/(" + _ks + "x)) * " + _ks + " = 1/x."],
                     ["1/(" + _ks + "x)", "Chain rule: also multiply by the inner derivative " + _ks + "."],
                     ["ln(" + _ks + ")", "That's a constant, its derivative is 0."]]);
                default:
                    var _in = "(" + _ks + "x + 1)";
                    return quiz_pick("$\\frac{d}{dx} " + _in + "^{" + _ns + "}$ = ?", string(_n * _k) + _in + "^" + string(_n - 1), "Power rule outside, chain rule inside: " + _ns + _in + "^" + string(_n - 1) + " * " + _ks + ".",
                        [[_ns + _in + "^" + string(_n - 1), "Chain rule: multiply by the inner derivative " + _ks + "."],
                         [string(_n * _k) + _in + "^" + _ns, "Lower the power by 1."],
                         [_ks + _in + "^" + string(_n - 1), "Power rule: the exponent " + _ns + " comes down as a factor."]]);
            }

        case "limit":
            _k = irandom_range(2, 6);
            switch (irandom(2)) {
                case 0: return quiz_pick("$\\lim_{x \\to 0} \\frac{\\sin(" + string(_k) + "x)}{x}$ = ?", string(_k), "Near 0, sin(" + string(_k) + "x) is about " + string(_k) + "x. So the ratio tends to " + string(_k) + ".",
                    [["1", "That's sin(x)/x. Here the inside is " + string(_k) + "x."],
                     ["0", "Both top and bottom go to 0: look closer (sin(kx) ~ kx)."],
                     ["It doesn't exist", "It does: sin(kx) ~ kx near 0."]]);
                case 1:
                    _a = irandom_range(1, 6); _b = irandom_range(2, 7);
                    return quiz_pick("$\\lim_{x \\to \\infty} \\frac{" + math_mono(_a, 2, 0) + " + 1}{" + math_mono(_b, 2, 0) + " + x}$ = ?", math_frac(_a, _b),
                        "Same degree on top and bottom: the limit is the ratio of the leading coefficients.",
                        [["0", "Top and bottom grow equally fast (both x^2)."],
                         ["infinity", "Top and bottom grow equally fast (both x^2)."],
                         [math_frac(_b, _a), "Upside down: top coefficient over bottom coefficient."]]);
                default:
                    _c = irandom_range(1, 5);
                    return quiz_pick("$\\lim_{x \\to " + string(_c) + "} \\frac{x^2 - " + string(_c * _c) + "}{x - " + string(_c) + "}$ = ?", string(2 * _c),
                        "Factor: (x - " + string(_c) + ")(x + " + string(_c) + ") / (x - " + string(_c) + ") = x + " + string(_c) + " -> " + string(2 * _c) + ".",
                        [["0", "0/0 is undecided: factor the top first."],
                         [string(_c), "After cancelling you get x + " + string(_c) + ". Now put x = " + string(_c) + "."],
                         ["It doesn't exist", "Factor the top: the problem cancels out."]]);
            }

        default: // "series"
            if (irandom(3) == 0) {
                return quiz_pick("$\\sum_{k=1}^{\\infty} \\frac{1}{k}$ = ?", "It diverges",
                    "The harmonic series grows without bound (slowly!), even though its terms go to 0.",
                    [["2", "That's the sum of 1/2^k (starting at k = 0). 1/k shrinks too slowly."],
                     ["1", "1/k shrinks too slowly: the sum grows forever."]]);
            }
            _a = irandom_range(1, 5); _d = irandom_range(2, 4);
            return quiz_pick("$\\sum_{k=0}^{\\infty} " + string(_a) + " \\cdot (\\frac{1}{" + string(_d) + "})^k$ = ?", math_frac(_a * _d, _d - 1),
                "Geometric series: a / (1 - r) = " + string(_a) + " / (1 - 1/" + string(_d) + ") = " + math_frac(_a * _d, _d - 1) + ".",
                [[string(_a * _d), "Use a / (1 - r) with r = 1/" + string(_d) + "."],
                 [math_frac(_a, _d - 1), "Close: a / (1 - r) = a*" + string(_d) + "/" + string(_d - 1) + "."],
                 ["infinity", "|r| < 1, so the series converges."]]);
    }
}

// =====================================================================
//  Sprite (drawn in .claude/sprite_src/enemies.py)
// =====================================================================

/// Which drawn variant of a shape's sprite fits its random parameters: [index, count].
/// Must match the variant order in .claude/sprite_src/enemies.py.
function math_sprite_variant(_shape, _p) {
    var _i = 0, _n = 1;
    switch (_shape) {
        case "gate":       _n = 4; _i = array_get_index(["AND", "OR", "XOR", "NOT"], _p.type); break;
        case "table":      _n = 6; _i = array_get_index(["AND", "OR", "XOR", "=>", "NAND", "<=>"], _p.op); break;
        case "venn":       _n = 2; _i = _p.n - 2; break;   // 2 or 3 circles
        case "quantifier": _n = 2; _i = (_p.glyph == "A") ? 0 : 1; break;
        case "matrix":     _n = 2; _i = _p.n - 2; break;   // 2x2 or 3x3
        case "roots":      _n = 6; _i = _p.n - 3; break;   // 3..8 roots
    }
    return [clamp(_i, 0, _n - 1), _n];
}

/// How many drawn variants spr_me_<shape> has (1 for most shapes). Used by custom fights.
function math_sprite_variant_count(_shape) {
    switch (_shape) {
        case "gate":  return 4;
        case "table": return 6;
        case "roots": return 6;
        case "venn": case "quantifier": case "matrix": return 2;
    }
    return 1;
}
