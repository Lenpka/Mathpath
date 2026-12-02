/// obj_saveui - Draw GUI
// Notebooks are lined paper with a red margin; the scratch paper is squared (graph) paper.
var _ink   = make_colour_rgb(36, 34, 64);
var _inkl  = make_colour_rgb(86, 84, 116);
var _paper = make_colour_rgb(236, 230, 208);
var _rule  = make_colour_rgb(188, 204, 230);
var _marg  = make_colour_rgb(222, 112, 112);
var _gold  = make_colour_rgb(255, 222, 110);

// background: the start screen hides the room completely
draw_set_alpha((mode == "title") ? 1 : 0.92);
draw_set_colour(make_colour_rgb(10, 10, 24));
draw_gui_fill();
draw_set_alpha(1);
draw_set_colour(c_white);
draw_rectangle(8, 8, 471, 311, true);

// header
switch (mode) {
    case "title":
        ui_text(16, 14, "MATHPATH", _gold, 3);
        ui_text(16, 40, "Open a notebook to continue your proof.", c_ltgray);
        break;
    case "save":
        ui_text(16, 16, "THE BLACKBOARD", c_white, 2);
        ui_text(16, 36, "Copy what you have proven so far into a notebook.", c_ltgray);
        break;
    default:
        ui_text(16, 16, "YOUR NOTES", c_white, 2);
        ui_text(16, 36, "Go back to a page. What you did since then is lost.", c_ltgray);
        break;
}
// a small blinking Q.E.D. tombstone in the corner
draw_set_colour((frac(anim_t * 0.8) < 0.7) ? _gold : make_colour_rgb(150, 120, 60));
draw_rectangle(452, 16, 460, 26, false);

// pages
var _x1 = 30, _x2 = 456;
var _y  = 54;
var _h  = (array_length(rows) > 4) ? 38 : 44;
for (var _r = 0; _r < array_length(rows); _r++) {
    var _slot = rows[_r];
    var _on   = (_r == sel);
    var _y1 = _y, _y2 = _y + _h - 1;

    if (_slot == -1) {   // NEW PROOF: a blank page, smaller
        _y2 = _y + 22;
        draw_set_colour(make_colour_rgb(44, 44, 70));
        draw_rectangle(_x1, _y1, _x2, _y2, false);
        ui_text(_x1 + 12, _y1 + 5, "NEW PROOF", _on ? c_yellow : c_white, 2);
        ui_text(_x1 + 130, _y1 + 8, "start again from the axioms", c_gray);
    } else {
        var _pi = page_info(_slot);
        // the paper
        draw_set_colour(_pi.empty ? make_colour_rgb(96, 94, 110) : _paper);
        draw_rectangle(_x1, _y1, _x2, _y2, false);
        draw_set_colour(_pi.empty ? make_colour_rgb(110, 110, 128) : _rule);
        for (var _ly = _y1 + 9; _ly < _y2; _ly += 9) draw_line(_x1 + 1, _ly, _x2 - 1, _ly);
        if (_slot == 0) {           // squared paper
            for (var _lx = _x1 + 9; _lx < _x2; _lx += 9) draw_line(_lx, _y1 + 1, _lx, _y2 - 1);
        } else {                    // lined paper with a red margin and two punch holes
            draw_set_colour(_marg);
            draw_line(_x1 + 26, _y1, _x1 + 26, _y2);
            draw_set_colour(make_colour_rgb(10, 10, 24));
            draw_circle(_x1 + 9, _y1 + _h * 0.3, 2.5, false);
            draw_circle(_x1 + 9, _y1 + _h * 0.7, 2.5, false);
        }
        // the writing
        var _tx = _x1 + ((_slot == 0) ? 10 : 34);
        if (_pi.empty) {
            ui_text(_tx, _y1 + 6, _pi.title, c_ltgray, 2);
            ui_text(_tx, _y1 + _h - 15, (mode == "save") ? "- empty: write here -" : "- empty -", c_ltgray);
        } else {
            ui_text(_tx, _y1 + 6, _pi.title, _ink, 2);
            ui_text(_x2 - 8 - text_width(_pi.lv, ui_px(2)), _y1 + 6, _pi.lv, _ink, 2);
            ui_text(_tx, _y1 + _h - 15, _pi.line, _inkl);
            if (_pi.backup) {
                var _bt = "(smudged: page before)";
                ui_text(_x2 - 8 - text_width(_bt, ui_px(1)), _y1 + _h - 15, _bt, make_colour_rgb(190, 90, 40));
            }
        }
    }
    // the selected page: yellow frame and the heart beside it
    if (_on) {
        draw_set_colour(c_yellow);
        draw_rectangle(_x1 - 2, _y1 - 2, _x2 + 2, _y2 + 2, true);
        draw_rectangle(_x1 - 3, _y1 - 3, _x2 + 3, _y2 + 3, true);
        draw_soul(19, (_y1 + _y2) / 2, c_red);
    }
    _y = _y2 + 7;
}

// keys
var _keys = (mode == "title") ? "ARROWS: CHOOSE   Z: OPEN" : ((mode == "save") ? "ARROWS: CHOOSE   Z: WRITE   X: CLOSE" : "ARROWS: CHOOSE   Z: READ   X: CLOSE");
ui_text(16, 298, _keys, c_gray);

// "write over / go back?"
if (confirm) {
    var _slot2 = rows[sel];
    var _q = (mode == "save") ? ("Write over " + save_slot_title(_slot2) + "?") : ("Go back to " + save_slot_title(_slot2) + "?");
    var _q2 = (mode == "save") ? "The old page stays as a backup until the next write." : "What you did since then is lost.";
    draw_set_colour(c_black);
    draw_rectangle(80, 124, 400, 196, false);
    draw_set_colour(c_white);
    draw_rectangle(80, 124, 400, 196, true);
    ui_text(92, 134, _q, c_yellow, 2);
    ui_text(92, 156, _q2, c_ltgray, 1, 296);
    ui_text(92, 180, "Z: YES     X: NO", c_white);
}

// a reply at the bottom
if (msg_t > 0) {
    draw_set_colour(c_black);
    draw_rectangle(16, 278, 464, 296, false);
    ui_text(22, 283, msg, c_yellow, 1, 420);
    if (msg_qed) {                 // the tombstone: the proof is complete
        var _qx = 22 + text_width(msg, ui_px(1)) + 5;
        draw_set_colour(_gold);
        draw_rectangle(_qx, 283, _qx + 4, 289, false);
    }
}
