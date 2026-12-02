// =====================================================================
//  MY FIGHTS - write your own fights here (the constructor is in scr_fights)
// ---------------------------------------------------------------------
//  Every fight() below appears in the F1 test menu automatically.
//  To meet it in the overworld: place an obj_encounter in a room and give it
//  Creation Code   encounter = "sinus";   (the fight's id)
//
//  Talking:   speech: ["line", "", ...]  a speech bubble before each attack ("" = silent)
//             A talk BEFORE the fight: an obj_npc whose dialogue ends with start_fight("id")
//             (see scr_my_dialogues).
//  Attacks:   plot(f)   bullets ride y = f(x)
//             pen(f)    a pen draws y = f(x): it blinks first, then the line hurts
//             math_attack("spiral")    patterns of the math enemies: bell_rain hist_columns
//                                      bits bits_side rotate vectors radial spiral roots series
//             poly_attack([0, -3, 0, 1], ["band", "tangents"])   Polynomius's attacks
//             physics_attack({ masses: [1, 50] })                falling masses
//             field_attack()          Coulomb null between two + charges
//             wave_attack()           standing wave: vertical nodes are safe
//             orbital_attack()        2p lobes; the nodal plane is empty
//             equilibrium_attack()    Le Chatelier: the growing side fills up
//             combo(a, b, ...)   several at the same time
//  Sizes:     box_w / box_h / duration in any recipe's options, or in the fight
//             itself to change all its attacks at once. The box is centred at
//             (320, 318): up to about 600 x 144 fits between the label and your HP line.
//  Functions: "sin(2x)", "x^2/2 - 1", "abs(x) - 1", "exp(0-x^2)" ... t = seconds
//             f_add f_sub f_mul f_div f_neg f_scale f_stretch f_shift f_comp (scr_plot)
//  Sprites:   any spr_me_* with colours: [main, accent], or your own sprite
//             (origin in the middle, about 64x52; it is drawn 2x in battle).
// =====================================================================

function my_fights() {

    // -----------------------------------------------------------------
    //  SINUS WRAITH - waves, a pen, and two waves crossing
    // -----------------------------------------------------------------
    fight("sinus", {
        name:    "SINUS WRAITH",
        sub:     "My fight - waves and a pen",
        hp:      55,
        atk:     3,
        sprite:  spr_me_tangent,
        colours: [make_colour_rgb(255, 150, 80), make_colour_rgb(110, 230, 255)],
        intro:   "SINUS WRAITH oscillates into view!",
        flavor:  ["SINUS WRAITH goes up... and down... and up.", "SINUS WRAITH has a period of 2 pi.", "SINUS WRAITH hums at a steady frequency."],
        speech:  ["Up and down, up and down... forever!", "", "Two waves are better than one!", "Watch my pen!"],
        spare_speech: "So I'm just... a nice smooth curve?",
        formula: "$y = \\sin x$",
        attacks: [
            plot("sin(2x)"),
            pen("x^2/2 - 1"),
            combo(plot("sin(x)"), plot(f_neg("sin(x)"), { dir: -1 })),        // two waves crossing
            pen(f_add("sin(3x)", "x/2"), { dir: 0, every: 1.3, jitter: 0.3 })  // a pen from both sides
        ],
        act_names: ["Derive", "Evaluate"],
        questions: [
            question("$\\frac{d}{dx} \\sin x$ = ?", "cos(x)", "-cos(x)", "sin(x)"),
            question("$\\sin(\\pi / 2)$ = ?", "1", "0", "-1")
        ]
    });

    // -----------------------------------------------------------------
    //  THE COMPOSER - operations on functions: f(g(x)), moving bumps
    // -----------------------------------------------------------------
    var _f = "sin(x)", _g = "x^2";
    fight("composer", {
        name:    "THE COMPOSER",
        sub:     "My fight - f(g(x)) and moving graphs",
        hp:      70,
        atk:     4,
        sprite:  spr_me_spiral,
        colours: [make_colour_rgb(200, 120, 255), make_colour_rgb(255, 230, 120)],
        intro:   "THE COMPOSER plugs one function into another!",
        hint:    "It builds its attacks out of other functions. Know how they combine.",
        formula: "$(f \\circ g)(x) = f(g(x))$",
        attacks: [
            pen(f_comp(_f, _g), { label: "f(g(x)) = " + f_comp(_f, _g) }),
            plot(f_shift("2*exp(0-x^2)", "2*sin(t)"), { label: "a bump moving: f(x - 2sin(t))" }),
            combo(pen("abs(x) - 1"), plot(f_scale("cos(x)", 0.5))),
            combo(pen(f_scale(_f, 1.5), { dir: 1 }), pen(f_scale(_f, -1.5), { dir: -1, delay: 0.6 }))
        ],
        act_names: ["Compose", "Shift"],
        questions: [
            question("f(x) = sin(x), g(x) = x^2.  f(g(x)) = ?", "sin(x^2)", "sin(x)^2", "x^2 sin(x)"),
            question("The graph of f(x - 2) is the graph of f(x) moved...", "2 to the right", "2 to the left", "2 up")
        ]
    });

    // -----------------------------------------------------------------
    //  PARABOLUS - blue soul (gravity), no questions: survive every attack once to SPARE it
    // -----------------------------------------------------------------
    fight("parabolus", {
        name:    "PARABOLUS",
        sub:     "My fight - blue soul, no questions",
        hp:      45,
        sprite:  spr_me_bell,
        colours: [make_colour_rgb(120, 255, 150), make_colour_rgb(255, 255, 255)],
        soul:    "gravity",
        intro:   "PARABOLUS bounces in. Your SOUL feels heavy... (UP to jump)",
        attacks: [
            pen("1 - x^2/2", { width: 4 }),
            pen("x^2/3 - 1.5", { dir: -1 }),
            combo(pen("1 - x^2/2"), plot("0.3*sin(4x) - 1.6", { speed: 2 }))
        ]
    });

    // -----------------------------------------------------------------
    //  THE MIXER - one of every recipe, and box sizes
    // -----------------------------------------------------------------
    fight("mixer", {
        name:    "THE MIXER",
        sub:     "My fight - every kind of attack",
        hp:      80,
        atk:     3,
        sprite:  spr_me_roots,
        variant: 2,                                  // the z^5 = 1 drawing
        colours: [make_colour_rgb(120, 200, 255), make_colour_rgb(255, 120, 200)],
        box_w:   300,                                // every attack's box, unless it says otherwise
        box_h:   140,
        speech:  ["Five roots, one circle!", "Watch the curve!", "Heavy things first.", "All together now!"],
        attacks: [
            math_attack("roots", { n: 5 }),
            poly_attack([0, -3, 0, 1], ["band", "tangents"]),         // x^3 - 3x
            physics_attack({ masses: [1, 50], launch_every: 1.2, box_w: 180 }),  // a narrow box
            combo(math_attack("spiral", { n: 3 }), plot("sin(2x)", { speed: 1 }))
        ],
        act_names: ["Roots"],
        questions: [
            question("How many solutions does $z^5 = 1$ have?", "5", "1", "2")
        ]
        
        
    });
    
    // -----------------------------------------------------------------
    //  COULOMB - new physics attacks: null of two positive charges, standing-wave nodes
    // -----------------------------------------------------------------
    fight("coulomb", {
        name:    "COULOMB",
        sub:     "Physics - field null and standing wave",
        hp:      70,
        atk:     4,
        sprite:  spr_me_field,
        colours: [make_colour_rgb(255, 214, 80), make_colour_rgb(130, 210, 255)],
        intro:   "COULOMB sets two positive charges loose.",
        hint:    "E cancels between two positive charges, closer to the smaller one. A standing wave is still at its nodes.",
        formula: "$E = kq/r^2$",
        speech:  ["Same sign. The null hides between us, nearer the weak one.", "Two waves, opposite ways. Stand on a node."],
        flavor:  ["COULOMB keeps both charges positive.", "COULOMB hums in both directions at once."],
        attacks: [
            field_attack(),
            wave_attack()
        ],
        act_names: ["Null", "Nodes"],
        questions: [
            question("Charges +q and +2q. Where is E = 0?",
                "Between them, closer to +q",
                "Between them, closer to +2q",
                "Halfway: the sizes do not matter"),
            question("Neighbouring nodes of a standing wave are separated by...",
                "Half a wavelength",
                "One wavelength",
                "A quarter of a wavelength")
        ]
    });

    // -----------------------------------------------------------------
    //  LE CHATELIER - new chemistry attacks: 2p node, equilibrium shift
    // -----------------------------------------------------------------
    fight("chatelier", {
        name:    "LE CHATELIER",
        sub:     "Chemistry - nodal plane and equilibrium",
        hp:      75,
        atk:     4,
        sprite:  spr_me_venn,
        colours: [make_colour_rgb(90, 220, 140), make_colour_rgb(255, 160, 70)],
        intro:   "LE CHATELIER will not let the equilibrium sit still.",
        hint:    "A 2p orbital is empty on a plane through the nucleus. Adding heat to an exothermic reaction pushes the equilibrium back toward the reactants.",
        formula: "$K = c_B/c_A$",
        speech:  ["The wavefunction flips sign. The plane stays empty.", "Stress the equilibrium. I shift. I do not change K.", "Heat is a product, when the reaction is exothermic."],
        flavor:  ["LE CHATELIER restores the balance by undoing your stress.", "LE CHATELIER has a node, and is proud of it."],
        attacks: [
            orbital_attack(),
            equilibrium_attack()
        ],
        act_names: ["Node", "Heat", "Catalyst"],
        questions: [
            question("Across the nodal plane of a 2p orbital, the wavefunction...",
                "Changes sign",
                "Reaches its maximum",
                "Stays positive everywhere"),
            question("Exothermic reaction at equilibrium. You raise the temperature. It shifts...",
                "Toward the reactants",
                "Toward the products",
                "Nowhere: temperature changes only the speed"),
            question("Adding a catalyst to a system already at equilibrium...",
                "Does not shift it",
                "Shifts it toward the products",
                "Shifts it toward the side with fewer moles")
        ]
    });

    fight("wave", {
        name: "LITTLE WAVE",
        hp: 40,
        sprite: spr_me_tangent,
        colours: [c_aqua, c_white],
        attacks: [
            plot("sin(2x"), 
            pen ("x^2/2 -1"),
            combo(plot("sin(20x)"), pen (f_neg("tan(x)"),{dir: -1}))
        ]
    })
}
