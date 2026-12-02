// =====================================================================
//  MATHPATH ENGINE - Math library (polynomials, number formatting)
//  Polynomials are arrays of coefficients, index = power:
//      [0, -3, 0, 1]  ->  x^3 - 3x
// =====================================================================

/// Pretty number: 3, -2, 1/4, 0.125
function num_fmt(_v) {
    if (abs(_v - round(_v)) < 0.0001) return string(round(_v));
    for (var _d = 2; _d <= 12; _d++) {
        var _n = _v * _d;
        if (abs(_n - round(_n)) < 0.0001) return string(round(_n)) + "/" + string(_d);
    }
    var _s = string_format(_v, 1, 3);
    while (string_length(_s) > 1 && string_char_at(_s, string_length(_s)) == "0") _s = string_delete(_s, string_length(_s), 1);
    if (string_char_at(_s, string_length(_s)) == ".") _s = string_delete(_s, string_length(_s), 1);
    return _s;
}

function poly_trim(_c) {
    var _len = array_length(_c);
    while (_len > 1 && abs(_c[_len - 1]) < 0.00001) _len -= 1;
    var _r = array_create(_len, 0);
    for (var _i = 0; _i < _len; _i++) _r[_i] = _c[_i];
    return _r;
}

/// Degree of the polynomial. The zero polynomial returns -1.
function poly_degree(_c) {
    var _t = poly_trim(_c);
    if (array_length(_t) == 1 && abs(_t[0]) < 0.00001) return -1;
    return array_length(_t) - 1;
}

function poly_eval(_c, _x) {
    var _r = 0;
    for (var _i = array_length(_c) - 1; _i >= 0; _i--) _r = _r * _x + _c[_i];
    return _r;
}

function poly_derivative(_c) {
    var _len = array_length(_c);
    if (_len <= 1) return [0];
    var _r = array_create(_len - 1, 0);
    for (var _i = 1; _i < _len; _i++) _r[_i - 1] = _i * _c[_i];
    return poly_trim(_r);
}

function poly_integral(_c) {
    var _len = array_length(_c);
    var _r = array_create(_len + 1, 0);
    for (var _i = 0; _i < _len; _i++) _r[_i + 1] = _c[_i] / (_i + 1);
    return poly_trim(_r);
}

function poly_scale(_c, _k) {
    var _r = array_create(array_length(_c), 0);
    for (var _i = 0; _i < array_length(_c); _i++) _r[_i] = _c[_i] * _k;
    return poly_trim(_r);
}

// --- Typical student mistakes (used as wrong quiz answers) ---

/// Lowers the power but forgets to multiply by it:  x^3 -> x^2
function poly_wrong_no_multiply(_c) {
    var _len = array_length(_c);
    if (_len <= 1) return [0];
    var _r = array_create(_len - 1, 0);
    for (var _i = 1; _i < _len; _i++) _r[_i - 1] = _c[_i];
    return poly_trim(_r);
}

/// Multiplies by the power but keeps it:  x^3 -> 3x^3
function poly_wrong_keep_power(_c) {
    var _len = array_length(_c);
    var _r = array_create(_len, 0);
    for (var _i = 1; _i < _len; _i++) _r[_i] = _i * _c[_i];
    return poly_trim(_r);
}

/// Human-readable form: "x^3 - 3x + \\frac{1}{2}" (the fraction is typeset by scr_text)
function poly_pretty(_c) {
    var _s = "";
    for (var _i = array_length(_c) - 1; _i >= 0; _i--) {
        var _a = _c[_i];
        if (abs(_a) < 0.00001) continue;
        var _neg  = (_a < 0);
        var _m    = abs(_a);
        var _coef = num_fmt(_m);
        var _sl = string_pos("/", _coef);
        if (_sl > 0) _coef = "\\frac{" + string_copy(_coef, 1, _sl - 1) + "}{" + string_delete(_coef, 1, _sl) + "}";
        var _term;
        if (_i == 0) {
            _term = _coef;
        } else {
            var _cs = (abs(_m - 1) < 0.00001) ? "" : _coef;
            _term = _cs + "x" + ((_i == 1) ? "" : "^" + string(_i));
        }
        if (_s == "") _s = (_neg ? "-" : "") + _term;
        else          _s += (_neg ? " - " : " + ") + _term;
    }
    if (_s == "") _s = "0";
    return _s;
}

/// Machine form for the Expr parser: "(1)*x^3+(-3)*x^1+(0)*x^0"
function poly_to_expr(_c) {
    var _s = "";
    for (var _i = 0; _i < array_length(_c); _i++) {
        if (_s != "") _s += "+";
        _s += "(" + string_format(_c[_i], 1, 6) + ")*x^" + string(_i);
    }
    if (_s == "") _s = "0";
    return _s;
}

function array_shuffle_inplace(_a) {
    for (var _i = array_length(_a) - 1; _i > 0; _i--) {
        var _j = irandom(_i);
        var _t = _a[_i];
        _a[_i] = _a[_j];
        _a[_j] = _t;
    }
    return _a;
}

/// Whole-number roots of the polynomial between _from and _to (for quiz questions).
function poly_int_roots(_c, _from, _to) {
    var _r = [];
    for (var _k = _from; _k <= _to; _k++) if (abs(poly_eval(_c, _k)) < 0.0001) array_push(_r, _k);
    return _r;
}
