/// obj_dialogue - Draw GUI
if (closed || phase == "next") exit;
var _x1 = 16, _y1 = 216, _x2 = 464, _y2 = 308;
var _spr = look.portrait;
var _has_portrait = (_spr != -1 && sprite_exists(_spr));

// ----- the box -----
draw_set_alpha(0.94);
draw_set_colour(c_black);
draw_rectangle(_x1, _y1, _x2, _y2, false);
draw_set_alpha(1);
draw_set_colour(c_white);
draw_rectangle(_x1, _y1, _x2, _y2, true);
draw_rectangle(_x1 + 1, _y1 + 1, _x2 - 1, _y2 - 1, true);

// ----- name tab -----
if (who != "") {
    var _nw = text_width(who, ui_px(2)) + 14;
    draw_set_colour(c_black);
    draw_rectangle(_x1, _y1 - 17, _x1 + _nw, _y1, false);
    draw_set_colour(c_white);
    draw_rectangle(_x1, _y1 - 17, _x1 + _nw, _y1, true);
    draw_rectangle(_x1 + 1, _y1 - 16, _x1 + _nw - 1, _y1, true);
    ui_text(_x1 + 7, _y1 - 13, who, look.colour, 2);
}

// ----- portrait (the top square of the sprite) -----
var _tx = _x1 + 14;
if (_has_portrait) {
    var _px = _x1 + 10, _py = _y1 + 12;
    draw_set_colour(make_colour_rgb(30, 30, 52));
    draw_rectangle(_px - 2, _py - 2, _px + 66, _py + 66, false);
    draw_set_colour(c_gray);
    draw_rectangle(_px - 2, _py - 2, _px + 66, _py + 66, true);
    var _num = sprite_get_number(_spr);
    if (string_pos("spr_me_", sprite_get_name(_spr)) == 1) {
        // layered enemy sprite (3 sub-images per frame): main, accent, fixed colours
        draw_portrait(_spr, 0, _px, _py, 64);
        if (_num > 1) draw_portrait(_spr, 1, _px, _py, 64);
        if (_num > 2) draw_portrait(_spr, 2, _px, _py, 64);
    } else {
        var _img = floor(anim_t * max(1, sprite_get_speed(_spr))) mod max(1, _num);
        draw_portrait(_spr, _img, _px, _py, 64);
    }
    _tx = _x1 + 88;
}

// ----- text (typed) -----
var _tw = _x2 - 12 - _tx;
var _shown = text_typed(text_full, floor(text_pos));
if (who == "") _shown = "* " + _shown;
ui_text(_tx, _y1 + 12, _shown, c_white, 2, _tw);

// ----- "next" arrow -----
if (phase == "type" && text_pos >= string_length(text_full)) {
    var _ax = _x2 - 14, _ay = _y2 - 11 + ((frac(anim_t * 1.5) < 0.5) ? 0 : 2);
    draw_set_colour(c_white);
    draw_triangle(_ax - 4, _ay, _ax + 4, _ay, _ax, _ay + 4, false);
}

// ----- answers (a box above the right side) -----
if (phase == "choose") {
    var _n = array_length(line.replies);
    var _w = 0;
    for (var _i = 0; _i < _n; _i++) _w = max(_w, text_width(line.replies[_i].label, ui_px(2)));
    _w += 36;
    var _bx2 = _x2, _bx1 = _bx2 - _w;
    var _by2 = _y1 - 4, _by1 = _by2 - (_n * 16 + 10);
    draw_set_alpha(0.94);
    draw_set_colour(c_black);
    draw_rectangle(_bx1, _by1, _bx2, _by2, false);
    draw_set_alpha(1);
    draw_set_colour(c_white);
    draw_rectangle(_bx1, _by1, _bx2, _by2, true);
    draw_rectangle(_bx1 + 1, _by1 + 1, _bx2 - 1, _by2 - 1, true);
    for (var _j = 0; _j < _n; _j++) {
        var _ry = _by1 + 7 + _j * 16;
        if (_j == sel) draw_soul(_bx1 + 12, _ry + 5, c_red, 0.6);
        ui_text(_bx1 + 24, _ry, line.replies[_j].label, (_j == sel) ? c_yellow : c_white, 2);
    }
}
