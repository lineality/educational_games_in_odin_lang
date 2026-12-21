#### Science-Fiction Snow-Detective

A Space-Opera Educational-Variation on Newspaper-Detective; the same game in a new setting.

1. Expand the Star Wars Vocabulary (Section 1): Add entries to HEADLINE_CREATURES, HEADLINE_FOODS, HEADLINE_PLACES, HEADLINE_COLORS, HEADLINE_ADJECTIVES, and HEADLINE_VERBS using the suggestions in the comments.

2. Add a Form 3 Sentence Pattern (build_madlib_headline): Change rand.int_max(2) to rand.int_max(3) and add a case 2: pattern (for example: "{A/An} {adjective} {creature} builds a snow-fort on {place}.").

3. Add a New River Shape (River_Shape + draw_river_item): Add .Speeder or .Iceberg to River_Shape, register it in RIVER_OBJECTS with a distinct color_name, and draw its rectangles inside draw_river_item.

Students can mod game step by step:
- Level 1 (Word Lists): Add words to HEADLINE_ANIMALS, HEADLINE_FOODS, or HEADLINE_VERBS in Section 1.
- Level 2 (Color-Coded River Objects): Add new entries to RIVER_OBJECTS (e.g., "brown", "sausages", "pink", "flamingos", or "purple", "submarines").
- Level 3 (New Mad-Lib Form): Add a case 2: inside build_madlib_headline (and change rand.int_max(2) to rand.int_max(3)) for a 3rd headline formula, such as "{A/An} {adjective} {animal} found {a/an} {color} {noun}!".
- Level 4 (Graphics Upgrade): Add a new River_Shape enum option and draw it inside draw_river_item—or swap in k2.draw_circle for round green turtle shells or custom sprites/textures later.
- Level 5 (Difficulty Scaling): Increase lane.speed slightly based on game.edition_number, or change NUM_MISSING_LETTERS on higher editions!
