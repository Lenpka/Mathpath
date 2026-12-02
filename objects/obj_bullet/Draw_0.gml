/// obj_bullet - Draw
// a mine that is still burning its fuse: blinking warning ring, filling up
if (kind == "mine" && !active) {
    var _k = life / fuse;
    draw_set_colour(c_red);
    draw_set_alpha(0.25 + 0.45 * (floor(life * 12) mod 2));
    draw_circle(x, y, blast, true);
    draw_circle(x, y, blast - 1, true);
    draw_set_alpha(0.25);
    draw_circle(x, y, blast * _k, false);
    draw_set_alpha(1);
    exit;
}
if (!active) exit;
if (glyph != "") {
    draw_set_valign(fa_middle);
    draw_text_c(x, y, glyph, colour, 1);
    draw_set_valign(fa_top);
} else {
    draw_set_colour(colour);
    draw_circle(x, y, radius, false);
}
if (label != "") draw_text_c(x, y - radius - 13, label, c_ltgray, 0.75);
