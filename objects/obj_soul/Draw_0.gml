/// obj_soul - Draw
if (shield) { // Conservation: a ring that breaks on the first hit
    draw_set_colour(c_aqua);
    draw_circle(x, y + 1, 10, true);
}
if (iframes > 0 && (floor(iframes * 20) mod 2) == 0) exit; // blink while invincible
draw_soul(x, y, (mode == "gravity") ? make_colour_rgb(40, 110, 255) : c_red, 1);
