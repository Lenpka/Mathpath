/// obj_battle - Create
// =====================================================================
//  MATHPATH ENGINE - Battle controller
//  Turn loop:  text -> menu -> FIGHT / ACT / ITEM / SPARE -> text
//              -> enemy_turn (dodge in the box) -> menu -> ...
//  Controls:   arrows move, Z/Enter confirm, X/Shift back
// =====================================================================

if (!variable_global_exists("player")) player_init();
if (!variable_global_exists("encounter")) global.encounter = "polynomius";

enemy  = enemy_create(global.encounter);
global.battle_enemy = enemy;              // the music player picks the battle track from it
music_ensure();
display_ensure();
with (obj_music) last_room = -1;          // (re)start the battle track, also after GAME OVER
player = global.player;

buttons    = ["FIGHT", "ACT", "ITEM", "SPARE"];
menu_index = 0;
list_index = 0;

text_queue = [];
text_full  = "";
text_pos   = 0;
text_next  = "menu";

quiz       = undefined;
quiz_index = 0;

speech_full = "";   // what the enemy says before its attack (speech bubble, enemy.speech_line())
speech_pos  = 0;

attack       = undefined;
attack_time  = 0;
attack_delay = 0;

// Anti-camping: a soul that stays (almost) still gets a mine under it.
camp_x      = 0;
camp_y      = 0;
camp_t      = 0;
camp_limit  = 0.9;   // seconds of standing still before a mine appears
camp_warned = false; // the first mine also shows a warning popup

fight_pos   = -1;
fight_speed = 1.8;

anim_t       = 0;
enemy_shake  = 0;
popup_text   = "";
popup_timer  = 0;
popup_col    = c_white;

// Battle box: wide for text and menus, smaller for dodging
box_menu   = { x1: 20, y1: 250, x2: 620, y2: 385 };
box_target = { x1: box_menu.x1, y1: box_menu.y1, x2: box_menu.x2, y2: box_menu.y2 };
global.box = { x1: box_menu.x1, y1: box_menu.y1, x2: box_menu.x2, y2: box_menu.y2 };

state = "text";

// ---------------------------------------------------------------------
//  Helpers
// ---------------------------------------------------------------------

set_box = function(_x1, _y1, _x2, _y2) {
    box_target.x1 = _x1;
    box_target.y1 = _y1;
    box_target.x2 = _x2;
    box_target.y2 = _y2;
};

/// Show one or more lines of text, then switch to state _next.
show_text = function(_lines, _next) {
    if (!is_array(_lines)) _lines = [_lines];
    text_queue = [];
    for (var _i = 0; _i < array_length(_lines); _i++) array_push(text_queue, _lines[_i]);
    text_next = _next;
    state = "text";
    next_line();
};

next_line = function() {
    if (array_length(text_queue) == 0) {
        go_state(text_next);
        return;
    }
    text_full = "* " + string(text_queue[0]);
    array_delete(text_queue, 0, 1);
    text_pos = 0;
};

go_state = function(_s) {
    switch (_s) {
        case "menu":
            set_box(box_menu.x1, box_menu.y1, box_menu.x2, box_menu.y2);
            state = "menu";
            break;
        case "enemy_turn":
            // something to say first? a speech bubble, Z continues to the attack
            var _say = enemy.speech_line();
            if (is_string(_say) && _say != "") {
                speech_full = _say;
                speech_pos  = 0;
                state = "speech";
            } else {
                start_enemy_turn();
            }
            break;
        default:
            state = _s;
    }
};

/// MERCY needed to SPARE (Q.E.D. lowers it)
spare_need = function() { return has_ability("qed") ? 75 : 100; };

popup = function(_text, _col) {
    popup_text  = _text;
    popup_col   = _col;
    popup_timer = 1;
};

start_enemy_turn = function() {
    attack = enemy.make_attack();
    var _cx = 320, _cy = 318;
    set_box(_cx - attack.box_w / 2, _cy - attack.box_h / 2, _cx + attack.box_w / 2, _cy + attack.box_h / 2);
    instance_create_depth(_cx, _cy, -20, obj_soul, { mode: enemy.soul_mode });
    camp_x = _cx;
    camp_y = _cy;
    camp_t = 0;
    attack_time  = 0;
    attack_delay = 0.35; // let the box shrink first
    attack.time  = 0;
    if (has_ability("visualization")) attack.guide = true; // always see where it goes
    attack.begin_attack();
    state = "enemy_turn";
};

/// Standing still is never safe: after camp_limit seconds in (almost) the same
/// spot, a mine appears under the soul and explodes after a short fuse.
camp_step = function(_dt) {
    var _soul = instance_find(obj_soul, 0);
    if (_soul == noone) return;
    if (point_distance(_soul.x, _soul.y, camp_x, camp_y) > 20) {
        camp_x = _soul.x;
        camp_y = _soul.y;
        camp_t = 0;
        return;
    }
    camp_t += _dt;
    if (camp_t >= camp_limit) {
        var _dmg = enemy.atk;
        bullet_spawn(_soul.x, _soul.y, { kind: "mine", fuse: 0.55, blast: 22, damage: _dmg,
                                         colour: make_colour_rgb(255, 120, 60) });
        camp_t = 0;
        if (!camp_warned) {
            popup("DON'T STAND STILL!", c_orange);
            camp_warned = true;
        }
    }
};

end_enemy_turn = function() {
    bullet_clear();
    with (obj_soul) instance_destroy();
    attack = undefined;
    enemy.turns += 1;
    go_state("menu");
};

deal_damage = function(_acc) {
    var _dmg = max(1, round(player.atk * (0.25 + 0.75 * _acc) * random_range(0.9, 1.1)));
    if (_acc > 0.92) _dmg = round(_dmg * 1.3); // perfect hit
    if (has_ability("exothermic")) _dmg = round(_dmg * 1.3);
    enemy.hp = max(0, enemy.hp - _dmg);
    enemy_shake = 0.4;
    popup(string(_dmg), c_red);
    if (enemy.hp <= 0) finish_battle("defeated");
    else show_text(["You hit " + enemy.name + " for " + string(_dmg) + " damage.", enemy.hurt_line()], "enemy_turn");
};

do_act = function(_act) {
    var _res = _act.run(enemy);
    if (is_struct(_res) && variable_struct_exists(_res, "question")) {
        quiz = _res;
        quiz_index = 0;
        if (has_ability("estimation") && array_length(quiz.options) > 2) { // cross out one wrong answer
            var _wrong = [];
            for (var _w = 0; _w < array_length(quiz.options); _w++) if (!quiz.options[_w].correct) array_push(_wrong, _w);
            if (array_length(_wrong) > 0) array_delete(quiz.options, _wrong[irandom(array_length(_wrong) - 1)], 1);
        }
        state = "quiz";
    } else {
        show_text(_res, "enemy_turn");
    }
};

answer_quiz = function() {
    var _opt    = quiz.options[quiz_index];
    var _before = enemy.mercy;
    var _lines  = [_opt.correct ? "Correct!" : "Not quite...", _opt.explain];
    lines_append(_lines, quiz.on_answer(enemy, _opt.correct));
    if (_opt.correct && has_ability("rigor") && enemy.mercy > _before) enemy.add_mercy(16); // Rigor: +50% instead of +34%
    if (_before < spare_need() && enemy.mercy >= spare_need()) array_push(_lines, enemy.name + " can now be SPARED!");
    quiz = undefined;
    show_text(_lines, "enemy_turn");
};

use_item = function(_i) {
    var _it     = player.items[_i];
    var _before = player.hp;
    var _heal   = has_ability("catalyst") ? round(_it.heal * 1.5) : _it.heal;
    player.hp = min(player.maxhp, player.hp + _heal);
    array_delete(player.items, _i, 1);
    show_text(["You used the " + _it.name + ". " + _it.text,
               "You recovered " + string(player.hp - _before) + " HP."], "enemy_turn");
};

try_spare = function() {
    if (enemy.mercy >= spare_need()) finish_battle("spared");
    else show_text(enemy.name + " isn't ready to be spared. (MERCY " + string(floor(enemy.mercy)) + "% of " + string(spare_need()) + "%)", "enemy_turn");
};

finish_battle = function(_how) {
    bullet_clear();
    with (obj_soul) instance_destroy();
    attack = undefined;
    battle_mark_cleared(); // an overworld enemy stays gone after this
    battle_won_talk(_how); // flag "won_<id>", and the dialogue for afterwards (scr_dialogue)
    music_jingle("mus_victory");
    var _lines;
    if (_how == "spared") {
        player.insight += enemy.insight_reward;
        _lines = ["You SPARED " + enemy.name + "!", enemy.spare_text,
                  "You gained " + string(enemy.insight_reward) + " INSIGHT."];
    } else {
        player.exp += 10;
        _lines = [enemy.name + " was defeated.", enemy.defeat_text,
                  "You gained 10 EXP... and 0 INSIGHT."];
    }
    var _lv_before = player.lv;
    player_update_stats();
    if (player.lv > _lv_before) {
        array_push(_lines, "Your LV rose to " + string(player.lv) + "! +" + string(player.lv - _lv_before)
                         + " skill point. (Press C in the overworld to learn abilities.)");
    }
    if (has_ability("synthesis")) { // Synthesis: brew an item
        var _brew = item_random_name();
        if (item_add(_brew)) array_push(_lines, "Synthesis! You brewed a " + _brew + ".");
    }
    show_text(_lines, "end");
};

game_over = function() {
    bullet_clear();
    with (obj_soul) instance_destroy();
    attack = undefined;
    music_jingle("mus_gameover");
    state = "gameover";
};

/// ACT and ITEM menus: a list in 2 columns x 5 rows per page, with the heart cursor.
/// Any number of entries works: more than 10 go on further pages (PAGE 1/2 ...).
list_cols = 2;
list_rows = 5;

/// Move the cursor: LEFT / RIGHT = next / previous entry, UP / DOWN = row above / below.
list_move = function(_n, _left, _right, _up, _down) {
    if (_n <= 0) return;
    var _i = list_index;
    if (_left)  _i -= 1;
    if (_right) _i += 1;
    if (_up)    _i -= list_cols;
    if (_down)  _i += list_cols;
    list_index = ((_i mod _n) + _n) mod _n;
};

draw_list = function(_labels, _x, _y, _w) {
    var _n    = array_length(_labels);
    var _per  = list_cols * list_rows;
    var _page = list_index div _per;
    var _cw   = _w / list_cols;
    var _px   = room_text_px();
    for (var _j = 0; _j < _per; _j++) {
        var _i = _page * _per + _j;
        if (_i >= _n) break;
        var _lx = _x + (_j mod list_cols) * _cw;
        var _ly = _y + (_j div list_cols) * 20;
        if (_i == list_index) draw_soul(_lx + 6, _ly + 8, c_red);
        text_draw(_lx + 20, _ly, "* " + _labels[_i], (_i == list_index) ? c_yellow : c_white, _px);
    }
    var _pages = ceil(_n / _per);
    if (_pages > 1) {
        text_draw(_x + _w, _y + list_rows * 20, "PAGE " + string(_page + 1) + "/" + string(_pages) + "  (UP/DOWN)",
                  c_gray, _px, 0, fa_right);
    }
};

// ---------------------------------------------------------------------
show_text(enemy.intro, "menu");
