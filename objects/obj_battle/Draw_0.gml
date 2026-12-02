/// obj_battle - Draw
// All text goes through text_draw (scr_text): sharp pixel font, formulas typeset like LaTeX.
var _b  = global.box;
var _px = room_text_px(); // one font pixel, in room pixels

// ----- Game over screen -----
if (state == "gameover") {
    draw_set_colour(c_black);
    draw_rectangle(0, 0, room_width, room_height, false);
    draw_text_c(320, 170, "GAME OVER", c_red, 4);
    draw_text_c(320, 250, "The misconception wins... for now.", c_white, 1);
    draw_text_c(320, 280, "Press Z to try again", c_yellow, 1);
    if (battle_return_room() != rm_select && save_latest() != -1) {
        draw_text_c(320, 304, "X: back to your notes (" + save_slot_title(save_latest()) + ")", c_ltgray, 1);
    }
    exit;
}

// ----- Background -----
draw_graph_paper(make_colour_rgb(14, 20, 40), 20);

// ----- Enemy -----
var _ex = 320;
if (enemy_shake > 0) _ex += sin(anim_t * 60) * 6 * (enemy_shake / 0.4);
draw_enemy_pixel(enemy, _ex, 105, anim_t, 1, 2); // pixel-art look

if (popup_timer > 0) draw_text_c(320, 40 - (1 - popup_timer) * 20, popup_text, popup_col, 2);

// ----- Speech bubble (the enemy talks before its attack) -----
if (state == "speech") {
    var _sx1 = 404, _sy1 = 44, _sx2 = 616;
    var _stw = _sx2 - _sx1 - 20;
    var _sy2 = _sy1 + text_height(speech_full, _px, _stw, 18) + 18; // sized for the whole line
    draw_set_colour(c_white);
    draw_roundrect(_sx1, _sy1, _sx2, _sy2, false);
    draw_triangle(_sx1 + 1, _sy1 + 14, _sx1 - 16, _sy1 + 24, _sx1 + 1, _sy1 + 30, false);
    text_draw(_sx1 + 10, _sy1 + 9, text_typed(speech_full, floor(speech_pos)), c_black, _px, _stw, fa_left, 18);
    if (speech_pos >= string_length(speech_full)) {
        var _ay = _sy2 - 9 + ((frac(anim_t * 1.5) < 0.5) ? 0 : 2);
        draw_set_colour(c_black);
        draw_triangle(_sx2 - 16, _ay, _sx2 - 8, _ay, _sx2 - 12, _ay + 4, false);
    }
}

// ----- Enemy name, HP and MERCY -----
text_draw(40, 180, enemy.name, (enemy.mercy >= spare_need()) ? c_yellow : c_white, _px);
text_draw(240, 180, "HP", c_white, _px);
draw_bar(265, 183, 100, 10, enemy.hp / enemy.maxhp, c_lime, c_maroon);
text_draw(390, 180, "MERCY", c_white, _px);
draw_bar(450, 183, 100, 10, enemy.mercy / 100, c_yellow, make_colour_rgb(60, 60, 0));

// ----- Formula line -----
var _formula = (state == "enemy_turn" && !is_undefined(attack)) ? attack.label : enemy.formula_text();
if (_formula != "") draw_text_c(320, 208, _formula, c_aqua, 1);

// ----- Battle box -----
draw_frame(_b.x1, _b.y1, _b.x2, _b.y2, 3);
var _tx = _b.x1 + 16;
var _ty = _b.y1 + 12;
var _tw = (_b.x2 - _b.x1) - 32;
draw_set_colour(c_white);

switch (state) {
    case "text":
        text_draw(_tx, _ty, string_copy(text_full, 1, floor(text_pos)), c_white, _px, _tw, fa_left, 18);
        break;

    case "menu":
        text_draw(_tx, _ty, "* " + enemy.flavor(), c_white, _px, _tw, fa_left, 18);
        break;

    case "act":
        var _names = [];
        for (var _i = 0; _i < array_length(enemy.acts); _i++) array_push(_names, enemy.acts[_i].name);
        draw_list(_names, _tx, _ty, _tw);
        break;

    case "item":
        var _items = [];
        for (var _j = 0; _j < array_length(player.items); _j++) {
            var _it = player.items[_j];
            array_push(_items, _it.name + "  (+" + string(_it.heal) + " HP)");
        }
        draw_list(_items, _tx, _ty, _tw);
        break;

    case "quiz":
        text_draw(_tx, _ty, quiz.question, c_aqua, _px, _tw, fa_left, 18);
        var _oy = _ty + text_height(quiz.question, _px, _tw, 18) + 8;
        for (var _q = 0; _q < array_length(quiz.options); _q++) {
            var _opt = quiz.options[_q].text;
            if (_q == quiz_index) draw_soul(_tx + 6, _oy + 8, c_red);
            text_draw(_tx + 20, _oy, _opt, (_q == quiz_index) ? c_yellow : c_white, _px, _tw - 20, fa_left, 18);
            _oy += max(20, text_height(_opt, _px, _tw - 20, 18) + 4); // taller answers (fractions) push the next one down
        }
        break;

    case "fight":
        var _bx1 = _b.x1 + 40, _bx2 = _b.x2 - 40;
        var _by  = (_b.y1 + _b.y2) / 2 + 8;
        var _cx  = (_bx1 + _bx2) / 2;
        var _hw  = (_bx2 - _bx1) / 2;
        draw_text_c(_cx, _b.y1 + 10, "Press Z when the line is in the center!", c_white, 1);
        draw_set_colour(make_colour_rgb(30, 30, 70));
        draw_rectangle(_bx1, _by - 22, _bx2, _by + 22, false);
        draw_set_colour(make_colour_rgb(40, 120, 60));
        draw_rectangle(_cx - _hw * 0.35, _by - 22, _cx + _hw * 0.35, _by + 22, false);
        draw_set_colour(c_yellow);
        draw_rectangle(_cx - _hw * 0.08, _by - 22, _cx + _hw * 0.08, _by + 22, false);
        draw_set_colour(c_white);
        var _lx = _cx + clamp(fight_pos, -1, 1) * _hw;
        draw_line_width(_lx, _by - 28, _lx, _by + 28, 4);
        break;

    case "enemy_turn":
        if (!is_undefined(attack)) attack.draw_overlay();
        break;

    case "end":
        text_draw(_tx, _ty, "* Press Z to continue.", c_white, _px, _tw, fa_left, 18);
        break;
}

// ----- Player stats -----
text_draw(30, 394, player.name + "   LV " + string(player.lv), c_white, _px);
text_draw(200, 394, "HP", c_white, _px);
draw_bar(225, 397, 80, 11, player.hp / player.maxhp, c_yellow, c_red);
text_draw(315, 394, string(max(0, player.hp)) + " / " + string(player.maxhp), c_white, _px);
text_draw(470, 394, "INSIGHT " + string(player.insight), c_white, _px);

// ----- Buttons -----
for (var _n = 0; _n < 4; _n++) {
    var _x1 = 30 + _n * 150;
    var _y1 = 420;
    var _x2 = _x1 + 130;
    var _y2 = 460;
    var _sel = (_n == menu_index) && (state == "menu");
    var _col = _sel ? c_yellow : make_colour_rgb(255, 140, 40);
    if (state == "enemy_turn") _col = make_colour_rgb(90, 60, 30);
    draw_set_colour(_col);
    draw_rectangle(_x1, _y1, _x2, _y2, true);
    draw_rectangle(_x1 + 1, _y1 + 1, _x2 - 1, _y2 - 1, true);
    if (_sel) draw_soul(_x1 + 18, (_y1 + _y2) / 2, c_red);
    draw_text_c(_x1 + 72, _y1 + 13, buttons[_n], _col, 1);
}
