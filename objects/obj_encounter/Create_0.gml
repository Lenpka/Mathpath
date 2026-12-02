/// obj_encounter - Create
// An enemy standing in the overworld. Walk into it to start its battle.
// Choose the enemy in the instance's Creation Code, e.g.:  encounter = "heavy_myth";
// Keys: "polynomius" (math), "heavy_myth" (physics) - see enemy_create().
encounter = "polynomius";
enemy     = undefined; // built on the first Step, after Creation Code has run
save_key  = "";
t         = random(10);
