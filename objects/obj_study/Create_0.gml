/// obj_study - Create
// Studying a book (see scr_study). Phases:
//   "ask"    STUDY NOW / LATER
//   "exam"   questions one after another; one mistake or a timeout fails
//   "result" passed or failed; Z closes
// (the GUI is a 480 x 320 grid, set up by obj_display)
book    = undefined;   // set by study_open()
phase   = "ask";
choice  = 0;           // ask: 0 = study now, 1 = later
q       = undefined;   // the current question
q_num   = 0;           // questions answered right so far
q_total = 3;
q_time  = 20;
t_left  = 0;
sel     = 0;
result  = "";
passed  = false;
wait    = 1;           // ignore the key press that opened this window

next_question = function() {
    q      = study_question(book.branch);
    sel    = 0;
    t_left = q_time;
};

fail = function(_why) {
    phase  = "result";
    passed = false;
    result = _why + "\n\nThe book stays in your BOOKS (C). Study again whenever you're ready.";
};
