// =====================================================================
//  MATHPATH ENGINE - Screen: window size, sharp pixel scaling, GUI
// ---------------------------------------------------------------------
//  The window is 4:3: the biggest WHOLE multiple of 640 x 480 (the
//  battle room) that fits the monitor (1080p: 1280 x 960).
//  Every room's view is scaled by a whole number too and centred, so
//  pixels stay square and text stays sharp.
//  Overworld rooms (with obj_player) always get a 320 x 240 camera that
//  follows the hero (x4 on 1080p) - also when the room has its own view.
//  Menus / dialogue are laid out on a 480 x 320 grid that fills the
//  window's width, centred vertically.
//  F4 toggles fullscreen (same rules, black borders).
//  obj_display does all of this by itself; it is created by display_ensure().
// =====================================================================

#macro WIN_W  640   // window grid (4:3, same as rm_battle / rm_select)
#macro WIN_H  480
#macro VIEW_W 320   // overworld camera
#macro VIEW_H 240
#macro GUI_W  480   // Draw GUI layout grid (menus, dialogue, toasts)
#macro GUI_H  320

/// Make sure the (persistent) screen manager exists.
function display_ensure() {
    if (!instance_exists(obj_display)) instance_create_depth(0, 0, 0, obj_display);
}

/// Biggest whole-number scale of the 640 x 480 grid that fits this monitor (leaving room for the taskbar).
function display_window_scale() {
    return max(1, floor(min(display_get_width() * 0.95 / WIN_W, display_get_height() * 0.9 / WIN_H)));
}

/// Biggest whole-number scale (or a fraction if even 1x doesn't fit) of _w x _h inside _ww x _wh.
function display_fit_scale(_w, _h, _ww, _wh) {
    var _s = min(_ww / _w, _wh / _h);
    return (_s >= 1) ? floor(_s) : _s;
}

/// Size the window, the view of the current room and the GUI. Runs in obj_display
/// (its Begin Step) when the room changes or the window size changes (F4).
function display_apply() {
    var _full = window_get_fullscreen();
    var _k    = display_window_scale();
    var _ww   = _full ? display_get_width()  : WIN_W * _k;
    var _wh   = _full ? display_get_height() : WIN_H * _k;
    if (!_full && (window_get_width() != _ww || window_get_height() != _wh)) {
        window_set_size(_ww, _wh);
        with (obj_display) center_next = true; // centring works one step after resizing
    }
    if (surface_exists(application_surface)) surface_resize(application_surface, _ww, _wh);

    // ----- the room's view -----
    // (a camera made for the previous room is not needed any more)
    if (camera_made != -1 && camera_room != room) { camera_destroy(camera_made); camera_made = -1; }
    var _follow = instance_exists(obj_player);
    var _vw, _vh, _cam;
    if (view_enabled && view_visible[0] && view_camera[0] != -1) {
        _cam = view_camera[0];
        if (_follow) {
            // overworld room with its own view: still the standard camera, centred on the hero
            _vw = min(VIEW_W, room_width);
            _vh = min(VIEW_H, room_height);
            camera_set_view_size(_cam, _vw, _vh);
            camera_set_view_target(_cam, obj_player);
            camera_set_view_border(_cam, _vw / 2, _vh / 2);
        } else {
            _vw = camera_get_view_width(_cam);
            _vh = camera_get_view_height(_cam);
        }
    } else {
        // no view set up in the room: overworld rooms get the standard camera
        // following the hero, other rooms show the whole room
        if (camera_made != -1) camera_destroy(camera_made); // the room was entered again / restarted
        _vw = _follow ? min(VIEW_W, room_width)  : room_width;
        _vh = _follow ? min(VIEW_H, room_height) : room_height;
        camera_made = camera_create_view(0, 0, _vw, _vh, 0, _follow ? obj_player : -1, -1, -1, _vw / 2, _vh / 2);
        camera_room = room;
        view_enabled = true;
        view_visible[0] = true;
        view_set_camera(0, camera_made);
        _cam = camera_made;
    }
    if (_follow) {
        var _p = instance_find(obj_player, 0);
        camera_set_view_pos(_cam, clamp(_p.x - _vw / 2, 0, room_width - _vw), clamp(_p.y - _vh / 2, 0, room_height - _vh));
    }
    var _s  = display_fit_scale(_vw, _vh, _ww, _wh);
    var _pw = round(_vw * _s), _ph = round(_vh * _s);
    view_set_xport(0, (_ww - _pw) div 2);
    view_set_yport(0, (_wh - _ph) div 2);
    view_set_wport(0, _pw);
    view_set_hport(0, _ph);
    global.port_scale = _s;   // screen pixels per room pixel in this room

    // ----- GUI: the 480 x 320 grid fills the width of the 640 x 480 frame, centred -----
    // (frame = the window; in fullscreen the biggest whole multiple of 640 x 480)
    var _f  = display_fit_scale(WIN_W, WIN_H, _ww, _wh);
    var _g  = WIN_W * _f / GUI_W;                          // 8/3 on 1080p
    var _gx = (_ww - round(GUI_W * _g)) div 2;
    var _gy = (_wh - round(GUI_H * _g)) div 2;
    display_set_gui_maximize(_g, _g, _gx, _gy);
    global.gui_scale = _g;    // screen pixels per GUI pixel (may be a fraction; text stays sharp, see ui_px)
    // the whole window in GUI coordinates (a bit beyond 0..480 x 0..320)
    global.gui_rect = [-_gx / _g, -_gy / _g, (_ww - _gx) / _g, (_wh - _gy) / _g];
}

/// Screen pixels per room pixel / per GUI pixel (before obj_display ran: a sensible guess).
function display_port_scale() { return variable_global_exists("port_scale") ? global.port_scale : 2; }
function display_gui_scale()  { return variable_global_exists("gui_scale")  ? global.gui_scale  : WIN_W * 2 / GUI_W; }

/// Draw GUI: fill the whole window (also the strips around the 480 x 320 grid)
/// with the current colour and alpha.
function draw_gui_fill() {
    var _r = variable_global_exists("gui_rect") ? global.gui_rect : [0, 0, GUI_W, GUI_H];
    draw_rectangle(_r[0] - 1, _r[1] - 1, _r[2] + 1, _r[3] + 1, false);
}
