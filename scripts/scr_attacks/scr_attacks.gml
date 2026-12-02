// =====================================================================
//  MATHPATH ENGINE - Attack patterns (the enemy's bullet phase)
// ---------------------------------------------------------------------
//  An attack is a struct the battle controller runs every frame:
//      duration, box_w, box_h, label     (label is shown above the box)
//      begin_attack()                    once, when the turn starts
//      step(t, dt)                       every frame (t = seconds since start)
//      draw_overlay()                    drawn on top of the box, under bullets
//  The battle box is always available as global.box {x1, y1, x2, y2}.
//  To make a new pattern: copy one of these constructors and change step().
//  Physics:  AttackField (Coulomb null), AttackWave (standing-wave nodes)
//  Chemistry: AttackOrbital (2p nodal plane), AttackEquilibrium (Le Chatelier)
//  Recipes: field_attack, wave_attack, orbital_attack, equilibrium_attack (scr_fights)
// =====================================================================

function Attack() constructor {
    label     = "";
    duration  = 6;
    box_w     = 260;
    box_h     = 130;
    time      = 0;
    cur_shift = 0;

    static begin_attack = function() {};
    static step         = function(_t, _dt) {};
    static draw_overlay = function() {};
}

// ---------------------------------------------------------------------
//  GRAPH STREAM - a stream of bullets that rides the graph y = f(x).
//  The whole curve also slides up and down: y = f(x) + C(t).
//  Bullets come in groups with gaps, so the SOUL slips through the gaps.
//  Works with ANY formula string, e.g. "sin(2x)", "x^2 - 1", "abs(x)".
// ---------------------------------------------------------------------
function AttackGraphStream(_src, _o) : Attack() constructor {
    expr        = new Expr(_src);
    label       = _o[$ "label"]       ?? ("y = " + _src);
    duration    = _o[$ "duration"]    ?? 6.5;
    box_w       = _o[$ "box_w"]       ?? 300;
    box_h       = _o[$ "box_h"]       ?? 130;
    u_min       = _o[$ "u_min"]       ?? -2.6;
    u_max       = _o[$ "u_max"]       ?? 2.6;
    stream_speed = _o[$ "speed"]      ?? 1.4;   // math units per second
    spawn_every = _o[$ "spawn_every"] ?? 0.045;
    gap_on      = _o[$ "gap_on"]      ?? 7;     // bullets per group
    gap_off     = _o[$ "gap_off"]     ?? 6;     // missing bullets per gap
    shift_amp   = _o[$ "shift_amp"]   ?? 0.5;   // fraction of half box height
    shift_speed = _o[$ "shift_speed"] ?? 0.6;   // oscillations per second
    damage      = _o[$ "damage"]      ?? 3;
    guide       = _o[$ "guide"]       ?? false; // draw a faint preview of the curve
    colour      = _o[$ "colour"]      ?? c_white;
    stream_dir  = _o[$ "dir"]         ?? 1;     // 1 = from the left, -1 = from the right
    bullet_radius = _o[$ "radius"]    ?? 3.5;

    spawn_timer = 0;
    count       = 0;

    // Fit the graph into the box
    var _maxabs = 0;
    for (var _i = 0; _i <= 60; _i++) {
        _maxabs = max(_maxabs, abs(expr.at(lerp(u_min, u_max, _i / 60), 0)));
    }
    xs = box_w / (u_max - u_min);                  // pixels per unit (x)
    ys = (box_h * 0.5 * 0.5) / max(_maxabs, 0.5);  // pixels per unit (y)

    static step = function(_t, _dt) {
        cur_shift = sin(_t * shift_speed * 2 * pi) * shift_amp * box_h * 0.5;
        spawn_timer -= _dt;
        // Capture the attack first: inside a { } struct literal, `self` is the new
        // struct being built, not this attack (bullets read attack.time / cur_shift).
        var _attack = self;
        var _u0  = (stream_dir < 0) ? u_max : u_min;
        var _u1  = (stream_dir < 0) ? u_min : u_max;
        var _du  = (stream_dir < 0) ? -stream_speed : stream_speed;
        var _rad = bullet_radius;
        while (spawn_timer <= 0) {
            spawn_timer += spawn_every;
            if ((count mod (gap_on + gap_off)) < gap_on) {
                bullet_spawn(0, 0, {
                    kind: "graph", expr: expr, attack: _attack,
                    u: _u0, du: _du, u_end: _u1,
                    xs: xs, ys: ys, damage: damage, radius: _rad, colour: colour
                });
            }
            count += 1;
        }
    };

    static draw_overlay = function() {
        if (!guide) return;
        var _b  = global.box;
        var _cx = (_b.x1 + _b.x2) * 0.5;
        var _cy = (_b.y1 + _b.y2) * 0.5;
        draw_set_alpha(0.3);
        draw_set_colour(c_aqua);
        var _px = 0, _py = 0;
        for (var _i = 0; _i <= 80; _i++) {
            var _u  = lerp(u_min, u_max, _i / 80);
            var _xx = _cx + _u * xs;
            var _yy = _cy - expr.at(_u, time) * ys - cur_shift;
            if (_i > 0 && _yy > _b.y1 && _yy < _b.y2 && _py > _b.y1 && _py < _b.y2) {
                draw_line_width(_px, _py, _xx, _yy, 2);
            }
            _px = _xx;
            _py = _yy;
        }
        draw_set_alpha(1);
    };
}

// ---------------------------------------------------------------------
//  PHYSICS - falling masses and projectiles under one gravity g.
//  Masses always drop in PAIRS of different weight from the same height,
//  so the player SEES them land together (Galileo's experiment).
// ---------------------------------------------------------------------
function AttackPhysics(_o) : Attack() constructor {
    label        = _o[$ "label"]        ?? "";
    duration     = _o[$ "duration"]     ?? 7;
    box_w        = _o[$ "box_w"]        ?? 280;
    box_h        = _o[$ "box_h"]        ?? 130;
    g            = _o[$ "g"]            ?? 420;  // pixels / s^2
    drop_every   = _o[$ "drop_every"]   ?? 0.6;
    launch_every = _o[$ "launch_every"] ?? 0;
    masses       = _o[$ "masses"]       ?? [1, 10];
    damage       = _o[$ "damage"]       ?? 4;

    drop_timer   = 0.2;
    launch_timer = 0.8;

    static step = function(_t, _dt) {
        var _b = global.box;

        if (drop_every > 0) {
            drop_timer -= _dt;
            if (drop_timer <= 0) {
                drop_timer += drop_every;
                var _m1 = masses[irandom(array_length(masses) - 1)];
                var _m2 = masses[irandom(array_length(masses) - 1)];
                var _x1 = random_range(_b.x1 + 20, _b.x2 - 20);
                var _x2 = _x1 + choose(-1, 1) * random_range(45, 90);
                if (_x2 < _b.x1 + 15 || _x2 > _b.x2 - 15) _x2 = _x1 - (_x2 - _x1);
                _x2 = clamp(_x2, _b.x1 + 15, _b.x2 - 15);
                spawn_mass(_x1, _m1);
                spawn_mass(_x2, _m2);
            }
        }

        if (launch_every > 0) {
            launch_timer -= _dt;
            if (launch_timer <= 0) {
                launch_timer += launch_every;
                var _dir = choose(-1, 1);
                var _sx  = (_dir == 1) ? _b.x1 - 8 : _b.x2 + 8;
                bullet_spawn(_sx, _b.y2 - 10, {
                    kind: "physics",
                    vx: _dir * random_range(140, 190),
                    vy: -random_range(120, 260),
                    ay: g, radius: 5, damage: damage, colour: c_orange
                });
            }
        }
    };

    static spawn_mass = function(_x, _m) {
        bullet_spawn(_x, global.box.y1 - 30, {
            kind: "physics", vy: 0, ay: g,
            radius: 4 + sqrt(_m) * 1.6,
            damage: damage,
            colour: make_colour_rgb(170, 170, 185),
            label: string(_m) + "kg",
            kill_floor: true
        });
    };
}

// ---------------------------------------------------------------------
//  POLY - the attacks of POLYNOMIUS, built from its polynomial f
//  (a coefficient array, see scr_mathlib). Patterns (several can run at once):
//    "band"      an inequality. Drops rain from above and stop at the curve,
//                so only y < f(x) + C is safe; then it flips: bubbles rise from
//                below and only y > f(x) + C is safe. The curve slides (C(t)),
//                so the soul has to follow its shape - no edge is safe.
//    "tangents"  lasers along tangent lines y = f(a) + f'(a)(x - a). Each one is
//                a thin warning line first, then it fires. Every second one is
//                a tangent that passes near the soul.
//    "stream"    bullets ride the graph, in groups with gaps, + aimed shots.
//  All patterns use the same curve, drawn faintly in the box.
//  level: faster / denser.  guide (ACT Plot): longer warnings, brighter curve.
// ---------------------------------------------------------------------
function AttackPoly(_coeffs, _o) : Attack() constructor {
    coeffs       = poly_trim(_coeffs);
    dcoeffs      = poly_derivative(coeffs);
    expr         = new Expr(poly_to_expr(coeffs)); // for the "graph" bullets of the stream
    patterns     = _o[$ "patterns"]     ?? ["band"];
    duration     = _o[$ "duration"]     ?? 7;
    box_w        = _o[$ "box_w"]        ?? 300;
    box_h        = _o[$ "box_h"]        ?? 130;
    damage       = _o[$ "damage"]       ?? 3;
    level        = _o[$ "level"]        ?? 0;
    guide        = _o[$ "guide"]        ?? false;
    colour       = _o[$ "colour"]       ?? make_colour_rgb(200, 140, 255);
    shift_amp    = _o[$ "shift_amp"]    ?? 0.3;   // how far the curve slides (fraction of half the box height)
    shift_speed  = _o[$ "shift_speed"]  ?? 0.35;  // slides per second
    warn_extra   = _o[$ "warn_extra"]   ?? 0;     // extra warning time of the lasers, seconds
    stream_speed = _o[$ "stream_speed"] ?? 1.3;   // math units per second
    u_min        = -2.2;
    u_max        = 2.2;
    f_text       = poly_pretty(coeffs);

    // fit the graph: its highest point uses 70% of half the box height
    var _maxabs = 0;
    for (var _i = 0; _i <= 60; _i++) _maxabs = max(_maxabs, abs(poly_eval(coeffs, lerp(u_min, u_max, _i / 60))));
    xs = box_w / (u_max - u_min);                   // pixels per unit (x)
    ys = box_h * 0.5 * 0.7 / max(_maxabs, 0.5);     // pixels per unit (y)

    // band
    band_side  = choose(1, -1);   // 1: rain from above (safe below the curve), -1: bubbles from below
    band_phase = -1;
    band_len   = max(2.0, 3.0 - 0.2 * level);
    band_timer = 0;
    band_quiet = 0;               // seconds left without drops at the start of a phase (the warning)
    // tangents
    lasers      = [];
    laser_timer = 0.4;
    laser_count = 0;
    // stream
    stream_dir   = choose(1, -1);
    stream_timer = 0;
    stream_count = 0;
    gap_on       = 7;
    gap_off      = max(4, round(7 - level));
    snipe_timer  = 1.2;
    // the line above the box (updated every step; this one shows while the box shrinks)
    if (array_contains(patterns, "band"))          label = (band_side > 0) ? "SAFE:  y < f(x) + C" : "SAFE:  y > f(x) + C";
    else if (array_contains(patterns, "tangents")) label = "Tangent:  y = f(a) + f'(a)(x - a)";
    else                                           label = "f(x) = " + f_text + " + C(t)";

    static has = function(_p) { return array_contains(patterns, _p); };

    /// Screen y of the curve y = f(x) + C(t) at screen x.
    static curve_y = function(_x) {
        var _b = global.box;
        var _u = (_x - (_b.x1 + _b.x2) * 0.5) / xs;
        return (_b.y1 + _b.y2) * 0.5 - poly_eval(coeffs, _u) * ys - cur_shift;
    };

    static step = function(_t, _dt) {
        cur_shift = sin(_t * shift_speed * 2 * pi) * shift_amp * box_h * 0.5;
        // Capture the attack first: inside a { } struct literal, `self` is the new struct.
        var _attack = self;
        if (has("band"))     step_band(_dt, _attack);
        if (has("tangents")) step_tangents(_dt);
        if (has("stream"))   step_stream(_dt, _attack);

        if (has("band"))          label = (band_side > 0) ? "SAFE:  y < f(x) + C" : "SAFE:  y > f(x) + C";
        else if (has("tangents")) label = "Tangent:  y = f(a) + f'(a)(x - a)";
        else                      label = "f(x) = " + f_text + " + C(t)";
    };

    static step_band = function(_dt, _attack) {
        var _b  = global.box;
        var _ph = floor(time / band_len);
        if (_ph != band_phase) {
            if (band_phase >= 0) {
                band_side = -band_side;
                with (obj_bullet) if (stop_curve != 0) instance_destroy(); // the old side's drops pop
            }
            band_phase = _ph;
            band_quiet = guide ? 0.8 : 0.55;
            band_timer = 0;
        }
        if (band_quiet > 0) { band_quiet -= _dt; return; }
        band_timer -= _dt;
        if (band_timer > 0) return;
        band_timer += max(0.12, 0.2 - 0.015 * level);
        var _sp   = 20;
        var _side = band_side;
        var _y0   = (_side > 0) ? _b.y1 + 3 : _b.y2 - 3;
        var _vy   = _side * (105 + 12 * level);
        var _dmg  = damage, _col = colour;
        for (var _x = _b.x1 + 4 + random(_sp); _x < _b.x2 - 4; _x += _sp) {
            if (random(1) < 0.2) continue;                       // small random gaps
            var _yc = curve_y(_x);
            if ((_side > 0 && _yc <= _y0) || (_side < 0 && _yc >= _y0)) continue; // this column is all safe
            bullet_spawn(_x, _y0, { kind: "physics", vy: _vy, radius: 3, damage: _dmg, colour: _col,
                                    attack: _attack, stop_curve: _side });
        }
    };

    /// Distance from (_x, _y) to the line through (_px, _py) with screen slope _m.
    static line_dist = function(_x, _y, _px, _py, _m) {
        return abs(_m * (_x - _px) - (_y - _py)) / sqrt(_m * _m + 1);
    };

    /// A point a on the curve for the next tangent; _aim: the one whose tangent passes nearest the soul.
    static pick_tangent_point = function(_aim) {
        var _soul = instance_find(obj_soul, 0);
        if (!_aim || _soul == noone) return random_range(u_min * 0.9, u_max * 0.9);
        var _cx = (global.box.x1 + global.box.x2) * 0.5;
        var _best = 0, _bd = infinity;
        repeat (24) {
            var _a  = random_range(u_min * 0.9, u_max * 0.9);
            var _px = _cx + _a * xs;
            var _d  = line_dist(_soul.x, _soul.y, _px, curve_y(_px), -poly_eval(dcoeffs, _a) * ys / xs);
            if (_d < _bd) { _bd = _d; _best = _a; }
        }
        return _best;
    };

    static step_tangents = function(_dt) {
        laser_timer -= _dt;
        if (laser_timer <= 0) {
            laser_timer += max(0.5, 0.95 - 0.07 * level);
            var _a  = pick_tangent_point((laser_count mod 2) == 1);
            var _px = (global.box.x1 + global.box.x2) * 0.5 + _a * xs;
            array_push(lasers, { px: _px, py: curve_y(_px), m: -poly_eval(dcoeffs, _a) * ys / xs, t: 0,
                                 warn: max(0.45, 0.8 - 0.05 * level) + warn_extra + (guide ? 0.2 : 0) });
            laser_count += 1;
        }
        var _soul = instance_find(obj_soul, 0);
        for (var _i = array_length(lasers) - 1; _i >= 0; _i--) {
            var _L = lasers[_i];
            _L.t += _dt;
            if (_L.t > _L.warn + 0.35) { array_delete(lasers, _i, 1); continue; }
            if (_L.t >= _L.warn && _soul != noone && line_dist(_soul.x, _soul.y, _L.px, _L.py, _L.m) < 3 + _soul.radius) {
                _soul.hit(damage);
            }
        }
    };

    static step_stream = function(_dt, _attack) {
        var _u0 = (stream_dir < 0) ? u_max : u_min;
        var _u1 = (stream_dir < 0) ? u_min : u_max;
        var _du = stream_dir * stream_speed;
        var _ex = expr, _xs = xs, _ys = ys, _dmg = damage;
        stream_timer -= _dt;
        while (stream_timer <= 0) {
            stream_timer += 0.045;
            if ((stream_count mod (gap_on + gap_off)) < gap_on) {
                bullet_spawn(0, 0, { kind: "graph", expr: _ex, attack: _attack, u: _u0, du: _du, u_end: _u1,
                                     xs: _xs, ys: _ys, damage: _dmg, radius: 3.5, colour: c_white });
            }
            stream_count += 1;
        }
        snipe_timer -= _dt;
        if (snipe_timer <= 0) {
            snipe_timer += max(0.8, 1.5 - 0.15 * level);
            attack_shoot_at_soul(100 + 12 * level, damage, merge_colour(colour, c_red, 0.5));
        }
    };

    static draw_overlay = function() {
        var _b = global.box;
        var _i, _x, _yc;
        // band: the dangerous side is shaded (blinking during the warning)
        if (has("band")) {
            var _warn = (band_quiet > 0);
            draw_set_colour(c_red);
            draw_set_alpha(_warn ? (0.1 + 0.15 * (floor(time * 10) mod 2)) : 0.08);
            var _edge = (band_side > 0) ? _b.y1 : _b.y2;
            draw_primitive_begin(pr_trianglestrip);
            for (_i = 0; _i <= 40; _i++) {
                _x  = lerp(_b.x1, _b.x2, _i / 40);
                _yc = clamp(curve_y(_x), _b.y1, _b.y2);
                draw_vertex(_x, _edge);
                draw_vertex(_x, _yc);
            }
            draw_primitive_end();
        }
        // the curve itself
        draw_set_colour(c_aqua);
        draw_set_alpha(guide ? 0.6 : 0.3);
        var _px = 0, _py = 0;
        for (_i = 0; _i <= 80; _i++) {
            _x  = lerp(_b.x1, _b.x2, _i / 80);
            _yc = curve_y(_x);
            if (_i > 0 && _yc > _b.y1 && _yc < _b.y2 && _py > _b.y1 && _py < _b.y2) draw_line_width(_px, _py, _x, _yc, 2);
            _px = _x;
            _py = _yc;
        }
        // tangent lasers: thin blinking warning, then a thick beam
        for (_i = 0; _i < array_length(lasers); _i++) {
            var _L   = lasers[_i];
            var _seg = attack_clip_segment(_b.x1 - 1, _L.py + _L.m * (_b.x1 - 1 - _L.px),
                                           _b.x2 + 1, _L.py + _L.m * (_b.x2 + 1 - _L.px), _b.x1, _b.y1, _b.x2, _b.y2);
            if (is_undefined(_seg)) continue;
            if (_L.t < _L.warn) {
                draw_set_colour(c_red);
                draw_set_alpha(0.35 + 0.4 * (floor(_L.t * 12) mod 2));
                draw_line_width(_seg[0], _seg[1], _seg[2], _seg[3], 1);
                draw_set_alpha(0.9);
                draw_circle(_L.px, _L.py, 3, false); // the point of tangency
            } else {
                draw_set_alpha(1);
                draw_set_colour(colour);
                draw_line_width(_seg[0], _seg[1], _seg[2], _seg[3], 6);
                draw_set_colour(c_white);
                draw_line_width(_seg[0], _seg[1], _seg[2], _seg[3], 2);
            }
        }
        draw_set_alpha(1);
    };
}

// ---------------------------------------------------------------------
//  FIELD - two positive point charges. Test charges are emitted from each
//  one and follow E = kq/r^2 (repelled by both). E cancels on the line
//  between them, closer to the smaller charge: bullets that reach that
//  null slow down and vanish. The null moves as the charges slide.
//  level: faster charges, faster bullets.  guide: a ring on the null.
// ---------------------------------------------------------------------
function AttackField(_o) : Attack() constructor {
    label    = _o[$ "label"]    ?? "Two + charges. E = 0 between them, nearer the smaller.";
    duration = _o[$ "duration"] ?? 7.5;
    box_w    = _o[$ "box_w"]    ?? 320;
    box_h    = _o[$ "box_h"]    ?? 140;
    damage   = _o[$ "damage"]   ?? 4;
    level    = _o[$ "level"]    ?? 0;
    guide    = _o[$ "guide"]    ?? false;
    colour   = _o[$ "colour"]   ?? make_colour_rgb(140, 210, 255);
    q1       = 2;
    q2       = 1;
    k_field  = 280000;
    soft     = 24;
    a_cap    = 650;
    hurt1    = 16;
    hurt2    = 12;
    cx1      = 0;
    cx2      = 0;
    cy       = 0;
    null_x   = 0;
    null_y   = 0;
    spawn_timer = 0.15;

    static place = function() {
        var _b    = global.box;
        var _pad  = 40;
        var _span = (_b.x2 - _b.x1) - 2 * _pad;
        var _w1   = 0.9 + 0.15 * level;
        var _w2   = 0.55 + 0.1 * level;
        cx1 = _b.x1 + _pad + _span * (0.22 + 0.16 * sin(time * _w1 * 2 * pi));
        cx2 = _b.x1 + _pad + _span * (0.78 + 0.14 * sin(time * _w2 * 2 * pi + 1.4));
        cy  = (_b.y1 + _b.y2) * 0.5;
        if (cx2 < cx1 + 110) cx2 = cx1 + 110;
        if (cx2 > _b.x2 - _pad) cx2 = _b.x2 - _pad;
        var _s1 = sqrt(q1), _s2 = sqrt(q2);
        null_x = (cx2 * _s1 + cx1 * _s2) / (_s1 + _s2);
        null_y = cy;
    };

    /// Acceleration (px/s^2) of a positive test charge at (_x, _y).
    static field_accel = function(_x, _y) {
        var _ax = 0, _ay = 0;
        var _cs = [cx1, cy, q1, cx2, cy, q2];
        for (var _i = 0; _i < 2; _i++) {
            var _dx = _x - _cs[_i * 3];
            var _dy = _y - _cs[_i * 3 + 1];
            var _r2 = _dx * _dx + _dy * _dy;
            var _r  = sqrt(_r2);
            if (_r < 1) continue;
            var _a = clamp(k_field * _cs[_i * 3 + 2] / (_r2 + soft * soft), 0, a_cap);
            _ax += _a * _dx / _r;
            _ay += _a * _dy / _r;
        }
        return [_ax, _ay];
    };

    static emit = function(_cx, _spd) {
        var _ang = random(360);
        var _attack = self;
        bullet_spawn(_cx + lengthdir_x(hurt1 + 3, _ang), cy + lengthdir_y(hurt1 + 3, _ang), {
            kind: "field", tag: "field", attack: _attack,
            vx: lengthdir_x(_spd, _ang), vy: lengthdir_y(_spd, _ang),
            radius: 3.5, damage: damage, colour: colour, max_life: 4
        });
    };

    static begin_attack = function() { place(); };

    static step = function(_t, _dt) {
        place();
        var _soul = instance_find(obj_soul, 0);
        if (_soul != noone) {
            if (point_distance(_soul.x, _soul.y, cx1, cy) < hurt1 + _soul.radius) _soul.hit(damage);
            if (point_distance(_soul.x, _soul.y, cx2, cy) < hurt2 + _soul.radius) _soul.hit(damage);
        }
        spawn_timer -= _dt;
        var _every = max(0.1, 0.2 - 0.015 * level);
        var _spd   = 60 + 18 * level;
        while (spawn_timer <= 0) {
            spawn_timer += _every;
            emit(cx1, _spd);
            emit(cx2, _spd * 0.85);
        }
    };

    static draw_overlay = function() {
        draw_set_alpha(0.9);
        draw_set_colour(make_colour_rgb(255, 220, 90));
        draw_circle(cx1, cy, hurt1, false);
        draw_circle(cx2, cy, hurt2, false);
        draw_text_c(cx1, cy - hurt1 - 12, "2q", c_yellow, 1);
        draw_text_c(cx2, cy - hurt2 - 12, "q", c_yellow, 1);
        if (guide) {
            draw_set_alpha(0.18);
            draw_set_colour(c_aqua);
            draw_circle(null_x, null_y, 16, false);
        }
        draw_set_alpha(guide ? 0.95 : 0.55);
        draw_set_colour(c_aqua);
        draw_line_width(null_x - 7, null_y, null_x + 7, null_y, 2);
        draw_line_width(null_x, null_y - 7, null_x, null_y + 7, 2);
        draw_set_alpha(1);
    };
}

// ---------------------------------------------------------------------
//  WAVE - a standing wave. Bullets oscillate with amplitude sin(n*pi*x/L),
//  so each node is a vertical corridor with nothing in it. The mode n
//  changes after a warning: the corridors jump. Nodes sit every half
//  wavelength (the distance between neighbours is lambda/2).
// ---------------------------------------------------------------------
function AttackWave(_o) : Attack() constructor {
    label     = _o[$ "label"]    ?? "Standing wave. The vertical nodes are safe.";
    duration  = _o[$ "duration"] ?? 9;
    box_w     = _o[$ "box_w"]    ?? 340;
    box_h     = _o[$ "box_h"]    ?? 140;
    damage    = _o[$ "damage"]   ?? 3;
    level     = _o[$ "level"]    ?? 0;
    guide     = _o[$ "guide"]    ?? false;
    colour    = _o[$ "colour"]   ?? c_white;
    modes     = _o[$ "modes"]    ?? [2, 3, 4];
    mode_i    = 0;
    phase_t   = 0;
    phase_len = max(2.5, 3.15 - 0.12 * (_o[$ "level"] ?? 0));
    warn_len  = 0.8;
    spawned   = false;
    omega     = 2.5 + 0.3 * (_o[$ "level"] ?? 0);
    sweep     = 50;

    static node_x = function(_n, _i) {
        var _b = global.box;
        return _b.x1 + (_b.x2 - _b.x1) * _i / _n;
    };

    static clear_wave = function() {
        with (obj_bullet) if (tag == "wave") instance_destroy();
    };

    static spawn_string = function() {
        var _b   = global.box;
        var _n   = modes[mode_i];
        var _cy  = (_b.y1 + _b.y2) * 0.5;
        var _w   = _b.x2 - _b.x1;
        var _half = max(14, 32 - 6 * (_n - 2));
        sweep = (_b.y2 - _b.y1) * 0.46 - 4;
        var _attack = self;
        var _om = omega, _dmg = damage, _col = colour, _sw = sweep;
        for (var _x = _b.x1 + 12; _x <= _b.x2 - 12; _x += 18) {
            var _near = _w;
            for (var _i = 1; _i < _n; _i++) _near = min(_near, abs(_x - node_x(_n, _i)));
            if (_near < _half) continue;
            var _u   = (_x - _b.x1) / _w;
            var _amp = _sw * sin(_n * pi * _u);
            for (var _p = 0; _p < 3; _p++) {
                bullet_spawn(_x, _cy, {
                    kind: "osc", tag: "wave", attack: _attack,
                    anchor_y: _cy, amp: _amp, omega: _om, phase: _p * 2 * pi / 3,
                    radius: 3.2, damage: _dmg, colour: _col
                });
            }
        }
    };

    static step = function(_t, _dt) {
        phase_t += _dt;
        if (phase_t >= phase_len) {
            phase_t -= phase_len;
            mode_i = (mode_i + 1) mod array_length(modes);
            spawned = false;
            clear_wave();
        }
        var _n = modes[mode_i];
        var _warn = phase_t < warn_len;
        label = _warn ? ("Nodes moving. Next: n = " + string(_n))
                      : ("Standing wave, n = " + string(_n) + ". Nodes are safe.");
        if (_warn) return;
        if (!spawned) {
            spawn_string();
            spawned = true;
        }
    };

    static draw_overlay = function() {
        var _b    = global.box;
        var _n    = modes[mode_i];
        var _cy   = (_b.y1 + _b.y2) * 0.5;
        var _w    = _b.x2 - _b.x1;
        var _warn = phase_t < warn_len;
        var _sw   = (_b.y2 - _b.y1) * 0.46 - 4;
        if (!_warn) {
            draw_set_colour(colour);
            draw_set_alpha(guide ? 0.16 : 0.07);
            draw_primitive_begin(pr_trianglestrip);
            for (var _i = 0; _i <= 48; _i++) {
                var _u  = _i / 48;
                var _x  = _b.x1 + _w * _u;
                var _a  = abs(sin(_n * pi * _u)) * _sw;
                draw_vertex(_x, _cy - _a);
                draw_vertex(_x, _cy + _a);
            }
            draw_primitive_end();
        }
        var _blink = _warn && ((floor(time * 10) mod 2) == 0);
        draw_set_alpha(_warn ? (_blink ? 0.15 : 0.85) : (guide ? 0.9 : 0.55));
        draw_set_colour(c_lime);
        for (var _k = 1; _k < _n; _k++) {
            var _nx = node_x(_n, _k);
            draw_line_width(_nx, _b.y1 + 2, _nx, _b.y2 - 2, 2);
        }
        draw_set_alpha(1);
    };
}

// ---------------------------------------------------------------------
//  ORBITAL - a 2p orbital. Electron bullets flicker inside the two lobes.
//  The wavefunction changes sign across a plane through the nucleus, so
//  that plane is empty. The plane rotates; the nucleus itself hurts.
// ---------------------------------------------------------------------
function AttackOrbital(_o) : Attack() constructor {
    label      = _o[$ "label"]    ?? "2p orbital. The nodal plane is empty.";
    duration   = _o[$ "duration"] ?? 7.5;
    box_w      = _o[$ "box_w"]    ?? 280;
    box_h      = _o[$ "box_h"]    ?? 140;
    damage     = _o[$ "damage"]   ?? 3;
    level      = _o[$ "level"]    ?? 0;
    guide      = _o[$ "guide"]    ?? false;
    colour     = _o[$ "colour"]   ?? make_colour_rgb(120, 255, 170);
    spin       = 42 + 10 * (_o[$ "level"] ?? 0); // degrees per second
    angle      = 20;
    lobe_r     = 22;   // smaller than R, so a lobe never crosses the nodal line
    node_gap   = 14;
    nucleus_r  = 11;
    spawn_timer = 0;

    static centre = function() {
        var _b = global.box;
        return [(_b.x1 + _b.x2) * 0.5, (_b.y1 + _b.y2) * 0.5];
    };

    /// A bullet parked in the orbital's own axes: _along (axis) and _perp (nodal direction).
    /// It is placed from the current angle every frame, so the cloud rotates and the node stays empty.
    static spawn_lobe = function(_sign) {
        var _R = min(global.box.x2 - global.box.x1, global.box.y2 - global.box.y1) * 0.32;
        var _attack = self;
        repeat (5) {
            var _a = random(360);
            var _d = lobe_r * sqrt(random(1));
            var _along = _sign * _R + lengthdir_x(_d, _a);
            var _perp  = lengthdir_y(_d, _a);
            if (abs(_along) < node_gap) continue;
            bullet_spawn(0, 0, {
                kind: "orb", tag: "orb", attack: _attack,
                local_a: _along, local_p: _perp,
                radius: 3, damage: damage, colour: colour, max_life: 0.7
            });
            return;
        }
    };

    static step = function(_t, _dt) {
        angle += spin * _dt;
        var _c = centre();
        var _soul = instance_find(obj_soul, 0);
        if (_soul != noone && point_distance(_soul.x, _soul.y, _c[0], _c[1]) < nucleus_r + _soul.radius) {
            _soul.hit(damage);
        }
        spawn_timer -= _dt;
        var _every = max(0.04, 0.085 - 0.008 * level);
        while (spawn_timer <= 0) {
            spawn_timer += _every;
            spawn_lobe(1);
            spawn_lobe(-1);
        }
    };

    static draw_overlay = function() {
        var _b  = global.box;
        var _c  = centre();
        var _R  = min(_b.x2 - _b.x1, _b.y2 - _b.y1) * 0.32;
        var _dx = lengthdir_x(_R, angle);
        var _dy = lengthdir_y(_R, angle);
        draw_set_colour(colour);
        draw_set_alpha(guide ? 0.22 : 0.1);
        draw_circle(_c[0] + _dx, _c[1] + _dy, lobe_r, false);
        draw_circle(_c[0] - _dx, _c[1] - _dy, lobe_r, false);
        var _nx = lengthdir_x(1, angle + 90);
        var _ny = lengthdir_y(1, angle + 90);
        var _seg = attack_clip_segment(_c[0] - _nx * 400, _c[1] - _ny * 400,
                                       _c[0] + _nx * 400, _c[1] + _ny * 400,
                                       _b.x1, _b.y1, _b.x2, _b.y2);
        if (!is_undefined(_seg)) {
            if (guide) {
                draw_set_alpha(0.14);
                draw_set_colour(c_white);
                draw_line_width(_seg[0], _seg[1], _seg[2], _seg[3], node_gap * 2);
            }
            draw_set_alpha(0.9);
            draw_set_colour(c_white);
            draw_line_width(_seg[0], _seg[1], _seg[2], _seg[3], 2);
        }
        draw_set_alpha(1);
        draw_set_colour(make_colour_rgb(255, 80, 80));
        draw_circle(_c[0], _c[1], nucleus_r, false);
        draw_set_alpha(1);
    };
}

// ---------------------------------------------------------------------
//  EQUILIBRIUM - Le Chatelier. The box is split: reactants A on the left,
//  products B on the right. A stress is announced, then the equilibrium
//  shifts and the side that grows fills with molecules. Stand on the
//  side that shrinks. K itself is not changed by adding A or B.
// ---------------------------------------------------------------------
function AttackEquilibrium(_o) : Attack() constructor {
    label    = _o[$ "label"]    ?? "Le Chatelier. Stand on the side that shrinks.";
    duration = _o[$ "duration"] ?? 9.5;
    box_w    = _o[$ "box_w"]    ?? 340;
    box_h    = _o[$ "box_h"]    ?? 140;
    damage   = _o[$ "damage"]   ?? 3;
    level    = _o[$ "level"]    ?? 0;
    guide    = _o[$ "guide"]    ?? false;
    colour   = _o[$ "colour"]   ?? c_white;
    stresses = [
        { xi: 0.34, safe: "L", text: "Add A: shift to products. Stand on the left." },
        { xi: 0.66, safe: "R", text: "Add B: shift to reactants. Stand on the right." },
        { xi: 0.68, safe: "R", text: "Exothermic + heat: shift left. Stand on the right." },
        { xi: 0.32, safe: "L", text: "Remove B: shift right. Stand on the left." }
    ];
    stress_i  = 0;
    phase_t   = 0;
    phase_len = max(2.6, 3.2 - 0.1 * (_o[$ "level"] ?? 0));
    warn_len  = 0.85;
    div_from  = 0;
    div_to    = 0;
    div_t     = 1;
    divider_x = 0;
    safe      = "L";
    ready     = false;

    static stress = function() { return stresses[stress_i]; };

    static x_at = function(_xi) {
        var _b = global.box;
        return _b.x1 + (_b.x2 - _b.x1) * _xi;
    };

    static clear_eq = function() {
        with (obj_bullet) if (tag == "eq") instance_destroy();
    };

    static begin_attack = function() {
        divider_x = x_at(0.5);
        div_from  = divider_x;
        div_to    = x_at(stress().xi);
        div_t     = 0;
        safe      = stress().safe;
        ready     = true;
    };

    static step = function(_t, _dt) {
        if (!ready) begin_attack();
        phase_t += _dt;
        if (phase_t >= phase_len) {
            phase_t -= phase_len;
            stress_i = (stress_i + 1) mod array_length(stresses);
            div_from = divider_x;
            div_to   = x_at(stress().xi);
            div_t    = 0;
            safe     = stress().safe;
            clear_eq();
        }
        var _warn = phase_t < warn_len;
        label = stress().text;
        if (_warn) {
            divider_x = div_from;
            return;
        }
        div_t += _dt;
        divider_x = lerp(div_from, div_to, clamp(div_t / 0.35, 0, 1));
        var _n = 0;
        with (obj_bullet) if (tag == "eq") _n += 1;
        var _cap = 8 + level;
        if (_n >= _cap) return;
        if (random(1) > _dt * (3.2 + 0.4 * level)) return;
        var _b = global.box;
        var _danger = (safe == "L") ? "R" : "L";
        var _x;
        if (_danger == "L") _x = random_range(_b.x1 + 12, max(_b.x1 + 16, divider_x - 14));
        else                _x = random_range(min(_b.x2 - 16, divider_x + 14), _b.x2 - 12);
        if (_x < _b.x1 + 8 || _x > _b.x2 - 8) return;
        var _dir = random(360);
        var _spd = random_range(55, 95 + 12 * level);
        var _col = (_danger == "L") ? make_colour_rgb(90, 170, 255) : make_colour_rgb(255, 150, 70);
        var _attack = self;
        bullet_spawn(_x, random_range(_b.y1 + 12, _b.y2 - 12), {
            kind: "eq", tag: "eq", side: _danger, attack: _attack,
            vx: lengthdir_x(_spd, _dir), vy: lengthdir_y(_spd, _dir),
            radius: 5, damage: damage, colour: _col,
            glyph: (_danger == "L") ? "A" : "B"
        });
    };

    static draw_overlay = function() {
        if (!ready) return;
        var _b    = global.box;
        var _warn = phase_t < warn_len;
        var _show = _warn ? div_to : divider_x;
        var _danger_left = (stress().safe == "R");
        var _blink = _warn && ((floor(time * 10) mod 2) == 0);
        draw_set_colour(c_red);
        draw_set_alpha(_warn ? (_blink ? 0.05 : 0.16) : (guide ? 0.12 : 0.07));
        if (_danger_left) draw_rectangle(_b.x1, _b.y1, _show, _b.y2, false);
        else              draw_rectangle(_show, _b.y1, _b.x2, _b.y2, false);
        draw_set_alpha(_warn ? 0.45 : 0.9);
        draw_set_colour(c_white);
        draw_line_width(_show, _b.y1, _show, _b.y2, 2);
        draw_set_alpha(0.8);
        draw_text_c((_b.x1 + _show) * 0.5, _b.y1 + 14, "A", make_colour_rgb(140, 190, 255), 1);
        draw_text_c((_show + _b.x2) * 0.5, _b.y1 + 14, "B", make_colour_rgb(255, 180, 110), 1);
        draw_set_alpha(1);
    };
}

/// A bullet from a random edge of the box, flying straight at the soul.
function attack_shoot_at_soul(_spd, _dmg, _col) {
    var _soul = instance_find(obj_soul, 0);
    if (_soul == noone) return;
    var _b = global.box, _x, _y;
    switch (irandom(3)) {
        case 0:  _x = random_range(_b.x1, _b.x2); _y = _b.y1 + 3; break;
        case 1:  _x = random_range(_b.x1, _b.x2); _y = _b.y2 - 3; break;
        case 2:  _x = _b.x1 + 3; _y = random_range(_b.y1, _b.y2); break;
        default: _x = _b.x2 - 3; _y = random_range(_b.y1, _b.y2); break;
    }
    var _dir = point_direction(_x, _y, _soul.x, _soul.y);
    bullet_spawn(_x, _y, { kind: "physics", vx: lengthdir_x(_spd, _dir), vy: lengthdir_y(_spd, _dir),
                           radius: 4, damage: _dmg, colour: _col });
}

/// The part of the segment (_x0,_y0)-(_x1,_y1) inside the rectangle, as [x0, y0, x1, y1],
/// or undefined if it misses it (Liang-Barsky clipping).
function attack_clip_segment(_x0, _y0, _x1, _y1, _l, _t, _r, _btm) {
    var _dx = _x1 - _x0, _dy = _y1 - _y0;
    var _p  = [-_dx, _dx, -_dy, _dy];
    var _q  = [_x0 - _l, _r - _x0, _y0 - _t, _btm - _y0];
    var _t0 = 0, _t1 = 1;
    for (var _i = 0; _i < 4; _i++) {
        if (_p[_i] == 0) {
            if (_q[_i] < 0) return undefined;
        } else {
            var _u = _q[_i] / _p[_i];
            if (_p[_i] < 0) { if (_u > _t1) return undefined; if (_u > _t0) _t0 = _u; }
            else            { if (_u < _t0) return undefined; if (_u < _t1) _t1 = _u; }
        }
    }
    return [_x0 + _t0 * _dx, _y0 + _t0 * _dy, _x0 + _t1 * _dx, _y0 + _t1 * _dy];
}
