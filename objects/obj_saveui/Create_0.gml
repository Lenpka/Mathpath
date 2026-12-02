/// obj_saveui - Create
// The NOTEBOOKS screen (see scr_save). `mode` is passed when it is created:
//   "save"   at a blackboard (obj_save): pick NOTEBOOK I-III to copy the board into
//   "load"   from the C menu (tab NOTES): pick any page to go back to
//   "title"  when the game starts and something was ever written: a page, or NEW PROOF
// Arrows choose, Z picks, X / C / Esc close (not on the start screen).
// (the GUI is a 480 x 320 grid, set up by obj_display)
default_var("mode", "load");
wait        = 1;      // ignore the key that opened it
confirm     = false;  // asking "write over / go back to this page?"
msg         = "";     // a short reply at the bottom
msg_t       = 0;
msg_qed     = false;  // draw the Q.E.D. tombstone after the reply
close_after = false;  // the reply ends the screen
anim_t      = 0;
save_cache_clear();   // read the files fresh

// rows: slot numbers (0 = scratch paper), -1 = NEW PROOF
rows = [];
if (mode != "save") array_push(rows, 0);
for (var _s = 1; _s <= SAVE_SLOTS; _s++) array_push(rows, _s);
if (mode == "title") array_push(rows, -1);

// the cursor starts on the newest page (save: the newest notebook, else NOTEBOOK I)
sel = 0;
var _latest = -1, _when = -1;
for (var _r = 0; _r < array_length(rows); _r++) {
    if (rows[_r] < 0) continue;
    var _pk = save_peek(rows[_r]);
    if (is_undefined(_pk)) continue;
    var _m0 = _pk.data[$ "meta"];
    var _t  = is_struct(_m0) ? (_m0[$ "date"] ?? 0) : 0;
    if (is_numeric(_t) && _t > _when) { _when = _t; _latest = _r; }
}
if (_latest >= 0) sel = _latest;

/// One page's summary for drawing: { empty, title, lv, line, backup }
page_info = function(_slot) {
    var _pk = save_peek(_slot);
    if (is_undefined(_pk)) return { empty: true, title: save_slot_title(_slot), lv: "", line: "", backup: false };
    var _m = _pk.data[$ "meta"];
    if (!is_struct(_m)) _m = {};
    var _line = string(_m[$ "place"] ?? "?") + "   " + time_text(_m[$ "playtime"] ?? 0)
              + "   " + save_date_text(_m[$ "date"] ?? 0);
    return { empty: false, title: save_slot_title(_slot), lv: "LV " + string(_m[$ "lv"] ?? 1),
             line: _line, backup: _pk.backup };
};

say = function(_text, _close, _qed = false) {
    msg         = _text;
    msg_t       = _close ? 1.4 : 1.6;
    close_after = _close;
    msg_qed     = _qed;
};

/// Z on a row.
pick = function() {
    var _slot = rows[sel];
    if (_slot == -1) {                                   // NEW PROOF (start screen)
        instance_destroy();
        toast("A fresh start from the axioms. Your notebooks stay on the shelf.");
        return;
    }
    var _has = !is_undefined(save_peek(_slot));
    if (mode == "save") {
        if (_has) confirm = true; else act();
        return;
    }
    if (!_has) { say("This page is empty.", false); return; }
    if (mode == "title") act(); else confirm = true;
};

/// Do it: write (save) or go back to the page (load / title).
act = function() {
    var _slot = rows[sel];
    if (mode == "save") {
        if (save_write(_slot)) say("Copied into " + save_slot_title(_slot) + ".   Q.E.D.", true, true);
        else say("The page tore: it could not be written. (Is the disk full?)", false);
        return;
    }
    if (!save_load(_slot)) say("The page can't be read any more.", false);
};
