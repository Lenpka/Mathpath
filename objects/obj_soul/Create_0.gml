/// obj_soul - Create
// The player's SOUL during the enemy turn.
// It only exists inside a battle: placed anywhere else it removes itself.
if (!instance_exists(obj_battle) || !variable_global_exists("box")) { instance_destroy(); exit; }
//   mode "free"    (red):  move in all directions. Hold X to move slowly.
//   mode "gravity" (blue): falls down, UP jumps (hold for a higher jump).
default_var("mode", "free");

radius     = 3;    // hitbox, smaller than the drawn heart
move_speed = 140;  // pixels per second
grav       = 900;
jump_speed = 330;
vy         = 0;
on_floor   = false;
iframes    = 0;

// Abilities (scr_progress)
if (has_ability("inertia")) move_speed *= 1.2;            // Inertia: faster
shield    = has_ability("conservation");                    // Conservation: blocks the first hit
hurt_time = has_ability("elasticity") ? 1.5 : 0.9;          // Elasticity: longer invincibility
can_dash  = has_ability("momentum");                        // Momentum: C = dash
dash_t    = 0;     // seconds of dash left
dash_cd   = 0;     // seconds until the next dash
dash_dx   = 0;
dash_dy   = 0;

hit = function(_dmg) {
    if (iframes > 0) return;
    if (shield) {           // the shield takes the hit and breaks
        shield  = false;
        iframes = 0.5;
        return;
    }
    global.player.hp -= _dmg;
    iframes = hurt_time;
};
