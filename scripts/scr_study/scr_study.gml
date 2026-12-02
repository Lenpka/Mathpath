// =====================================================================
//  MATHPATH ENGINE - Studying literature (the hard way)
// ---------------------------------------------------------------------
//  Picking up a book asks: STUDY NOW or LATER. Studying is an exam:
//  questions from the book's branch, one after another, each with a time
//  limit. ONE mistake or a timeout fails it (the book stays in BOOKS,
//  try again later with new questions). Pass it all and you learn the ability.
//
//  Questions: math books use every math question type (scr_math_enemies),
//  physics and chemistry books use phys_quiz() / chem_quiz() below.
//  Exam length: book.questions (default 3 + tier), time: book.seconds (default 20 - 2*tier).
// =====================================================================

/// Open the study window for a book (from a pickup or the BOOKS tab).
function study_open(_book_id) {
    if (instance_exists(obj_study)) return;
    var _s = instance_create_depth(0, 0, -9500, obj_study);
    _s.book = book_get(_book_id);
}

/// How many questions and seconds the exam of a book has.
function study_rules(_book) {
    var _tier = 0;
    var _a = ability_get(_book.ability);
    if (!is_undefined(_a)) _tier = _a.tier;
    return {
        questions: _book[$ "questions"] ?? (3 + _tier),
        seconds:   _book[$ "seconds"]   ?? (20 - 2 * _tier)
    };
}

/// One exam question for a branch: { question, options: [{ text, correct, explain }] }
function study_question(_branch) {
    switch (_branch) {
        case "math":
            return math_quiz(undefined, math_pick(["mean", "median", "prob", "eval", "negate", "table", "det", "matvec", "eigen",
                                                   "partial", "integral", "gradient", "modulus", "cmul", "ipow", "deriv", "limit", "series"]));
        case "physics": return phys_quiz();
        default:        return chem_quiz();
    }
}

// ---------------------------------------------------------------- physics
function phys_quiz() {
    var _a, _b, _c;
    switch (irandom(7)) {
        case 0:
            _a = irandom_range(40, 120) div 10 * 10; _b = irandom_range(2, 5);
            return quiz_pick("A train moves at " + string(_a) + " km/h for " + string(_b) + " h.\nHow far does it go?",
                string(_a * _b) + " km", "distance = speed * time = " + string(_a) + " * " + string(_b) + ".",
                [[string(_a + _b) + " km", "Speed and time are multiplied, not added."],
                 [math_frac(_a, _b) + " km", "That's speed / time. distance = speed * time."],
                 [string(_a * _b * 2) + " km", "Check: " + string(_a) + " * " + string(_b) + "."]]);
        case 1:
            _a = irandom_range(2, 5); _b = irandom_range(2, 6);
            return quiz_pick("A cart starts at rest and accelerates at " + string(_a) + " m/s^2 for " + string(_b) + " s.\nIts speed then?",
                string(_a * _b) + " m/s", "v = a * t = " + string(_a) + " * " + string(_b) + ".",
                [[string(_a * _b * _b div 2) + " m/s", "That's the DISTANCE a*t^2/2, not the speed."],
                 [string(_a + _b) + " m/s", "v = a * t: multiply."],
                 [string(2 * _a * _b) + " m/s", "No factor 2 here: v = a * t."]]);
        case 2:
            _a = irandom_range(1, 4);
            return quiz_pick("A stone is dropped (g = 10 m/s^2, no air).\nHow far does it fall in " + string(_a) + " s?",
                string(5 * _a * _a) + " m", "s = g*t^2/2 = 5 * " + string(_a * _a) + ".",
                [[string(10 * _a * _a) + " m", "Don't forget the /2: s = g*t^2/2."],
                 [string(10 * _a) + " m", "That's the SPEED g*t (in m/s)."],
                 [string(5 * _a) + " m", "Square the time: t^2."]]);
        case 3:
            _a = irandom_range(2, 5); _b = irandom_range(2, 9);
            return quiz_pick("A current of " + string(_a) + " A flows through a " + string(_b) + " ohm resistor.\nThe voltage across it?",
                string(_a * _b) + " V", "Ohm's law: V = I * R = " + string(_a) + " * " + string(_b) + ".",
                [[math_frac(_b, _a) + " V", "V = I * R, not R / I."],
                 [string(_a + _b) + " V", "V = I * R: multiply."],
                 [math_frac(_a, _b) + " V", "That's I / R. Ohm's law is V = I * R."]]);
        case 4:
            _a = irandom_range(2, 8); _b = irandom_range(3, 9);
            return quiz_pick("A " + string(_a) + " kg ball moves at " + string(_b) + " m/s.\nIts momentum?",
                string(_a * _b) + " kg*m/s", "p = m * v = " + string(_a) + " * " + string(_b) + ".",
                [[string(_a * _b * _b div 2) + " kg*m/s", "That's (about) the kinetic energy m*v^2/2, not the momentum."],
                 [string(_a + _b) + " kg*m/s", "p = m * v: multiply."],
                 [math_frac(_a, _b) + " kg*m/s", "p = m * v, not m / v."]]);
        case 5:
            _a = irandom_range(1, 5); _b = irandom_range(2, 10);
            return quiz_pick("A " + string(_a) + " kg box is lifted " + string(_b) + " m (g = 10 m/s^2).\nPotential energy gained?",
                string(_a * 10 * _b) + " J", "E = m*g*h = " + string(_a) + " * 10 * " + string(_b) + ".",
                [[string(_a * _b) + " J", "Don't forget g = 10: E = m*g*h."],
                 [string(_a * 10 * _b div 2) + " J", "No /2 here (that's kinetic energy): E = m*g*h."],
                 [string(_a * 10) + " J", "That's the weight m*g. Multiply by the height too."]]);
        case 6:
            _c = choose(2, 3, 5, 8); _b = irandom_range(2, 6); _a = _c * _b;
            return quiz_pick("An object has mass " + string(_a) + " kg and volume " + string(_b) + " L.\nIts density?",
                string(_c) + " kg/L", "density = mass / volume = " + string(_a) + " / " + string(_b) + ".",
                [[string(_a * _b) + " kg/L", "density = mass / volume, not mass * volume."],
                 [math_frac(_b, _a) + " kg/L", "Upside down: mass on top."],
                 [string(_a - _b) + " kg/L", "Divide, don't subtract."]]);
        default:
            _a = irandom_range(2, 10); _b = irandom_range(2, 6);
            return quiz_pick("A force pushes a " + string(_a) + " kg sled with acceleration " + string(_b) + " m/s^2.\nThe force?",
                string(_a * _b) + " N", "Newton's 2nd law: F = m * a = " + string(_a) + " * " + string(_b) + ".",
                [[math_frac(_a, _b) + " N", "F = m * a, not m / a."],
                 [string(_a + _b) + " N", "F = m * a: multiply."],
                 [string(_a * _b * _b) + " N", "Only one factor a: F = m * a."]]);
    }
}

// ---------------------------------------------------------------- chemistry
function chem_quiz() {
    var _t, _n;
    switch (irandom(5)) {
        case 0: // molar mass: [formula, right, forgot-subscripts]
            _t = math_pick([["H2O", 18, 17], ["CO2", 44, 28], ["CH4", 16, 13], ["NH3", 17, 15], ["O2", 32, 16],
                            ["NaOH", 40, 40], ["CaO", 56, 56], ["H2SO4", 98, 49], ["C6H12O6", 180, 29]]);
            return quiz_pick("Atomic masses: H = 1, C = 12, N = 14, O = 16, Na = 23, S = 32, Ca = 40.\nMolar mass of " + _t[0] + " (g/mol)?",
                string(_t[1]), "Add every atom, counting the small numbers (subscripts): " + _t[0] + " = " + string(_t[1]) + " g/mol.",
                [[string(_t[2]), "Count each atom as often as its subscript says."],
                 [string(_t[1] + 2), "Add the atoms again carefully."],
                 [string(_t[1] - 1), "Add the atoms again carefully."]]);
        case 1: // moles
            _t = math_pick([["H2O", 18], ["CO2", 44], ["NaOH", 40], ["O2", 32], ["CH4", 16]]);
            _n = irandom_range(2, 5);
            return quiz_pick(string(_n * _t[1]) + " g of " + _t[0] + " (molar mass " + string(_t[1]) + " g/mol).\nHow many moles is that?",
                string(_n) + " mol", "n = m / M = " + string(_n * _t[1]) + " / " + string(_t[1]) + ".",
                [[string(_n * _t[1] * _t[1]) + " mol", "n = m / M: divide by the molar mass."],
                 [math_frac(_t[1], _n * _t[1]) + " mol", "Upside down: mass on top, n = m / M."],
                 [string(_n + 1) + " mol", "Divide again: " + string(_n * _t[1]) + " / " + string(_t[1]) + "."]]);
        case 2: // balancing: [equation with __, answer]
            _t = math_pick([["__ H2 + O2 -> 2 H2O", 2], ["N2 + __ H2 -> 2 NH3", 3], ["2 Na + Cl2 -> __ NaCl", 2],
                            ["CH4 + __ O2 -> CO2 + 2 H2O", 2], ["__ Fe + 3 O2 -> 2 Fe2O3", 4], ["C3H8 + __ O2 -> 3 CO2 + 4 H2O", 5]]);
            return quiz_pick("Balance it (same atoms on both sides):\n" + _t[0] + "\nWhat goes in the blank?",
                string(_t[1]), "Count each element on both sides: with " + string(_t[1]) + " everything matches.",
                [[string(_t[1] + 1), "Count the atoms of each element on both sides again."],
                 [string(max(1, _t[1] - 1)), "Count the atoms of each element on both sides again."],
                 [string(_t[1] + 2), "Count the atoms of each element on both sides again."]]);
        case 3: // pH
            _n = irandom_range(1, 13);
            return quiz_pick("[H+] = 10^-" + string(_n) + " mol/L.\nThe pH of this solution?",
                string(_n), "pH = -log10[H+] = " + string(_n) + (_n < 7 ? " (acidic)." : (_n == 7 ? " (neutral)." : " (basic).")),
                [[string(14 - _n), "That's the pOH. pH = -log10[H+]."],
                 ["-" + string(_n), "pH = MINUS log10[H+]: it comes out positive."],
                 [string(_n + 1), "pH = -log10[H+]: just read the exponent."]]);
        case 4: // counting atoms: [formula, atoms, elements]
            _t = math_pick([["C6H12O6", 24, 3], ["H2SO4", 7, 3], ["CO2", 3, 2], ["NH3", 4, 2], ["CH4", 5, 2], ["C2H5OH", 9, 3]]);
            return quiz_pick("How many ATOMS are in one molecule of " + _t[0] + "?",
                string(_t[1]), "Add the subscripts (no number means 1): " + _t[0] + " has " + string(_t[1]) + " atoms.",
                [[string(_t[2]), "That's the number of different ELEMENTS. Count every atom."],
                 [string(_t[1] - 1), "A letter without a number counts as 1 atom."],
                 [string(_t[1] + 2), "Add the subscripts again."]]);
        default: // element symbols: [name, right, wrong, wrong]
            _t = math_pick([["sodium", "Na", "So", "Sd"], ["potassium", "K", "P", "Po"], ["iron", "Fe", "Ir", "I"],
                            ["gold", "Au", "Go", "Ag"], ["silver", "Ag", "Si", "Sv"], ["lead", "Pb", "Le", "L"],
                            ["copper", "Cu", "Co", "Cp"], ["mercury", "Hg", "Me", "Mr"], ["tin", "Sn", "Ti", "T"]]);
            return quiz_pick("What is the chemical symbol of " + _t[0] + "?",
                _t[1], _t[0] + " is " + _t[1] + " (many symbols come from Latin names).",
                [[_t[2], "Close, but not this one: many symbols come from Latin names."],
                 [_t[3], "Not this one: many symbols come from Latin names."]]);
    }
}
