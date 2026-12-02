/// obj_menu - Draw GUI
var _p = global.player;
draw_set_alpha(0.9);
draw_set_colour(make_colour_rgb(10, 10, 24));
draw_gui_fill();
draw_set_alpha(1);
draw_set_colour(c_white);
draw_rectangle(8, 8, 471, 311, true);

// tabs
for (var _i = 0; _i < array_length(tabs); _i++) {
    var _tx = 16 + _i * 64;
    var _on = (_i == tab);
    if (_on) { draw_set_colour(make_colour_rgb(60, 60, 110)); draw_rectangle(_tx - 2, 14, _tx + 56, 28, false); }
    ui_text(_tx + 4, 16, tabs[_i], _on ? c_yellow : c_gray, 2);
}
var _help = "Q/E: TABS   Z: USE   C: CLOSE";
ui_text(464 - text_width(_help, ui_px(1)), 18, _help, c_gray);
draw_set_colour(c_gray);
draw_line(12, 32, 467, 32);

switch (tabs[tab]) {
    case "ITEMS":
        ui_text(16, 40, "BAG  " + string(array_length(_p.items)) + " / " + string(bag_size()), c_white, 2);
        if (array_length(_p.items) == 0) ui_text(16, 64, "Empty. Look for sparkling bags in the world.", c_gray);
        for (var _j = 0; _j < array_length(_p.items); _j++) {
            var _it = _p.items[_j];
            var _y = 64 + _j * 14;
            ui_text(24, _y, ((_j == sel) ? "> " : "  ") + _it.name, (_j == sel) ? c_yellow : c_white, 2);
            ui_text(250, _y + 3, "+" + string(_it.heal) + " HP", c_lime);
        }
        if (sel < array_length(_p.items)) ui_text(16, 250, _p.items[sel].text, c_ltgray, 1, 440);
        break;

    case "SKILLS":
        ui_text(16, 40, "SKILL POINTS: " + string(skill_points()), (skill_points() > 0) ? c_yellow : c_white, 2);
        var _names = branch_names();
        for (var _b = 0; _b < 3; _b++) {
            var _cx = 16 + _b * 152;
            ui_text(_cx, 62, branch_title(_names[_b]), c_aqua, 2);
            for (var _t = 0; _t < 4; _t++) {
                var _a  = ability_at(_names[_b], _t);
                var _yy = 80 + _t * 36;
                var _col = has_ability(_a.id) ? c_yellow : (ability_can_learn(_a) ? c_white : c_dkgray);
                if (_t < 3) { draw_set_colour(c_dkgray); draw_line(_cx + 66, _yy + 24, _cx + 66, _yy + 36); }
                draw_set_colour(make_colour_rgb(24, 24, 44));
                draw_rectangle(_cx, _yy, _cx + 132, _yy + 24, false);
                draw_set_colour((_b == bx && _t == by) ? c_yellow : _col);
                draw_rectangle(_cx, _yy, _cx + 132, _yy + 24, true);
                if (_b == bx && _t == by) draw_rectangle(_cx - 1, _yy - 1, _cx + 133, _yy + 25, true);
                ui_text(_cx + 6, _yy + 7, _a.name, _col, 2);
            }
        }
        var _sa = ability_at(_names[bx], by);
        var _state = has_ability(_sa.id) ? "LEARNED"
                   : (ability_can_learn(_sa) ? ((skill_points() > 0) ? "Z: LEARN (1 POINT)" : "NEEDS A SKILL POINT")
                   : "NEEDS " + string_upper(ability_at(_sa.branch, _sa.tier - 1).name));
        ui_text(16, 232, _sa.name + ": " + _sa.desc, c_white, 1, 440);
        ui_text(16, 244, _state, has_ability(_sa.id) ? c_yellow : c_ltgray);
        break;

    case "BOOKS":
        ui_text(16, 40, "LITERATURE  " + string(array_length(_p.books)) + " / " + string(array_length(book_list())), c_white, 2);
        if (array_length(_p.books) == 0) ui_text(16, 64, "No books yet. Find them in the world: each one can teach an ability.", c_gray);
        for (var _k = 0; _k < array_length(_p.books); _k++) {
            var _bk = book_get(_p.books[_k]);
            var _st = book_status(_bk);
            var _by = 64 + _k * 12;
            ui_text(24, _by, ((_k == sel) ? "> " : "  ") + _bk.title, (_k == sel) ? c_yellow : c_white);
            var _tag = (_st == "learned") ? "MASTERED" : ((_st == "ready") ? "Z: STUDY" : ((_st == "locked") ? "TOO ADVANCED" : "READ"));
            ui_text(340, _by, _tag, (_st == "learned") ? c_yellow : ((_st == "ready") ? c_lime : c_gray));
        }
        if (sel < array_length(_p.books)) {
            var _sb = book_get(_p.books[sel]);
            ui_text(16, 228, branch_title(_sb.branch) + ":  " + _sb.text, c_ltgray, 1, 440);
            var _sa = ability_get(_sb.ability);
            if (!is_undefined(_sa)) ui_text(16, 248, "Teaches " + _sa.name + ": " + _sa.desc, c_white, 1, 440);
        }
        break;

    case "STATS":
        var _next = level_next_at(_p.lv);
        ui_text(16, 44, _p.name + "   LV " + string(_p.lv), c_white, 3);
        ui_text(16, 76,  "HP      " + string(_p.maxhp), c_white, 2);
        ui_text(16, 92,  "ATK     " + string(_p.atk), c_white, 2);
        ui_text(16, 108, "EXP     " + string(_p.exp) + "     (from fighting)", c_white, 2);
        ui_text(16, 124, "INSIGHT " + string(_p.insight) + "     (from sparing)", c_white, 2);
        ui_text(16, 148, "KNOWLEDGE " + string(_p.exp + _p.insight) + ((_next == -1) ? "   MAX LV" : "   NEXT LV AT " + string(_next)), c_yellow, 2);
        ui_text(16, 172, "SKILL POINTS " + string(skill_points()), c_white, 2);
        ui_text(16, 188, "ABILITIES " + string(variable_struct_names_count(_p.abilities)) + " / 12", c_white, 2);
        ui_text(16, 212, "Every LV gives a skill point. Fighting gives EXP, sparing gives INSIGHT: both count.", c_gray, 1, 440);
        break;

    case "NOTES":   // saving (scr_save)
        ui_text(16, 44, "PLAY TIME  " + time_text(global.playtime), c_white, 2);
        var _ls = save_latest();
        if (_ls == -1) {
            ui_text(16, 68, "Nothing written down yet.", c_gray, 2);
        } else {
            var _lm = save_peek(_ls).data[$ "meta"];
            if (!is_struct(_lm)) _lm = {};
            ui_text(16, 68, "LAST WRITTEN  " + save_slot_title(_ls), c_white, 2);
            ui_text(16, 86, "LV " + string(_lm[$ "lv"] ?? 1) + "   " + string(_lm[$ "place"] ?? "?") + "   "
                          + save_date_text(_lm[$ "date"] ?? 0), c_ltgray);
        }
        ui_text(16, 112, "Your progress is kept in NOTEBOOKS. Find a BLACKBOARD in the world and copy what you have proven into one of three notebooks.", c_ltgray, 1, 440);
        ui_text(16, 140, "The SCRATCH PAPER is jotted down by itself every time you enter a room, so a lost battle never costs much.", c_ltgray, 1, 440);
        ui_text(16, 176, "Z: OPEN YOUR NOTES", c_yellow, 2);
        ui_text(16, 194, "(go back to any page you wrote)", c_gray);
        break;
}

if (note_t > 0) {
    draw_set_colour(c_black);
    draw_rectangle(16, 284, 464, 302, false);
    ui_text(22, 289, note, c_yellow, 1, 436);
}
