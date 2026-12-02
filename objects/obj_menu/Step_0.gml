/// obj_menu - Step
if (wait > 0) { wait -= 1; exit; }
if (note_t > 0) note_t -= delta_time / 1000000;

if (keyboard_check_pressed(ord("C")) || keyboard_check_pressed(ord("X")) || keyboard_check_pressed(vk_escape)) {
    instance_destroy();
    exit;
}
var _tabs = array_length(tabs);
if (keyboard_check_pressed(ord("Q"))) { tab = (tab + _tabs - 1) mod _tabs; sel = 0; }
if (keyboard_check_pressed(ord("E")) || keyboard_check_pressed(vk_tab)) { tab = (tab + 1) mod _tabs; sel = 0; }

var _up    = keyboard_check_pressed(vk_up)    || keyboard_check_pressed(ord("W"));
var _down  = keyboard_check_pressed(vk_down)  || keyboard_check_pressed(ord("S"));
var _left  = keyboard_check_pressed(vk_left)  || keyboard_check_pressed(ord("A"));
var _right = keyboard_check_pressed(vk_right) || keyboard_check_pressed(ord("D"));
var _ok    = keyboard_check_pressed(ord("Z")) || keyboard_check_pressed(vk_enter);
var _p     = global.player;

switch (tabs[tab]) {
    case "ITEMS":
        var _n = array_length(_p.items);
        if (_n > 0) {
            if (_up)   sel = (sel + _n - 1) mod _n;
            if (_down) sel = (sel + 1) mod _n;
            if (_ok)   { note = "Items are used in battle: choose ITEM on your turn."; note_t = 2.5; }
        }
        break;

    case "SKILLS":
        if (_left)  bx = (bx + 2) mod 3;
        if (_right) bx = (bx + 1) mod 3;
        if (_up)    by = (by + 3) mod 4;
        if (_down)  by = (by + 1) mod 4;
        if (_ok) {
            var _a = ability_at(branch_names()[bx], by);
            if (has_ability(_a.id))           note = "You already know " + _a.name + ".";
            else if (!ability_can_learn(_a))  note = "Learn " + ability_at(_a.branch, _a.tier - 1).name + " first.";
            else if (skill_points() <= 0)     note = "No skill points. Gain LV, or find LITERATURE.";
            else if (ability_buy(_a))         note = "Learned " + _a.name + "!";
            note_t = 2.5;
        }
        break;

    case "BOOKS":
        var _nb = array_length(_p.books);
        if (_nb > 0) {
            if (_up)   sel = (sel + _nb - 1) mod _nb;
            if (_down) sel = (sel + 1) mod _nb;
            if (_ok) {
                var _bk = book_get(_p.books[sel]);
                switch (book_status(_bk)) {
                    case "ready":
                        var _bid = _bk.id;
                        instance_destroy();
                        study_open(_bid);   // STUDY NOW / LATER, then the exam
                        exit;
                    case "locked":
                        var _ba = ability_get(_bk.ability);
                        note = "Too advanced: learn " + ability_at(_ba.branch, _ba.tier - 1).name + " first.";
                        break;
                    case "learned": note = "You already mastered this one."; break;
                    default:        note = "A book to read, nothing to learn."; break;
                }
                note_t = 2.5;
            }
        }
        break;

    case "NOTES":
        if (_ok) {
            instance_destroy();
            instance_create_depth(0, 0, -12000, obj_saveui, { mode: "load" });
            exit;
        }
        break;
}
