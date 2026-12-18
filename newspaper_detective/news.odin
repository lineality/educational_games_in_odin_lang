package main

import "core:fmt"
import "core:math/rand"
import "core:time"
import "core:unicode"
import "core:unicode/utf8"
import k2 "karl2d" // Adjust import path if karl2d is in a subfolder

// Newspaper Detective: An Educational Game

// ============================================================================
// SECTION 1: STUDENT WORKSHOP — EDIT & ADD YOUR OWN WORDS & OBJECTS HERE!
// ============================================================================

// === Virtual Game Board Size (auto-scales to fit ANY window or HiDPI screen!) ===
GAME_W    :: 950 // 19 columns * 50 pixels
GAME_H    :: 670 // 12 grid rows (600px) + 70px Detective Notebook footer
GRID_SIZE :: 50

TOP_WOODS_ROW    :: 2  // Row with top pine trees & Newsroom Door
BOTTOM_WOODS_ROW :: 11 // Row with bottom pine trees & starting trail

// Door / trail clearing in the middle of the top & bottom woods (columns 8, 9, 10)
CLEARING_LEFT_X  :: 8 * GRID_SIZE  // 400
CLEARING_RIGHT_X :: 11 * GRID_SIZE // 550

// Gameplay Tuning Knobs
NUM_MISSING_LETTERS :: 3
NUM_RIVER_LANES     :: 2
NUM_LETTER_ROADS    :: 3
NUM_ACTIVE_LANES    :: NUM_RIVER_LANES + NUM_LETTER_ROADS // 5 total puzzle lanes

// The 5 rows on the map that hold rivers and letter roads (rows 5, 8, 10 are safe grass!)
ACTIVE_LANE_ROWS := [NUM_ACTIVE_LANES]int{3, 4, 6, 7, 9}

// Characters used as wrong/decoy tiles on the letter roads
DECOY_POOL := "abcdefghijklmnopqrstuvwxyz0123456789"

// === DARK MODE COLOR PALETTE (Red, Green, Blue, Alpha from 0 to 255) ===
// STUDENT CHALLENGE: Try changing these colors to make a sunset or snow theme!
COLOR_BG_DARK      :: k2.Color{16, 20, 30, 255}    // Deep midnight background
COLOR_HEADER_BG    :: k2.Color{24, 30, 44, 255}    // Top & bottom bar slate
COLOR_CARD_DARK    :: k2.Color{28, 34, 48, 255}    // Start & win screen card
COLOR_PANEL_DARK   :: k2.Color{20, 25, 36, 255}    // Headline strip & sub-panels
COLOR_BORDER_GOLD  :: k2.Color{162, 134, 78, 255}  // Subtle brass newspaper trim

COLOR_TEXT_LIGHT   :: k2.Color{234, 228, 212, 255} // Warm easy-on-eyes off-white
COLOR_TEXT_MUTED   :: k2.Color{172, 182, 200, 255} // Soft gray for secondary info
COLOR_ACCENT_GOLD  :: k2.Color{245, 206, 98, 255}  // Titles & highlights
COLOR_ACCENT_CORAL :: k2.Color{242, 132, 112, 255} // Sub-headings

COLOR_TILE_BG      :: k2.Color{38, 46, 64, 255}    // Dark slate letter tile
COLOR_TILE_BORDER  :: k2.Color{180, 152, 96, 255}  // Gold rim around letter tiles
COLOR_INK_DARK     :: k2.Color{22, 24, 30, 255}

COLOR_GRASS_SAFE   :: k2.Color{46, 86, 48, 255}    // Calm twilight forest grass
COLOR_GRASS_WOODS  :: k2.Color{32, 62, 36, 255}    // Darker woods floor
COLOR_ROAD_DIRT    :: k2.Color{74, 68, 62, 255}    // Earthy forest trail
COLOR_ROAD_STRIPE  :: k2.Color{98, 90, 82, 255}
COLOR_WATER_BLUE   :: k2.Color{28, 76, 142, 255}
COLOR_WATER_RIPPLE :: k2.Color{54, 110, 182, 255}

COLOR_TREE_GREEN   :: k2.Color{30, 116, 48, 255}
COLOR_TREE_LIGHT   :: k2.Color{48, 146, 66, 255}
COLOR_TRUNK_BROWN  :: k2.Color{98, 62, 36, 255}

COLOR_DOOR_LOCKED  :: k2.Color{120, 64, 42, 255}
COLOR_DOOR_OPEN    :: k2.Color{242, 198, 64, 255}

COLOR_GOOD_TEXT    :: k2.Color{118, 234, 142, 255}
COLOR_HINT_TEXT    :: k2.Color{250, 220, 116, 255}
COLOR_ERROR_TEXT   :: k2.Color{255, 126, 116, 255}

// === River Object Colors & Shapes ===
// Try adding your own shape here and drawing it inside `draw_river_item`!
River_Shape :: enum {
	Log,       // Simple brown rectangle with wood grain
	Hotdog,    // Bun + sausage + yellow mustard stripe
	Banana,    // Curved yellow banana with brown tips
	Turtle,    // Shell + 4 tiny flippers + head
	Crocodile, // Long bumpy green body with eyes
}

River_Object_Def :: struct {
	color_name:  string,      // Shown in the header clue (e.g. "yellow")
	object_name: string,      // Plural name for the clue (e.g. "bananas")
	color:       k2.Color,    // Main color
	accent:      k2.Color,    // Detail/highlight color
	shape:       River_Shape, // Which drawing style to use
}

// STUDENT CHALLENGE: Add your own river objects to this list/array:
// Example: { "purple", "boats", {155, 80, 200, 255}, {210, 160, 240, 255}, .Log }
RIVER_OBJECTS := [?]River_Object_Def{
	{
		color_name  = "brown",
		object_name = "logs",
		color       = {148, 92, 50, 255},
		accent      = {98, 58, 28, 255},
		shape       = .Log,
	},
	{
		color_name  = "brown",
		object_name = "hot-dogs",
		color       = {174, 86, 52, 255},
		accent      = {245, 212, 66, 255},
		shape       = .Hotdog,
	},
	{
		color_name  = "yellow",
		object_name = "bananas",
		color       = {248, 216, 58, 255},
		accent      = {115, 76, 36, 255},
		shape       = .Banana,
	},
	{
		color_name  = "green",
		object_name = "turtles",
		color       = {52, 170, 78, 255},
		accent      = {26, 102, 46, 255},
		shape       = .Turtle,
	},
	{
		color_name  = "green",
		object_name = "crocodiles",
		color       = {102, 184, 58, 255},
		accent      = {42, 92, 26, 255},
		shape       = .Crocodile,
	},
	{
		color_name  = "orange",
		object_name = "rafts",
		color       = {238, 136, 48, 255},
		accent      = {172, 82, 20, 255},
		shape       = .Log,
	},
}

// === Mad-Lib Headline Word Lists/Arrays ===
// Form 1: "{A/An} {color} {animal} eats {a/an} {taste} {food}."
// Form 2: "{A/An} {adjective} {animal} {verb} on the {noun}."
//
// STUDENT CHALLENGE: Add your own silly words to any list/array below!

HEADLINE_COLORS := [?]string{
	"green", "purple", "orange", "yellow", "silver", "golden", "blue", "pink",
}

HEADLINE_ANIMALS := [?]string{
	"horse", "fish", "tiger", "panda", "frog", "duck",
	"shark", "zebra", "camel", "koala", "otter", "rabbit",
}

HEADLINE_TASTES := [?]string{
	"spicy", "sweet", "sour", "salty", "crunchy", "icy", "yummy", "bitter",
}

HEADLINE_FOODS := [?]string{
	"apple", "banana", "pizza", "taco", "melon",
	"cookie", "carrot", "pretzel", "mango", "donut",
}

HEADLINE_ADJECTIVES := [?]string{
	"sleepy", "brave", "big", "noisy", "happy",
	"fuzzy", "clumsy", "speedy", "bouncy", "tiny",
}

HEADLINE_VERBS := [?]string{
	"runs", "jumps", "dances", "naps", "sings",
	"skates", "hops", "spins", "laughs", "slides",
}

HEADLINE_NOUNS := [?]string{
	"table", "bridge", "carpet", "rocket", "ladder",
	"pillow", "island", "school", "castle", "bench",
}


// ============================================================================
// SECTION 2: DATA STRUCTURES (Blueprints for Our Game)
// ============================================================================

Game_Screen :: enum {
	Story_Intro,      // Opening story page
	Playing,          // Exploring the forest
	Headline_Printed, // Level complete. Front page celebration
}

Lane_Kind :: enum {
	River,
	Letter_Road,
}

// A floating object in a river (safe or unsafe)
River_Item :: struct {
	x:       f32,
	w:       f32,
	is_safe: bool,
	def:     River_Object_Def,
}

// A wind-blown character tile moving along a letter road
Letter_Tile :: struct {
	x:         f32,
	w:         f32,
	letter:    rune, // Uses rune so UTF-8 characters are naturally supported
	collected: bool,
}

MAX_RIVER_ITEMS :: 4
MAX_ROAD_TILES  :: 6
MAX_HEADLINE    :: 128

// One horizontal lane (either a River or a Letter Road)
Lane :: struct {
	row:         int,
	kind:        Lane_Kind,
	speed:       f32, // Positive = moves right, Negative = moves left
	wrap_span:   f32, // Keeps spacing completely even when objects wrap around

	river_items: [MAX_RIVER_ITEMS]River_Item,
	tiles:       [MAX_ROAD_TILES]Letter_Tile,
}

Player :: struct {
	row: int, // Exact grid row (prevents half-row glitches)
	x:   f32, // Smooth horizontal position (so riding river logs is silky smooth)
	w:   f32,
	h:   f32,
}

Level :: struct {
	// The full headline stored as runes, plus which slots are blanked out
	headline_runes: [MAX_HEADLINE]rune,
	headline_len:   int,
	is_redacted:    [MAX_HEADLINE]bool,
	is_revealed:    [MAX_HEADLINE]bool,

	// The 3 target letters (lowercased) needed to finish this headline
	target_letters: [NUM_MISSING_LETTERS]rune,

	// Safe & unsafe river object definitions for this level
	safe_river_obj:   River_Object_Def,
	unsafe_river_obj: River_Object_Def,

	// The 5 active lanes (2 rivers + 3 letter roads in a random order)
	lanes: [NUM_ACTIVE_LANES]Lane,
}

Game_State :: struct {
	screen:              Game_Screen,
	edition_number:      int,
	mistakes_this_level: int,
	reset_flash_timer:   f32,

	player: Player,
	level:  Level,

	// Bottom notebook feedback message stored safely in a fixed buffer
	feedback_buf:   [128]u8,
	feedback_len:   int,
	feedback_color: k2.Color,
}


// ============================================================================
// SECTION 3: LEVEL GENERATION (Mad-Libs, Redacting Letters, & Shuffling Lanes)
// ============================================================================

// Pick one random item from any slice
pick_random :: proc(items: []$T) -> T {
	return items[rand.int_max(len(items))]
}

// Returns "A"/"An" (or "a"/"an") based on whether `word` starts with a vowel
article_for :: proc(word: string, capitalize: bool) -> string {
	starts_with_vowel := false
	if len(word) > 0 {
		first := unicode.to_lower(rune(word[0]))
		starts_with_vowel = (first == 'a' || first == 'e' || first == 'i' || first == 'o' || first == 'u')
	}

	if capitalize {
		return starts_with_vowel ? "An" : "A"
	}
	return starts_with_vowel ? "an" : "a"
}

// Builds a brand-new silly headline using Form 1 or Form 2!
// STUDENT CHALLENGE: Add a `case 2:` for your own Form 3 sentence pattern!
build_madlib_headline :: proc(buf: []u8) -> string {
	pattern_choice := rand.int_max(2)

	switch pattern_choice {
	case 0:
		// Form 1: "{A/An} {color} {animal} eats {a/an} {taste} {food}."
		color  := pick_random(HEADLINE_COLORS[:])
		animal := pick_random(HEADLINE_ANIMALS[:])
		taste  := pick_random(HEADLINE_TASTES[:])
		food   := pick_random(HEADLINE_FOODS[:])

		art1 := article_for(color, true)
		art2 := article_for(taste, false)
		return fmt.bprintf(buf, "%s %s %s eats %s %s %s.", art1, color, animal, art2, taste, food)

	case:
		// Form 2: "{A/An} {adjective} {animal} {verb} on the {noun}."
		adj    := pick_random(HEADLINE_ADJECTIVES[:])
		animal := pick_random(HEADLINE_ANIMALS[:])
		verb   := pick_random(HEADLINE_VERBS[:])
		noun   := pick_random(HEADLINE_NOUNS[:])

		art := article_for(adj, true)
		return fmt.bprintf(buf, "%s %s %s %s on the %s.", art, adj, animal, verb, noun)
	}
}

Word_Span :: struct {
	start:  int,
	length: int,
}

// Checks if a word is "the" so we prefer redacting more interesting words
is_word_the :: proc(runes: []rune, span: Word_Span) -> bool {
	if span.length != 3 { return false }
	return unicode.to_lower(runes[span.start]) == 't' &&
	       unicode.to_lower(runes[span.start + 1]) == 'h' &&
	       unicode.to_lower(runes[span.start + 2]) == 'e'
}

// Picks 3 letters inside content words to blank out as '_'
redact_headline_letters :: proc(level: ^Level) {
	// 1. Find all words in the headline that have at least 3 letters
	words: [32]Word_Span
	word_count := 0

	i := 0
	for i < level.headline_len {
		if unicode.is_letter(level.headline_runes[i]) {
			start := i
			for i < level.headline_len && unicode.is_letter(level.headline_runes[i]) {
				i += 1
			}
			span := Word_Span{start = start, length = i - start}
			if span.length >= 3 && !is_word_the(level.headline_runes[:level.headline_len], span) {
				if word_count < len(words) {
					words[word_count] = span
					word_count += 1
				}
			}
		} else {
			i += 1
		}
	}

	// 2. Shuffle the candidate words so blanks appear in different words each level
	for k := word_count - 1; k > 0; k -= 1 {
		swap_idx := rand.int_max(k + 1)
		words[k], words[swap_idx] = words[swap_idx], words[k]
	}

	// 3. Redact 1 random letter from up to 3 different words
	chosen_count := 0
	for w_idx := 0; w_idx < word_count && chosen_count < NUM_MISSING_LETTERS; w_idx += 1 {
		span := words[w_idx]
		letter_pos := span.start + rand.int_max(span.length)
		level.is_redacted[letter_pos] = true
		level.is_revealed[letter_pos] = false
		level.target_letters[chosen_count] = unicode.to_lower(level.headline_runes[letter_pos])
		chosen_count += 1
	}

	// Fallback if a custom student sentence had fewer than 3 long words
	for chosen_count < NUM_MISSING_LETTERS {
		for idx in 0 ..< level.headline_len {
			if unicode.is_letter(level.headline_runes[idx]) && !level.is_redacted[idx] {
				level.is_redacted[idx] = true
				level.is_revealed[idx] = false
				level.target_letters[chosen_count] = unicode.to_lower(level.headline_runes[idx])
				chosen_count += 1
				break
			}
		}
		break
	}
}

// Picks a decoy letter/number that is NOT one of the level's missing target letters
pick_decoy_character :: proc(targets: [NUM_MISSING_LETTERS]rune) -> rune {
	for _ in 0 ..< 100 {
		candidate := rune(DECOY_POOL[rand.int_max(len(DECOY_POOL))])
		is_target := false
		for t in targets {
			if candidate == t {
				is_target = true
				break
			}
		}
		if !is_target {
			return candidate
		}
	}
	return '9'
}

// Updates the feedback message shown in the bottom Detective Notebook bar
set_feedback :: proc(game: ^Game_State, color: k2.Color, format_str: string, args: ..any) {
	msg := fmt.bprintf(game.feedback_buf[:], format_str, ..args)
	game.feedback_len = len(msg)
	game.feedback_color = color
}

get_feedback :: proc(game: ^Game_State) -> string {
	return string(game.feedback_buf[:game.feedback_len])
}

// Places the Detective back in the bottom woods entrance
place_player_at_start :: proc(player: ^Player) {
	player.w = 38
	player.h = 38
	player.row = BOTTOM_WOODS_ROW
	player.x = (CLEARING_LEFT_X + CLEARING_RIGHT_X) * 0.5 - player.w * 0.5
}

// Builds a brand-new level (new headline, new river clue, shuffled lanes)
generate_level :: proc(game: ^Game_State) {
	game.level = Level{}
	game.mistakes_this_level = 0
	game.reset_flash_timer = 0

	// 1. Build the Mad-Lib headline and store its runes
	headline_buf: [256]u8
	headline_str := build_madlib_headline(headline_buf[:])
	rune_idx := 0
	for r in headline_str {
		if rune_idx < MAX_HEADLINE {
			game.level.headline_runes[rune_idx] = r
			rune_idx += 1
		}
	}
	game.level.headline_len = rune_idx

	// 2. Redact 3 letters from the headline
	redact_headline_letters(&game.level)

	// 3. Pick a SAFE river object and an UNSAFE river object of a DIFFERENT color
	safe_idx := rand.int_max(len(RIVER_OBJECTS))
	game.level.safe_river_obj = RIVER_OBJECTS[safe_idx]

	unsafe_idx := safe_idx
	for _ in 0 ..< 50 {
		candidate_idx := rand.int_max(len(RIVER_OBJECTS))
		if RIVER_OBJECTS[candidate_idx].color_name != game.level.safe_river_obj.color_name {
			unsafe_idx = candidate_idx
			break
		}
	}
	game.level.unsafe_river_obj = RIVER_OBJECTS[unsafe_idx]

	// 4. Shuffle which of the 5 active lanes are Rivers (2) vs Letter Roads (3)
	lane_kinds := [NUM_ACTIVE_LANES]Lane_Kind{
		.River, .River,
		.Letter_Road, .Letter_Road, .Letter_Road,
	}
	for k := NUM_ACTIVE_LANES - 1; k > 0; k -= 1 {
		swap_idx := rand.int_max(k + 1)
		lane_kinds[k], lane_kinds[swap_idx] = lane_kinds[swap_idx], lane_kinds[k]
	}

	// 5. Fill each lane with moving river objects OR moving letter tiles
	road_number := 0
	for i in 0 ..< NUM_ACTIVE_LANES {
		lane := &game.level.lanes[i]
		lane.row = ACTIVE_LANE_ROWS[i]
		lane.kind = lane_kinds[i]

		// Alternate left and right directions so each row feels dynamic
		direction: f32 = (i % 2 == 0) ? 1.0 : -1.0

		switch lane.kind {
		case .River:
			speed := f32(62 + rand.int_max(30))
			lane.speed = speed * direction

			spacing :: f32(275.0)
			lane.wrap_span = spacing * f32(MAX_RIVER_ITEMS) // 1100px keeps spacing even!
			start_offset := f32(rand.int_max(120))

			for item_idx in 0 ..< MAX_RIVER_ITEMS {
				is_safe := (item_idx % 2 == 0)
				lane.river_items[item_idx] = River_Item{
					x       = start_offset + f32(item_idx) * spacing - 100.0,
					w       = 136.0,
					is_safe = is_safe,
					def     = is_safe ? game.level.safe_river_obj : game.level.unsafe_river_obj,
				}
			}

		case .Letter_Road:
			speed := f32(68 + rand.int_max(32))
			lane.speed = speed * direction

			spacing :: f32(180.0)
			lane.wrap_span = spacing * f32(MAX_ROAD_TILES) // 1080px keeps spacing even!
			start_offset := f32(rand.int_max(100))

			// Each of the 3 letter roads carries one of the 3 redacted letters!
			// Putting 2 copies on opposite sides means you never wait long for it.
			target_letter := game.level.target_letters[road_number]
			road_number += 1

			for tile_idx in 0 ..< MAX_ROAD_TILES {
				letter: rune
				if tile_idx == 0 || tile_idx == 3 {
					letter = target_letter
				} else {
					letter = pick_decoy_character(game.level.target_letters)
				}

				lane.tiles[tile_idx] = Letter_Tile{
					x         = start_offset + f32(tile_idx) * spacing - 60.0,
					w         = 44.0,
					letter    = letter,
					collected = false,
				}
			}
		}
	}

	place_player_at_start(&game.player)
	set_feedback(
		game,
		COLOR_HINT_TEXT,
		"Find the missing letters. Cross rivers on %s %s.",
		game.level.safe_river_obj.color_name,
		game.level.safe_river_obj.object_name,
	)
}

// Resets the current puzzle attempt after a mistake (keeps the SAME headline to learn from!)
reset_level_attempt :: proc(game: ^Game_State) {
	game.mistakes_this_level += 1
	game.reset_flash_timer = 0.35

	place_player_at_start(&game.player)

	// Re-hide all redacted letters
	for i in 0 ..< game.level.headline_len {
		game.level.is_revealed[i] = false
	}

	// Restore all letter tiles on the roads
	for &lane in game.level.lanes {
		if lane.kind == .Letter_Road {
			for &tile in lane.tiles {
				tile.collected = false
			}
		}
	}
}


// ============================================================================
// SECTION 4: GAMEPLAY UPDATE (Input, Movement, Hangman, & River Rules)
// ============================================================================

// Counts how many '_' blanks are still unfound in the headline
count_remaining_blanks :: proc(level: ^Level) -> int {
	remaining := 0
	for i in 0 ..< level.headline_len {
		if level.is_redacted[i] && !level.is_revealed[i] {
			remaining += 1
		}
	}
	return remaining
}

// Checks if `letter` matches any unfound blank (case-insensitive)
is_letter_needed :: proc(level: ^Level, letter: rune) -> bool {
	lower := unicode.to_lower(letter)
	for i in 0 ..< level.headline_len {
		if level.is_redacted[i] && !level.is_revealed[i] {
			if unicode.to_lower(level.headline_runes[i]) == lower {
				return true
			}
		}
	}
	return false
}

// Hangman reveal: fills in EVERY blank matching `collected` across the headline!
collect_letter :: proc(game: ^Game_State, collected: rune) {
	lower := unicode.to_lower(collected)

	for i in 0 ..< game.level.headline_len {
		if game.level.is_redacted[i] && !game.level.is_revealed[i] {
			if unicode.to_lower(game.level.headline_runes[i]) == lower {
				game.level.is_revealed[i] = true
			}
		}
	}

	// Hide all tiles of this letter on every road so you don't trip on it later
	for &lane in game.level.lanes {
		if lane.kind == .Letter_Road {
			for &tile in lane.tiles {
				if unicode.to_lower(tile.letter) == lower {
					tile.collected = true
				}
			}
		}
	}

	left := count_remaining_blanks(&game.level)
	if left == 0 {
		set_feedback(game, COLOR_GOOD_TEXT, "Headline fixed! Hop into the OPEN Newsroom Door at the top.")
	} else {
		set_feedback(game, COLOR_GOOD_TEXT, "Good Jorb! Found '%r': %d blank(s) left.", collected, left)
	}
}

player_rect :: proc(p: Player) -> k2.Rect {
	y := f32(p.row) * GRID_SIZE + (GRID_SIZE - p.h) * 0.5
	return k2.Rect{x = p.x, y = y, w = p.w, h = p.h}
}

rects_overlap :: proc(a, b: k2.Rect) -> bool {
	return a.x < b.x + b.w &&
	       a.x + a.w > b.x &&
	       a.y < b.y + b.h &&
	       a.y + a.h > b.y
}

handle_player_input :: proc(game: ^Game_State) {
	p := &game.player
	center_x := p.x + p.w * 0.5

	// Move UP
	if k2.key_went_down(.Up) || k2.key_went_down(.W) {
		next_row := p.row - 1
		if next_row == TOP_WOODS_ROW {
			// Only allow entering the Newsroom Door gap in the middle!
			in_door_gap := center_x >= CLEARING_LEFT_X && center_x <= CLEARING_RIGHT_X
			if !in_door_gap {
				set_feedback(game, COLOR_HINT_TEXT, "Pine trees block your way. Aim for the Newsroom Door.")
			} else if count_remaining_blanks(&game.level) > 0 {
				set_feedback(game, COLOR_HINT_TEXT, "Oh No! The Door is LOCKED! Find all missing letters first.")
			} else {
				p.row = next_row
			}
		} else if next_row > TOP_WOODS_ROW {
			p.row = next_row
		}
	}

	// Move DOWN
	if k2.key_went_down(.Down) || k2.key_went_down(.S) {
		next_row := p.row + 1
		if next_row == BOTTOM_WOODS_ROW {
			in_trail_gap := center_x >= CLEARING_LEFT_X && center_x <= CLEARING_RIGHT_X
			if in_trail_gap {
				p.row = next_row
			}
		} else if next_row < BOTTOM_WOODS_ROW {
			p.row = next_row
		}
	}

	// Move LEFT / RIGHT
	if k2.key_went_down(.Left) || k2.key_went_down(.A) {
		p.x -= GRID_SIZE
	}
	if k2.key_went_down(.Right) || k2.key_went_down(.D) {
		p.x += GRID_SIZE
	}

	// Keep the player inside the game board (or inside the clearing if in the woods row)
	min_x: f32 = 4
	max_x: f32 = f32(GAME_W) - p.w - 4
	if p.row == BOTTOM_WOODS_ROW || p.row == TOP_WOODS_ROW {
		min_x = CLEARING_LEFT_X + 4
		max_x = CLEARING_RIGHT_X - p.w - 4
	}
	if p.x < min_x { p.x = min_x }
	if p.x > max_x { p.x = max_x }

	// Handy classroom shortcuts: R = Retry current headline, N = New headline
	if k2.key_went_down(.R) {
		reset_level_attempt(game)
		set_feedback(game, COLOR_HINT_TEXT, "Reset to the forest trail. Try again.")
	}
	if k2.key_went_down(.N) {
		generate_level(game)
	}
}

update_lanes :: proc(game: ^Game_State, dt: f32) {
	for &lane in game.level.lanes {
		switch lane.kind {
		case .River:
			for &item in lane.river_items {
				item.x += lane.speed * dt
				if lane.speed > 0 && item.x > f32(GAME_W) + 20 {
					item.x -= lane.wrap_span
				} else if lane.speed < 0 && item.x + item.w < -20 {
					item.x += lane.wrap_span
				}
			}

		case .Letter_Road:
			for &tile in lane.tiles {
				tile.x += lane.speed * dt
				if lane.speed > 0 && tile.x > f32(GAME_W) + 20 {
					tile.x -= lane.wrap_span
				} else if lane.speed < 0 && tile.x + tile.w < -20 {
					tile.x += lane.wrap_span
				}
			}
		}
	}
}

update_playing :: proc(game: ^Game_State, dt: f32) {
	if game.reset_flash_timer > 0 {
		game.reset_flash_timer -= dt
		if game.reset_flash_timer < 0 { game.reset_flash_timer = 0 }
	}

	handle_player_input(game)
	update_lanes(game, dt)

	// Check if the player is standing in one of the 5 active lanes
	p_rect := player_rect(game.player)
	p_center_x := game.player.x + game.player.w * 0.5

	for &lane in game.level.lanes {
		if lane.row != game.player.row {
			continue
		}

		switch lane.kind {
		case .River:
			on_safe := false
			hit_unsafe := false

			for item in lane.river_items {
				// Slight 6px forgiveness on the edges makes jumping feel great
				if p_center_x >= item.x - 6 && p_center_x <= item.x + item.w + 6 {
					if item.is_safe {
						on_safe = true
					} else {
						hit_unsafe = true
					}
				}
			}

			if on_safe {
				// Ride smoothly with the safe floating object!
				game.player.x += lane.speed * dt
				new_center := game.player.x + game.player.w * 0.5
				if new_center < 0 || new_center > f32(GAME_W) {
					reset_level_attempt(game)
					set_feedback(game, COLOR_ERROR_TEXT, "Drifted downstream: Jump off before the edge.")
				}
			} else if hit_unsafe {
				safe := game.level.safe_river_obj
				bad  := game.level.unsafe_river_obj
				reset_level_attempt(game)
				set_feedback(
					game,
					COLOR_ERROR_TEXT,
					"Avoid %s %s. Cross on %s %s.",
					bad.color_name, bad.object_name,
					safe.color_name, safe.object_name,
				)
			} else {
				safe := game.level.safe_river_obj
				reset_level_attempt(game)
				set_feedback(
					game,
					COLOR_ERROR_TEXT,
					"Splash! Hop onto %s %s to cross the river.",
					safe.color_name, safe.object_name,
				)
			}

		case .Letter_Road:
			lane_y := f32(lane.row) * GRID_SIZE
			for tile in lane.tiles {
				if tile.collected { continue }

				// Slightly inset hitbox (4px) so corner grazes feel fair
				tile_rect := k2.Rect{
					x = tile.x + 4,
					y = lane_y + 6,
					w = tile.w - 8,
					h = GRID_SIZE - 12,
				}

				if rects_overlap(p_rect, tile_rect) {
					if is_letter_needed(&game.level, tile.letter) {
						collect_letter(game, tile.letter)
					} else {
						wrong_char := tile.letter
						reset_level_attempt(game)
						set_feedback(
							game,
							COLOR_ERROR_TEXT,
							"Oops... '%r' is not a missing letter -> Headline Reset",
							wrong_char,
						)
					}
					break
				}
			}
		}

		break
	}

	// Check win condition: reached the Newsroom Door with all letters found!
	if game.player.row == TOP_WOODS_ROW && count_remaining_blanks(&game.level) == 0 {
		game.screen = .Headline_Printed
	}
}


// ============================================================================
// SECTION 5: DRAWING HELPERS (Scaffolded for Easy Graphics Upgrades!)
// ============================================================================

// Computes a centered camera that cleanly scales our 950x670 board to ANY window
// size or HiDPI monitor without stretching or leaving blank green margins!
make_fit_camera :: proc() -> k2.Camera {
	win_w := f32(k2.get_screen_width())
	win_h := f32(k2.get_screen_height())

	zoom: f32 = 1.0
	if win_w > 0 && win_h > 0 {
		zoom = min(win_w / f32(GAME_W), win_h / f32(GAME_H))
	}

	return k2.Camera{
		target = {f32(GAME_W) * 0.5, f32(GAME_H) * 0.5},
		offset = {win_w * 0.5, win_h * 0.5},
		zoom   = zoom,
	}
}

// Masks off the area outside the 950x670 game board so wrapping tiles/logs stay tidy
draw_board_frame_masks :: proc() {
	m :: f32(2000)
	k2.draw_rect({-m, -m, m, f32(GAME_H) + m * 2}, COLOR_BG_DARK)
	k2.draw_rect({f32(GAME_W), -m, m, f32(GAME_H) + m * 2}, COLOR_BG_DARK)
	k2.draw_rect({0, -m, f32(GAME_W), m}, COLOR_BG_DARK)
	k2.draw_rect({0, f32(GAME_H), f32(GAME_W), m}, COLOR_BG_DARK)
}

// Builds the current visible headline string (with '_' for unfound blanks)
build_display_headline :: proc(level: ^Level, buf: []u8, reveal_all := false) -> string {
	out_idx := 0
	for i in 0 ..< level.headline_len {
		ch := level.headline_runes[i]
		if !reveal_all && level.is_redacted[i] && !level.is_revealed[i] {
			ch = '_'
		}

		encoded, size := utf8.encode_rune(ch)
		if out_idx + size <= len(buf) {
			for b in 0 ..< size {
				buf[out_idx + b] = encoded[b]
			}
			out_idx += size
		}
	}
	return string(buf[:out_idx])
}

// Draws a crisp green triangle pine tree inside one grid square!
// UPGRADE IDEA: Add snow caps, flowers, or swap in a tree sprite here.
// Add a holiday star.
draw_tree :: proc(col: int, row: int) {
	x := f32(col) * GRID_SIZE
	y := f32(row) * GRID_SIZE

	// Brown trunk at bottom center
	k2.draw_rect({x + 20, y + 36, 10, 12}, COLOR_TRUNK_BROWN)

	// 5 stacked horizontal layers forming a green triangle
	k2.draw_rect({x + 21, y + 4,  8,  6}, COLOR_TREE_LIGHT)
	k2.draw_rect({x + 17, y + 10, 16, 6}, COLOR_TREE_GREEN)
	k2.draw_rect({x + 13, y + 16, 24, 7}, COLOR_TREE_LIGHT)
	k2.draw_rect({x + 9,  y + 23, 32, 7}, COLOR_TREE_GREEN)
	k2.draw_rect({x + 5,  y + 30, 40, 8}, COLOR_TREE_GREEN)
}

// Draws the Newsroom Door in the top forest gap (Locked vs Open!)
draw_newsroom_door :: proc(is_open: bool) {
	door_x := f32(CLEARING_LEFT_X) + 10
	door_y := f32(TOP_WOODS_ROW) * GRID_SIZE + 3
	door_w := f32(CLEARING_RIGHT_X - CLEARING_LEFT_X) - 20 // 130px wide
	door_h := f32(GRID_SIZE) - 6

	if is_open {
		// Glowing golden doorway!
		k2.draw_rect({door_x - 4, door_y - 2, door_w + 8, door_h + 4}, COLOR_DOOR_OPEN)
		k2.draw_rect({door_x + 4, door_y + 4, door_w - 8, door_h - 8}, COLOR_CARD_DARK)
		k2.draw_text("PRINT!", {door_x + 22, door_y + 9}, 26, COLOR_DOOR_OPEN)
	} else {
		// Closed wooden door with LOCKED label
		k2.draw_rect({door_x, door_y, door_w, door_h}, COLOR_DOOR_LOCKED)
		k2.draw_rect({door_x + 4, door_y + 4, door_w - 8, door_h - 8}, {82, 42, 28, 255})
		k2.draw_text("LOCKED", {door_x + 17, door_y + 10}, 24, COLOR_TEXT_LIGHT)
	}
}

// Draws a floating river object based on its `River_Shape`!
// UPGRADE IDEA: Try adding a new `River_Shape` (like `.Boat` or `.Lilypad`)
// or use `k2.draw_circle` for round turtle shells!
draw_river_item :: proc(item: River_Item, lane_row: int, moving_right: bool) {
	y := f32(lane_row) * GRID_SIZE
	c := item.def.color
	a := item.def.accent

	switch item.def.shape {
	case .Log:
		// Wooden log / raft rectangle with bark end-caps & grain stripes
		k2.draw_rect({item.x, y + 8, item.w, 34}, c)
		k2.draw_rect({item.x, y + 8, 8, 34}, a)
		k2.draw_rect({item.x + item.w - 8, y + 8, 8, 34}, a)
		k2.draw_rect({item.x + 22, y + 15, item.w * 0.45, 4}, a)
		k2.draw_rect({item.x + 36, y + 29, item.w * 0.40, 4}, a)

	case .Hotdog:
		// Bun + sausage + yellow mustard stripe!
		bun_color :: k2.Color{226, 178, 114, 255}
		k2.draw_rect({item.x + 4, y + 8, item.w - 8, 34}, bun_color)
		k2.draw_rect({item.x, y + 14, item.w, 22}, c)
		// Mustard dashes along the middle
		for s in 0 ..< 5 {
			mx := item.x + 14 + f32(s) * 24
			my := (s % 2 == 0) ? (y + 21) : (y + 25)
			k2.draw_rect({mx, my, 16, 4}, a)
		}

	case .Banana:
		// Stepped banana arc with brown tips on each end
		k2.draw_rect({item.x + 22, y + 14, item.w - 44, 24}, c)
		k2.draw_rect({item.x + 10, y + 10, 24, 20}, c)
		k2.draw_rect({item.x + item.w - 34, y + 10, 24, 20}, c)
		// Brown banana tips
		k2.draw_rect({item.x + 4, y + 8, 10, 10}, a)
		k2.draw_rect({item.x + item.w - 14, y + 8, 10, 10}, a)
		// Bright highlight stripe
		k2.draw_rect({item.x + 28, y + 18, item.w - 56, 5}, {255, 242, 145, 255})

	case .Turtle:
		// Four little flippers
		k2.draw_rect({item.x + 22, y + 5,  16, 40}, a)
		k2.draw_rect({item.x + item.w - 38, y + 5, 16, 40}, a)
		// Turtle head facing the swim direction
		head_x := moving_right ? (item.x + item.w - 18) : (item.x)
		k2.draw_rect({head_x, y + 17, 18, 16}, c)
		// Rounded-corner shell in the center
		k2.draw_rect({item.x + 16, y + 10, item.w - 32, 30}, c)
		k2.draw_rect({item.x + 24, y + 14, item.w - 48, 22}, a)
		k2.draw_rect({item.x + 34, y + 18, item.w - 68, 14}, c)

	case .Crocodile:
		// Long scaly body + bumpy ridges + little eyes!
		k2.draw_rect({item.x + 6, y + 13, item.w - 12, 24}, c)
		// Tail & snout
		tail_x  := moving_right ? item.x : (item.x + item.w - 20)
		snout_x := moving_right ? (item.x + item.w - 24) : item.x
		k2.draw_rect({tail_x, y + 19, 20, 12}, c)
		k2.draw_rect({snout_x, y + 15, 24, 20}, c)
		// Dark bumpy scales on the back
		for b in 0 ..< 4 {
			bx := item.x + 26 + f32(b) * 22
			k2.draw_rect({bx, y + 10, 10, 6}, a)
			k2.draw_rect({bx, y + 34, 10, 6}, a)
		}
		// White eyes with dark pupils
		eye_x := moving_right ? (item.x + item.w - 28) : (item.x + 20)
		k2.draw_rect({eye_x, y + 14, 8, 8}, k2.WHITE)
		k2.draw_rect({eye_x, y + 28, 8, 8}, k2.WHITE)
		k2.draw_rect({eye_x + 2, y + 16, 4, 4}, COLOR_INK_DARK)
		k2.draw_rect({eye_x + 2, y + 30, 4, 4}, COLOR_INK_DARK)
	}
}

// Draws one dark-mode newspaper printing-block tile on a letter road
draw_letter_tile :: proc(tile: Letter_Tile, lane_row: int) {
	if tile.collected { return }

	y := f32(lane_row) * GRID_SIZE + 3
	h := f32(GRID_SIZE) - 6

	// Brass border + dark slate tile with crisp bright letter
	k2.draw_rect({tile.x, y, tile.w, h}, COLOR_TILE_BORDER)
	k2.draw_rect({tile.x + 3, y + 3, tile.w - 6, h - 6}, COLOR_TILE_BG)

	bytes, size := utf8.encode_rune(tile.letter)
	letter_str := string(bytes[:size])
	k2.draw_text(letter_str, {tile.x + 12, y + 6}, 32, COLOR_TEXT_LIGHT)
}

// Draws our Detective character (fedora hat, trench coat, & magnifying glass!)
draw_detective :: proc(p: Player) {
	r := player_rect(p)

	coat_color :: k2.Color{214, 178, 122, 255}
	skin_color :: k2.Color{245, 208, 168, 255}
	hat_color  :: k2.Color{92, 62, 40, 255}
	lens_color :: k2.Color{135, 218, 255, 255}

	// Trench coat body
	k2.draw_rect({r.x + 6, r.y + 18, r.w - 12, 20}, coat_color)
	// Face
	k2.draw_rect({r.x + 9, r.y + 9, r.w - 18, 12}, skin_color)
	// Detective eyes
	k2.draw_rect({r.x + 13, r.y + 13, 3, 4}, COLOR_INK_DARK)
	k2.draw_rect({r.x + 22, r.y + 13, 3, 4}, COLOR_INK_DARK)
	// Fedora hat brim + crown
	k2.draw_rect({r.x + 3, r.y + 6, r.w - 6, 4}, hat_color)
	k2.draw_rect({r.x + 9, r.y + 0, r.w - 18, 7}, hat_color)
	// Little magnifying glass held on the right!
	k2.draw_rect({r.x + r.w - 8, r.y + 19, 8, 8}, COLOR_INK_DARK)
	k2.draw_rect({r.x + r.w - 6, r.y + 21, 4, 4}, lens_color)
	k2.draw_rect({r.x + r.w - 5, r.y + 27, 3, 7}, hat_color)
}

// Draws the Dark-Mode Opening Story Screen ("Starting story leaf")
draw_story_screen :: proc() {
	card := k2.Rect{40, 30, f32(GAME_W) - 80, f32(GAME_H) - 60}
	k2.draw_rect({card.x - 4, card.y - 4, card.w + 8, card.h + 8}, COLOR_BORDER_GOLD)
	k2.draw_rect(card, COLOR_CARD_DARK)

	// Masthead
	k2.draw_text("THE FOREST GAZETTE", {230, 52}, 42, COLOR_ACCENT_GOLD)
	k2.draw_rect({card.x + 30, 106, card.w - 60, 3}, COLOR_BORDER_GOLD)
	k2.draw_text("NEWSPAPER DETECTIVE", {280, 122}, 30, COLOR_ACCENT_CORAL)

	// Story blurb
	k2.draw_text("A storm blew today's headlines into a wild forest!", {110, 178}, 26, COLOR_TEXT_LIGHT)
	k2.draw_text("Explore the forest and find the missing letters", {130, 214}, 26, COLOR_TEXT_LIGHT)
	k2.draw_text("to print today's newspaper.", {270, 250}, 26, COLOR_TEXT_LIGHT)

	// How-to-play dark inset panel with large, clear fonts
	panel := k2.Rect{card.x + 28, 302, card.w - 56, 224}
	k2.draw_rect({panel.x - 2, panel.y - 2, panel.w + 4, panel.h + 4}, COLOR_BORDER_GOLD)
	k2.draw_rect(panel, COLOR_PANEL_DARK)

	k2.draw_text("HOW TO PLAY:", {panel.x + 22, panel.y + 14}, 26, COLOR_ACCENT_GOLD)
	k2.draw_text("1. Read the headline and spot the missing _ letters.", {panel.x + 22, panel.y + 56}, 23, COLOR_TEXT_LIGHT)
	k2.draw_text("2. Step on MISSING letters. Dodge wrong letters!", {panel.x + 22, panel.y + 94}, 23, COLOR_TEXT_LIGHT)
	k2.draw_text("3. Cross rivers ONLY on the safe object in the header.", {panel.x + 22, panel.y + 132}, 23, COLOR_TEXT_LIGHT)
	k2.draw_text("4. Reach the OPEN Newsroom Door at the top to print!", {panel.x + 22, panel.y + 170}, 23, COLOR_TEXT_LIGHT)

	// Start prompt
	k2.draw_text("Press SPACE or ENTER to start!", {235, 558}, 30, COLOR_GOOD_TEXT)
}

// Draws the main forest puzzle gameplay screen
draw_playing_screen :: proc(game: ^Game_State) {
	// === 1. Draw Background ONLY inside the Playable Forest Area ===
	forest_top_y := f32(TOP_WOODS_ROW) * GRID_SIZE
	forest_h     := f32(BOTTOM_WOODS_ROW - TOP_WOODS_ROW + 1) * GRID_SIZE
	k2.draw_rect({0, forest_top_y, f32(GAME_W), forest_h}, COLOR_GRASS_SAFE)

	// Top and bottom woods ground
	k2.draw_rect({0, f32(TOP_WOODS_ROW) * GRID_SIZE, f32(GAME_W), GRID_SIZE}, COLOR_GRASS_WOODS)
	k2.draw_rect({0, f32(BOTTOM_WOODS_ROW) * GRID_SIZE, f32(GAME_W), GRID_SIZE}, COLOR_GRASS_WOODS)

	// Draw the 5 active lanes
	for lane in game.level.lanes {
		y := f32(lane.row) * GRID_SIZE
		switch lane.kind {
		case .River:
			k2.draw_rect({0, y, f32(GAME_W), GRID_SIZE}, COLOR_WATER_BLUE)
			// Decorative water ripples
			for r in 0 ..< 9 {
				rx := f32(r) * 110 + 18
				k2.draw_rect({rx, y + 10, 34, 3}, COLOR_WATER_RIPPLE)
				k2.draw_rect({rx + 42, y + 36, 28, 3}, COLOR_WATER_RIPPLE)
			}
			moving_right := lane.speed > 0
			for item in lane.river_items {
				draw_river_item(item, lane.row, moving_right)
			}

		case .Letter_Road:
			k2.draw_rect({0, y, f32(GAME_W), GRID_SIZE}, COLOR_ROAD_DIRT)
			// Dashed trail markings
			for d in 0 ..< 16 {
				k2.draw_rect({f32(d) * 62 + 8, y + GRID_SIZE * 0.5 - 2, 28, 4}, COLOR_ROAD_STRIPE)
			}
			for tile in lane.tiles {
				draw_letter_tile(tile, lane.row)
			}
		}
	}

	// === 2. Draw Pine Trees (Top & Bottom Woods) and Newsroom Door ===
	total_cols :: GAME_W / GRID_SIZE
	for col in 0 ..< total_cols {
		col_x := col * GRID_SIZE
		in_clearing := col_x >= CLEARING_LEFT_X && col_x < CLEARING_RIGHT_X
		if !in_clearing {
			draw_tree(col, TOP_WOODS_ROW)
			draw_tree(col, BOTTOM_WOODS_ROW)
		}
	}

	// Dirt starting trail in the bottom woods clearing
	k2.draw_rect(
		{CLEARING_LEFT_X + 20, f32(BOTTOM_WOODS_ROW) * GRID_SIZE, CLEARING_RIGHT_X - CLEARING_LEFT_X - 40, GRID_SIZE},
		COLOR_ROAD_DIRT,
	)

	blanks_left := count_remaining_blanks(&game.level)
	draw_newsroom_door(blanks_left == 0)

	// === 3. Draw Our Detective ===
	draw_detective(game.player)

	// Brief red border flash if the player just made a mistake
	if game.reset_flash_timer > 0 {
		flash := k2.Color{235, 64, 52, 185}
		k2.draw_rect({0, 100, f32(GAME_W), 8}, flash)
		k2.draw_rect({0, 592, f32(GAME_W), 8}, flash)
		k2.draw_rect({0, 100, 8, 500}, flash)
		k2.draw_rect({f32(GAME_W) - 8, 100, 8, 500}, flash)
	}

	// === 4. Top GUI Rows (Row 0: River Rule & Edition, Row 1: Redacted Headline) ===
	// Row 0: Instruction & River Clue Header
	k2.draw_rect({0, 0, f32(GAME_W), GRID_SIZE}, COLOR_HEADER_BG)

	edition_text := fmt.tprintf("#%d", game.edition_number)
	k2.draw_text(edition_text, {16, 12}, 26, COLOR_ACCENT_GOLD)

	safe := game.level.safe_river_obj
	river_clue := fmt.tprintf("Cross rivers on: %s %s", safe.color_name, safe.object_name)
	k2.draw_text(river_clue, {145, 12}, 26, COLOR_TEXT_LIGHT)

	if blanks_left == 0 {
		k2.draw_text("DOOR OPEN!", {755, 12}, 26, COLOR_GOOD_TEXT)
	} else {
		left_text := fmt.tprintf("Missing: %d", blanks_left)
		k2.draw_text(left_text, {770, 12}, 26, COLOR_HINT_TEXT)
	}

	// Row 1: Dark-Mode Newspaper Headline Strip
	k2.draw_rect({0, GRID_SIZE, f32(GAME_W), GRID_SIZE}, COLOR_PANEL_DARK)
	k2.draw_rect({0, GRID_SIZE, f32(GAME_W), 2}, COLOR_BORDER_GOLD)
	k2.draw_rect({0, GRID_SIZE * 2 - 2, f32(GAME_W), 2}, COLOR_BORDER_GOLD)

	headline_buf: [256]u8
	visible_headline := build_display_headline(&game.level, headline_buf[:])
	quoted_headline := fmt.tprintf("\"%s\"", visible_headline)
	k2.draw_text(quoted_headline, {24, GRID_SIZE + 10}, 30, COLOR_ACCENT_GOLD)

	// === 5. Bottom Detective Notebook Footer (70px tall, 2 spacious readable lines!) ===
	footer_y := f32((BOTTOM_WOODS_ROW + 1) * GRID_SIZE) // y = 600
	footer_h := f32(GAME_H) - footer_y                   // 70px tall
	k2.draw_rect({0, footer_y, f32(GAME_W), footer_h}, COLOR_HEADER_BG)
	k2.draw_rect({0, footer_y, f32(GAME_W), 2}, COLOR_BORDER_GOLD)

	k2.draw_text(get_feedback(game), {18, footer_y + 8}, 24, game.feedback_color)
	k2.draw_text("Move: Arrows / WASD    |    R: Retry    |    N: New Headline", {18, footer_y + 40}, 22, COLOR_TEXT_MUTED)
}

// Draws the Dark-Mode Front Page Celebration Screen when a level is finished!
draw_win_screen :: proc(game: ^Game_State) {
	card := k2.Rect{45, 50, f32(GAME_W) - 90, f32(GAME_H) - 100}
	k2.draw_rect({card.x - 4, card.y - 4, card.w + 8, card.h + 8}, COLOR_DOOR_OPEN)
	k2.draw_rect(card, COLOR_CARD_DARK)

	banner := fmt.tprintf("EXTRA! EXTRA! EDITION #%d PRINTED!", game.edition_number)
	k2.draw_text(banner, {135, 86}, 34, COLOR_ACCENT_GOLD)
	k2.draw_rect({card.x + 30, 136, card.w - 60, 3}, COLOR_BORDER_GOLD)

	k2.draw_text("TODAY'S FRONT-PAGE HEADLINE:", {235, 174}, 26, COLOR_TEXT_MUTED)

	// Complete solved headline in a highlighted dark inset box
	full_buf: [256]u8
	full_headline := build_display_headline(&game.level, full_buf[:], reveal_all = true)
	quoted := fmt.tprintf("\"%s\"", full_headline)

	box := k2.Rect{card.x + 30, 224, card.w - 60, 110}
	k2.draw_rect({box.x - 2, box.y - 2, box.w + 4, box.h + 4}, COLOR_BORDER_GOLD)
	k2.draw_rect(box, COLOR_PANEL_DARK)
	k2.draw_text(quoted, {box.x + 24, box.y + 38}, 30, COLOR_TEXT_LIGHT)

	stats := fmt.tprintf("Resets on this edition: %d", game.mistakes_this_level)
	k2.draw_text(stats, {295, 385}, 26, COLOR_TEXT_MUTED)

	k2.draw_text("Press SPACE or ENTER for Tomorrow's Headline!", {130, 495}, 28, COLOR_GOOD_TEXT)
}


// ============================================================================
// SECTION 6: MAIN GAME LOOP
// ============================================================================

main :: proc() {
	// Seed randomness with the current clock so every game has new headlines!
	rand.reset(u64(time.now()._nsec))

	k2.init(GAME_W, GAME_H, "Newspaper Detective")
	defer k2.shutdown()

	game: Game_State
	game.screen = .Story_Intro
	game.edition_number = 1
	generate_level(&game)

	for k2.update() {
		dt := k2.get_frame_time()

		// === UPDATE ===
		switch game.screen {
		case .Story_Intro:
			if k2.key_went_down(.Space) || k2.key_went_down(.Enter) {
				game.screen = .Playing
			}

		case .Playing:
			update_playing(&game, dt)

		case .Headline_Printed:
			if k2.key_went_down(.Space) || k2.key_went_down(.Enter) {
				game.edition_number += 1
				generate_level(&game)
				game.screen = .Playing
			}
		}

		// === DRAW ===
		// Clear the whole window dark, then scale & center our virtual board cleanly
		k2.clear(COLOR_BG_DARK)
		k2.set_camera(make_fit_camera())

		switch game.screen {
		case .Story_Intro:
			draw_story_screen()
		case .Playing:
			draw_playing_screen(&game)
		case .Headline_Printed:
			draw_win_screen(&game)
		}

		draw_board_frame_masks()
		k2.set_camera(nil)

		k2.present()

		// Clean up any temporary strings created with `fmt.tprintf` this frame
		free_all(context.temp_allocator)
	}
}
