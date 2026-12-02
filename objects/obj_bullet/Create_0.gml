/// obj_bullet - Create
// Generic bullet. Variables come from bullet_spawn(x, y, { ... }).
if (!instance_exists(obj_battle) || !variable_global_exists("box")) { instance_destroy(); exit; }
//   kind "graph":   rides y = f(u) inside the box (expr, attack, u, du, u_end, xs, ys)
//   kind "physics": moves with velocity + acceleration (vx, vy, ax, ay), px/s
//   kind "field":   like physics, plus acceleration from attack.field_accel (Coulomb)
//   kind "osc":     y = anchor_y + amp * sin(omega * life + phase), x stays put
//   kind "eq":      like physics, but bounces inside its side of attack.divider_x
//   kind "orb":     rides an orbital: local_a along the axis, local_p along the node (attack.angle)
//   kind "polar":   circles the box centre: radius r (+vr px/s), angle a (+va deg/s)
//   kind "mine":    a warning ring for `fuse` seconds, then a blast of radius `blast`
//   glyph:          draw this text (e.g. "0", "1") instead of a dot
//   stop_curve:     (physics) 1 = disappears when it falls below attack.curve_y(x),
//                   -1 = disappears when it rises above it (AttackPoly "band")
default_var("kind", "physics");
default_var("radius", 4);
default_var("damage", 3);
default_var("colour", c_white);
default_var("label", "");
default_var("vx", 0);
default_var("vy", 0);
default_var("ax", 0);
default_var("ay", 0);
default_var("kill_floor", false);
default_var("u", 0);
default_var("du", 1);
default_var("u_end", 3);
default_var("xs", 50);
default_var("ys", 50);
default_var("r", 0);
default_var("vr", 0);
default_var("a", 0);
default_var("va", 0);
default_var("glyph", "");
default_var("stop_curve", 0);
default_var("attack", undefined);
default_var("max_life", 15); // seconds, then it disappears
default_var("fuse", 0.55);
default_var("blast", 22);
default_var("tag", "");
default_var("side", "L");
default_var("anchor_y", y);
default_var("amp", 0);
default_var("omega", 2);
default_var("phase", 0);
default_var("local_a", 0);
default_var("local_p", 0);

active = (kind == "physics" || kind == "field" || kind == "osc" || kind == "eq"); // graph / polar appear after the first move
life   = 0;
