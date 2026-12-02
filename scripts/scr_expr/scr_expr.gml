// =====================================================================
//  MATHPATH ENGINE - Expression parser
// ---------------------------------------------------------------------
//  Compile a math string once, then evaluate it fast every frame.
//
//      var f = new Expr("60*sin(x/40 + t*2)");
//      var y = f.at(x, t);                // x and t
//      var v = f.evaluate({ x: 1, a: 3 }); // any variables
//
//  Supports:  + - * / ^   unary minus   ( )   implicit multiplication
//             (3x, 2(x+1), x sin(x) - note the space before a function)
//  Functions: sin cos tan asin acos atan sqrt abs exp ln log sign floor ceil
//  Constants: pi, e        Variables: any other name (x, t, a, k ...)
//  Unsafe math (division by 0, sqrt of negatives, ln of <=0) returns 0
//  instead of crashing the game.
// =====================================================================

function Expr(_src) constructor {
    src    = _src;
    rpn    = expr_compile(_src);
    __vars = { x: 0, t: 0 };

    /// Evaluate with x (and optional t). Fastest path for bullets.
    static at = function(_x, _t = 0) {
        __vars.x = _x;
        __vars.t = _t;
        return expr_eval(rpn, __vars);
    };

    /// Evaluate with a struct of variables, e.g. { x: 2, k: 0.5 }.
    static evaluate = function(_vars) {
        return expr_eval(rpn, _vars);
    };
}

function expr_compile(_src) {
    return __expr_to_rpn(__expr_tokenize(_src));
}

function expr_eval(_rpn, _vars) {
    var _n  = array_length(_rpn);
    var _st = array_create(_n + 1, 0);
    var _sp = 0;
    for (var _k = 0; _k < _n; _k++) {
        var _t = _rpn[_k];
        switch (_t.type) {
            case "num":
                _st[_sp] = _t.value;
                _sp += 1;
                break;

            case "var":
                var _v = _vars[$ _t.value];
                _st[_sp] = is_undefined(_v) ? 0 : _v;
                _sp += 1;
                break;

            case "op":
                if (_t.value == "neg") {
                    if (_sp > 0) _st[_sp - 1] = -_st[_sp - 1];
                    break;
                }
                if (_sp < 2) return 0;
                var _b = _st[_sp - 1];
                _sp -= 1;
                var _a = _st[_sp - 1];
                var _r = 0;
                switch (_t.value) {
                    case "+": _r = _a + _b; break;
                    case "-": _r = _a - _b; break;
                    case "*": _r = _a * _b; break;
                    case "/": _r = (_b == 0) ? 0 : _a / _b; break;
                    case "^": _r = __expr_pow(_a, _b); break;
                }
                _st[_sp - 1] = _r;
                break;

            case "func":
                if (_sp < 1) return 0;
                _st[_sp - 1] = __expr_apply(_t.value, _st[_sp - 1]);
                break;
        }
    }
    return (_sp > 0) ? _st[_sp - 1] : 0;
}

// ---------------------------------------------------------------------
//  Internals
// ---------------------------------------------------------------------

function __expr_is_digit(_c) {
    var _o = ord(_c);
    return (_o >= 48 && _o <= 57);
}

function __expr_is_alpha(_c) {
    var _o = ord(_c);
    return (_o >= 65 && _o <= 90) || (_o >= 97 && _o <= 122) || _o == 95;
}

function __expr_is_func(_name) {
    switch (_name) {
        case "sin": case "cos": case "tan":
        case "asin": case "acos": case "atan":
        case "sqrt": case "abs": case "exp": case "ln": case "log":
        case "sign": case "floor": case "ceil":
            return true;
    }
    return false;
}

function __expr_tokenize(_s) {
    // Pass 1: raw tokens
    var _raw = [];
    var _n = string_length(_s);
    var _i = 1;
    while (_i <= _n) {
        var _c = string_char_at(_s, _i);

        if (_c == " " || _c == "\t") { _i += 1; continue; }

        if (__expr_is_digit(_c) || _c == ".") {
            var _numStart = _i;
            while (_i <= _n) {
                var _d = string_char_at(_s, _i);
                if (__expr_is_digit(_d) || _d == ".") _i += 1; else break;
            }
            array_push(_raw, { type: "num", value: real(string_copy(_s, _numStart, _i - _numStart)) });
            continue;
        }

        if (__expr_is_alpha(_c)) {
            var _nameStart = _i;
            while (_i <= _n) {
                var _d2 = string_char_at(_s, _i);
                if (__expr_is_alpha(_d2) || __expr_is_digit(_d2)) _i += 1; else break;
            }
            var _name = string_lower(string_copy(_s, _nameStart, _i - _nameStart));
            if (__expr_is_func(_name))  array_push(_raw, { type: "func", value: _name });
            else if (_name == "pi")     array_push(_raw, { type: "num",  value: pi });
            else if (_name == "e")      array_push(_raw, { type: "num",  value: 2.718281828459045 });
            else                        array_push(_raw, { type: "var",  value: _name });
            continue;
        }

        switch (_c) {
            case "(": array_push(_raw, { type: "lpar", value: "(" }); break;
            case ")": array_push(_raw, { type: "rpar", value: ")" }); break;
            case "+": case "-": case "*": case "/": case "^":
                array_push(_raw, { type: "op", value: _c });
                break;
            default:
                show_debug_message("Expr: unknown character '" + _c + "' in \"" + _s + "\"");
        }
        _i += 1;
    }

    // Pass 2: unary minus/plus and implicit multiplication
    var _out  = [];
    var _prev = "start";
    for (var _k = 0; _k < array_length(_raw); _k++) {
        var _t = _raw[_k];
        var _prevIsValue = (_prev == "num" || _prev == "var" || _prev == "rpar");

        if (_t.type == "op" && (_t.value == "-" || _t.value == "+") && !_prevIsValue) {
            if (_t.value == "-") {
                array_push(_out, { type: "op", value: "neg" });
                _prev = "op";
            }
            continue; // unary plus is ignored
        }

        if (_prevIsValue && (_t.type == "num" || _t.type == "var" || _t.type == "func" || _t.type == "lpar")) {
            array_push(_out, { type: "op", value: "*" });
        }

        array_push(_out, _t);
        _prev = _t.type;
    }
    return _out;
}

function __expr_prec(_op) {
    switch (_op) {
        case "+": case "-": return 1;
        case "*": case "/": return 2;
        case "neg":         return 3;
        case "^":           return 4;
    }
    return 0;
}

function __expr_right_assoc(_op) {
    return (_op == "^" || _op == "neg");
}

// Shunting-yard: infix tokens -> reverse polish notation
function __expr_to_rpn(_tokens) {
    var _out   = [];
    var _stack = [];
    for (var _k = 0; _k < array_length(_tokens); _k++) {
        var _t = _tokens[_k];
        switch (_t.type) {
            case "num":
            case "var":
                array_push(_out, _t);
                break;

            case "func":
            case "lpar":
                array_push(_stack, _t);
                break;

            case "op":
                if (_t.value != "neg") { // prefix operators never pop
                    while (array_length(_stack) > 0) {
                        var _top = _stack[array_length(_stack) - 1];
                        if (_top.type != "op") break;
                        var _p1 = __expr_prec(_t.value);
                        var _p2 = __expr_prec(_top.value);
                        if (_p2 > _p1 || (_p2 == _p1 && !__expr_right_assoc(_t.value))) {
                            array_push(_out, array_pop(_stack));
                        } else break;
                    }
                }
                array_push(_stack, _t);
                break;

            case "rpar":
                while (array_length(_stack) > 0 && _stack[array_length(_stack) - 1].type != "lpar") {
                    array_push(_out, array_pop(_stack));
                }
                if (array_length(_stack) > 0) array_pop(_stack); // drop "("
                if (array_length(_stack) > 0 && _stack[array_length(_stack) - 1].type == "func") {
                    array_push(_out, array_pop(_stack));
                }
                break;
        }
    }
    while (array_length(_stack) > 0) {
        var _s = array_pop(_stack);
        if (_s.type != "lpar") array_push(_out, _s);
    }
    return _out;
}

function __expr_pow(_a, _b) {
    if (_a == 0 && _b < 0) return 0;
    if (_a < 0 && frac(_b) != 0) return 0;
    return power(_a, _b);
}

function __expr_apply(_f, _x) {
    switch (_f) {
        case "sin":   return sin(_x);
        case "cos":   return cos(_x);
        case "tan":   return tan(_x);
        case "asin":  return arcsin(clamp(_x, -1, 1));
        case "acos":  return arccos(clamp(_x, -1, 1));
        case "atan":  return arctan(_x);
        case "sqrt":  return (_x <= 0) ? 0 : sqrt(_x);
        case "abs":   return abs(_x);
        case "exp":   return exp(min(_x, 50));
        case "ln":    return (_x <= 0) ? 0 : ln(_x);
        case "log":   return (_x <= 0) ? 0 : log10(_x);
        case "sign":  return sign(_x);
        case "floor": return floor(_x);
        case "ceil":  return ceil(_x);
    }
    return _x;
}
