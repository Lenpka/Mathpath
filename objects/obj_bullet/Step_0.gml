/// obj_bullet - Step
if (!variable_global_exists("box")) exit;
var _dt = 1 / game_get_speed(gamespeed_fps);
var _b  = global.box;
life += _dt;
if (life > max_life) { instance_destroy(); exit; }

switch (kind) {
    case "graph":
        u += du * _dt;
        if ((du > 0 && u > u_end) || (du < 0 && u < u_end)) { instance_destroy(); exit; }
        var _cx = (_b.x1 + _b.x2) * 0.5;
        var _cy = (_b.y1 + _b.y2) * 0.5;
        x = _cx + u * xs;
        y = _cy - expr.at(u, attack.time) * ys - attack.cur_shift;
        active = (y > _b.y1 + 2 && y < _b.y2 - 2 && x > _b.x1 && x < _b.x2);
        break;

    case "physics":
        vx += ax * _dt;
        vy += ay * _dt;
        x  += vx * _dt;
        y  += vy * _dt;
        if (kill_floor && y + radius >= _b.y2) { instance_destroy(); exit; }
        if (stop_curve != 0 && is_struct(attack)) {
            var _ycurve = attack.curve_y(x);
            if ((stop_curve > 0 && y >= _ycurve) || (stop_curve < 0 && y <= _ycurve)) { instance_destroy(); exit; }
        }
        if (y > _b.y2 + 30 || y < _b.y1 - 80 || x < _b.x1 - 60 || x > _b.x2 + 60) { instance_destroy(); exit; }
        break;

    case "field":
        if (is_struct(attack)) {
            var _acc = attack.field_accel(x, y);
            vx += _acc[0] * _dt;
            vy += _acc[1] * _dt;
            var _eye = point_distance(x, y, attack.null_x, attack.null_y);
            if (_eye < 18) { vx *= 0.82; vy *= 0.82; }
        }
        var _spd = point_distance(0, 0, vx, vy);
        if (_spd > 240) { vx *= 240 / _spd; vy *= 240 / _spd; }
        x += vx * _dt;
        y += vy * _dt;
        if (is_struct(attack) && point_distance(x, y, attack.null_x, attack.null_y) < 16 && point_distance(0, 0, vx, vy) < 36) {
            instance_destroy();
            exit;
        }
        if (y > _b.y2 + 24 || y < _b.y1 - 24 || x < _b.x1 - 24 || x > _b.x2 + 24) { instance_destroy(); exit; }
        break;

    case "osc":
        y = anchor_y + amp * sin(omega * life + phase);
        active = (y > _b.y1 + 2 && y < _b.y2 - 2);
        break;

    case "orb":
        if (!is_struct(attack)) { instance_destroy(); exit; }
        var _c = attack.centre();
        var _ux = lengthdir_x(1, attack.angle);
        var _uy = lengthdir_y(1, attack.angle);
        var _px = lengthdir_x(1, attack.angle + 90);
        var _py = lengthdir_y(1, attack.angle + 90);
        x = _c[0] + _ux * local_a + _px * local_p;
        y = _c[1] + _uy * local_a + _py * local_p;
        active = (x > _b.x1 + 2 && x < _b.x2 - 2 && y > _b.y1 + 2 && y < _b.y2 - 2);
        break;

    case "eq":
        x += vx * _dt;
        y += vy * _dt;
        if (x < _b.x1 + radius) { x = _b.x1 + radius; vx = abs(vx); }
        if (x > _b.x2 - radius) { x = _b.x2 - radius; vx = -abs(vx); }
        if (y < _b.y1 + radius) { y = _b.y1 + radius; vy = abs(vy); }
        if (y > _b.y2 - radius) { y = _b.y2 - radius; vy = -abs(vy); }
        if (is_struct(attack)) {
            var _div = attack.divider_x;
            if (side == "L" && x > _div - radius) { x = _div - radius; vx = -abs(vx); }
            if (side == "R" && x < _div + radius) { x = _div + radius; vx = abs(vx); }
        }
        break;

    case "mine":
        active = (life >= fuse);
        if (active) radius = lerp(4, blast, min(1, (life - fuse) / 0.12));
        if (life > fuse + 0.35) { instance_destroy(); exit; }
        break;

    case "polar":
        r += vr * _dt;
        a += va * _dt;
        if (r < 2 || r > 400) { instance_destroy(); exit; }
        x = (_b.x1 + _b.x2) * 0.5 + lengthdir_x(r, a);
        y = (_b.y1 + _b.y2) * 0.5 + lengthdir_y(r, a);
        active = (y > _b.y1 + 2 && y < _b.y2 - 2 && x > _b.x1 + 2 && x < _b.x2 - 2);
        break;
}

// Hit the SOUL
if (active && instance_exists(obj_soul)) {
    var _s = instance_find(obj_soul, 0);
    if (point_distance(x, y, _s.x, _s.y) < radius + _s.radius) _s.hit(damage);
}
