# Directing attacks — a quick guide

An **attack** is what the enemy does during its turn: the battle box shrinks, your soul appears, bullets fly.
Every attack is a struct with a few fields. The battle controller (`obj_battle`) runs it every frame for `duration` seconds.

```
duration         how long the turn lasts (seconds)
box_w, box_h     size of the battle box while dodging (the screen is 640 x 480)
label            text shown above the box
step(t, dt)      called every frame: t = seconds since start, dt = frame time
begin_attack()   optional, called once at the start
draw_overlay()   optional, draws hints on top of the box (guide lines)
```

The box is always available as `global.box` → `{ x1, y1, x2, y2 }`.

**Fastest way to test:** in the overworld press **F1** → test menu → pick an enemy. **X** goes back.

---

## Level 0 — build a whole fight (the constructor)

Write your fights in **`scr_my_fights`** inside `my_fights()`. Every `fight()` shows up in the F1 test menu by itself.

```gml
fight("sinus", {
    name:    "SINUS WRAITH",
    hp:      55,
    sprite:  spr_me_tangent,                    // any spr_me_* + colours, or your own sprite
    colours: [c_orange, c_aqua],
    attacks: [
        plot("sin(2x)"),                                        // bullets ride the graph
        pen("x^2/2 - 1"),                                       // a pen draws the graph, then the line hurts
        combo(plot("sin(x)"), plot(f_neg("sin(x)"), { dir: -1 })),  // several at the same time
        pen(f_comp("sin(x)", "x^2"))                            // sin(x^2)
    ],
    questions: [ question("d/dx sin(x) = ?", "cos(x)", "-cos(x)", "sin(x)") ]
});
```

Meet it in the overworld: put an `obj_encounter` in a room, Creation Code `encounter = "sinus";`.

**Attacks** — the turns go through the list in order, then start again:

| recipe | what happens | options |
|---|---|---|
| `plot(f, {...})` | a stream of bullets rides y = f(x) | everything from `AttackGraphStream` below, plus `dir: -1` (from the right), `radius` |
| `pen(f, {...})` | a pen draws y = f(x): the fresh line **blinks** (warning), then **glows and hurts**, then fades | `draw_time` 1.1 (s to cross the box), `warn` 0.5, `hold` 0.9, `every` (s between passes), `dir` 1 / -1 / 0 = alternate, `jitter` 0..1 (random height per pass), `width` 3, `delay`, `u_min`/`u_max`, `colour`, `damage`, `duration`, `box_w`, `box_h`, `label` |
| `combo(a, b, ...)` | all of them at once, in one box (the biggest one asked for) | a last `{ label, duration }` struct |
| `custom(function(_lv) { return new AttackMyDance({}); })` | any attack you wrote yourself (Level 3) | |

`t` in a formula is the time in seconds: `pen("sin(2x + 3*t)")` draws a different wave every pass.

**Operations on functions** (`scr_plot`) — they return a new formula string, so they nest:

| call | result |
|---|---|
| `f_add("sin(x)", "x/2")` | sin(x) + x/2 (any number of terms) |
| `f_sub(f, g)`, `f_mul(f, g)`, `f_div(f, g)` | f - g, f·g, f/g |
| `f_neg(f)` | -f (upside down) |
| `f_scale(f, 2)` | 2·f (taller) |
| `f_stretch(f, 3)` | f(3x) (squeezed sideways) |
| `f_shift(f, 1)` / `f_shift(f, "t")` | f(x - 1) moved right / moving right over time |
| `f_comp("sin(x)", "x^2")` | sin(x^2) = f(g(x)) |

**Fight options** (all optional): `name, hp, atk, insight, sprite, colours, variant, soul ("free" / "gravity"),
intro, spare_text, defeat_text, hint, formula, flavor (string or one per turn), questions, act_names, sub` (its line in the test menu).
Each `question(text, right, wrong, wrong, ...)` is an ACT: right = +MERCY and its attacks become visible,
wrong = angrier and faster. A fight without questions can be SPARED once every attack was survived.

Recipes also work in hand-written enemies: `static make_attack = function() { return attack_make(pen("abs(x) - 1")); };`

---

## Level 1 — one line, ready-made attacks

Put one of these in an enemy's `make_attack()` (see "Where attacks live" below).

**Bullets riding ANY formula** (`scr_attacks`). `x` and `t` (time) are available:

```gml
return new AttackGraphStream("sin(2*x + t)", { label: "y = sin(2x + t)" });
```

Options (all optional):

| option | default | meaning |
|---|---|---|
| `speed` | 1.4 | how fast bullets travel along the curve |
| `spawn_every` | 0.045 | seconds between bullets |
| `gap_on`, `gap_off` | 7, 6 | bullets per group / missing bullets per gap (the gaps are where you slip through) |
| `shift_amp` | 0.5 | how far the whole curve slides up and down (fraction of half the box) |
| `shift_speed` | 0.6 | slides per second |
| `u_min`, `u_max` | -2.6, 2.6 | x range of the formula across the box |
| `guide` | false | draw a faint preview of the curve |
| `colour`, `damage`, `duration`, `box_w`, `box_h`, `label` | | |

Formulas: `+ - * / ^`, brackets, `sin cos tan asin acos atan sqrt abs exp ln log sign floor ceil`, `pi`, `e`.
Write multiplications with `*` to be safe (`2*sin(3*x)`), and use `exp(0-x^2)` instead of `exp(-x^2)`.

**Falling masses and projectiles** (`scr_attacks`, Heavy Myth uses it):

```gml
return new AttackPhysics({ g: 420, drop_every: 0.5, launch_every: 1.2, masses: [1, 10, 50] });
```

**The math patterns** (`scr_math_attacks`), any of these names:
`"bell_rain" "hist_columns" "bits" "bits_side" "rotate" "vectors" "radial" "spiral" "roots" "series"`

```gml
return new AttackMath({ pattern: "spiral", n: 4, level: 1, label: "Four arms!" });
```

`n` = arms / roots / bins, `level` = difficulty (faster and denser), `guide: true` = show the hint lines.
These also fire a slow aimed shot every ~1.7 s.

**Mix them by turn number** — every enemy has `turns` (0, 1, 2, ...):

```gml
static make_attack = function() {
    switch (turns mod 3) {
        case 0:  return new AttackGraphStream("x^2 - 1", { label: "A parabola" });
        case 1:  return new AttackMath({ pattern: "rotate", n: 5 });
        default: return new AttackMath({ pattern: "bits", level: turns div 3 });
    }
};
```

---

## Level 2 — bullets by hand

`bullet_spawn(x, y, { ...settings })` creates one bullet. Settings:

| kind | how it moves | its settings |
|---|---|---|
| `"physics"` (default) | velocity + acceleration, pixels per second | `vx, vy, ax, ay`, `kill_floor` (vanish on the box floor) |
| `"polar"` | circles the box centre | `r` radius, `vr` radius speed, `a` angle (degrees), `va` angle speed |
| `"graph"` | rides a formula (used by AttackGraphStream) | `expr, attack, u, du, u_end, xs, ys` |
| `"mine"` | warning ring, then a blast | `fuse` seconds, `blast` radius |

Every bullet also takes: `radius` (4), `damage` (3), `colour` (white), `glyph` (text instead of a dot, e.g. `"7"`),
`label` (small text above it), `max_life` (seconds, 15).
Bullets leaving the box area disappear by themselves.

Examples (inside an attack's `step`):

```gml
var _b = global.box;
// a ball falling from a random spot on top
bullet_spawn(random_range(_b.x1 + 8, _b.x2 - 8), _b.y1 + 3, { kind: "physics", vy: 120 });
// a thrown ball with gravity
bullet_spawn(_b.x1 + 4, _b.y2 - 10, { kind: "physics", vx: 160, vy: -220, ay: 420, colour: c_orange });
// a ring of 8 bullets turning around the centre
for (var _i = 0; _i < 8; _i++) bullet_spawn(0, 0, { kind: "polar", r: 60, a: _i * 45, va: 40 });
// a number flying in from the right
bullet_spawn(_b.x2 - 4, _b.y1 + 40, { kind: "physics", vx: -100, glyph: "7", radius: 5 });
// a mine exactly where the soul is
var _s = instance_find(obj_soul, 0);
if (_s != noone) bullet_spawn(_s.x, _s.y, { kind: "mine", fuse: 0.7, blast: 26 });
```

---

## Level 3 — your own attack (choreography)

Copy this into any script (for example a new script `scr_my_attacks`) and change `step`.
`t` is the time since the attack started, so you can direct it like a timeline.

```gml
function AttackMyDance(_o) : Attack() constructor {
    label    = "My dance";
    duration = 8;
    box_w    = 260;
    box_h    = 130;
    timer    = 0;   // add any variables you need here
    side     = 1;

    static step = function(_t, _dt) {
        var _b = global.box;
        timer -= _dt;

        if (_t < 3) {                       // PHASE 1 (0-3 s): rain
            if (timer <= 0) {
                timer += 0.25;
                bullet_spawn(random_range(_b.x1 + 8, _b.x2 - 8), _b.y1 + 3, { kind: "physics", vy: 130 });
            }
        } else if (_t < 6) {                // PHASE 2 (3-6 s): walls from alternating sides
            if (timer <= 0) {
                timer += 0.8;
                var _gap = irandom(4);      // one hole in every wall
                for (var _i = 0; _i < 6; _i++) {
                    if (_i == _gap) continue;
                    var _x = (side == 1) ? _b.x1 + 4 : _b.x2 - 4;
                    var _vx = side * 110;   // copy values into locals first, then use them in { }
                    bullet_spawn(_x, _b.y1 + 12 + _i * 20, { kind: "physics", vx: _vx });
                }
                side = -side;
            }
        } else {                            // PHASE 3 (6-8 s): spinning finale
            if (timer <= 0) {
                timer += 0.15;
                bullet_spawn(0, 0, { kind: "polar", r: 5, vr: 70, a: _t * 200 });
            }
        }
    };
}
```

Then use it: `return new AttackMyDance({});`

**Two rules that avoid crashes:**
1. Inside `{ ... }` never use `self`. If a bullet needs the attack itself, write `var _me = self;` before and pass `_me`.
2. Read the box from `global.box` inside `step` (it moves while the box resizes).

**Dodge modes:** an enemy's `soul_mode = "gravity"` gives the blue soul (falls, UP jumps). Default is `"free"` (red).

---

## Where attacks live

| enemy | file | what to change |
|---|---|---|
| POLYNOMIUS, HEAVY MYTH | `scr_enemies` | their `static make_attack = function() { ... }` |
| random math enemies | `scr_math_enemies` | `MathEnemy.make_attack`, and each class's `patterns` list in `math_class_info()` |
| a new pattern for the math classes | `scr_math_attacks` | add a `case "my_pattern":` in `AttackMath.step`, then put `"my_pattern"` into a class's `patterns` list and give it a label in `make_attack` |
| your own fights | `scr_my_fights` | `fight("id", { ... })` inside `my_fights()` — see Level 0 |
| a new story enemy (hand-written) | `scr_enemies` | copy `EnemyHeavyMyth`, rename it, give it a `sprite_frame`, add it to `enemy_create()` and to the test menu list in `obj_select` Create |

## Difficulty knobs

| what | where |
|---|---|
| seconds of standing still before a mine | `camp_limit = 0.9` in `obj_battle` Create |
| mine warning time / blast size | `fuse: 0.55, blast: 22` in `camp_step` (`obj_battle` Create) |
| aimed shots of the math patterns | `max(0.8, 1.7 - 0.15 * level)` in `scr_math_attacks` |
| how fast random enemies get harder | `_lv = rage + floor(turns / 2)` in `MathEnemy.make_attack` |
| player HP / attack | `player_init()` in `scr_core` |

## Formulas in labels, questions and answers (LaTeX)
Every text in battles, menus and books is typeset by `scr_text`, so formulas look like real math.

**Plain strings already work:** `^` makes an exponent, `*` between two things becomes a centred dot,
`sqrt(...)` gets a root sign, and `->  =>  <=>  <=  >=  !=` become arrows and signs.
`"9x^{2}*y^{2} + 4"` is drawn as 9x²·y² + 4, and `"e^(-x^2/2)"` raises the whole -x²/2.

**For anything more, write LaTeX between `$` signs** (in GML strings every backslash is doubled):

| you write (GML string) | you get |
|---|---|
| `"$f(x,y) = 3x^{3} \cdot 4y^{2}$"` | f(x,y) = 3x³ · 4y² |
| `"$\frac{d}{dx} \sin(2x)$ = ?"` | a stacked fraction d/dx, then sin(2x) = ? |
| `"$\int_0^{3} (4x + 2)\,dx$"` | an integral from 0 to 3 |
| `"$\lim_{x \to \infty} \frac{3x^2 + 1}{5x^2}$"` | a limit with a stacked fraction |
| `"$\sum_{k=0}^{\infty} q^k$"` | Σ with k=0 below and ∞ above |
| `"$\begin{bmatrix} a & b \\ c & d \end{bmatrix}$"` | a 2x2 matrix in brackets (`pmatrix`, `vmatrix` too) |
| `"$\sqrt{a^2 + b^2}$"`, `"$v_{0x}$"` | root sign with a bar, index |

Symbols: `\pi \theta \lambda \alpha \beta \gamma \delta \epsilon \mu \rho \sigma \tau \phi \omega \Sigma \Delta \Omega
\int \partial \nabla \infty \sim \le \ge \ne \approx \to \Rightarrow \Leftrightarrow \pm \cdot \times \circ \in
\forall \exists \neg \wedge \vee`, names `\sin \cos \tan \ln \log \exp \lim \det \max \min`, `\text{words}`,
spaces `\, \; \quad \qquad`. Inside `$...$` spaces are ignored and the spacing around `=`, `+`, `-` is automatic.

- Drawing text yourself: `text_draw(x, y, text, colour, room_text_px(), wrap_width, fa_left, line_height)` in a room
  (battle), `ui_text(x, y, text, colour)` in Draw GUI. `text_width()` / `text_height()` measure.
- `math_mono(c, xp, yp)` builds monomials like `3x^{3}*y^{2}`: the x part and the y part are always separated by a dot.
- Fonts: `spr_font_ui` (5x7, real lowercase, math symbols) and `spr_font_sup` (3x5, exponents). They are drawn in
  `.claude/sprite_src/ui_font.py`, which also writes their widths to `scr_font_data`.
