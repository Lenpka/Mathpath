/// obj_door - Create
// A portal to another room. Children set `target` (see obj_door_math, obj_door_university).
// You arrive in the target room in front of the portal there that leads back here,
// so to connect two rooms just put one portal in each.
// All of these can also be set per instance in the room editor (Creation Code), which runs after this.
target      = -1;
tag         = "";  // two portals between the same rooms? give each pair its own tag ("vent", "back_door")
arrive_dx   = 0;   // where you stand when you come OUT of this portal, relative to it
arrive_dy   = 30;  // (30 below = in front of a door in a north wall)
image_speed = 1;
depth       = -y;

/// Are the hero's feet at (_px, _py) in the trigger zone? Scales with the instance,
/// so stretching it in the room editor makes the zone wider / taller.
touches = function(_px, _py) {
    return abs(_px - x) < 12 * abs(image_xscale)
        && _py > y - 16 * abs(image_yscale) && _py < y + 6 * abs(image_yscale);
};
