/// obj_npc - Create
// Someone to talk to: walk up and press Z. A bubble shows above them when you are close enough.
// Set per instance in the room editor (double-click it -> Creation Code), e.g.
//     talk = "professor";                      // which dialogue (scr_my_dialogues)
//     sprite_index = spr_young_man_idle_s;     // another look: any sprite, origin bottom-centre
//     blocks = false;                          // the hero may walk through them
//     radius = 40;                             // talk from further away (pixels)
// A dialogue can make them leave for good (npc_leave, or start_fight with remove: true).
talk        = "";
radius      = 26;      // how close the hero's feet must be (pixels)
blocks      = true;    // the hero can't walk through
hidden      = false;   // true: nothing is drawn (a zone over tiles, see obj_sign)
auto        = false;   // true: the talk starts by itself when the hero steps into the box
once        = true;    // auto: only the first time (until a new game)
near        = false;   // the hero is close enough: the bubble shows
inside      = false;   // auto: the hero is in the box (it starts only when he steps in)
save_key    = "";
was_paused  = false;   // a menu / book / talk closed this frame: its key press must not start a talk
anim_t      = random(10);
image_speed = 1;
depth       = -y;

/// Can the hero (feet at _px, _py) talk from there?
in_reach = function(_px, _py) {
    return point_distance(x, y - 4, _px, _py) < radius;
};

/// Is the hero (feet at _px, _py) inside the box? (auto)
touches = function(_px, _py) {
    return point_in_rectangle(_px, _py, bbox_left, bbox_top, bbox_right, bbox_bottom);
};
