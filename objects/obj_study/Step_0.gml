/// obj_study - Step
if (is_undefined(book)) { instance_destroy(); exit; }
if (wait > 0) { wait -= 1; exit; }
var _ok   = keyboard_check_pressed(ord("Z")) || keyboard_check_pressed(vk_enter);
var _back = keyboard_check_pressed(ord("X")) || keyboard_check_pressed(vk_escape);
var _up   = keyboard_check_pressed(vk_up)   || keyboard_check_pressed(ord("W"));
var _down = keyboard_check_pressed(vk_down) || keyboard_check_pressed(ord("S"));

switch (phase) {
    case "ask":
        var _status = book_status(book);
        if (_status != "ready") {           // nothing to study: just reading
            if (_ok || _back) instance_destroy();
            break;
        }
        if (_up || _down) choice = 1 - choice;
        if (_back || (_ok && choice == 1)) {
            toast("\"" + book.title + "\" is in your BOOKS (C). Study it when you're ready.");
            instance_destroy();
        } else if (_ok) {
            var _rules = study_rules(book);
            q_total = _rules.questions;
            q_time  = _rules.seconds;
            q_num   = 0;
            phase   = "exam";
            next_question();
        }
        break;

    case "exam":
        t_left -= delta_time / 1000000;
        if (t_left <= 0) { fail("Time's up!"); break; }
        var _n = array_length(q.options);
        if (_up)   sel = (sel + _n - 1) mod _n;
        if (_down) sel = (sel + 1) mod _n;
        if (_ok) {
            var _o = q.options[sel];
            if (_o.correct) {
                q_num += 1;
                if (q_num >= q_total) {
                    var _a = ability_get(book.ability);
                    ability_learn(_a.id);
                    phase  = "result";
                    passed = true;
                    result = "You mastered \"" + book.title + "\"!\n\nYou learned " + _a.name + ": " + _a.desc;
                } else {
                    next_question();
                }
            } else {
                fail("Wrong: \"" + _o.text + "\"\n" + _o.explain);
            }
        }
        break;

    default: // "result"
        if (_ok || _back) instance_destroy();
        break;
}
