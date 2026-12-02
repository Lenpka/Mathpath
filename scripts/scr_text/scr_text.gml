// =====================================================================
//  MATHPATH ENGINE - Text and formulas (LaTeX-style typesetting)
// ---------------------------------------------------------------------
//  All text in battles, menus and books is drawn by text_draw() with a
//  sharp 5x7 pixel font (spr_font_ui, real lowercase) and small 3x5
//  glyphs (spr_font_sup) for exponents, indices and fractions.
//
//  PLAIN STRINGS are typeset automatically:
//      "3x^2 - 2x*y"        ->  3x with a raised 2, minus 2x dot y (* between two things = centred dot)
//      "e^(-x^2/2)"         ->  the whole -x^2/2 raised (the brackets are dropped)
//      "sqrt(a^2 + b^2)"    ->  a root sign with a bar over a^2 + b^2
//      "->  =>  <=>  <=  >=  !="  ->  arrows, <=, >=, not-equal signs
//  BETWEEN $ SIGNS you write LaTeX (a subset):
//      "$f(x,y) = 3x^{3} \cdot 4y^{2}$"     ^{..} _{..}  (or ^2, _0 for one character)
//      \frac{a}{b}  \sqrt{x}  \text{words}  \begin{bmatrix} 1 & 2 \\ 3 & 4 \end{bmatrix} (or pmatrix)
//      \pi \theta \lambda \alpha \beta \gamma \delta \epsilon \mu \rho \sigma \tau \phi \omega
//      \Sigma \Delta \Omega  \int \partial \nabla \infty \prime
//      \sim \le \ge \ne \approx \to \Rightarrow \Leftrightarrow \pm \cdot \times \circ \in
//      \forall \exists \neg \wedge \vee (\land \lor \leq \geq \neq \implies \iff ...)
//      \sin \cos \tan \ln \log \exp \lim \det \max \min ... (upright names)
//      spaces: \, \; \quad \qquad     \left( \right) are accepted (sizes ignored)
//  Inside $...$ spaces are ignored and spacing around = + - etc. is automatic,
//  like in LaTeX. The \commands also work outside $...$.
//
//  text_draw(x, y, string, colour, px, wrap_width, halign, line_height)
//      px: size of one font pixel in drawing units. Use room_text_px() in rooms
//      (battle) and ui_px() in Draw GUI; both keep the pixels sharp.
//  text_width(string, px) / text_height(string, px, wrap_width, line_height)
// =====================================================================

#macro TX_BIG_BASE 7   // spr_font_ui: rows above the baseline
#macro TX_SML_BASE 5   // spr_font_sup: rows above the baseline
#macro TX_AXIS     -4  // height of the fraction bar / centre of + and = (font pixels, up is negative)

/// Font pixel size for text drawn in a room (battle, test menu): about 3 screen pixels, always whole.
function room_text_px(_scale = 1) {
    var _s = display_port_scale();
    return max(1, round(_s * 1.5 * _scale)) / _s;
}

/// Font pixel size for Draw GUI text (480 x 320 grid): about 2 screen pixels, always whole.
function ui_px(_scale = 1) {
    var _g = display_gui_scale();
    return max(1, round(_g * 2 / 3 * _scale)) / _g;
}

/// Draw text / formulas. y is the top of the first line. Respects draw_set_valign (middle / bottom)
/// and the current draw alpha. _maxw = 0: no wrapping. _lineh = 0: normal line spacing.
function text_draw(_x, _y, _s, _col = undefined, _px = 1, _maxw = 0, _halign = fa_left, _lineh = 0) {
    if (is_undefined(_col)) _col = draw_get_colour();
    var _L = __tx_layout(string(_s), (_maxw > 0) ? _maxw / _px : 0, (_lineh > 0) ? _lineh / _px : 11);
    var _T = global.text_tab;
    var _a = draw_get_alpha();
    var _va = draw_get_valign();
    if (_va == fa_middle)      _y -= _L.h * _px / 2;
    else if (_va == fa_bottom) _y -= _L.h * _px;
    for (var _l = 0; _l < array_length(_L.lines); _l++) {
        var _ln = _L.lines[_l];
        var _lx = _x;
        if (_halign == fa_center)     _lx -= _ln.w * _px / 2;
        else if (_halign == fa_right) _lx -= _ln.w * _px;
        var _by = _y + _ln.base * _px;
        var _ops = _ln.ops;
        for (var _i = 0; _i < array_length(_ops); _i++) {
            var _o = _ops[_i];
            if (_o[0] == 0) {
                draw_sprite_ext((_o[1] == 0) ? spr_font_ui : spr_font_sup, _o[2],
                                _lx + _o[3] * _px, _by + _o[4] * _px, _px, _px, 0, _col, _a);
            } else {
                draw_sprite_part_ext(spr_font_ui, _T.solid, 0, 0, 1, 1,
                                     _lx + _o[1] * _px, _by + _o[2] * _px, _o[3] * _px, _o[4] * _px, _col, _a);
            }
        }
    }
}

/// Width of the widest line (no wrapping), in drawing units.
function text_width(_s, _px = 1) {
    return __tx_layout(string(_s), 0, 11).w * _px;
}

/// Height of the text block, in drawing units.
function text_height(_s, _px = 1, _maxw = 0, _lineh = 0) {
    return __tx_layout(string(_s), (_maxw > 0) ? _maxw / _px : 0, (_lineh > 0) ? _lineh / _px : 11).h * _px;
}

// ---------------------------------------------------------------------
//  Layout (cached): paragraphs -> words -> lines of boxes
// ---------------------------------------------------------------------

function __tx_layout(_s, _maxw, _lineh) {
    if (!variable_global_exists("text_tab")) global.text_tab = font_data();
    if (!variable_global_exists("text_cache") || global.text_cache_n > 400) {
        global.text_cache   = {};
        global.text_cache_n = 0;
    }
    var _key = _s + chr(1) + string(_maxw) + chr(1) + string(_lineh);
    var _hit = global.text_cache[$ _key];
    if (!is_undefined(_hit)) return _hit;

    // the parser works on bytes: replace any non-ASCII character by "?" first
    if (string_byte_length(_s) != string_length(_s)) {
        var _a = "";
        for (var _k = 1; _k <= string_length(_s); _k++) {
            var _ch = string_char_at(_s, _k);
            _a += (ord(_ch) > 126) ? "?" : _ch;
        }
        _s = _a;
    }
    var _lines = [];
    var _paras = string_split(_s, "\n");
    for (var _p = 0; _p < array_length(_paras); _p++) {
        var _tok   = __tx_words(_paras[_p]);
        var _words = _tok[0], _gaps = _tok[1];
        var _cur   = __tx_box();
        var _first = true;  // nothing on this line yet
        for (var _w = 0; _w < array_length(_words); _w++) {
            var _src = _words[_w];
            if (_src == "*" && _w > 0) _src = "\\cdot"; // a lone * between words is a product ("* text" stays a star)
            var _wb  = __tx_parse(_src, false, 0);
            var _gap = _gaps[_w] * 3;
            if (!_first && _maxw > 0 && _cur.w + _gap + _wb.w - 1 > _maxw) {
                array_push(_lines, _cur);
                _cur = __tx_box();
                _first = true;
            }
            if (!_first || _w == 0) _cur.w += _gap; // keep indents, drop the gap at a wrap
            __tx_put(_cur, _wb, _cur.w, 0);
            _cur.w += _wb.w;
            _first = false;
        }
        array_push(_lines, _cur);
    }

    // baselines: lines are at least _lineh apart, more if a fraction or matrix needs room
    var _y = 0, _maxlw = 0;
    for (var _l = 0; _l < array_length(_lines); _l++) {
        var _ln  = _lines[_l];
        var _asc = max(TX_BIG_BASE, _ln.asc);
        if (_l == 0) _y = _asc;
        else         _y += max(_lineh, _lines[_l - 1].desc_used + _asc + 2);
        _ln.base = _y;
        _ln.desc_used = max(2, _ln.desc);
        _maxlw = max(_maxlw, _ln.w);
    }
    var _h = (array_length(_lines) > 0) ? _y + _lines[array_length(_lines) - 1].desc_used : 0;
    var _res = { lines: _lines, w: _maxlw, h: _h };
    global.text_cache[$ _key] = _res;
    global.text_cache_n += 1;
    return _res;
}

/// Split a paragraph into words at spaces, but never inside $...$, {...}, ^(...) or sqrt(...).
/// Returns [words, gaps] where gaps[i] = number of spaces before word i.
function __tx_words(_s) {
    var _words = [], _gaps = [];
    var _n = string_byte_length(_s);
    var _start = 1, _sp = 0, _math = false, _brace = 0, _prot = 0;
    var _i = 1;
    while (_i <= _n) {
        var _c = string_byte_at(_s, _i);
        var _prev = (_i > 1) ? string_byte_at(_s, _i - 1) : 0;
        if (_c == 32 && !_math && _brace == 0 && _prot == 0) {
            if (_i > _start) {
                array_push(_words, string_copy(_s, _start, _i - _start));
                array_push(_gaps, _sp);
                _sp = 0;
            }
            _sp += 1;
            _start = _i + 1;
        } else if (_c == 36 && _prev != 92) {            // $
            _math = !_math;
        } else if (_c == 123 && _prev != 92) {           // {
            _brace += 1;
        } else if (_c == 125 && _prev != 92) {           // }
            _brace = max(0, _brace - 1);
        } else if (_c == 40 && !_math) {                 // (
            if (_prot > 0) _prot += 1;
            else if (_prev == 94 || (_i > 4 && string_copy(_s, _i - 4, 4) == "sqrt")) _prot = 1;
        } else if (_c == 41 && _prot > 0) {              // )
            _prot -= 1;
        }
        _i += 1;
    }
    if (_n >= _start) {
        array_push(_words, string_copy(_s, _start, _n - _start + 1));
        array_push(_gaps, _sp);
    }
    return [_words, _gaps];
}

// ---------------------------------------------------------------------
//  Boxes: { ops, w, asc, desc } in font pixels, y relative to the baseline
//  ops: [0, font, frame, x, y_top]   a glyph (font 0 = big, 1 = small)
//       [1, x, y, w, h]              a filled rectangle (bars, root signs, brackets)
// ---------------------------------------------------------------------

function __tx_box() {
    return { ops: [], w: 0, asc: 0, desc: 0, base: 0, desc_used: 0 };
}

/// Copy box _c into _b at (_dx, baseline shift _dy). Does not move _b.w.
function __tx_put(_b, _c, _dx, _dy) {
    var _ops = _c.ops;
    var _n = array_length(_ops);
    for (var _i = 0; _i < _n; _i++) {
        var _o = _ops[_i];
        if (_o[0] == 0) array_push(_b.ops, [0, _o[1], _o[2], _o[3] + _dx, _o[4] + _dy]);
        else            array_push(_b.ops, [1, _o[1] + _dx, _o[2] + _dy, _o[3], _o[4]]);
    }
    if (_n > 0) {
        _b.asc  = max(_b.asc, _c.asc - _dy);
        _b.desc = max(_b.desc, _c.desc + _dy);
    }
}

/// Append one glyph (frame of the font tables) at the end of _b.
function __tx_glyph(_b, _font, _frame) {
    var _T = global.text_tab;
    if (_font == 1 && _frame > 0 && _T.sml_w[_frame] == 0) _font = 0; // no small version: use the big glyph
    var _w, _off, _top, _bot, _base;
    if (_font == 0) {
        _w = _T.big_w[_frame]; _off = _T.big_off[_frame]; _top = _T.big_top[_frame]; _bot = _T.big_bot[_frame]; _base = TX_BIG_BASE;
    } else {
        _w = _T.sml_w[_frame]; _off = _T.sml_off[_frame]; _top = _T.sml_top[_frame]; _bot = _T.sml_bot[_frame]; _base = TX_SML_BASE;
    }
    if (_frame == 0 || _bot == 0) { _b.w += _w; return; } // space (or a glyph with no pixels)
    array_push(_b.ops, [0, _font, _frame, _b.w - _off, -_base]);
    _b.asc  = max(_b.asc, _base - _top);
    _b.desc = max(_b.desc, _bot - _base);
    _b.w   += _w + 1;
}

function __tx_rect(_b, _x, _y, _w, _h) {
    array_push(_b.ops, [1, _x, _y, _w, _h]);
    _b.asc  = max(_b.asc, -_y);
    _b.desc = max(_b.desc, _y + _h);
}

/// Append the characters of a plain string (for \sin, unknown commands, ...).
function __tx_chars(_b, _font, _s) {
    for (var _i = 1; _i <= string_byte_length(_s); _i++) {
        var _c = string_byte_at(_s, _i);
        if (_c >= 32 && _c <= 126) __tx_glyph(_b, _font, _c - 32);
    }
}

/// Index just after the group that starts at _i with _open (returns the index of the matching _close).
function __tx_match(_s, _i, _open, _close) {
    var _n = string_byte_length(_s);
    var _d = 0;
    for (var _j = _i; _j <= _n; _j++) {
        var _c = string_byte_at(_s, _j);
        if (_c == 92) { _j += 1; continue; } // skip escaped characters
        if (_c == _open) _d += 1;
        else if (_c == _close) { _d -= 1; if (_d == 0) return _j; }
    }
    return _n + 1;
}

/// Read one argument at _i: {group}, \command or a single character. Returns [text, next index].
function __tx_arg(_s, _i) {
    var _n = string_byte_length(_s);
    while (_i <= _n && string_byte_at(_s, _i) == 32) _i += 1;
    if (_i > _n) return ["", _i];
    var _c = string_byte_at(_s, _i);
    if (_c == 123) {
        var _e = __tx_match(_s, _i, 123, 125);
        return [string_copy(_s, _i + 1, _e - _i - 1), _e + 1];
    }
    if (_c == 92) {
        var _j = _i + 1;
        while (_j <= _n && __tx_is_letter(string_byte_at(_s, _j))) _j += 1;
        if (_j == _i + 1) _j += 1;
        return [string_copy(_s, _i, _j - _i), _j];
    }
    return [string_copy(_s, _i, 1), _i + 1];
}

function __tx_is_letter(_c) { return (_c >= 65 && _c <= 90) || (_c >= 97 && _c <= 122); }
function __tx_is_digit(_c)  { return _c >= 48 && _c <= 57; }

// ---------------------------------------------------------------------
//  The parser. _math: inside $...$ (spaces ignored, automatic spacing).
//  _lv: 0 = normal size, 1+ = exponent / index / fraction size.
// ---------------------------------------------------------------------

function __tx_parse(_s, _math, _lv) {
    var _b    = __tx_box();
    var _font = (_lv > 0) ? 1 : 0;
    var _n    = string_byte_length(_s);
    var _i    = 1;
    var _last = 0; // math spacing: 0 = start / after an operator or "(", 1 = after a value
    var _T    = global.text_tab;
    while (_i <= _n) {
        var _c  = string_byte_at(_s, _i);
        var _c2 = (_i < _n) ? string_byte_at(_s, _i + 1) : 0;
        var _c3 = (_i + 1 < _n) ? string_byte_at(_s, _i + 2) : 0;

        // ----- non-ASCII (already replaced in __tx_layout, this is a safety net) -----
        if (_c >= 128) { _i += 1; continue; }
        // ----- spaces -----
        if (_c == 32) {
            if (!_math) __tx_glyph(_b, _font, 0);
            _i += 1; continue;
        }
        // ----- $...$ : LaTeX math -----
        if (_c == 36) {
            if (_math) { _i += 1; continue; }
            var _e = string_pos_ext("$", _s, _i + 1);
            if (_e == 0) _e = _n + 1;
            __tx_add(_b, __tx_parse(string_copy(_s, _i + 1, _e - _i - 1), true, _lv), 0);
            _i = _e + 1; _last = 1; continue;
        }
        // ----- exponents and indices -----
        if (_c == 94 || (_c == 95 && _math)) {
            var _sup = undefined, _sub = undefined;
            var _r = __tx_script_arg(_s, _i + 1, _math);
            if (is_undefined(_r[0])) { __tx_glyph(_b, _font, _c - 32); _i += 1; continue; } // a lone ^
            if (_c == 94) _sup = _r[0]; else _sub = _r[0];
            _i = _r[1];
            if (_math && _i <= _n) { // x_0^2 or x^2_0: both on the same spot
                var _o = string_byte_at(_s, _i);
                if ((_o == 95 && is_undefined(_sub)) || (_o == 94 && is_undefined(_sup))) {
                    var _r2 = __tx_script_arg(_s, _i + 1, _math);
                    if (!is_undefined(_r2[0])) {
                        if (_o == 95) _sub = _r2[0]; else _sup = _r2[0];
                        _i = _r2[1];
                    }
                }
            }
            var _x0 = _b.w, _adv = 0;
            if (!is_undefined(_sup)) {
                var _sb = __tx_parse(_sup, _math, _lv + 1);
                __tx_put(_b, _sb, _x0, (_lv == 0) ? -4 : -3);
                _adv = _sb.w;
            }
            if (!is_undefined(_sub)) {
                var _bb = __tx_parse(_sub, _math, _lv + 1);
                __tx_put(_b, _bb, _x0, (_lv == 0) ? 2 : 1);
                _adv = max(_adv, _bb.w);
            }
            _b.w += _adv;
            _last = 1; continue;
        }
        // ----- {group} -----
        if (_c == 123) {
            var _ge = __tx_match(_s, _i, 123, 125);
            __tx_add(_b, __tx_parse(string_copy(_s, _i + 1, _ge - _i - 1), _math, _lv), 0);
            _i = _ge + 1; _last = 1; continue;
        }
        if (_c == 125) { _i += 1; continue; }
        // ----- \commands -----
        if (_c == 92) {
            _i = __tx_command(_b, _s, _i, _math, _lv);
            _last = global.__tx_last;
            continue;
        }
        // ----- arrows and relations typed as ASCII: -> => <=> <= >= != -----
        if (_c == 60 && _c2 == 61 && _c3 == 62) { __tx_op(_b, _T.sym.Leftrightarrow, 2, _lv, _font, _last); _i += 3; _last = 0; continue; }
        if (_c == 45 && _c2 == 62) { __tx_op(_b, _T.sym.to,         2, _lv, _font, _last); _i += 2; _last = 0; continue; }
        if (_c == 61 && _c2 == 62) { __tx_op(_b, _T.sym.Rightarrow, 2, _lv, _font, _last); _i += 2; _last = 0; continue; }
        if (_c == 60 && _c2 == 61) { __tx_op(_b, _T.sym.le,         2, _lv, _font, _last); _i += 2; _last = 0; continue; }
        if (_c == 62 && _c2 == 61) { __tx_op(_b, _T.sym.ge,         2, _lv, _font, _last); _i += 2; _last = 0; continue; }
        if (_c == 33 && _c2 == 61) { __tx_op(_b, _T.sym.ne,         2, _lv, _font, _last); _i += 2; _last = 0; continue; }
        // ----- sqrt(...) in plain text -----
        if (!_math && _c == 115 && string_copy(_s, _i, 5) == "sqrt(") {
            var _se = __tx_match(_s, _i + 4, 40, 41);
            __tx_add(_b, __tx_sqrt(__tx_parse(string_copy(_s, _i + 5, _se - _i - 5), false, _lv), _lv), 0);
            _i = _se + 1; _last = 1; continue;
        }
        // ----- * : a centred dot between two things -----
        if (_c == 42) {
            if (_math || (_i > 1 && _i < _n)) {
                __tx_op(_b, _T.sym.cdot, _math ? 1 : 3, _lv, _font, 1);
                _i += 1; _last = 0; continue;
            }
            __tx_glyph(_b, _font, _c - 32);
            _i += 1; continue;
        }
        // ----- math spacing around + - = < > , -----
        if (_math) {
            if (_c == 43 || _c == 45) { __tx_op(_b, _c - 32, 1, _lv, _font, _last); _i += 1; _last = 0; continue; }
            if (_c == 61 || _c == 60 || _c == 62) { __tx_op(_b, _c - 32, 2, _lv, _font, 1); _i += 1; _last = 0; continue; }
            if (_c == 44 || _c == 59) { __tx_glyph(_b, _font, _c - 32); _b.w += (_lv == 0) ? 2 : 1; _i += 1; _last = 0; continue; }
            if (_c == 40 || _c == 91) { __tx_glyph(_b, _font, _c - 32); _i += 1; _last = 0; continue; }
        }
        // ----- any other character -----
        if (_c >= 32 && _c <= 126) __tx_glyph(_b, _font, _c - 32);
        _i += 1; _last = 1;
    }
    return _b;
}

/// Append box _c at the end of _b with baseline shift _dy.
function __tx_add(_b, _c, _dy) {
    __tx_put(_b, _c, _b.w, _dy);
    _b.w += _c.w;
}

/// An operator glyph with space around it. _kind: 1 = + - (no space when it is a sign, like -3),
/// 2 = relation (= < -> ...), 3 = the dot for * in plain text.
function __tx_op(_b, _frame, _kind, _lv, _font, _last) {
    var _pad = 0;
    if (_kind == 1)      _pad = (_last == 0 || _lv > 0) ? 0 : 1;
    else if (_kind == 2) _pad = (_lv == 0) ? 2 : 1;
    else                 _pad = (_lv == 0) ? 1 : 0;
    _b.w += _pad;
    __tx_glyph(_b, _font, _frame);
    _b.w += _pad;
}

/// What follows ^ (or _): returns [source text or undefined, next index].
/// LaTeX: {group}, \command or one character. Plain text also takes (group) without the brackets,
/// a number like -12 or 2.5, or one letter.
function __tx_script_arg(_s, _i, _math) {
    var _n = string_byte_length(_s);
    if (_i > _n) return [undefined, _i];
    var _c = string_byte_at(_s, _i);
    if (_math || _c == 123 || _c == 92) return __tx_arg(_s, _i);
    if (_c == 40) {
        var _e = __tx_match(_s, _i, 40, 41);
        return [string_copy(_s, _i + 1, _e - _i - 1), _e + 1];
    }
    if (_c == 45 || __tx_is_digit(_c)) {
        var _j = _i + 1;
        while (_j <= _n && (__tx_is_digit(string_byte_at(_s, _j)) || (string_byte_at(_s, _j) == 46 && _j < _n && __tx_is_digit(string_byte_at(_s, _j + 1))))) _j += 1;
        if (_c == 45 && _j == _i + 1) { // "-x": a sign and one letter
            if (_j <= _n && __tx_is_letter(string_byte_at(_s, _j))) _j += 1;
            else return [undefined, _i];
        }
        return [string_copy(_s, _i, _j - _i), _j];
    }
    if (__tx_is_letter(_c)) return [string_copy(_s, _i, 1), _i + 1];
    return [undefined, _i];
}

/// A \command at _i. Draws into _b and returns the next index. Sets global.__tx_last (spacing state).
function __tx_command(_b, _s, _i, _math, _lv) {
    var _T = global.text_tab;
    var _font = (_lv > 0) ? 1 : 0;
    var _n = string_byte_length(_s);
    var _j = _i + 1;
    while (_j <= _n && __tx_is_letter(string_byte_at(_s, _j))) _j += 1;
    global.__tx_last = 1;
    if (_j == _i + 1) { // \, \; \  \{ \} \| \$ \\
        var _c = (_j <= _n) ? string_byte_at(_s, _j) : 0;
        switch (_c) {
            case 44:  _b.w += 1; break;   // \,
            case 59:  _b.w += 2; break;   // \;
            case 58:  _b.w += 2; break;   // \:
            case 32:  _b.w += 3; break;   // "\ "
            case 33:  break;              // \!
            case 92:  break;              // \\ (line breaks: use \n)
            default:  if (_c >= 32 && _c <= 126) __tx_glyph(_b, _font, _c - 32);
        }
        return _j + 1;
    }
    var _name = string_copy(_s, _i + 1, _j - _i - 1);
    var _r, _r2;
    switch (_name) {
        case "frac": case "dfrac": case "tfrac":
            _r  = __tx_arg(_s, _j);
            _r2 = __tx_arg(_s, _r[1]);
            __tx_add(_b, __tx_frac(_r[0], _r2[0], _math, _lv), 0);
            global.__tx_last = 1; // (the parts inside may have changed it)
            return _r2[1];
        case "sqrt":
            _r = __tx_arg(_s, _j);
            __tx_add(_b, __tx_sqrt(__tx_parse(_r[0], _math, _lv), _lv), 0);
            global.__tx_last = 1;
            return _r[1];
        case "text": case "mathrm": case "textrm": case "mathbf": case "textbf": case "operatorname": case "mathit":
            _r = __tx_arg(_s, _j);
            __tx_add(_b, __tx_parse(_r[0], false, _lv), 0);
            global.__tx_last = 1;
            return _r[1];
        case "begin":
            var _nx = __tx_matrix(_b, _s, _j, _lv);
            global.__tx_last = 1;
            return _nx;
        case "left": case "right": case "big": case "Big": case "bigl": case "bigr": case "Bigl": case "Bigr":
            if (_j <= _n && string_byte_at(_s, _j) == 46) _j += 1; // \left. = no bracket
            return _j;
        case "quad":  _b.w += 6;  return _j;
        case "qquad": _b.w += 12; return _j;
        case "dots": case "ldots": case "cdots": __tx_chars(_b, _font, "..."); return _j;
        case "sin": case "cos": case "tan": case "sec": case "csc": case "cot": case "ln": case "log": case "exp":
        case "lim": case "det": case "max": case "min": case "arcsin": case "arccos": case "arctan":
        case "sinh": case "cosh": case "tanh": case "gcd": case "mod": case "dim": case "ker":
            if (_math && _b.w > 0) _b.w += 1;  // thin spaces around sin, cos, ... like LaTeX
            __tx_chars(_b, _font, _name);
            if (_math) _b.w += 2;
            global.__tx_last = 0;
            return _j;
    }
    // other names for the same symbols
    switch (_name) {
        case "land": _name = "wedge"; break;           case "lor": _name = "vee"; break;
        case "lnot": _name = "neg"; break;             case "implies": _name = "Rightarrow"; break;
        case "iff": _name = "Leftrightarrow"; break;   case "leq": _name = "le"; break;
        case "geq": _name = "ge"; break;               case "neq": _name = "ne"; break;
        case "rightarrow": _name = "to"; break;        case "varphi": _name = "phi"; break;
        case "varepsilon": _name = "epsilon"; break;   case "vartheta": _name = "theta"; break;
        case "degree": _name = "circ"; break;          case "infin": _name = "infty"; break;
        case "sum": _name = "Sigma"; break;
    }
    if (_name == "sim") { __tx_op(_b, 94, 2, _lv, _font, 1); global.__tx_last = 0; return _j; } // ~
    var _f = _T.sym[$ _name];
    if (!is_undefined(_f)) {
        switch (_name) {
            case "le": case "ge": case "ne": case "approx": case "to": case "Rightarrow": case "Leftrightarrow": case "in":
                __tx_op(_b, _f, 2, _lv, _font, 1); global.__tx_last = 0; break;
            case "pm": case "cdot": case "times": case "wedge": case "vee":
                __tx_op(_b, _f, _math ? 1 : 3, _lv, _font, 1); global.__tx_last = 0; break;
            case "int": case "nabla": case "partial": case "forall": case "exists": case "neg":
                __tx_glyph(_b, _font, _f); global.__tx_last = 0; break;
            default:
                __tx_glyph(_b, _font, _f);
        }
        return _j;
    }
    __tx_chars(_b, _font, _name); // unknown command: show its name
    return _j;
}

/// \frac{a}{b}: stacked with a bar at normal size, a/b inside exponents.
function __tx_frac(_num, _den, _math, _lv) {
    var _b = __tx_box();
    if (_lv > 0) {
        __tx_add(_b, __tx_parse(_num, _math, _lv), 0);
        __tx_glyph(_b, 1, 15); // "/"
        __tx_add(_b, __tx_parse(_den, _math, _lv), 0);
        return _b;
    }
    var _nb = __tx_parse(_num, _math, 1);
    var _db = __tx_parse(_den, _math, 1);
    var _w  = max(_nb.w, _db.w) + 1;
    __tx_put(_b, _nb, 1 + (_w - _nb.w) div 2, TX_AXIS - 1 - _nb.desc);   // 1 pixel above the bar
    __tx_put(_b, _db, 1 + (_w - _db.w) div 2, TX_AXIS + 2 + _db.asc);    // 1 pixel below it
    __tx_rect(_b, 0, TX_AXIS, _w + 1, 1);
    _b.w = _w + 3;
    return _b;
}

/// A root sign with a bar over the box _c.
function __tx_sqrt(_c, _lv) {
    var _b   = __tx_box();
    var _top = -max(_c.asc + 2, (_lv == 0) ? 9 : 7);
    __tx_rect(_b, 0, -3, 1, 1);
    __tx_rect(_b, 1, -2, 1, 2);
    __tx_rect(_b, 2, _top, 1, -_top);
    __tx_rect(_b, 2, _top, _c.w + 3, 1);
    __tx_put(_b, _c, 4, 0);
    _b.w = 4 + _c.w + 2;
    return _b;
}

/// \begin{bmatrix} a & b \\ c & d \end{bmatrix} (also pmatrix / matrix / vmatrix). _j is just after "\begin".
function __tx_matrix(_b, _s, _j, _lv) {
    var _r   = __tx_arg(_s, _j);
    var _env = _r[0];
    var _endtag = "\\end{" + _env + "}";
    var _e = string_pos_ext(_endtag, _s, _r[1] - 1);
    var _body = (_e > 0) ? string_copy(_s, _r[1], _e - _r[1]) : string_copy(_s, _r[1], string_byte_length(_s));
    var _next = (_e > 0) ? _e + string_length(_endtag) : string_byte_length(_s) + 1;

    // cells
    var _rows = string_split(_body, "\\\\");
    var _cells = [], _ncol = 0;
    for (var _y = 0; _y < array_length(_rows); _y++) {
        if (string_trim(_rows[_y]) == "") continue;
        var _cols = string_split(_rows[_y], "&");
        var _row = [];
        for (var _x = 0; _x < array_length(_cols); _x++) array_push(_row, __tx_parse(_cols[_x], true, _lv));
        array_push(_cells, _row);
        _ncol = max(_ncol, array_length(_row));
    }
    var _nrow = array_length(_cells);
    if (_nrow == 0) return _next;
    var _cw = array_create(_ncol, 0), _ra = array_create(_nrow, 0), _rd = array_create(_nrow, 0);
    for (var _y2 = 0; _y2 < _nrow; _y2++) {
        for (var _x2 = 0; _x2 < array_length(_cells[_y2]); _x2++) {
            var _cb = _cells[_y2][_x2];
            _cw[_x2]  = max(_cw[_x2], _cb.w);
            _ra[_y2]  = max(_ra[_y2], _cb.asc, (_lv == 0) ? TX_BIG_BASE : TX_SML_BASE);
            _rd[_y2]  = max(_rd[_y2], _cb.desc);
        }
    }
    // total height, then centre it on the axis
    var _gap = 2, _h = 0;
    for (var _y3 = 0; _y3 < _nrow; _y3++) _h += _ra[_y3] + _rd[_y3] + ((_y3 > 0) ? _gap : 0);
    var _top = round(TX_AXIS - _h / 2) - 1;
    var _m = __tx_box();
    var _br = (_env == "vmatrix") ? 1 : ((_env == "matrix") ? 0 : 3); // bracket width
    var _yy = _top + 1;
    var _wtot = 0;
    for (var _x3 = 0; _x3 < _ncol; _x3++) _wtot += _cw[_x3] + ((_x3 > 0) ? 4 : 0);
    for (var _y4 = 0; _y4 < _nrow; _y4++) {
        var _base = _yy + _ra[_y4];
        var _xx = _br + 2;
        for (var _x4 = 0; _x4 < _ncol; _x4++) {
            if (_x4 < array_length(_cells[_y4])) {
                var _cb2 = _cells[_y4][_x4];
                __tx_put(_m, _cb2, _xx + (_cw[_x4] - _cb2.w) div 2, _base);  // centred in its column
            }
            _xx += _cw[_x4] + 4;
        }
        _yy = _base + _rd[_y4] + _gap;
    }
    var _bh = _h + 2;
    var _rx = _br + 2 + _wtot + 1;
    if (_br == 3) {                      // [ ] brackets (pmatrix gets rounded corners)
        var _round = (_env == "pmatrix") ? 1 : 0;
        __tx_rect(_m, 0, _top + _round, 1, _bh - 2 * _round);
        __tx_rect(_m, 1 - _round, _top, 2, 1);
        __tx_rect(_m, 1 - _round, _top + _bh - 1, 2, 1);
        __tx_rect(_m, _rx + 2, _top + _round, 1, _bh - 2 * _round);
        __tx_rect(_m, _rx + _round, _top, 2, 1);
        __tx_rect(_m, _rx + _round, _top + _bh - 1, 2, 1);
    } else if (_br == 1) {               // | | determinant bars
        __tx_rect(_m, 0, _top, 1, _bh);
        __tx_rect(_m, _rx, _top, 1, _bh);
    }
    _m.w = _rx + _br + 1;
    __tx_add(_b, _m, 0);
    return _next;
}
