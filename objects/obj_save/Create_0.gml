/// obj_save - Create
// A BLACKBOARD: the save point. Walk up, press Z, copy the board into a notebook (scr_save).
// Place it anywhere in an overworld room (origin: bottom-centre, like the NPCs).
// The hero can't walk through it, and the talk bubble shows when he is close enough.
event_inherited();   // obj_npc: radius, blocks, near, anim_t ...
radius = 28;
