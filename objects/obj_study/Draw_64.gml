/// obj_study - Draw GUI
if (is_undefined(book)) exit;
draw_set_alpha(0.92);
draw_set_colour(make_colour_rgb(12, 10, 26));
draw_rectangle(24, 24, 456, 296, false);
draw_set_alpha(1);
draw_set_colour(c_white);
draw_rectangle(24, 24, 456, 296, true);
var _bc = [make_colour_rgb(190, 110, 255), make_colour_rgb(110, 170, 255), make_colour_rgb(110, 230, 140)];
var _col = _bc[max(0, array_get_index(branch_names(), book.branch))];
ui_text(36, 34, book.title, _col, 2, 410);
ui_text(36, 52, branch_title(book.branch) + " LITERATURE", c_gray);

switch (phase) {
    case "ask":
        ui_text(36, 70, book.text, c_ltgray, 1, 410);
        var _status = book_status(book);
        var _a = ability_get(book.ability);
        if (_status == "read") {
            ui_text(36, 120, "A book to read, nothing to learn.", c_white);
            ui_text(36, 270, "Z: CLOSE", c_gray);
        } else if (_status == "learned") {
            ui_text(36, 120, "You already mastered it (" + _a.name + ").", c_yellow);
            ui_text(36, 270, "Z: CLOSE", c_gray);
        } else if (_status == "locked") {
            ui_text(36, 110, "It teaches " + _a.name + ": " + _a.desc, c_white, 1, 410);
            ui_text(36, 130, "TOO ADVANCED: learn " + ability_get(ability_at(_a.branch, _a.tier - 1).id).name + " first.", c_orange, 1, 410);
            ui_text(36, 270, "It is kept in your BOOKS (C).   Z: CLOSE", c_gray);
        } else {
            var _rules = study_rules(book);
            ui_text(36, 110, "It teaches " + _a.name + ": " + _a.desc, c_white, 1, 410);
            ui_text(36, 132, "STUDYING IS HARD: " + string(_rules.questions) + " questions in a row, "
                           + string(_rules.seconds) + " s each. One mistake and you fail.", c_orange, 1, 410);
            ui_text(56, 176, ((choice == 0) ? "> " : "  ") + "STUDY NOW", (choice == 0) ? c_yellow : c_white, 2);
            ui_text(56, 196, ((choice == 1) ? "> " : "  ") + "LATER", (choice == 1) ? c_yellow : c_white, 2);
            ui_text(36, 270, "UP/DOWN: CHOOSE   Z: OK   X: LATER", c_gray);
        }
        break;

    case "exam":
        ui_text(36, 66, "QUESTION " + string(q_num + 1) + " / " + string(q_total), c_white, 2);
        var _frac = clamp(t_left / q_time, 0, 1);
        draw_set_colour(c_dkgray);
        draw_rectangle(260, 68, 444, 76, false);
        draw_set_colour((_frac > 0.3) ? c_lime : c_red);
        draw_rectangle(260, 68, 260 + 184 * _frac, 76, false);
        ui_text(36, 88, q.question, c_aqua, 1, 410);
        for (var _i = 0; _i < array_length(q.options); _i++) {
            ui_text(44, 170 + _i * 18, ((_i == sel) ? "> " : "  ") + q.options[_i].text, (_i == sel) ? c_yellow : c_white, 1, 400);
        }
        ui_text(36, 270, "UP/DOWN: CHOOSE   Z: ANSWER", c_gray);
        break;

    default:
        ui_text(36, 76, passed ? "PASSED!" : "FAILED", passed ? c_yellow : c_red, 3);
        ui_text(36, 106, result, c_white, 1, 410);
        ui_text(36, 270, "Z: CLOSE", c_gray);
        break;
}
