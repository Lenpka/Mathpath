// =====================================================================
//  MATHPATH ENGINE - Attack patterns of the random math enemies
// ---------------------------------------------------------------------
//  One constructor, many patterns (pick one with _o.pattern):
//    "bell_rain"     statistics  bullets fall where X ~ N(mu, sigma^2) lands
//    "hist_columns"  statistics  histogram bars rise; one bin stays empty
//    "bits"          logic       rows of 0/1 fall, with a gap to slip through
//    "bits_side"     logic       columns of 0/1 sweep in from the sides
//    "rotate"        lin. alg.   rings of bullets turned by a rotation matrix
//    "vectors"       lin. alg.   vectors shot from the edges straight at you
//    "radial"        analysis    a source: bullets flow out along grad f
//    "spiral"        complex     arms of r*e^(i*w*t) spinning out of 0
//    "roots"         complex     rings of the n-th roots of unity, expanding
//    "series"        calculus    drops at 1 - (1/2)^k: they converge to an edge
//  Every pattern except "vectors" also fires a slow AIMED shot every ~1.7 s,
//  so there is no spot where the soul can just wait.
//  level (= enemy rage + turns / 2) makes everything faster and denser.
//  guide = true draws a hint of the pattern (after a correct answer).
// =====================================================================

function AttackMath(_o) : Attack() constructor {
    pattern  = _o.pattern;
    label    = _o[$ "label"]    ?? "";
    duration = _o[$ "duration"] ?? 7;
    box_w    = _o[$ "box_w"]    ?? 280;
    box_h    = _o[$ "box_h"]    ?? 130;
    damage   = _o[$ "damage"]   ?? 3;
    colour   = _o[$ "colour"]   ?? c_white;
    level    = _o[$ "level"]    ?? 0;
    guide    = _o[$ "guide"]    ?? false;
    n        = _o[$ "n"]        ?? 5;    // arms / roots / bins

    timer    = 0.3;
    count    = 0;
    spin     = choose(-1, 1);
    mu       = 0;                        // bell_rain: current mean (offset from the box centre)
    rot      = random(360);
    next_dir = choose(-1, 1);            // series / bits_side: side of the next wave
    next_off   = 0;                      // series: offset and ratio of the next wave
    next_ratio = 0.5;
    snipe_timer = 1.0;                   // aimed shots

    /// A bullet from a random edge of the box, flying straight at the soul.
    static shoot_at_soul = function(_spd) {
        var _b = global.box, _x, _y;
        var _soul = instance_find(obj_soul, 0);
        if (_soul == noone) return;
        switch (irandom(3)) {
            case 0:  _x = random_range(_b.x1, _b.x2); _y = _b.y1 + 3; break;
            case 1:  _x = random_range(_b.x1, _b.x2); _y = _b.y2 - 3; break;
            case 2:  _x = _b.x1 + 3; _y = random_range(_b.y1, _b.y2); break;
            default: _x = _b.x2 - 3; _y = random_range(_b.y1, _b.y2); break;
        }
        var _dir = point_direction(_x, _y, _soul.x, _soul.y);
        var _dmg = damage, _col = merge_colour(colour, c_red, 0.5);
        bullet_spawn(_x, _y, { kind: "physics", vx: lengthdir_x(_spd, _dir), vy: lengthdir_y(_spd, _dir),
                               radius: 4, damage: _dmg, colour: _col });
    };

    static step = function(_t, _dt) {
        var _b  = global.box;
        var _w  = _b.x2 - _b.x1;
        var _h  = _b.y2 - _b.y1;
        var _cx = (_b.x1 + _b.x2) * 0.5;
        var _i, _k, _x, _y, _gap, _slots, _spd, _s, _dir;
        timer -= _dt;

        if (pattern != "vectors") {
            snipe_timer -= _dt;
            if (snipe_timer <= 0) {
                snipe_timer += max(0.8, 1.7 - 0.15 * level);
                shoot_at_soul(100 + 12 * level);
            }
        }

        switch (pattern) {

            case "bell_rain":
                mu = sin(_t * 0.9) * _w * 0.38 + sin(_t * 2.3) * _w * 0.06; // wanders over the whole box
                while (timer <= 0) {
                    timer += max(0.05, 0.1 - 0.01 * level);
                    _x = _cx + mu + math_gauss() * _w * 0.15;
                    if (_x > _b.x1 + 4 && _x < _b.x2 - 4) {
                        bullet_spawn(_x, _b.y1 + 3, { kind: "physics", vy: 115 + 15 * level, radius: 3.5,
                                                      damage: damage, colour: colour });
                    }
                }
                break;

            case "hist_columns":
                if (timer <= 0) {
                    timer += max(0.7, 1.15 - 0.1 * level);
                    var _bw = _w / n;
                    _gap = irandom(n - 1);
                    var _gap2 = (level < 2) ? (_gap + choose(-1, 1) + n) mod n : -1;
                    for (_i = 0; _i < n; _i++) {
                        if (_i == _gap || _i == _gap2) continue;
                        var _hgt = irandom_range(2, 4);
                        for (_k = 0; _k < _hgt; _k++) {
                            bullet_spawn(_b.x1 + (_i + 0.5) * _bw, _b.y2 + 4 + _k * 9,
                                         { kind: "physics", vy: -(80 + 10 * level), radius: 4, damage: damage, colour: colour });
                        }
                    }
                }
                break;

            case "bits":
                if (timer <= 0) {
                    timer += max(0.55, 0.95 - 0.08 * level);
                    _slots = floor((_w - 10) / 22);
                    var _gw = (level >= 3) ? 1 : 2;
                    _gap = irandom(_slots - _gw);
                    for (_i = 0; _i < _slots; _i++) {
                        if (_i >= _gap && _i < _gap + _gw) continue;
                        bullet_spawn(_b.x1 + 16 + _i * 22, _b.y1 + 4, { kind: "physics", vy: 65 + 10 * level, radius: 5,
                                     damage: damage, colour: colour, glyph: choose("0", "1") });
                    }
                }
                break;

            case "bits_side":
                if (timer <= 0) {
                    timer += max(0.6, 1.0 - 0.08 * level);
                    _slots = floor((_h - 10) / 20);
                    _gap = irandom(_slots - 2);
                    _dir = next_dir;
                    next_dir = -next_dir;
                    for (_i = 0; _i < _slots; _i++) {
                        if (_i == _gap || _i == _gap + 1) continue;
                        bullet_spawn((_dir == 1) ? _b.x1 + 4 : _b.x2 - 4, _b.y1 + 14 + _i * 20,
                                     { kind: "physics", vx: _dir * (85 + 10 * level), radius: 5,
                                       damage: damage, colour: colour, glyph: choose("0", "1") });
                    }
                }
                break;

            case "rotate":
                if (timer <= 0) {
                    timer += max(1.0, 1.6 - 0.12 * level);
                    var _r     = random_range(55, 0.5 * point_distance(0, 0, _w, _h) + 10);
                    var _count = max(n + 2 + level, round(2 * pi * _r / 30)); // ~30 px between bullets
                    var _ph    = random(360);
                    for (_i = 0; _i < _count; _i++) {
                        bullet_spawn(0, 0, { kind: "polar", r: _r, vr: -(14 + 2 * level), a: _ph + _i * 360 / _count,
                                             va: spin * (50 + 10 * level), radius: 4, damage: damage, colour: colour,
                                             max_life: duration });
                    }
                    spin = -spin;
                }
                break;

            case "vectors":
                if (timer <= 0) {
                    timer += max(0.28, 0.5 - 0.05 * level);
                    shoot_at_soul(140 + 15 * level);
                }
                break;

            case "radial":
                if (timer <= 0) {
                    timer += max(0.45, 0.75 - 0.06 * level);
                    var _cnt = n + 3 + level;
                    for (_i = 0; _i < _cnt; _i++) {
                        bullet_spawn(0, 0, { kind: "polar", r: 4, vr: 55 + 8 * level, a: rot + _i * 360 / _cnt, va: 0,
                                             radius: 4, damage: damage, colour: colour });
                    }
                    rot = random(360);
                }
                break;

            case "spiral":
                rot += spin * (70 + 10 * level) * _dt;
                while (timer <= 0) {
                    timer += 0.11;
                    if ((count mod 7) < 4) { // bursts with gaps between them
                        for (_k = 0; _k < n; _k++) {
                            bullet_spawn(0, 0, { kind: "polar", r: 5, vr: 48 + 6 * level, a: rot + _k * 360 / n,
                                                 va: spin * 25, radius: 3.5, damage: damage, colour: colour });
                        }
                    }
                    count += 1;
                }
                break;

            case "roots":
                if (timer <= 0) {
                    timer += max(0.55, 0.9 - 0.08 * level);
                    for (_k = 0; _k < n; _k++) {
                        bullet_spawn(0, 0, { kind: "polar", r: 5, vr: 62 + 8 * level, a: rot + _k * 360 / n,
                                             va: spin * 18, radius: 4, damage: damage, colour: colour });
                    }
                    rot = random(360);
                }
                break;

            case "series":
                if (timer <= 0) {
                    timer += max(0.75, 1.15 - 0.1 * level);
                    _dir = next_dir;
                    next_dir = -next_dir;
                    var _x0 = ((_dir == 1) ? _b.x1 + 8 : _b.x2 - 8) + _dir * next_off * _w;
                    var _rr = next_ratio;
                    for (_k = 0; _k < 7; _k++) {
                        _s = 1 - power(_rr, _k);              // partial sums of r^k: 0, 1-r, 1-r^2, ...
                        bullet_spawn(_x0 + _dir * (_w - 16) * (1 - next_off) * _s, _b.y1 + 3,
                                     { kind: "physics", vy: 95 + 10 * level, radius: 4, damage: damage, colour: colour });
                    }
                    next_off   = random_range(0, 0.25);
                    next_ratio = random_range(0.4, 0.65);
                }
                break;
        }
    };

    static draw_overlay = function() {
        if (!guide) return;
        var _b  = global.box;
        var _cx = (_b.x1 + _b.x2) * 0.5;
        var _cy = (_b.y1 + _b.y2) * 0.5;
        var _i, _px = 0, _py = 0;
        draw_set_alpha(0.3);
        draw_set_colour(c_aqua);
        switch (pattern) {
            case "bell_rain": // the density curve of the current normal distribution
                var _w = _b.x2 - _b.x1, _sd = _w * 0.15;
                for (_i = 0; _i <= 60; _i++) {
                    var _xx = _b.x1 + (_b.x2 - _b.x1) * _i / 60;
                    var _yy = _b.y2 - 4 - (_b.y2 - _b.y1) * 0.7 * exp(-sqr(_xx - (_cx + mu)) / (2 * _sd * _sd));
                    if (_i > 0) draw_line_width(_px, _py, _xx, _yy, 2);
                    _px = _xx;
                    _py = _yy;
                }
                break;
            case "spiral":
            case "roots":
            case "radial": // the directions the bullets will travel
                var _m = (pattern == "radial") ? n + 3 + level : n;
                for (_i = 0; _i < _m; _i++) {
                    var _ang = rot + _i * 360 / _m;
                    draw_line_width(_cx, _cy, _cx + lengthdir_x(200, _ang), _cy + lengthdir_y(200, _ang), 1);
                }
                break;
            case "series": // the partial sums of the next wave
                var _gw = _b.x2 - _b.x1;
                var _x0 = ((next_dir == 1) ? _b.x1 + 8 : _b.x2 - 8) + next_dir * next_off * _gw;
                for (_i = 0; _i < 7; _i++) {
                    var _lx = _x0 + next_dir * (_gw - 16) * (1 - next_off) * (1 - power(next_ratio, _i));
                    draw_line(_lx, _b.y1, _lx, _b.y2);
                }
                break;
        }
        draw_set_alpha(1);
    };
}

/// Standard normal random number (Box-Muller).
function math_gauss() {
    var _u1 = random_range(0.0001, 1);
    var _u2 = random(1);
    return sqrt(-2 * ln(_u1)) * cos(2 * pi * _u2);
}
