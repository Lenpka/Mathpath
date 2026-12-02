/// obj_menu - Create
// Pause menu (C in the overworld). Q / E (or Tab) switch tabs, arrows choose,
// Z uses / learns, C / X / Esc close. The world stops while it is open (game_paused()).
// (the GUI is a 480 x 320 grid, set up by obj_display)
tabs = ["ITEMS", "SKILLS", "BOOKS", "STATS", "NOTES"];
tab  = 0;
sel  = 0;     // list position (ITEMS, BOOKS)
bx   = 0;     // SKILLS: branch column 0..2
by   = 0;     // SKILLS: tier row 0..3
note = "";    // a short reply after pressing Z
note_t = 0;
wait = 1;     // ignore input on the first step (the key that opened the menu)
