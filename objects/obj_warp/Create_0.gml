/// obj_warp - Create
// An INVISIBLE portal: a door, vent, hole, stairs... drawn with tiles, with this placed over it.
// In the room editor it shows the portal sprite so you can see it; in the game nothing is drawn.
// Its zone is exactly the box you see in the editor: stretch it (scale) over the floor
// in front of the door / vent; the hero warps when his feet step into it.
// Set the rest per instance in the room editor (double-click it -> Creation Code), e.g.
//     target    = rm_vents;
//     tag       = "vent";    // only needed when two portals lead to the same room
//     arrive_dx = 30;        // where you come out of THIS one when you come back
//     arrive_dy = -16;
event_inherited();
visible = false;

touches = function(_px, _py) {
    return point_in_rectangle(_px, _py, bbox_left, bbox_top, bbox_right, bbox_bottom);
};
