#### Newspaper Detective

Students can mod game step by step:
- Level 1 (Word Lists): Add silly words to HEADLINE_ANIMALS, HEADLINE_FOODS, or HEADLINE_VERBS in Section 1.
- Level 2 (Color-Coded River Objects): Add new entries to RIVER_OBJECTS (e.g., "brown", "sausages", "pink", "flamingos", or "purple", "submarines").
- Level 3 (New Mad-Lib Form): Add a case 2: inside build_madlib_headline (and change rand.int_max(2) to rand.int_max(3)) for a 3rd headline formula, such as "{A/An} {adjective} {animal} found {a/an} {color} {noun}!".
- Level 4 (Graphics Upgrade): Add a new River_Shape enum option and draw it inside draw_river_item—or swap in k2.draw_circle for round green turtle shells or custom sprites/textures later.
- Level 5 (Difficulty Scaling): Increase lane.speed slightly based on game.edition_number, or change NUM_MISSING_LETTERS on higher editions!
