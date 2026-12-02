// =====================================================================
//  MATHPATH ENGINE - Plotted attacks and operations on functions
// ---------------------------------------------------------------------
//  Functions are plain formula strings in x (and t = seconds), e.g. "sin(2x)".
//  Combine them into new functions (the result is again a string):
//
//      f_add("sin(x)", "x^2/4")         sin(x) + x^2/4
//      f_sub(f, g)    f_mul(f, g)    f_div(f, g)    f_neg(f)
//      f_scale(f, 2)                    2*(f)         taller
//      f_stretch(f, 3)                  f(3x)         squeezed sideways
//      f_shift(f, 1)                    f(x - 1)      moved right
//      f_shift(f, "t")                  f(x - t)      moves right over time
//      f_comp("sin(x)", "x^2")          sin(x^2)      f(g(x))
//
//  Attacks drawn by plotting a function (see scr_fights for using them in a fight):
//      AttackPlotPen(f, options)    a pen draws the graph, then the line hurts
//      AttackGraphStream(f, ...)    bullets ride the graph (scr_attacks)
//      AttackCombo([attacks], ...)  several attacks at the same time
// =====================================================================

// ---------- operations on functions ----------

/// true if s can be used without brackets: a number, a name, or a call like sin(...)
function __f_atom(_s) {
    _s = string_trim(_s);
    var _n = string_length(_s);
    if (_n == 0) return false;
    var _num = true;
    for (var _i = 1; _i <= _n; _i++) {
        var _c = string_char_at(_s, _i);
        if (!(__expr_is_digit(_c) || _c == ".")) { _num = false; break; }
    }
    if (_num) return true;
    if (!__expr_is_alpha(string_char_at(_s, 1))) return false;
    var _k = 1;
    while (_k <= _n && (__expr_is_alpha(string_char_at(_s, _k)) || __expr_is_digit(string_char_at(_s, _k)))) _k += 1;
    if (_k > _n) return true;                       // a plain name
    if (string_char_at(_s, _k) != "(") return false;
    var _depth = 0;
    for (var _j = _k; _j <= _n; _j++) {             // call: its bracket must close at the very end
        var _d = string_char_at(_s, _j);
        if (_d == "(") _depth += 1;
        if (_d == ")") { _depth -= 1; if (_depth == 0) return (_j == _n); }
    }
    return false;
}

/// Brackets around s unless it is an atom.
function __f_wrap(_s) {
    _s = string_trim(string(_s));
    return __f_atom(_s) ? _s : "(" + _s + ")";
}

/// Replace every variable x in f with (g). Names like exp or max are left alone.
function __f_subst_x(_f, _g) {
    _f = string(_f);
    var _out = "", _n = string_length(_f), _i = 1;
    while (_i <= _n) {
        var _c = string_char_at(_f, _i);
        if (__expr_is_alpha(_c)) {
            var _st = _i;
            while (_i <= _n && (__expr_is_alpha(string_char_at(_f, _i)) || __expr_is_digit(string_char_at(_f, _i)))) _i += 1;
            var _name = string_copy(_f, _st, _i - _st);
            if (string_lower(_name) == "x") {
                // already alone in brackets, like sin(x): no extra brackets needed
                var _alone = (_st > 1 && string_char_at(_f, _st - 1) == "(" && _i <= _n && string_char_at(_f, _i) == ")");
                var _ins   = _alone ? string_trim(string(_g)) : __f_wrap(_g);
                // "2x" with x = 3 must become 2(3), not 23
                var _last  = string_char_at(_out, string_length(_out));
                var _first = string_char_at(_ins, 1);
                if (string_length(_out) > 0 && (__expr_is_digit(_last) || _last == ".")
                    && (__expr_is_digit(_first) || _first == ".")) _ins = "(" + _ins + ")";
                _out += _ins;
            } else {
                _out += _name;
            }
        } else {
            _out += _c;
            _i += 1;
        }
    }
    return _out;
}

/// f + g (+ h ...)
function f_add() {
    var _s = string(argument[0]);
    for (var _i = 1; _i < argument_count; _i++) _s += " + " + string(argument[_i]);
    return _s;
}

/// f - g
function f_sub(_f, _g) { return string(_f) + " - " + __f_wrap(_g); }

/// f * g (* h ...)
function f_mul() {
    var _s = __f_wrap(argument[0]);
    for (var _i = 1; _i < argument_count; _i++) _s += "*" + __f_wrap(argument[_i]);
    return _s;
}

/// f / g
function f_div(_f, _g) { return __f_wrap(_f) + "/" + __f_wrap(_g); }

/// -f (the graph flipped upside down)
function f_neg(_f) { return "-" + __f_wrap(_f); }

/// k * f (taller / flatter)
function f_scale(_f, _k) { return __f_wrap(_k) + "*" + __f_wrap(_f); }

/// f(k x) (squeezed sideways for k > 1)
function f_stretch(_f, _k) { return __f_subst_x(_f, __f_wrap(_k) + "*x"); }

/// f(x - dx): moved right by dx. dx may be a formula in t, e.g. "t" or "2*sin(t)".
function f_shift(_f, _dx) { return __f_subst_x(_f, "x - " + __f_wrap(_dx)); }

/// f(g(x)): composition, e.g. f_comp("sin(x)", "x^2") = sin(x^2)
function f_comp(_f, _g) { return __f_subst_x(_f, _g); }

// ---------- helpers ----------

function __seg_dist(_px, _py, _x1, _y1, _x2, _y2) {
    var _dx = _x2 - _x1, _dy = _y2 - _y1;
    var _l2 = _dx * _dx + _dy * _dy;
    var _k  = (_l2 <= 0) ? 0 : clamp(((_px - _x1) * _dx + (_py - _y1) * _dy) / _l2, 0, 1);
    return point_distance(_px, _py, _x1 + _k * _dx, _y1 + _k * _dy);
}

// ---------------------------------------------------------------------
//  PLOT PEN - a pen draws y = f(x) across the box. The fresh line blinks
//  (warning), then it becomes a glowing, dangerous line for `hold` seconds,
//  then it fades. A new pass starts every `every` seconds.
//  Options (all optional):
//      draw_time 1.1   seconds for the pen to cross the box
//      warn      0.5   seconds between drawing a piece of the line and danger
//      hold      0.9   seconds the line stays dangerous
//      every           seconds between passes (default: one pass after another)
//      dir       1     1 left->right, -1 right->left, 0 alternate
//      jitter    0     random up/down offset of each pass (0..1 of half the box)
//      width     3     half thickness of the dangerous line (px)
//      u_min, u_max    x range of the formula across the box (-2.6, 2.6)
//      delay     0.1   seconds before the first pass
//      colour, damage, guide, label, duration, box_w, box_h
//  t in the formula = seconds since the attack started (the pen draws what f is NOW).
// ---------------------------------------------------------------------
function AttackPlotPen(_src, _o) : Attack() constructor {
    expr      = new Expr(_src);
    label     = _o[$ "label"]     ?? ("y = " + _src);
    duration  = _o[$ "duration"]  ?? 7;
    box_w     = _o[$ "box_w"]     ?? 300;
    box_h     = _o[$ "box_h"]     ?? 130;
    u_min     = _o[$ "u_min"]     ?? -2.6;
    u_max     = _o[$ "u_max"]     ?? 2.6;
    draw_time = max(0.05, _o[$ "draw_time"] ?? 1.1);
    if (u_max <= u_min) u_max = u_min + 1;
    warn      = _o[$ "warn"]      ?? 0.5;
    hold      = _o[$ "hold"]      ?? 0.9;
    every     = _o[$ "every"]     ?? (draw_time + warn + hold + 0.25);
    dir       = _o[$ "dir"]       ?? 1;
    jitter    = _o[$ "jitter"]    ?? 0;
    width     = _o[$ "width"]     ?? 3;
    damage    = _o[$ "damage"]    ?? 3;
    colour    = _o[$ "colour"]    ?? make_colour_rgb(255, 130, 80);
    guide     = _o[$ "guide"]     ?? false;
    pass_timer = _o[$ "delay"]    ?? 0.1;
    pass_count = 0;
    passes    = [];
    cols      = 48;   // the curve is sampled at this many points across the box
    fade      = 0.3;

    // Fit the graph into the box (like AttackGraphStream)
    var _maxabs = 0;
    for (var _i = 0; _i <= 60; _i++) _maxabs = max(_maxabs, abs(expr.at(lerp(u_min, u_max, _i / 60), 0)));
    xs = box_w / (u_max - u_min);
    // leave room for the random jitter so the line stays inside the box
    ys = (box_h * 0.5 * max(0.3, 0.8 - jitter)) / max(_maxabs, 0.5);

    /// time at which column _c of pass _p was drawn
    static col_time = function(_p, _c) {
        var _ord = (_p.d > 0) ? _c : (cols - 1 - _c);
        return _p.t0 + draw_time * _ord / (cols - 1);
    };

    static step = function(_t, _dt) {
        // new pass (only if it can still become dangerous before the turn ends)
        pass_timer -= _dt;
        if (pass_timer <= 0) {
            pass_timer += every;
            if (_t < duration - draw_time - warn) {   // the whole line can still become dangerous
                var _d = dir;
                if (_d == 0) _d = ((pass_count mod 2) == 0) ? 1 : -1;
                var _off = random_range(-jitter, jitter) * box_h * 0.5;
                array_push(passes, { t0: _t, d: _d, off: _off, ys: array_create(cols, 0), done: 0 });
                pass_count += 1;
            }
        }
        // the pens move: sample the columns they reach
        for (var _i = array_length(passes) - 1; _i >= 0; _i--) {
            var _p = passes[_i];
            var _k = min(cols, floor((_t - _p.t0) / draw_time * (cols - 1)) + 1);
            while (_p.done < _k) {
                var _c = (_p.d > 0) ? _p.done : (cols - 1 - _p.done);
                _p.ys[_c] = -expr.at(lerp(u_min, u_max, _c / (cols - 1)), _t) * ys - _p.off;
                _p.done += 1;
            }
            if (_t > _p.t0 + draw_time + warn + hold + fade) array_delete(passes, _i, 1);
        }
        // the dangerous part of the line hits the SOUL
        if (!instance_exists(obj_soul)) return;
        var _s  = instance_find(obj_soul, 0);
        var _b  = global.box;
        var _cx = (_b.x1 + _b.x2) * 0.5, _cy = (_b.y1 + _b.y2) * 0.5;
        var _cw = (u_max - u_min) * xs / (cols - 1);   // px between columns
        var _x0 = _cx + u_min * xs;
        var _cs = floor((_s.x - _x0) / _cw);
        for (var _j = 0; _j < array_length(passes); _j++) {
            var _q = passes[_j];
            for (var _c2 = max(0, _cs - 1); _c2 <= min(cols - 2, _cs + 1); _c2++) {
                if (!is_live(_q, _c2, _t) || !is_live(_q, _c2 + 1, _t)) continue;
                var _ya = _cy + _q.ys[_c2], _yb = _cy + _q.ys[_c2 + 1];
                // same rule as draw_overlay: a piece that leaves the box is not drawn, so it can't hurt
                if (_ya < _b.y1 || _ya > _b.y2 || _yb < _b.y1 || _yb > _b.y2) continue;
                var _dist = __seg_dist(_s.x, _s.y, _x0 + _c2 * _cw, _ya, _x0 + (_c2 + 1) * _cw, _yb);
                if (_dist < width + _s.radius) { _s.hit(damage); return; }
            }
        }
    };

    static is_drawn = function(_p, _c) {
        var _ord = (_p.d > 0) ? _c : (cols - 1 - _c);
        return _ord < _p.done;
    };

    static is_live = function(_p, _c, _t) {
        if (!is_drawn(_p, _c)) return false;
        var _age = _t - col_time(_p, _c);
        return _age >= warn && _age < warn + hold;
    };

    static draw_overlay = function() {
        var _b  = global.box;
        var _cx = (_b.x1 + _b.x2) * 0.5, _cy = (_b.y1 + _b.y2) * 0.5;
        var _cw = (u_max - u_min) * xs / (cols - 1);
        var _x0 = _cx + u_min * xs;
        var _blink = (floor(time * 14) mod 2) == 0;

        for (var _i = 0; _i < array_length(passes); _i++) {
            var _p = passes[_i];
            // guide: the rest of the curve, faint, before the pen gets there
            if (guide && _p.done < cols) {
                draw_set_alpha(0.25);
                draw_set_colour(c_aqua);
                for (var _g = 0; _g < cols - 1; _g++) {
                    if (is_drawn(_p, _g) && is_drawn(_p, _g + 1)) continue;
                    var _ya = _cy - expr.at(lerp(u_min, u_max, _g / (cols - 1)), time) * ys - _p.off;
                    var _yb = _cy - expr.at(lerp(u_min, u_max, (_g + 1) / (cols - 1)), time) * ys - _p.off;
                    if (_ya > _b.y1 && _ya < _b.y2 && _yb > _b.y1 && _yb < _b.y2) draw_line(_x0 + _g * _cw, _ya, _x0 + (_g + 1) * _cw, _yb);
                }
            }
            // the drawn line: warning -> dangerous -> fading
            for (var _c = 0; _c < cols - 1; _c++) {
                if (!is_drawn(_p, _c) || !is_drawn(_p, _c + 1)) continue;
                var _xa = _x0 + _c * _cw, _xb = _xa + _cw;
                var _y1 = _cy + _p.ys[_c], _y2 = _cy + _p.ys[_c + 1];
                if (_y1 < _b.y1 || _y1 > _b.y2 || _y2 < _b.y1 || _y2 > _b.y2) continue;
                var _age = time - max(col_time(_p, _c), col_time(_p, _c + 1));
                if (_age < warn) {
                    draw_set_alpha(_blink ? 0.75 : 0.35);
                    draw_set_colour(colour);
                    draw_line(_xa, _y1, _xb, _y2);
                } else if (_age < warn + hold) {
                    draw_set_alpha(0.45);
                    draw_set_colour(colour);
                    draw_line_width(_xa, _y1, _xb, _y2, width * 2);
                    draw_set_alpha(1);
                    draw_set_colour(merge_colour(colour, c_white, 0.7));
                    draw_line_width(_xa, _y1, _xb, _y2, 2);
                } else {
                    var _a = 1 - (_age - warn - hold) / fade;
                    if (_a <= 0) continue;
                    draw_set_alpha(_a * 0.6);
                    draw_set_colour(colour);
                    draw_line_width(_xa, _y1, _xb, _y2, 2);
                }
            }
            // the pen itself, while it is drawing
            if (_p.done > 0 && _p.done < cols) {
                var _pc = (_p.d > 0) ? (_p.done - 1) : (cols - _p.done);
                var _px = _x0 + _pc * _cw, _py = _cy + _p.ys[_pc];
                if (_py > _b.y1 && _py < _b.y2) {
                    draw_set_alpha(1);
                    draw_set_colour(c_white);
                    draw_line_width(_px, _py, _px + 7 * _p.d, _py - 9, 3);
                    draw_set_colour(colour);
                    draw_circle(_px, _py, 2.5, false);
                }
            }
        }
        draw_set_alpha(1);
    };
}

// ---------------------------------------------------------------------
//  COMBO - several attacks at the same time, in one box.
//  The parts should be built for the same box size (scr_fights does that).
//  Options: label (default: the parts' labels joined), duration (default: the longest part).
// ---------------------------------------------------------------------
function AttackCombo(_parts, _o = {}) : Attack() constructor {
    parts    = _parts;
    duration = 0;
    box_w    = 0;
    box_h    = 0;
    guide    = _o[$ "guide"] ?? false;
    var _lab = "";
    for (var _i = 0; _i < array_length(parts); _i++) {
        var _a = parts[_i];
        duration = max(duration, _a.duration);
        box_w    = max(box_w, _a.box_w);
        box_h    = max(box_h, _a.box_h);
        if (_a.label != "") _lab += ((_lab == "") ? "" : "   &   ") + _a.label;
    }
    label    = _o[$ "label"]    ?? _lab;
    duration = _o[$ "duration"] ?? duration;

    static begin_attack = function() {
        for (var _i = 0; _i < array_length(parts); _i++) {
            var _a = parts[_i];
            _a.time = 0;
            if (guide) _a.guide = true;
            _a.begin_attack();
        }
    };

    static step = function(_t, _dt) {
        for (var _i = 0; _i < array_length(parts); _i++) {
            var _a = parts[_i];
            _a.time = _t;
            if (_t < _a.duration) _a.step(_t, _dt);
        }
    };

    static draw_overlay = function() {
        for (var _i = 0; _i < array_length(parts); _i++) parts[_i].draw_overlay();
    };
}
