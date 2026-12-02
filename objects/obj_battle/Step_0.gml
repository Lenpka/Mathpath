/// obj_battle - Step
var _dt = 1 / game_get_speed(gamespeed_fps);
anim_t += _dt;
if (enemy_shake > 0) enemy_shake -= _dt;
if (popup_timer > 0) popup_timer -= _dt;

// Smoothly resize the battle box
var _k = 0.25;
global.box.x1 = lerp(global.box.x1, box_target.x1, _k);
global.box.y1 = lerp(global.box.y1, box_target.y1, _k);
global.box.x2 = lerp(global.box.x2, box_target.x2, _k);
global.box.y2 = lerp(global.box.y2, box_target.y2, _k);

var _ok    = keyboard_check_pressed(ord("Z")) || keyboard_check_pressed(vk_enter);
var _back  = keyboard_check_pressed(ord("X")) || keyboard_check_pressed(vk_shift) || keyboard_check_pressed(vk_backspace);
var _left  = keyboard_check_pressed(vk_left);
var _right = keyboard_check_pressed(vk_right);
var _up    = keyboard_check_pressed(vk_up);
var _down  = keyboard_check_pressed(vk_down);

switch (state) {

    case "text":
        var _len = string_length(text_full);
        if (text_pos < _len) {
            text_pos = min(_len, text_pos + 1.5);
            if (_ok || _back) text_pos = _len; // skip typing
        } else if (_ok) {
            next_line();
        }
        break;

    case "menu":
        if (_left)  menu_index = (menu_index + 3) mod 4;
        if (_right) menu_index = (menu_index + 1) mod 4;
        if (_ok) {
            switch (menu_index) {
                case 0: // FIGHT
                    fight_pos = -1;
                    state = "fight";
                    break;
                case 1: // ACT
                    list_index = 0;
                    state = "act";
                    break;
                case 2: // ITEM
                    if (array_length(player.items) == 0) show_text("Your bag is empty.", "menu");
                    else { list_index = 0; state = "item"; }
                    break;
                case 3: // SPARE
                    try_spare();
                    break;
            }
        }
        break;

    case "act":
        list_move(array_length(enemy.acts), _left, _right, _up, _down);
        if (_back)    state = "menu";
        else if (_ok) do_act(enemy.acts[list_index]);
        break;

    case "item":
        list_move(array_length(player.items), _left, _right, _up, _down);
        if (_back)    state = "menu";
        else if (_ok) use_item(list_index);
        break;

    case "quiz":
        var _nq = array_length(quiz.options);
        if (_up)   quiz_index = (quiz_index + _nq - 1) mod _nq;
        if (_down) quiz_index = (quiz_index + 1) mod _nq;
        if (_ok) answer_quiz();
        break;

    case "fight":
        fight_pos += fight_speed * _dt;
        if (_ok) {
            deal_damage(1 - min(1, abs(fight_pos)));
        } else if (fight_pos > 1.1) {
            popup("MISS", c_ltgray);
            show_text("You missed!", "enemy_turn");
        }
        break;

    case "speech":
        var _sl = string_length(speech_full);
        if (speech_pos < _sl) {
            speech_pos = min(_sl, speech_pos + 40 * _dt);
            if (_ok || _back) speech_pos = _sl; // skip typing
        } else if (_ok) {
            start_enemy_turn();
        }
        break;

    case "enemy_turn":
        if (attack_delay > 0) { attack_delay -= _dt; break; }
        attack_time += _dt;
        attack.time = attack_time;
        attack.step(attack_time, _dt);
        camp_step(_dt);
        if (player.hp <= 0) { game_over(); break; }
        if (attack_time >= attack.duration) end_enemy_turn();
        break;

    case "end":
        if (_ok) room_goto(battle_return_room()); // back to the overworld, or the test menu
        break;

    case "gameover":
        if (_ok) {
            player_refresh();
            room_restart();
        } else if (keyboard_check_pressed(ord("X")) && battle_return_room() != rm_select) {
            var _page = save_latest();             // back to your notes (scr_save)
            if (_page != -1) save_load(_page);
        }
        break;
}
