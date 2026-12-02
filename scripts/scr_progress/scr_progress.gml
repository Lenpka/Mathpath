// =====================================================================
//  MATHPATH ENGINE - Progress: levels, abilities (branches), items, literature
// ---------------------------------------------------------------------
//  LV comes from EXP + INSIGHT (fighting and sparing both teach you).
//  Every LV after the first gives 1 skill point. Spend points in the menu (C).
//  Abilities sit in 3 branches of 4; each needs the one above it.
//  LITERATURE (books in the world) teaches the next ability of its branch for free.
// =====================================================================

// ---------- Levels and stats ----------

/// Knowledge needed for LV 2, 3, 4, ...
function level_thresholds() {
    return [15, 40, 80, 130, 200, 290, 400, 530, 680];
}

function level_for(_knowledge) {
    var _t = level_thresholds(), _lv = 1;
    for (var _i = 0; _i < array_length(_t); _i++) if (_knowledge >= _t[_i]) _lv += 1;
    return _lv;
}

/// Knowledge needed for the next LV (or -1 at max level).
function level_next_at(_lv) {
    var _t = level_thresholds();
    return (_lv - 1 < array_length(_t)) ? _t[_lv - 1] : -1;
}

/// Recompute LV, max HP and ATK from knowledge and abilities.
function player_update_stats() {
    var _p = global.player;
    _p.lv    = level_for(_p.exp + _p.insight);
    _p.maxhp = 20 + 4 * (_p.lv - 1) + (has_ability("titration") ? 10 : 0);
    _p.atk   = 10 + 2 * (_p.lv - 1);
    _p.hp    = min(_p.hp, _p.maxhp);
}

function skill_points() {
    return (global.player.lv - 1) - global.player.spent;
}

// ---------- Abilities ----------

function branch_names() { return ["math", "physics", "chemistry"]; }

function branch_title(_b) {
    switch (_b) {
        case "math":    return "PURE MATH";
        case "physics": return "PHYSICS";
        default:        return "CHEMISTRY";
    }
}

/// All abilities. Their effects live where noted (obj_battle / obj_soul / scr_progress).
function ability_list() {
    return [
        { id: "estimation",    branch: "math",      tier: 0, name: "Estimation",    desc: "Quizzes: one wrong answer is crossed out." },
        { id: "visualization", branch: "math",      tier: 1, name: "Visualization", desc: "Always see where enemy attacks will go." },
        { id: "rigor",         branch: "math",      tier: 2, name: "Rigor",         desc: "Right answers give +50% MERCY instead of +34%." },
        { id: "qed",           branch: "math",      tier: 3, name: "Q.E.D.",        desc: "Enemies can be SPARED at 75% MERCY." },
        { id: "inertia",       branch: "physics",   tier: 0, name: "Inertia",       desc: "Your SOUL moves 20% faster." },
        { id: "momentum",      branch: "physics",   tier: 1, name: "Momentum",      desc: "Press C while dodging: a short invincible dash." },
        { id: "elasticity",    branch: "physics",   tier: 2, name: "Elasticity",    desc: "Longer invincibility after being hit." },
        { id: "conservation",  branch: "physics",   tier: 3, name: "Conservation",  desc: "The first hit of every enemy turn is blocked." },
        { id: "catalyst",      branch: "chemistry", tier: 0, name: "Catalyst",      desc: "Items heal 50% more." },
        { id: "titration",     branch: "chemistry", tier: 1, name: "Titration",     desc: "+10 max HP." },
        { id: "exothermic",    branch: "chemistry", tier: 2, name: "Exothermic",    desc: "FIGHT deals 30% more damage." },
        { id: "synthesis",     branch: "chemistry", tier: 3, name: "Synthesis",     desc: "Winning a battle brews a random item." }
    ];
}

/// The ability of a branch at a tier (or undefined).
function ability_at(_branch, _tier) {
    var _all = ability_list();
    for (var _i = 0; _i < array_length(_all); _i++) {
        if (_all[_i].branch == _branch && _all[_i].tier == _tier) return _all[_i];
    }
    return undefined;
}

function has_ability(_id) {
    return variable_global_exists("player") && variable_struct_exists(global.player, "abilities")
        && variable_struct_exists(global.player.abilities, _id);
}

/// Not learned yet, and the one above it in the branch is learned.
function ability_can_learn(_a) {
    if (has_ability(_a.id)) return false;
    if (_a.tier == 0) return true;
    return has_ability(ability_at(_a.branch, _a.tier - 1).id);
}

function ability_learn(_id) {
    global.player.abilities[$ _id] = true;
    player_update_stats();
}

/// Spend a skill point. Returns true if it worked.
function ability_buy(_a) {
    if (skill_points() <= 0 || !ability_can_learn(_a)) return false;
    global.player.spent += 1;
    ability_learn(_a.id);
    return true;
}

/// The first ability of the branch not learned yet (or undefined).
function ability_next_in_branch(_branch) {
    for (var _t = 0; _t < 4; _t++) {
        var _a = ability_at(_branch, _t);
        if (!has_ability(_a.id)) return _a;
    }
    return undefined;
}

// ---------- Literature ----------
// Every book: id (also used by its obj_book_<id> object), branch, the ability it teaches
// ("" = a book just to read), title and text. Optional: questions, seconds (exam size).
// To add a book: add an entry here, duplicate any obj_book_* object, rename it and set
// book_id in its Create to the new id. Then place it anywhere in a room.

function book_list() {
    return [
        { id: "estimation",    branch: "math",      ability: "estimation",    title: "Estimation for the Impatient", text: "Round first, compute later. Most wrong answers are wildly wrong - spot them." },
        { id: "visualization", branch: "math",      ability: "visualization", title: "Seeing Functions",             text: "Every formula is a picture. Sketch it, and you know where it goes." },
        { id: "rigor",         branch: "math",      ability: "rigor",         title: "Rigor Mortis: A Proof Primer", text: "A proof is a story where every sentence is forced by the one before." },
        { id: "qed",           branch: "math",      ability: "qed",           title: "The Book of Elegant Proofs",   text: "The best proofs are short. Understanding is the shortcut." },
        { id: "inertia",       branch: "physics",   ability: "inertia",       title: "Newton's Lazy Afternoon",      text: "A body keeps doing what it does until a force says otherwise." },
        { id: "momentum",      branch: "physics",   ability: "momentum",      title: "Momentum and You",             text: "p = m*v. Small mass, big speed: still a lot of push." },
        { id: "elasticity",    branch: "physics",   ability: "elasticity",    title: "Bouncy Things Monthly",        text: "In an elastic collision no energy is lost. You bounce back." },
        { id: "conservation",  branch: "physics",   ability: "conservation",  title: "Conservation Laws (Abridged)", text: "Energy, momentum, charge: nothing is created, nothing is lost." },
        { id: "catalyst",      branch: "chemistry", ability: "catalyst",      title: "Catalysts Explained",          text: "A catalyst speeds a reaction up and comes out unchanged." },
        { id: "titration",     branch: "chemistry", ability: "titration",     title: "Titration Tales",              text: "Add drop by drop until the colour flips. Precision is patience." },
        { id: "exothermic",    branch: "chemistry", ability: "exothermic",    title: "Exothermic Recipes",           text: "Some reactions give off heat. Handle with care, use with purpose." },
        { id: "synthesis",     branch: "chemistry", ability: "synthesis",     title: "The Alchemist's Lab Notes",    text: "No gold from lead - but from what you have, you can make what you need." }
    ];
}

/// The book with this id (or undefined).
function book_get(_id) {
    var _all = book_list();
    for (var _i = 0; _i < array_length(_all); _i++) if (_all[_i].id == _id) return _all[_i];
    return undefined;
}

/// The ability with this id (or undefined).
function ability_get(_id) {
    var _all = ability_list();
    for (var _i = 0; _i < array_length(_all); _i++) if (_all[_i].id == _id) return _all[_i];
    return undefined;
}

/// What studying this book means right now: "learned", "ready", "locked" (needs the ability before it) or "read" (no ability).
function book_status(_book) {
    var _a = ability_get(_book.ability);
    if (is_undefined(_a)) return "read";
    if (has_ability(_a.id)) return "learned";
    return ability_can_learn(_a) ? "ready" : "locked";
}

/// A book was picked up: keep it and ask whether to study it now.
function book_take(_id) {
    if (!array_contains(global.player.books, _id)) array_push(global.player.books, _id);
    study_open(_id);
}

// ---------- Items ----------

function item_def(_name) {
    switch (_name) {
        case "Coffee":           return { name: _name, heal: 12, text: "Bitter, but it clears the mind." };
        case "Cheat Sheet":      return { name: _name, heal: 20, text: "All the formulas you forgot." };
        case "Energy Bar":       return { name: _name, heal: 8,  text: "Tastes like late-night studying." };
        case "Sandwich":         return { name: _name, heal: 15, text: "Cut diagonally, like a proper hypotenuse." };
        case "Textbook Summary": return { name: _name, heal: 25, text: "A whole semester on one page." };
    }
    return { name: _name, heal: 10, text: "Something useful." };
}

function item_random_name() {
    return choose("Coffee", "Energy Bar", "Sandwich", "Cheat Sheet", "Textbook Summary");
}

function bag_size() { return 8; }

/// Adds an item; false if the bag is full.
function item_add(_name) {
    if (array_length(global.player.items) >= bag_size()) return false;
    array_push(global.player.items, item_def(_name));
    return true;
}

// ---------- Messages and pause ----------

/// A message box at the bottom of the screen for a few seconds.
function toast(_text) {
    with (obj_toast) instance_destroy();
    var _t = instance_create_depth(0, 0, -10000, obj_toast);
    _t.text = _text;
}

/// True while the menu, a book, a dialogue, the notebooks or a screen fade is running (the world stops).
function game_paused() {
    return instance_exists(obj_menu) || instance_exists(obj_fade) || instance_exists(obj_study)
        || instance_exists(obj_dialogue) || instance_exists(obj_saveui);
}

/// Fade to black, change room, fade back in.
function fade_to(_room) {
    if (instance_exists(obj_fade)) return;
    var _f = instance_create_depth(0, 0, -11000, obj_fade);
    _f.target = _room;
}

/// Menu text in Draw GUI (480 x 320 grid): the sharp pixel font, formulas typeset (see scr_text).
/// _scale 2 / 3 = bigger titles. Lines wrap at _width and are 7 * _scale apart.
function ui_text(_x, _y, _s, _col, _scale = 1, _width = 10000) {
    text_draw(_x, _y, _s, _col, ui_px(_scale), _width, fa_left, 7 * _scale);
}

/// One-time setup of a pickup's "already taken?" key. Returns true if it was taken before.
function pickup_taken(_inst) {
    if (!variable_global_exists("cleared")) global.cleared = {};
    _inst.save_key = room_get_name(room) + ":" + object_get_name(_inst.object_index) + ":" + string(_inst.xstart) + "," + string(_inst.ystart);
    return variable_struct_exists(global.cleared, _inst.save_key);
}
