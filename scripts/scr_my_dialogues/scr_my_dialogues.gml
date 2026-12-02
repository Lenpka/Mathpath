// =====================================================================
//  MY DIALOGUES - write your conversations here (the constructor is in scr_dialogue)
// ---------------------------------------------------------------------
//  1. Write a dialogue("id", [ ...steps... ]) below.
//  2. Put an obj_npc (a person) or obj_sign (a signpost / invisible zone) in a room.
//  3. Double-click it -> Creation Code:   talk = "id";
//  4. In the game: walk up to it and press Z.
//
//  Steps:  say(who, text)  narrate(text)  ask_player(who, question, [reply(...), ...])
//          set_flag  if_flag  if_check  give_item  start_fight  jump_to  npc_leave
//          run_code  end_talk            (all explained at the top of scr_dialogue)
//  Text:   "x^2", "sqrt(2)", "$\\frac{a}{b}$" are typeset like in battles.
//          An array of strings = several boxes in a row.
// =====================================================================

function my_dialogues() {

    // ----- who speaks: portrait (any sprite: its top square is shown) and name colour -----
    speaker("PROF. LEMMA", { portrait: spr_npc_professor, colour: make_colour_rgb(120, 220, 255) });
    speaker("YOU",         { portrait: spr_young_man_idle_s, colour: c_yellow });

    // -----------------------------------------------------------------
    //  PROF. LEMMA - an obj_npc with Creation Code   talk = "professor";
    //  First meeting, then a menu you can come back to, a test fight,
    //  and a different ending for sparing or defeating his wraith.
    // -----------------------------------------------------------------
    dialogue("professor", [
        if_flag("talked_professor",
            [   // met him before
                say("PROF. LEMMA", "Back again? Good. Curiosity is the first step of every proof."),
                jump_to("professor_menu")
            ],
            [   // the first time
                say("PROF. LEMMA", [
                    "Ah, a new student! Welcome to the university.",
                    "I am Professor Lemma. I teach... well, everything that has a proof."
                ]),
                say("YOU", "Nice to meet you, professor."),
                say("PROF. LEMMA", "Misconceptions roam these halls. You defeat them with understanding, not force."),
                jump_to("professor_menu")
            ])
    ]);

    dialogue("professor_menu", [
        ask_player("PROF. LEMMA", "What can I do for you?", [
            reply("How do I win?", [
                say("PROF. LEMMA", [
                    "Use ACT to answer an enemy's questions. Every right answer raises its MERCY.",
                    "At 100% MERCY you can SPARE it. That gives INSIGHT, the best kind of knowledge."
                ]),
                jump_to("professor_menu")
            ]),
            reply("How am I doing?", [
                run_code(function(_npc) {
                    return "He looks at your notes: LV " + string(global.player.lv) + ", "
                         + string(global.player.insight) + " INSIGHT, " + string(global.player.exp) + " EXP.";
                }),
                if_check(function() { return global.player.insight >= global.player.exp; },
                    [ say("PROF. LEMMA", "Excellent! You understand more than you fight.") ],
                    [ say("PROF. LEMMA", "Spare more enemies. Understanding is worth more than EXP.") ]),
                jump_to("professor_menu")
            ]),
            reply("Test me!", [
                if_flag("won_sinus",
                    [ say("PROF. LEMMA", "You already faced my wraith. That's enough testing for today!") ],
                    [ say("PROF. LEMMA", "Let's see what you've learned. Here comes my SINUS WRAITH!"),
                      start_fight("sinus", { after: "professor_after" }) ])
            ]),
            reply("Goodbye", [
                say("PROF. LEMMA", "Off you go. And remember: always check your units!")
            ])
        ])
    ]);

    // plays after the fight above is won (start_fight's `after`)
    dialogue("professor_after", [
        if_flag("won_sinus",
            [   // "won_sinus" is "spared"
                say("PROF. LEMMA", "You SPARED it! You understood the sine instead of breaking it."),
                say("PROF. LEMMA", "Here, you've earned this."),
                give_item("Textbook Summary")
            ],
            [   // "won_sinus" is "defeated"
                say("PROF. LEMMA", "Hmm. You won... by force. It works, but you didn't learn much from it.")
            ],
            "spared")
    ]);

    // -----------------------------------------------------------------
    //  A HALL MONITOR - an obj_npc with Creation Code
    //      talk = "monitor";  sprite_index = spr_young_man_idle_s;
    //  Answer right and he steps aside for good (npc_leave).
    // -----------------------------------------------------------------
    dialogue("monitor", [
        say("HALL MONITOR", "Halt! Only students who know their derivatives may pass."),
        ask_player("HALL MONITOR", "What is the derivative of x^2?", [
            reply("2x",  [ say("HALL MONITOR", "Correct! Go ahead."), set_flag("monitor_passed"), npc_leave() ]),
            reply("x^2", [ say("HALL MONITOR", "Nope. That's x^2 again. Read a book and come back.") ]),
            reply("2",   [ say("HALL MONITOR", "Close, but the x is missing. Come back when you know it.") ])
        ])
    ]);

    // -----------------------------------------------------------------
    //  Things to read - obj_sign with Creation Code   talk = "notice_board";
    // -----------------------------------------------------------------
    dialogue("notice_board", [
        narrate([
            "A notice board.",
            "LOST: one constant of integration. If found, please add +C to your answer."
        ])
    ]);

    dialogue("coffee_machine", [
        if_flag("got_coffee",
            [ narrate("The coffee machine is empty. Somebody drank it all.") ],
            [ narrate("A coffee machine. One cup is left."),
              ask_player("", "Take it?", [
                  reply("Yes", [ give_item("Coffee"), set_flag("got_coffee") ]),
                  reply("No")
              ]) ])
    ]);

    // -----------------------------------------------------------------
    //  A little cutscene - an invisible obj_sign over the floor, Creation Code
    //      talk = "first_day"; hidden = true; auto = true;
    //  It starts by itself the first time the hero steps in.
    // -----------------------------------------------------------------
    dialogue("first_day", [
        narrate("The hall smells of chalk and coffee."),
        say("YOU", "First day at the university. Let's find Professor Lemma.")
    ]);
}
