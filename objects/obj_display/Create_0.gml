/// obj_display - Create
// Persistent screen manager (created by display_ensure, see scr_display).
// It sizes the window, scales each room's view by a whole number and sets up the GUI.
camera_made = -1;     // camera this object created for a room without a view
camera_room = -1;     // ...and the room it belongs to
center_next = false;  // centre the window one step after resizing it
last_room   = -1;
last_w      = -1;
last_h      = -1;
