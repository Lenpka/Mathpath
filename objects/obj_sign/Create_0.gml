/// obj_sign - Create
// Something to READ, or a spot that starts a talk by itself (a little cutscene).
// It is an obj_npc too, so it uses the same dialogues (scr_my_dialogues).
// Creation Code examples (double-click the instance in the room editor):
//     talk = "notice_board";                       // a signpost: stand next to it, press Z
//     talk = "blackboard"; hidden = true;          // invisible: put it over a blackboard drawn
//                                                  //   with tiles and stretch it to the same size
//     talk = "first_day"; hidden = true; auto = true;   // starts when the hero steps in (once)
//     once = false;                                // auto: every time he steps in
event_inherited();
radius = 10;   // how far outside its box you can still read it (pixels)

/// Reading: the hero's feet are in the box or close to it.
in_reach = function(_px, _py) {
    return point_in_rectangle(_px, _py, bbox_left - radius, bbox_top - radius, bbox_right + radius, bbox_bottom + radius + 4);
};
