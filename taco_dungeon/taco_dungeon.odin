package main

import "core:fmt"
import "core:math/rand"
import "core:time"
import k2 "karl2d" // Adjust if your karl2d folder is somewhere else

// Taco Dungeon: Delve Into The Mountain
// Find the missing ingredients
// for each next lunch rush.
//
// Climb down, explore rooms, dodge barrels, unlock doors,
// follow grocery lists, spell out ingredient-terms.
//
// Modular-Recombinant Dungeon keep going down: Taco of the Endless.
//
// Then...Mod the code to add new food options.

// =============================================================================
// STUDENT ZONE 1: MODULAR INGREDIENTS, COLORS & SETTINGS
// =============================================================================

SCREEN_W :: 840
SCREEN_H :: 640

// Testing Tip:
// Change the value of START_LEVEL :: 1 to 4, 5, or 6
// to test lower levels.
// Stumped? You can press N during gameplay on Level 4+ to reroll
// a fresh combination of ingredients and spelling-door-lock.

START_LEVEL      :: 1 // Change to 2, 3, 4, 5, or 6 to jump straight to that level!
MAX_GOAL_TYPES   :: 6 // Maximum different ingredient types per level (raise up to len(TACO_INGREDIENTS)!)
ITEMS_PER_GOAL   :: 2 // How many pieces of each ingredient to find on Level 4+

OUTSIDE_BG    :: k2.Color{14, 14, 22, 255}
DUNGEON_BG    :: k2.Color{28, 26, 36, 255}
COLD_ROOM_BG  :: k2.Color{26, 62, 110, 255}
HOT_ROOM_BG   :: k2.Color{108, 32, 26, 255}
WET_ROOM_BG   :: k2.Color{22, 82, 86, 255}
FLOOR_COLOR   :: k2.Color{104, 90, 80, 255}
LADDER_COLOR  :: k2.Color{214, 170, 98, 255}
DOOR_FRAME    :: k2.Color{150, 105, 65, 255}
DOOR_INSIDE   :: k2.Color{42, 28, 20, 255}
PLAYER_COLOR  :: k2.Color{245, 245, 245, 255}
TACO_SHOP_COL :: k2.Color{178, 84, 46, 255}

COLOR_COLD_TAG :: k2.Color{135, 218, 255, 255}
COLOR_HOT_TAG  :: k2.Color{255, 145, 120, 255}
COLOR_WET_TAG  :: k2.Color{125, 242, 228, 255}

// Policy: Touching edible food NOT on today's Taco Order spoils the collected
// ingredients and sends the player back to the top floor (preventing mindless
// walking/button-mashing through food rooms).
// Set to `true` if grabbing off-menu food should ALSO re-lock Level 3+ word-lock doors.
WRONG_FOOD_RESETS_WORD_LOCK :: false

// Status bar colors: warm yellow for normal pickups/hints, coral-red for mistakes/alerts.
STATUS_INFO_COLOR  :: k2.Color{255, 224, 128, 255}
STATUS_ALERT_COLOR :: COLOR_HOT_TAG

GRAVITY     :: f32(1100.0)
JUMP_POWER  :: f32(-460.0)
MOVE_SPEED  :: f32(220.0)
CLIMB_SPEED :: f32(170.0)

DECOY_LETTERS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"

Room_Climate :: enum {
	Cold,
	Hot,
	Wet,
}

Item_Kind :: enum {
	// Taco Ingredients (modular pool!)
	Blue_Corn,
	Orange_Cheese,
	Purple_Onion,
	Red_Pepper,
	Hot_Sauce,
	White_Beans,
	Green_Lettuce,
	Yellow_Lemon,
	Pink_Radish,

	// Fun Misc Decoy Items
	Ice_Cube,
	Frozen_Fish,
	Lava_Rock,
	Old_Bucket,
	Rubber_Duck,
}

Ingredient_Def :: struct {
	name:          string,       // Full name, e.g. "Green Lettuce"
	short_name:    string,       // Short name for bottom checklist, e.g. "LETTUCE"
	kind:          Item_Kind,    // How to draw it in `draw_item`
	climate:       Room_Climate, // Where it lives: .Cold, .Hot, or .Wet
	puzzle_prompt: string,       // Question for Spell-in-Order mode!
	hangman_label: string,       // Short label for Hangman mode!
	puzzle_word:   string,       // UPPERCASE answer word (max 8 letters)
}

// STUDENT CHALLENGE: Add your own taco ingredients to this catalog!
// Any new ingredient automatically joins Level 4+ puzzles & room searches!
TACO_INGREDIENTS := [?]Ingredient_Def{
	// --- COLD ROOM INGREDIENTS ---
	{
		name          = "Blue Corn",
		short_name    = "CORN",
		kind          = .Blue_Corn,
		climate       = .Cold,
		puzzle_prompt = "What color is the corn?",
		hangman_label = "Corn color:",
		puzzle_word   = "BLUE",
	},
	{
		name          = "Orange Cheese",
		short_name    = "CHEESE",
		kind          = .Orange_Cheese,
		climate       = .Cold,
		puzzle_prompt = "What color is the cheese?",
		hangman_label = "Cheese color:",
		puzzle_word   = "ORANGE",
	},
	{
		name          = "Purple Onion",
		short_name    = "ONION",
		kind          = .Purple_Onion,
		climate       = .Cold,
		puzzle_prompt = "What color is the onion?",
		hangman_label = "Onion color:",
		puzzle_word   = "PURPLE",
	},

	// --- HOT ROOM INGREDIENTS ---
	{
		name          = "Red Pepper",
		short_name    = "PEPPER",
		kind          = .Red_Pepper,
		climate       = .Hot,
		puzzle_prompt = "What color is the pepper?",
		hangman_label = "Pepper color:",
		puzzle_word   = "RED",
	},
	{
		name          = "Spicy Sauce",
		short_name    = "SAUCE",
		kind          = .Hot_Sauce,
		climate       = .Hot,
		puzzle_prompt = "How is the hot sauce?",
		hangman_label = "Sauce taste:",
		puzzle_word   = "SPICY",
	},
	{
		name          = "White Beans",
		short_name    = "BEANS",
		kind          = .White_Beans,
		climate       = .Hot,
		puzzle_prompt = "What color are the beans?",
		hangman_label = "Bean color:",
		puzzle_word   = "WHITE",
	},

	// --- WET ROOM INGREDIENTS ---
	{
		name          = "Green Lettuce",
		short_name    = "LETTUCE",
		kind          = .Green_Lettuce,
		climate       = .Wet,
		puzzle_prompt = "What color is the lettuce?",
		hangman_label = "Lettuce color:",
		puzzle_word   = "GREEN",
	},
	{
		name          = "Yellow Lemon",
		short_name    = "LEMON",
		kind          = .Yellow_Lemon,
		climate       = .Wet,
		puzzle_prompt = "What color is the lemon?",
		hangman_label = "Lemon color:",
		puzzle_word   = "YELLOW",
	},
	{
		name          = "Pink Radish",
		short_name    = "RADISH",
		kind          = .Pink_Radish,
		climate       = .Wet,
		puzzle_prompt = "What color is the radish?",
		hangman_label = "Radish color:",
		puzzle_word   = "PINK",
	},
}

// =============================================================================
// DATA STRUCTURES
// =============================================================================

Game_State :: enum {
	Briefing,
	Playing,
	Level_Complete,
}

Room_Id :: enum {
	Main_Dungeon,
	Cold_Room_1,
	Cold_Room_2,
	Hot_Room_1,
	Hot_Room_2,
	Wet_Room_1,
	Wet_Room_2,
}

// Policy: Classifies what happens when the player touches an Item.
// - .Room_Prop:      Harmless non-food scenery or climate clue (Ice_Cube, Lava_Rock,
//                    Old_Bucket, Rubber_Duck). Safe to touch; only shows `item.message`.
//                    Kept as the zero-value default so unconfigured decorative items
//                    never accidentally penalize the player or index out of bounds.
// - .Menu_Goal:      Required taco ingredient on the current level's checklist.
//                    Collected on touch and increments `goals[goal_index].found`.
// - .Off_Menu_Food:  Edible item NOT on the current menu (unused taco ingredients or
//                    Frozen_Fish). Player must avoid/jump over these; touching one spoils
//                    the taco order and displays an alert status message explaining why.
Item_Role :: enum {
	Room_Prop,
	Menu_Goal,
	Off_Menu_Food,
}

Item :: struct {
	name:       string,
	kind:       Item_Kind,
	room:       Room_Id,
	rect:       k2.Rect,
	role:       Item_Role, // .Menu_Goal, .Off_Menu_Food, or .Room_Prop
	goal_index: int,       // >= 0 if this counts toward goal_list[goal_index], -1 if misc decoy
	collected:  bool,
	message:    string,
}

Door :: struct {
	rect:      k2.Rect,
	label:     string,
	target:    Room_Id,
	min_level: int,
}

Barrel :: struct {
	x, y:   f32,
	vx:     f32,
	radius: f32,
	color:  k2.Color,
}

Letter_Pickup :: struct {
	char_str:  string,
	rect:      k2.Rect,
	collected: bool,
}

// Tracks progress on each needed ingredient type in the current level
Ingredient_Goal :: struct {
	def:    Ingredient_Def,
	needed: int,
	found:  int,
}

// Handles BOTH Hangman (any order) and Spell-in-Order (strict sequence)
Word_Lock :: struct {
	active:           bool,
	require_order:    bool,
	prompt:           string,
	word:             [8]string,
	revealed:         [8]bool,
	initial_revealed: [8]bool, // Saved so retrying restores the exact same puzzle!
	word_len:         int,
}

Level_Info :: struct {
	level_num:   int,
	title_buf:   [64]u8,
	title_len:   int,
	hud_hint:    string,
	story_intro: string, // Brief intro sentence shown on Briefing screen
	has_doors:   bool,
	word_lock:   Word_Lock,

	goals:      [MAX_GOAL_TYPES]Ingredient_Goal,
	goal_count: int,
}

// =============================================================================
// MAIN GAME LOOP
// =============================================================================

main :: proc() {
	rand.reset(u64(time.now()._nsec))

	k2.init(SCREEN_W, SCREEN_H, "Restaurant Dungeon: Mountain Tacos")
	defer k2.shutdown()

	// =========================================================================
	// STUDENT ZONE 2: MAIN DUNGEON FLOORS, LADDERS & DOORS
	// =========================================================================
	dungeon_platforms := [?]k2.Rect{
		{0, 160, SCREEN_W, 20}, // Top Floor: Mountain Tacos
		{0, 300, SCREEN_W, 20}, // Dungeon Floor 1
		{0, 440, SCREEN_W, 20}, // Dungeon Floor 2
		{0, 580, SCREEN_W, 60}, // Dungeon Floor 3 (bottom checklist sits inside y=586..640!)
	}

	ladders := [?]k2.Rect{
		{730, 160, 44, 140}, // Top Floor -> Floor 1
		{95,  300, 44, 140}, // Floor 1   -> Floor 2
		{710, 440, 44, 140}, // Floor 2   -> Floor 3
	}

	// Slightly wider doors (82px) so large 22px labels fit cleanly!
	dungeon_doors := [?]Door{
		{rect = {265, 225, 82, 75}, label = "HOT",  target = .Hot_Room_1,  min_level = 2},
		{rect = {510, 225, 82, 75}, label = "COLD", target = .Cold_Room_1, min_level = 2},
		{rect = {380, 365, 82, 75}, label = "HOT",  target = .Hot_Room_2,  min_level = 2},
		{rect = {525, 365, 82, 75}, label = "WET",  target = .Wet_Room_2,  min_level = 4},
		{rect = {255, 505, 82, 75}, label = "COLD", target = .Cold_Room_2, min_level = 2},
		{rect = {510, 505, 82, 75}, label = "WET",  target = .Wet_Room_1,  min_level = 4},
	}

	room_platforms := [?]k2.Rect{
		{0,   520, SCREEN_W, 120}, // Room Floor
		{420, 445, 260, 20},       // Shelf to jump onto
	}
	room_exit_door := k2.Rect{60, 445, 82, 75}

	// Mountain Tacos door on Top Floor
	restaurant_door := k2.Rect{30, 85, 76, 75}

	// Rolling Barrels in the main dungeon
	barrels := [?]Barrel{
		{x = 400, y = 284, vx =  150, radius = 16, color = {205, 115, 42, 255}},
		{x = 520, y = 424, vx = -170, radius = 16, color = {205, 115, 42, 255}},
		{x = 450, y = 564, vx =  190, radius = 16, color = {225, 82, 42, 255}},
	}

	items := make([dynamic]Item)
	defer delete(items)

	letters := make([dynamic]Letter_Pickup)
	defer delete(letters)

	current_level := START_LEVEL
	level_info: Level_Info
	load_level(&level_info, current_level, &items, &letters)

	START_X :: f32(145)
	START_Y :: f32(120)
	player := k2.Rect{START_X, START_Y, 30, 40}
	vel_y: f32 = 0
	on_ground := false
	on_ladder := false

	state := Game_State.Briefing
	current_room := Room_Id.Main_Dungeon
	return_x, return_y: f32 = START_X, START_Y

	status_buf: [128]u8
		status_len := 0
		status_timer: f32 = 0
		status_color := STATUS_INFO_COLOR

		// Formats a message into the top HUD status bar with an explicit color so
		// mistake alerts (wrong food, wrong letter, barrel bonk) cannot keep stale colors
		// from previous info messages or vice versa.
		set_status :: proc(
			buf: []u8,
			out_len: ^int,
			timer: ^f32,
			out_color: ^k2.Color,
			color: k2.Color,
			duration: f32,
			format_str: string,
			args: ..any,
		) {
			res := fmt.bprintf(buf, format_str, ..args)
			out_len^ = len(res)
			timer^ = duration
			out_color^ = color
		}

	for k2.update() {
		dt := k2.get_frame_time()
		if dt > 0.05 { dt = 0.05 }

		if status_timer > 0 {
			status_timer -= dt
		}

		// =====================================================================
		// UPDATE
		// =====================================================================
		switch state {
		case .Briefing:
			if k2.key_went_down(.Space) || k2.key_went_down(.Enter) {
				state = .Playing
			}

		case .Level_Complete:
			if k2.key_went_down(.Space) || k2.key_went_down(.Enter) {
				// Endless modular progression! Each level past 3 adds n+1 ingredients!
				current_level += 1
				load_level(&level_info, current_level, &items, &letters)
				reset_player_state(&player, &vel_y, &on_ladder, &on_ground, &current_room, START_X, START_Y)
				status_timer = 0
				state = .Briefing
			}

		case .Playing:
			// Optional classroom shortcut: press N on Level 4+ to reroll a fresh modular level!
			if current_level >= 4 && k2.key_went_down(.N) {
				load_level(&level_info, current_level, &items, &letters)
				reset_player_state(&player, &vel_y, &on_ladder, &on_ground, &current_room, START_X, START_Y)
				status_timer = 0
				state = .Briefing
				break
			}

			// --- HORIZONTAL MOVEMENT ---
			if k2.key_is_held(.Left)  || k2.key_is_held(.A) { player.x -= MOVE_SPEED * dt }
			if k2.key_is_held(.Right) || k2.key_is_held(.D) { player.x += MOVE_SPEED * dt }
			if player.x < 0 { player.x = 0 }
			if player.x > SCREEN_W - player.w { player.x = SCREEN_W - player.w }

			if current_room == .Main_Dungeon {
				// --- LADDERS ---
				touching_ladder := false
				active_ladder: k2.Rect
				for lad in ladders {
					check_rect := k2.Rect{lad.x, lad.y - 6, lad.w, lad.h + 6}
					if rects_overlap(player, check_rect) {
						touching_ladder = true
						active_ladder = lad
						break
					}
				}

				up_held   := k2.key_is_held(.Up)   || k2.key_is_held(.W)
				down_held := k2.key_is_held(.Down) || k2.key_is_held(.S)

				if touching_ladder && (up_held || down_held) {
					on_ladder = true
					vel_y = 0
				}
				if !touching_ladder {
					on_ladder = false
				}

				if on_ladder {
					if up_held   { player.y -= CLIMB_SPEED * dt }
					if down_held { player.y += CLIMB_SPEED * dt }

					if player.y + player.h < active_ladder.y {
						player.y = active_ladder.y - player.h
						on_ladder = false
					} else if player.y + player.h > active_ladder.y + active_ladder.h {
						player.y = active_ladder.y + active_ladder.h - player.h
						on_ladder = false
					}
				} else {
					apply_platform_physics(&player, &vel_y, &on_ground, dungeon_platforms[:], GRAVITY, JUMP_POWER, dt)
				}

				// --- CHECK COLLECTING LETTERS TO UNLOCK DOORS (Level 3+) ---
				if level_info.word_lock.active && !is_word_lock_solved(level_info.word_lock) {
					for &lp in letters {
						if !lp.collected && rects_overlap(player, lp.rect) {
							matched := false

							if level_info.word_lock.require_order {
								// Spell-in-Order: MUST match the exact NEXT blank!
								for i in 0 ..< level_info.word_lock.word_len {
									if !level_info.word_lock.revealed[i] {
										if level_info.word_lock.word[i] == lp.char_str {
											level_info.word_lock.revealed[i] = true
											matched = true
										}
										break
									}
								}
							} else {
								// Hangman: Any unrevealed blank matching this letter works!
								for i in 0 ..< level_info.word_lock.word_len {
									if !level_info.word_lock.revealed[i] && level_info.word_lock.word[i] == lp.char_str {
										level_info.word_lock.revealed[i] = true
										matched = true
										break
									}
								}
							}

						if matched {
							lp.collected = true
							if is_word_lock_solved(level_info.word_lock) {
								set_status(status_buf[:], &status_len, &status_timer, &status_color, STATUS_INFO_COLOR, 2.5, "WORD COMPLETE! All doors are OPEN!")
							} else {
								set_status(status_buf[:], &status_len, &status_timer, &status_color, STATUS_INFO_COLOR, 1.5, "Nice! Found letter %s!", lp.char_str)
							}
						} else {
							// Mistake! Reset the CURRENT level attempt (keeps same puzzle to learn from!)
							wrong_char := lp.char_str
							needs_order := level_info.word_lock.require_order
							retry_current_level(
								&level_info, &items, &letters,
								&player, &vel_y, &on_ladder, &on_ground,
								&current_room, START_X, START_Y,
							)
							if needs_order {
								set_status(status_buf[:], &status_len, &status_timer, &status_color, STATUS_ALERT_COLOR, 2.4, "Wrong order/letter (%s)! Try again!", wrong_char)
							} else {
								set_status(status_buf[:], &status_len, &status_timer, &status_color, STATUS_ALERT_COLOR, 2.4, "Wrong letter (%s)! Try again!", wrong_char)
							}
							break
						}
					}
				}
			}

			// --- CHECK HOT / COLD / WET DOORS (Level 2+) ---
			up_pressed := k2.key_went_down(.Up) || k2.key_went_down(.W)
			if level_info.has_doors && !on_ladder && up_pressed {
				for d in dungeon_doors {
					if current_level < d.min_level { continue }
					if rects_overlap(player, d.rect) {
						if is_door_locked(level_info.word_lock) {
							set_status(status_buf[:], &status_len, &status_timer, &status_color, STATUS_ALERT_COLOR, 1.8, "Doors LOCKED! Collect the letters first!")
						} else {
								return_x = d.rect.x + d.rect.w/2 - player.w/2
								return_y = d.rect.y + d.rect.h - player.h
								current_room = d.target
								player.x = 160
								player.y = 480
								vel_y = 0
								on_ground = true
								status_timer = 0
							}
							break
						}
					}
				}

				// --- UPDATE BARRELS ---
				for &b in barrels {
					b.x += b.vx * dt
					if b.x - b.radius < 0 {
						b.x = b.radius
						b.vx = -b.vx
					}
					if b.x + b.radius > SCREEN_W {
						b.x = SCREEN_W - b.radius
						b.vx = -b.vx
					}

					barrel_box := k2.Rect{b.x - b.radius, b.y - b.radius, b.radius * 2, b.radius * 2}
					if rects_overlap(player, barrel_box) {
						retry_current_level(
							&level_info, &items, &letters,
							&player, &vel_y, &on_ladder, &on_ground,
							&current_room, START_X, START_Y,
						)
						set_status(status_buf[:], &status_len, &status_timer, &status_color, STATUS_ALERT_COLOR, 2.0, "Bonked by a barrel! Level reset!")
						break
					}
				}

				// --- CHECK RETURN TO MOUNTAIN TACOS ---
				if rects_overlap(player, restaurant_door) {
					if are_all_goals_complete(&level_info) {
						state = .Level_Complete
					} else {
						found_all, needed_all := total_goal_progress(&level_info)
						set_status(
							status_buf[:], &status_len, &status_timer, &status_color,
							STATUS_INFO_COLOR, 1.6,
							"Keep searching! Need %d more item(s)!",
							needed_all - found_all,
						)
					}
				}

			} else {
				// --- INSIDE A SIDE ROOM (Level 2+) ---
				on_ladder = false
				apply_platform_physics(&player, &vel_y, &on_ground, room_platforms[:], GRAVITY, JUMP_POWER, dt)

				up_pressed := k2.key_went_down(.Up) || k2.key_went_down(.W)
				if up_pressed && rects_overlap(player, room_exit_door) {
					current_room = .Main_Dungeon
					player.x = return_x
					player.y = return_y
					vel_y = 0
					on_ground = true
					status_timer = 0
				}
			}

			// --- CHECK ITEMS IN THE CURRENT ROOM ---
			// Note: Labeled loop is required in Odin because `break` inside a `switch`
			// only exits the `switch` block, not the enclosing `for` loop.
			item_check: for &item in items {
				if item.room != current_room || item.collected { continue }

				// Policy: Use a slightly inset hitbox for .Off_Menu_Food hazards so jumping
				// over circular foods feels fair, while keeping full rects for .Menu_Goal
				// pickups and harmless .Room_Prop interactions.
				hit_rect := shrink_rect(item.rect, 4) if item.role == .Off_Menu_Food else item.rect
				if !rects_overlap(player, hit_rect) { continue }

				switch item.role {
				case .Menu_Goal:
					if item.goal_index >= 0 && item.goal_index < level_info.goal_count {
						item.collected = true
						goal := &level_info.goals[item.goal_index]
						goal.found += 1
						set_status(
							status_buf[:], &status_len, &status_timer, &status_color,
							STATUS_INFO_COLOR, 2.0,
							"Found %s! (%d / %d)",
							item.name, goal.found, goal.needed,
						)
					}

				case .Off_Menu_Food:
					// Mistake! Player collected/touched food NOT on today's Taco Order.
					// Reset the order (and optionally word lock per WRONG_FOOD_RESETS_WORD_LOCK),
					// return player to the safe top floor, and show a clear explanation.
					wrong_food_name := item.name
					retry_current_level(
						&level_info, &items, &letters,
						&player, &vel_y, &on_ladder, &on_ground,
						&current_room, START_X, START_Y,
						reset_word_lock = WRONG_FOOD_RESETS_WORD_LOCK,
					)
					reset_label := "Level reset!" if WRONG_FOOD_RESETS_WORD_LOCK else "Order reset!"
					set_status(
						status_buf[:], &status_len, &status_timer, &status_color,
						STATUS_ALERT_COLOR, 3.5,
						"%s is NOT on the menu! %s",
						wrong_food_name, reset_label,
					)
					break item_check

				case .Room_Prop:
					// Non-food props (Ice_Cube, Lava_Rock, Old_Bucket, Rubber_Duck) are
					// safe to touch and only display helpful/fun climate messages.
					set_status(
						status_buf[:], &status_len, &status_timer, &status_color,
						STATUS_INFO_COLOR, 1.6,
						"%s", item.message,
					)
				}
			}
		}

		// =====================================================================
		// DRAW (Auto-scaled & centered for ANY window / HiDPI display!)
		// =====================================================================
		k2.clear(OUTSIDE_BG)
		k2.set_camera(make_fit_camera())

		switch state {
		case .Briefing:
			draw_briefing_screen(&level_info)

		case .Level_Complete:
			draw_complete_screen(&level_info)

		case .Playing:
			// Draw room background ONLY inside the 840x640 virtual board
			room_bg := DUNGEON_BG
			if current_room == .Cold_Room_1 || current_room == .Cold_Room_2 {
				room_bg = COLD_ROOM_BG
			} else if current_room == .Wet_Room_1 || current_room == .Wet_Room_2 {
				room_bg = WET_ROOM_BG
			} else if current_room != .Main_Dungeon {
				room_bg = HOT_ROOM_BG
			}
			k2.draw_rect({0, 0, SCREEN_W, SCREEN_H}, room_bg)

			if current_room == .Main_Dungeon {
				// Mountain Tacos entrance
				k2.draw_rect({14, 62, 108, 98}, TACO_SHOP_COL)
				k2.draw_rect(restaurant_door, DOOR_INSIDE)
				k2.draw_text("MTN.",  {36, 65}, 21, k2.YELLOW)
				k2.draw_text("TACOS", {26, 86}, 21, k2.YELLOW)

				// Floors
				for plat in dungeon_platforms {
					k2.draw_rect(plat, FLOOR_COLOR)
				}

				// Ladders
				for lad in ladders {
					k2.draw_rect({lad.x, lad.y, 6, lad.h}, LADDER_COLOR)
					k2.draw_rect({lad.x + lad.w - 6, lad.y, 6, lad.h}, LADDER_COLOR)
					for ry := lad.y + 12; ry < lad.y + lad.h; ry += 22 {
						k2.draw_rect({lad.x, ry, lad.w, 5}, LADDER_COLOR)
					}
				}

				// HOT / COLD / WET Doors (Level 2+)
				if level_info.has_doors {
					locked := is_door_locked(level_info.word_lock)
					for d in dungeon_doors {
						if current_level < d.min_level { continue }
						draw_door(d.rect, d.label, DOOR_FRAME, DOOR_INSIDE, locked)
						if rects_overlap(player, d.rect) {
							if locked {
								k2.draw_rect({d.rect.x - 16, d.rect.y - 34, 114, 28}, {20, 18, 28, 225})
								k2.draw_text("LOCKED!", {d.rect.x - 8, d.rect.y - 30}, 22, COLOR_HOT_TAG)
							} else {
								k2.draw_rect({d.rect.x - 24, d.rect.y - 34, 130, 28}, {20, 18, 28, 225})
								k2.draw_text("[UP] ENTER", {d.rect.x - 16, d.rect.y - 30}, 22, k2.YELLOW)
							}
						}
					}
				}

				// Collectible Letters for Word Lock (Level 3+)
				if level_info.word_lock.active && !is_word_lock_solved(level_info.word_lock) {
					for lp in letters {
						if !lp.collected {
							k2.draw_rect({lp.rect.x - 2, lp.rect.y - 2, lp.rect.w + 4, lp.rect.h + 4}, {180, 130, 30, 255})
							k2.draw_rect(lp.rect, {255, 226, 92, 255})
							k2.draw_text(lp.char_str, {lp.rect.x + 8, lp.rect.y + 3}, 28, k2.BLACK)
						}
					}
				}

				// Rolling Barrels
				for b in barrels {
					k2.draw_circle({b.x, b.y}, b.radius, b.color)
					k2.draw_circle({b.x, b.y}, 6, {90, 45, 15, 255})
				}

			} else {
				// Side Room Interior (Level 2+)
				is_cold := current_room == .Cold_Room_1 || current_room == .Cold_Room_2
				is_wet  := current_room == .Wet_Room_1  || current_room == .Wet_Room_2

				room_title := "HOT ROOM"
				title_col  := COLOR_HOT_TAG
				if is_cold {
					room_title = "COLD ROOM"
					title_col  = COLOR_COLD_TAG
				} else if is_wet {
					room_title = "WET ROOM"
					title_col  = COLOR_WET_TAG
				}
				k2.draw_text(room_title, {300, 118}, 42, title_col)

				if is_cold {
					k2.draw_circle({180, 210}, 5, {200, 240, 255, 255})
					k2.draw_circle({640, 180}, 6, {200, 240, 255, 255})
					k2.draw_circle({420, 250}, 4, {200, 240, 255, 255})
					k2.draw_circle({740, 310}, 5, {200, 240, 255, 255})
				} else if is_wet {
					k2.draw_rect({190, 210, 4, 14}, {110, 225, 255, 255})
					k2.draw_rect({430, 250, 4, 14}, {110, 225, 255, 255})
					k2.draw_rect({640, 195, 4, 14}, {110, 225, 255, 255})
					k2.draw_rect({730, 310, 4, 14}, {110, 225, 255, 255})
					k2.draw_rect({220, 514, 190, 8}, {70, 185, 225, 255})
				} else {
					k2.draw_circle({210, 230}, 6, {255, 140, 40, 255})
					k2.draw_circle({620, 200}, 5, {255, 200, 60, 255})
					k2.draw_circle({450, 280}, 7, {255, 110, 30, 255})
					k2.draw_circle({730, 330}, 5, {255, 180, 50, 255})
				}

				for plat in room_platforms {
					k2.draw_rect(plat, FLOOR_COLOR)
				}

				draw_door(room_exit_door, "EXIT", DOOR_FRAME, DOOR_INSIDE)
				if rects_overlap(player, room_exit_door) {
					k2.draw_rect({room_exit_door.x - 16, room_exit_door.y - 34, 116, 28}, {20, 18, 28, 225})
					k2.draw_text("[UP] EXIT", {room_exit_door.x - 8, room_exit_door.y - 30}, 22, k2.YELLOW)
				}
			}

			// Draw Items in the current room
			for item in items {
				if item.room == current_room && !item.collected {
					draw_item(item)
				}
			}

			// Draw Player (Chef with hat)
			k2.draw_rect(player, PLAYER_COLOR)
			k2.draw_rect({player.x + 4, player.y - 10, 22, 12}, k2.WHITE)
			k2.draw_rect({player.x + 6,  player.y + 8, 5, 5}, k2.BLACK)
			k2.draw_rect({player.x + 19, player.y + 8, 5, 5}, k2.BLACK)

			// Draw Word Lock Puzzle Banner (Level 3+)
			if level_info.word_lock.active {
				draw_word_lock_banner(level_info.word_lock)
			}

			// Top HUD Bar (bigger 23-24px text, YELLOW instead of green on dark!)
			k2.draw_rect({0, 0, SCREEN_W, 54}, {16, 16, 26, 255})
			found_all, needed_all := total_goal_progress(&level_info)
			hud := fmt.tprintf("LVL %d | %d/%d FOUND", current_level, found_all, needed_all)
			k2.draw_text(hud, {14, 15}, 24, COLOR_COLD_TAG)

			if are_all_goals_complete(&level_info) {
				k2.draw_text("ALL FOUND! Return to Mountain Tacos!", {275, 15}, 24, k2.YELLOW)
			} else if status_timer > 0 {
				status_str := string(status_buf[:status_len])
				k2.draw_text(status_str, {275, 15}, 23, status_color)
			} else {
				k2.draw_text(level_info.hud_hint, {275, 15}, 23, k2.WHITE)
			}

			// Bottom Taco Order Checklist (tucked neatly into the bottom stone floor!)
			draw_goal_checklist(&level_info)
		}

		draw_board_frame_masks()
		k2.set_camera(nil)
		k2.present()
		free_all(context.temp_allocator)
	}
}

// =============================================================================
// CAMERA & SCREEN SCALING HELPERS
// =============================================================================

// Automatically scales & centers our 840x640 game board to fill ANY window or HiDPI screen!
make_fit_camera :: proc() -> k2.Camera {
	win_w := f32(k2.get_screen_width())
	win_h := f32(k2.get_screen_height())

	zoom: f32 = 1.0
	if win_w > 0 && win_h > 0 {
		zoom = min(win_w / f32(SCREEN_W), win_h / f32(SCREEN_H))
	}

	return k2.Camera{
		target = {f32(SCREEN_W) * 0.5, f32(SCREEN_H) * 0.5},
		offset = {win_w * 0.5, win_h * 0.5},
		zoom   = zoom,
	}
}

draw_board_frame_masks :: proc() {
	m :: f32(2000)
	k2.draw_rect({-m, -m, m, f32(SCREEN_H) + m * 2}, OUTSIDE_BG)
	k2.draw_rect({f32(SCREEN_W), -m, m, f32(SCREEN_H) + m * 2}, OUTSIDE_BG)
	k2.draw_rect({0, -m, f32(SCREEN_W), m}, OUTSIDE_BG)
	k2.draw_rect({0, f32(SCREEN_H), f32(SCREEN_W), m}, OUTSIDE_BG)
}

// =============================================================================
// STUDENT ZONE 3: LEVEL GENERATION (Levels 1-3 Handcrafted + Level 4+ Modular!)
// =============================================================================

climate_tag :: proc(c: Room_Climate) -> string {
	switch c {
	case .Cold: return "COLD"
	case .Hot:  return "HOT"
	case .Wet:  return "WET"
	}
	return ""
}

climate_color :: proc(c: Room_Climate) -> k2.Color {
	switch c {
	case .Cold: return COLOR_COLD_TAG
	case .Hot:  return COLOR_HOT_TAG
	case .Wet:  return COLOR_WET_TAG
	}
	return k2.WHITE
}

get_level_title :: proc(info: ^Level_Info) -> string {
	return string(info.title_buf[:info.title_len])
}

total_goal_progress :: proc(info: ^Level_Info) -> (found, needed: int) {
	for i in 0 ..< info.goal_count {
		found  += info.goals[i].found
		needed += info.goals[i].needed
	}
	return
}

are_all_goals_complete :: proc(info: ^Level_Info) -> bool {
	if info.goal_count == 0 { return false }
	for i in 0 ..< info.goal_count {
		if info.goals[i].found < info.goals[i].needed {
			return false
		}
	}
	return true
}

reset_player_state :: proc(
	player: ^k2.Rect,
	vel_y: ^f32,
	on_ladder: ^bool,
	on_ground: ^bool,
	current_room: ^Room_Id,
	start_x, start_y: f32,
) {
	player.x, player.y = start_x, start_y
	vel_y^ = 0
	on_ladder^ = false
	on_ground^ = false
	current_room^ = .Main_Dungeon
}

// Retries the SAME level layout & spelling puzzle after a barrel bonk, wrong letter, or off-menu food!
// Policy:
// - `reset_word_lock = true`  (default): Full retry used for barrel bonks and wrong letters.
//   Resets collected ingredients, restores letter pickups, and re-locks the word lock.
// - `reset_word_lock = false`: Spoiled-order retry used for off-menu food when
//   WRONG_FOOD_RESETS_WORD_LOCK is false. Resets all collected ingredients and returns the
//   player to the safe top floor while preserving already-unlocked doors.
retry_current_level :: proc(
	info: ^Level_Info,
	items: ^[dynamic]Item,
	letters: ^[dynamic]Letter_Pickup,
	player: ^k2.Rect,
	vel_y: ^f32,
	on_ladder: ^bool,
	on_ground: ^bool,
	current_room: ^Room_Id,
	start_x, start_y: f32,
	reset_word_lock := true,
) {
	reset_player_state(player, vel_y, on_ladder, on_ground, current_room, start_x, start_y)

	for i in 0 ..< info.goal_count {
		info.goals[i].found = 0
	}
	for &item in items^ {
		item.collected = false
	}
	if reset_word_lock {
		for &lp in letters^ {
			lp.collected = false
		}
		info.word_lock.revealed = info.word_lock.initial_revealed
	}
}

// Builds a Word_Lock and places its needed letters + decoy letters across the 3 dungeon floors
setup_modular_word_lock :: proc(
	lock: ^Word_Lock,
	letters: ^[dynamic]Letter_Pickup,
	def: Ingredient_Def,
	require_order: bool,
) {
	lock^ = Word_Lock{}
	lock.active = true
	lock.require_order = require_order
	lock.prompt = def.puzzle_prompt if require_order else def.hangman_label

	word_str := def.puzzle_word
	lock.word_len = min(len(word_str), len(lock.word))
	for i in 0 ..< lock.word_len {
		lock.word[i] = word_str[i:i+1]
		lock.revealed[i] = !require_order // Spell-in-Order starts all blank; Hangman starts revealed then blanks 2-3!
	}

	if !require_order {
		// Hangman mode: blank out 2 letters (or 3 for 6+ letter words)
		blanks_to_hide := 3 if lock.word_len >= 6 else 2
		indices: [8]int
		for i in 0 ..< lock.word_len { indices[i] = i }
		for k := lock.word_len - 1; k > 0; k -= 1 {
			j := rand.int_max(k + 1)
			indices[k], indices[j] = indices[j], indices[k]
		}
		for b in 0 ..< min(blanks_to_hide, lock.word_len) {
			lock.revealed[indices[b]] = false
		}
	}

	lock.initial_revealed = lock.revealed

	// 9 clean, jumpable spawn spots across Dungeon Floors 1, 2, and 3 (away from ladders!)
	slots := [9]k2.Vec2{
		{180, 264}, {395, 264}, {595, 264}, // Floor 1
		{215, 404}, {430, 404}, {605, 404}, // Floor 2
		{175, 544}, {385, 544}, {585, 544}, // Floor 3
	}
	// Shuffle the spawn spots so letters appear in fresh locations every level!
	for k := len(slots) - 1; k > 0; k -= 1 {
		j := rand.int_max(k + 1)
		slots[k], slots[j] = slots[j], slots[k]
	}

	slot_idx := 0

	// 1. Place every missing letter needed to solve the word
	for i in 0 ..< lock.word_len {
		if !lock.revealed[i] && slot_idx < len(slots) {
			pos := slots[slot_idx]
			append(letters, Letter_Pickup{
				char_str = lock.word[i],
				rect     = {pos.x, pos.y, 34, 34},
			})
			slot_idx += 1
		}
	}

	// 2. Add 2-3 decoy letters (guaranteed NOT to appear anywhere in the puzzle word!)
	decoy_target := min(slot_idx + 3, len(slots))
	for slot_idx < decoy_target {
		decoy := "X"
		for _ in 0 ..< 50 {
			pick := rand.int_max(len(DECOY_LETTERS))
			cand := DECOY_LETTERS[pick:pick+1]
			in_word := false
			for i in 0 ..< lock.word_len {
				if lock.word[i] == cand {
					in_word = true
					break
				}
			}
			if !in_word {
				decoy = cand
				break
			}
		}

		pos := slots[slot_idx]
		append(letters, Letter_Pickup{
			char_str = decoy,
			rect     = {pos.x, pos.y, 34, 34},
		})
		slot_idx += 1
	}
}

Room_Slot :: struct {
	room: Room_Id,
	pos:  k2.Vec2,
}

// Builds 6 room slots (3 per room) with shuffled positions inside each room, interleaved
// across Room 1 and Room 2 (in randomized room order).
// Policy: Interleaving ensures goal ingredients and off-menu foods spread evenly across
// both rooms of a climate instead of occasionally crowding all items into one room.
build_interleaved_climate_slots :: proc(r1, r2: Room_Id) -> [6]Room_Slot {
	positions_a := [3]k2.Vec2{{300, 486}, {535, 411}, {695, 486}}
	positions_b := [3]k2.Vec2{{300, 486}, {535, 411}, {695, 486}}

	shuffle_vec2 :: proc(s: []k2.Vec2) {
		for k := len(s) - 1; k > 0; k -= 1 {
			j := rand.int_max(k + 1)
			s[k], s[j] = s[j], s[k]
		}
	}
	shuffle_vec2(positions_a[:])
	shuffle_vec2(positions_b[:])

	first, second := r1, r2
	if rand.int_max(2) == 1 {
		first, second = r2, r1
	}

	return [6]Room_Slot{
		{first,  positions_a[0]},
		{second, positions_b[0]},
		{first,  positions_a[1]},
		{second, positions_b[1]},
		{first,  positions_a[2]},
		{second, positions_b[2]},
	}
}

// Populates leftover slots in a climate's two food rooms with:
// 1. Off-menu food hazards (.Off_Menu_Food) -- unused TACO_INGREDIENTS from this climate
//    (plus Frozen_Fish in Cold rooms) so players must read their Taco Order instead of
//    mindlessly collecting everything in sight. Any new ingredient added to TACO_INGREDIENTS
//    automatically participates as an off-menu hazard on levels where it is not ordered.
// 2. Harmless non-food props (.Room_Prop) -- Ice_Cube, Lava_Rock, Rubber_Duck, Old_Bucket --
//    which stay completely safe to touch and preserve room-climate flavor.
//
// Edge-case & slot-budget policy:
// - Places 1 off-menu food first (whenever >= 1 slot remains).
// - Places a 2nd off-menu food ONLY when >= 3 leftover slots exist initially, guaranteeing
//   that the climate's signature non-food prop (Ice_Cube / Lava_Rock / Rubber_Duck) is never
//   squeezed out at higher levels (e.g., Level 8+ with 6 goals leaves exactly 2 slots/climate).
// - Guards every append with `used^ < len(slots)` so raising MAX_GOAL_TYPES up to
//   len(TACO_INGREDIENTS) safely fills rooms without indexing out of bounds.
place_climate_leftovers :: proc(
	list: ^[dynamic]Item,
	climate: Room_Climate,
	slots: []Room_Slot,
	used: ^int,
	unused_pool: []int,
) {
	remaining := len(slots) - used^
	if remaining <= 0 { return }

	unused_cursor := 0
	placed_frozen_fish := false

	append_off_menu_food :: proc(
		list: ^[dynamic]Item,
		climate: Room_Climate,
		slot: Room_Slot,
		unused_pool: []int,
		unused_cursor: ^int,
		placed_frozen_fish: ^bool,
	) -> bool {
		if unused_cursor^ < len(unused_pool) {
			def := TACO_INGREDIENTS[unused_pool[unused_cursor^]]
			unused_cursor^ += 1
			append(list, Item{
				name       = def.name,
				kind       = def.kind,
				room       = slot.room,
				rect       = {slot.pos.x, slot.pos.y, 30, 30},
				role       = .Off_Menu_Food,
				goal_index = -1,
			})
			return true
		}
		// Fallback for Cold rooms if every Cold TACO_INGREDIENTS entry is on the active menu
		if climate == .Cold && !placed_frozen_fish^ {
			placed_frozen_fish^ = true
			append(list, Item{
				name       = "Frozen Fish",
				kind       = .Frozen_Fish,
				room       = slot.room,
				rect       = {slot.pos.x, slot.pos.y + 4, 34, 24},
				role       = .Off_Menu_Food,
				goal_index = -1,
			})
			return true
		}
		return false
	}

	// 1. First off-menu food hazard
	if used^ < len(slots) {
		if append_off_menu_food(list, climate, slots[used^], unused_pool, &unused_cursor, &placed_frozen_fish) {
			used^ += 1
		}
	}

	// 2. Second off-menu food hazard (only when enough room remains for the signature prop too)
	if remaining >= 3 && used^ < len(slots) {
		if climate == .Cold && !placed_frozen_fish {
			s := slots[used^]
			placed_frozen_fish = true
			used^ += 1
			append(list, Item{
				name       = "Frozen Fish",
				kind       = .Frozen_Fish,
				room       = s.room,
				rect       = {s.pos.x, s.pos.y + 4, 34, 24},
				role       = .Off_Menu_Food,
				goal_index = -1,
			})
		} else if append_off_menu_food(list, climate, slots[used^], unused_pool, &unused_cursor, &placed_frozen_fish) {
			used^ += 1
		}
	}

	// 3. Signature harmless non-food prop (Ice_Cube, Lava_Rock, Rubber_Duck)
	if used^ < len(slots) {
		s := slots[used^]
		used^ += 1
		switch climate {
		case .Cold:
			append(list, Item{
				name       = "Ice Cube",
				kind       = .Ice_Cube,
				room       = s.room,
				rect       = {s.pos.x, s.pos.y, 28, 28},
				role       = .Room_Prop,
				goal_index = -1,
				message    = "Brrr! An Ice Cube! Definitely a COLD room!",
			})
		case .Hot:
			append(list, Item{
				name       = "Lava Rock",
				kind       = .Lava_Rock,
				room       = s.room,
				rect       = {s.pos.x, s.pos.y, 32, 28},
				role       = .Room_Prop,
				goal_index = -1,
				message    = "Glowing Lava Rock! Definitely a HOT room!",
			})
		case .Wet:
			append(list, Item{
				name       = "Rubber Duck",
				kind       = .Rubber_Duck,
				room       = s.room,
				rect       = {s.pos.x, s.pos.y + 4, 28, 24},
				role       = .Room_Prop,
				goal_index = -1,
				message    = "Quack! Rubber Duck! Definitely a WET room!",
			})
		}
	}

	// 4. Preserve the extra harmless Old Bucket prop in Wet rooms when another slot is free
	if climate == .Wet && used^ < len(slots) {
		s := slots[used^]
		used^ += 1
		append(list, Item{
			name       = "Old Bucket",
			kind       = .Old_Bucket,
			room       = s.room,
			rect       = {s.pos.x, s.pos.y + 2, 28, 26},
			role       = .Room_Prop,
			goal_index = -1,
			message    = "A dripping bucket! Check the other WET room too!",
		})
	}
}

// Loads Levels 1-3 (classic intro progression) or generates Modular Level 4+ with n+1 ingredients!
load_level :: proc(info: ^Level_Info, level_num: int, list: ^[dynamic]Item, letters: ^[dynamic]Letter_Pickup) {
	info^ = Level_Info{}
	info.level_num = level_num
	clear(list)
	clear(letters)

	title := fmt.bprintf(info.title_buf[:], "Mountain Tacos - Level %d", level_num)
	info.title_len = len(title)

	// -------------------------------------------------------------------------
	// LEVEL 1: Simple intro! 3 Blue Corn right out on the dungeon floors.
	// -------------------------------------------------------------------------
	if level_num == 1 {
		corn := TACO_INGREDIENTS[0]
		info.goals[0] = Ingredient_Goal{def = corn, needed = 3}
		info.goal_count = 1
		info.has_doors = false
		info.story_intro = "Food is missing from Mountain Tacos. Many people will soon come for lunch."
		info.hud_hint = "Climb down, jump over barrels and collect 3 Blue Corn!"

		append(list, Item{name = corn.name, kind = corn.kind, room = .Main_Dungeon, rect = {360, 266, 28, 32}, role = .Menu_Goal, goal_index = 0})
		append(list, Item{name = corn.name, kind = corn.kind, room = .Main_Dungeon, rect = {450, 406, 28, 32}, role = .Menu_Goal, goal_index = 0})
		append(list, Item{name = corn.name, kind = corn.kind, room = .Main_Dungeon, rect = {200, 546, 28, 32}, role = .Menu_Goal, goal_index = 0})
		return
	}

	// -------------------------------------------------------------------------
	// LEVEL 2: Introduces HOT & COLD doors! Find 3 Blue Corn in COLD rooms.
	// Also introduces off-menu foods to jump over (while Ice & Lava Rock stay safe!).
	// -------------------------------------------------------------------------
	// Challenge: Add more Misc-Items.
	if level_num == 2 {
		corn   := TACO_INGREDIENTS[0]
		onion  := TACO_INGREDIENTS[2]
		pepper := TACO_INGREDIENTS[3]
		sauce  := TACO_INGREDIENTS[4]

		info.goals[0] = Ingredient_Goal{def = corn, needed = 3}
		info.goal_count = 1
		info.has_doors = true
		info.story_intro = "Search behind the dungeon doors! Blue Corn is kept in COLD rooms."
		info.hud_hint = "Find a COLD door and press UP! Avoid off-menu food!"

		// Menu goals (3x Blue Corn across both COLD rooms)
		append(list, Item{name = corn.name, kind = corn.kind, room = .Cold_Room_1, rect = {535, 411, 28, 32}, role = .Menu_Goal, goal_index = 0})
		append(list, Item{name = corn.name, kind = corn.kind, room = .Cold_Room_2, rect = {535, 411, 28, 32}, role = .Menu_Goal, goal_index = 0})
		append(list, Item{name = corn.name, kind = corn.kind, room = .Cold_Room_2, rect = {695, 486, 28, 32}, role = .Menu_Goal, goal_index = 0})

		// Off-menu food items to avoid/jump over (NOT on today's Taco Order!)
		append(list, Item{name = onion.name,    kind = onion.kind,  room = .Cold_Room_1, rect = {320, 486, 30, 30}, role = .Off_Menu_Food, goal_index = -1})
		append(list, Item{name = "Frozen Fish", kind = .Frozen_Fish, room = .Cold_Room_2, rect = {320, 492, 34, 24}, role = .Off_Menu_Food, goal_index = -1})
		append(list, Item{name = pepper.name,   kind = pepper.kind, room = .Hot_Room_1,  rect = {320, 486, 30, 30}, role = .Off_Menu_Food, goal_index = -1})
		append(list, Item{name = sauce.name,    kind = sauce.kind,  room = .Hot_Room_2,  rect = {535, 411, 30, 30}, role = .Off_Menu_Food, goal_index = -1})

		// Fun misc items (harmless non-food props — safe to touch!)
		append(list, Item{name = "Ice Cube",   kind = .Ice_Cube,   room = .Cold_Room_1,  rect = {700, 488, 28, 28}, role = .Room_Prop, goal_index = -1, message = "Brrr! Ice Cube! Definitely a COLD room!"})
		append(list, Item{name = "Lava Rock",  kind = .Lava_Rock,  room = .Hot_Room_1,   rect = {535, 413, 32, 28}, role = .Room_Prop, goal_index = -1, message = "Lava Rock! Too hot for Blue Corn!"})
		append(list, Item{name = "Lava Rock",  kind = .Lava_Rock,  room = .Hot_Room_2,   rect = {340, 488, 32, 28}, role = .Room_Prop, goal_index = -1, message = "Way too hot! Check the COLD rooms!"})
		append(list, Item{name = "Old Bucket", kind = .Old_Bucket, room = .Main_Dungeon, rect = {220, 412, 26, 26}, role = .Room_Prop, goal_index = -1, message = "An old bucket. Try a COLD door!"})
		return
	}

	// -------------------------------------------------------------------------
	// LEVEL 3: Introduces Hangman Word Lock! Find 3 Orange Cheese in COLD rooms.
	// Blue Corn from Levels 1-2 now appears as off-menu food to test checklist reading!
	// -------------------------------------------------------------------------
	if level_num == 3 {
		corn   := TACO_INGREDIENTS[0]
		cheese := TACO_INGREDIENTS[1]
		pepper := TACO_INGREDIENTS[3]
		beans  := TACO_INGREDIENTS[5]

		info.goals[0] = Ingredient_Goal{def = cheese, needed = 3}
		info.goal_count = 1
		info.has_doors = true
		info.story_intro = "All doors are locked! Solve the spelling puzzle, then check COLD rooms."
		info.hud_hint = "Grab ONLY the missing letters to unlock doors!"

		setup_modular_word_lock(&info.word_lock, letters, cheese, require_order = false)

		// Menu goals (3x Orange Cheese across both COLD rooms)
		append(list, Item{name = cheese.name, kind = cheese.kind, room = .Cold_Room_1, rect = {535, 413, 30, 28}, role = .Menu_Goal, goal_index = 0})
		append(list, Item{name = cheese.name, kind = cheese.kind, room = .Cold_Room_2, rect = {535, 413, 30, 28}, role = .Menu_Goal, goal_index = 0})
		append(list, Item{name = cheese.name, kind = cheese.kind, room = .Cold_Room_2, rect = {695, 488, 30, 28}, role = .Menu_Goal, goal_index = 0})

		// Off-menu food items to avoid/jump over (including Blue Corn, which is NOT on Level 3's menu!)
		append(list, Item{name = corn.name,     kind = corn.kind,    room = .Cold_Room_1, rect = {320, 486, 28, 32}, role = .Off_Menu_Food, goal_index = -1})
		append(list, Item{name = "Frozen Fish", kind = .Frozen_Fish, room = .Cold_Room_2, rect = {320, 492, 34, 24}, role = .Off_Menu_Food, goal_index = -1})
		append(list, Item{name = pepper.name,   kind = pepper.kind,  room = .Hot_Room_1,  rect = {320, 486, 30, 30}, role = .Off_Menu_Food, goal_index = -1})
		append(list, Item{name = beans.name,    kind = beans.kind,   room = .Hot_Room_2,  rect = {535, 411, 30, 30}, role = .Off_Menu_Food, goal_index = -1})

		// Harmless non-food props (safe to touch!)
		append(list, Item{name = "Ice Cube",  kind = .Ice_Cube,  room = .Cold_Room_1, rect = {700, 488, 28, 28}, role = .Room_Prop, goal_index = -1, message = "Brrr! An Ice Cube! Definitely COLD!"})
		append(list, Item{name = "Lava Rock", kind = .Lava_Rock, room = .Hot_Room_1,  rect = {535, 413, 32, 28}, role = .Room_Prop, goal_index = -1, message = "Too hot! Cheese belongs in COLD rooms!"})
		append(list, Item{name = "Lava Rock", kind = .Lava_Rock, room = .Hot_Room_2,  rect = {340, 488, 32, 28}, role = .Room_Prop, goal_index = -1, message = "Lava Rock! Check the COLD rooms!"})
		return
	}

	// -------------------------------------------------------------------------
	// LEVEL 4+ (MODULAR RECOMBINATION — n+1 INGREDIENTS EACH LEVEL!)
	// Level 4 = 2 ingredients, Level 5 = 3, Level 6 = 4, Level 7 = 5, Level 8+ = 6!
	// -------------------------------------------------------------------------
	info.has_doors = true

	// Calculate n+1 ingredients (Level 3 had 1 -> Level 4 has 2 -> Level 5 has 3...)
	max_possible := min(MAX_GOAL_TYPES, len(TACO_INGREDIENTS))
	num_goals := min(level_num - 2, max_possible)

	// Group available ingredients by climate so each level uses a rich variety of rooms!
	cold_pool: [16]int; cold_n := 0
	hot_pool:  [16]int; hot_n  := 0
	wet_pool:  [16]int; wet_n  := 0

	for def, idx in TACO_INGREDIENTS {
		switch def.climate {
		case .Cold: if cold_n < len(cold_pool) { cold_pool[cold_n] = idx; cold_n += 1 }
		case .Hot:  if hot_n  < len(hot_pool)  { hot_pool[hot_n]   = idx; hot_n  += 1 }
		case .Wet:  if wet_n  < len(wet_pool)  { wet_pool[wet_n]   = idx; wet_n  += 1 }
		}
	}

	shuffle_ints :: proc(arr: []int) {
		for k := len(arr) - 1; k > 0; k -= 1 {
			j := rand.int_max(k + 1)
			arr[k], arr[j] = arr[j], arr[k]
		}
	}
	shuffle_ints(cold_pool[:cold_n])
	shuffle_ints(hot_pool[:hot_n])
	shuffle_ints(wet_pool[:wet_n])

	// Shuffle climate pick order (Wet/Cold/Hot) and draw round-robin so rooms are well-varied!
	climate_order := [3]Room_Climate{.Wet, .Cold, .Hot}
	for k := 2; k > 0; k -= 1 {
		j := rand.int_max(k + 1)
		climate_order[k], climate_order[j] = climate_order[j], climate_order[k]
	}

	c_i, h_i, w_i := 0, 0, 0
	for round in 0 ..< 6 {
		if info.goal_count >= num_goals { break }
		for cl in climate_order {
			if info.goal_count >= num_goals { break }
			picked := -1
			switch cl {
			case .Cold: if c_i < cold_n { picked = cold_pool[c_i]; c_i += 1 }
			case .Hot:  if h_i < hot_n  { picked = hot_pool[h_i];  h_i += 1 }
			case .Wet:  if w_i < wet_n  { picked = wet_pool[w_i];  w_i += 1 }
			}
			if picked >= 0 {
				info.goals[info.goal_count] = Ingredient_Goal{
					def    = TACO_INGREDIENTS[picked],
					needed = ITEMS_PER_GOAL,
				}
				info.goal_count += 1
			}
		}
	}

	// Setup ONE modular Word Lock per level!
	// Even levels (4, 6, 8...) = Spell-in-Order! Odd levels (5, 7, 9...) = Hangman!
	require_order := (level_num % 2 == 0)
	lead_def := info.goals[0].def
	setup_modular_word_lock(&info.word_lock, letters, lead_def, require_order)

	if require_order {
		info.story_intro = "Unlock doors by spelling the answer IN ORDER, then gather all items!"
		info.hud_hint = "Spell the answer IN ORDER to unlock doors!"
	} else {
		info.story_intro = "Unlock doors by solving the spelling puzzle, then gather all items!"
		info.hud_hint = "Find ONLY the missing letters to unlock doors!"
	}

	// Prepare 6 interleaved spawn slots per climate (3 in Room 1 + 3 in Room 2)
	// so needed ingredients and off-menu foods spread evenly across both rooms!
	cold_slots := build_interleaved_climate_slots(.Cold_Room_1, .Cold_Room_2)
	hot_slots  := build_interleaved_climate_slots(.Hot_Room_1,  .Hot_Room_2)
	wet_slots  := build_interleaved_climate_slots(.Wet_Room_1,  .Wet_Room_2)

	cold_used, hot_used, wet_used := 0, 0, 0

	// Place all needed ingredients into rooms matching their climate!
	for g_idx in 0 ..< info.goal_count {
		goal := info.goals[g_idx]
		for _ in 0 ..< goal.needed {
			slot: Room_Slot
			placed := false

			switch goal.def.climate {
			case .Cold:
				if cold_used < len(cold_slots) { slot = cold_slots[cold_used]; cold_used += 1; placed = true }
			case .Hot:
				if hot_used < len(hot_slots) { slot = hot_slots[hot_used]; hot_used += 1; placed = true }
			case .Wet:
				if wet_used < len(wet_slots) { slot = wet_slots[wet_used]; wet_used += 1; placed = true }
			}

			if placed {
				append(list, Item{
					name       = goal.def.name,
					kind       = goal.def.kind,
					room       = slot.room,
					rect       = {slot.pos.x, slot.pos.y, 30, 30},
					role       = .Menu_Goal,
					goal_index = g_idx,
				})
			}
		}
	}

	// Fill leftover empty spots in each climate with off-menu foods (drawn from the
	// unused portion of each shuffled climate pool, plus Frozen Fish in Cold rooms)
	// and fun thematic non-food props (Ice Cube, Lava Rock, Rubber Duck, Old Bucket)!
	place_climate_leftovers(list, .Cold, cold_slots[:], &cold_used, cold_pool[c_i:cold_n])
	place_climate_leftovers(list, .Hot,  hot_slots[:],  &hot_used,  hot_pool[h_i:hot_n])
	place_climate_leftovers(list, .Wet,  wet_slots[:],  &wet_used,  wet_pool[w_i:wet_n])
}

// =============================================================================
// UI SCREENS & DRAWING HELPERS (Large Readable Fonts, High-Contrast Dark Mode!)
// =============================================================================

draw_briefing_screen :: proc(info: ^Level_Info) {
	k2.draw_rect({0, 0, SCREEN_W, SCREEN_H}, DUNGEON_BG)

	card := k2.Rect{32, 28, SCREEN_W - 64, SCREEN_H - 56}
	k2.draw_rect({card.x - 3, card.y - 3, card.w + 6, card.h + 6}, {150, 125, 78, 255})
	k2.draw_rect(card, {38, 40, 56, 255})

	// Title
	k2.draw_text(get_level_title(info), {68, 52}, 38, k2.YELLOW)
	k2.draw_rect({card.x + 28, 102, card.w - 56, 3}, {150, 125, 78, 255})

	// Story intro line
	k2.draw_text(info.story_intro, {60, 122}, 23, k2.WHITE)

	// Shopping List Box (cleanly supports 1 to 6+ modular ingredients!)
	box := k2.Rect{card.x + 28, 168, card.w - 56, 224}
	k2.draw_rect({box.x - 2, box.y - 2, box.w + 4, box.h + 4}, {110, 105, 130, 255})
	k2.draw_rect(box, {24, 26, 38, 255})

	header := fmt.tprintf("TACO ORDER (%d ingredient type%s):", info.goal_count, info.goal_count == 1 ? "" : "s")
	k2.draw_text(header, {box.x + 20, box.y + 14}, 25, k2.YELLOW)

	if info.goal_count <= 3 {
		// 1 spacious column for 1-3 ingredients
		for i in 0 ..< info.goal_count {
			g := info.goals[i]
			row_y := box.y + 58 + f32(i) * 48
			room_hint := "MAIN DUNGEON" if !info.has_doors else fmt.tprintf("%s ROOMS", climate_tag(g.def.climate))
			line := fmt.tprintf("- %dx %s", g.needed, g.def.name)
			k2.draw_text(line, {box.x + 26, row_y}, 25, k2.WHITE)
			k2.draw_text(fmt.tprintf("(%s)", room_hint), {box.x + 365, row_y}, 24, climate_color(g.def.climate))
		}
	} else {
		// 2 tidy columns for 4-6 ingredients!
		for i in 0 ..< info.goal_count {
			g := info.goals[i]
			col := i / 3
			row := i % 3
			col_x := box.x + 22 + f32(col) * 350
			row_y := box.y + 58 + f32(row) * 48
			line := fmt.tprintf("%dx %s", g.needed, g.def.name)
			k2.draw_text(line, {col_x, row_y}, 22, k2.WHITE)
			k2.draw_text(fmt.tprintf("[%s]", climate_tag(g.def.climate)), {col_x + 215, row_y}, 22, climate_color(g.def.climate))
		}
	}

	// Door Unlock preview (Level 3+)
	if info.word_lock.active {
		if info.word_lock.require_order {
			lock_msg := fmt.tprintf("DOOR LOCK: \"%s\" (Spell IN ORDER)", info.word_lock.prompt)
			k2.draw_text(lock_msg, {60, 408}, 23, COLOR_COLD_TAG)
		} else {
			lock_msg := fmt.tprintf("DOOR LOCK: Missing Letters -- %s (Jump over wrong letters)", info.word_lock.prompt)
			k2.draw_text(lock_msg, {60, 408}, 23, COLOR_COLD_TAG)
		}
	} else {
		k2.draw_text("Jump over rolling barrels and bring everything back up!", {60, 408}, 23, COLOR_COLD_TAG)
	}

	// Food-room rule reminder (Level 2+, where rooms contain off-menu food hazards)
	if info.has_doors {
		k2.draw_text(
			"AVOID off-menu food in rooms! (Ice, rocks & props are safe.)",
			{60, 442}, 21, STATUS_ALERT_COLOR,
		)
	}

	// Controls + bright YELLOW start prompt (much clearer than green on dark!)
	k2.draw_text("ARROWS / WASD: Move, Climb, Enter Doors   |   SPACE: Jump", {60, 480}, 22, {210, 214, 230, 255})
	k2.draw_text("Press SPACE to start!", {245, 532}, 34, k2.YELLOW)
}

draw_complete_screen :: proc(info: ^Level_Info) {
	k2.draw_rect({0, 0, SCREEN_W, SCREEN_H}, DUNGEON_BG)

	card := k2.Rect{55, 85, SCREEN_W - 110, SCREEN_H - 170}
	k2.draw_rect({card.x - 4, card.y - 4, card.w + 8, card.h + 8}, k2.YELLOW)
	k2.draw_rect(card, {34, 48, 52, 255})

	k2.draw_text("CONGRATULATIONS!", {215, 130}, 42, k2.YELLOW)

	found_all, needed_all := total_goal_progress(info)
	done_msg := fmt.tprintf("You brought all %d taco ingredients back!", needed_all)
	_ = found_all
	k2.draw_text(done_msg, {125, 220}, 28, k2.WHITE)
	k2.draw_text("Mountain Tacos is ready for the lunch rush!", {115, 274}, 27, COLOR_WET_TAG)

	next_num := info.level_num + 1
	next_types := 1 if next_num <= 3 else min(next_num - 2, min(MAX_GOAL_TYPES, len(TACO_INGREDIENTS)))
	preview := fmt.tprintf("Up Next: Level %d (%d ingredient type%s!)", next_num, next_types, next_types == 1 ? "" : "s")
	k2.draw_text(preview, {165, 350}, 26, COLOR_COLD_TAG)

	next_msg := fmt.tprintf("Press SPACE for Level %d!", next_num)
	k2.draw_text(next_msg, {225, 430}, 34, k2.YELLOW)
}

// Bottom Taco Order Checklist bar tucked cleanly inside the bottom stone floor (y = 586..640)!
draw_goal_checklist :: proc(info: ^Level_Info) {
	k2.draw_rect({0, 584, SCREEN_W, 56}, {18, 18, 28, 255})
	k2.draw_rect({0, 584, SCREEN_W, 2}, {150, 125, 78, 255})

	if info.goal_count <= 3 {
		// 1 spacious row of up to 3 ingredients (size 22!)
		col_w := f32(SCREEN_W - 24) / f32(max(info.goal_count, 1))
		for i in 0 ..< info.goal_count {
			g := info.goals[i]
			x := 14 + f32(i) * col_w
			y := f32(601)
			done := g.found >= g.needed

			if info.has_doors {
				tag := fmt.tprintf("[%s]", climate_tag(g.def.climate))
				k2.draw_text(tag, {x, y}, 21, climate_color(g.def.climate))
				x += 78
			}

			txt := fmt.tprintf("%s %d/%d", g.def.short_name, g.found, g.needed)
			col := k2.YELLOW if done else k2.WHITE
			k2.draw_text(txt, {x, y}, 22, col)
		}
	} else {
		// 2 neat rows of 3 columns (supports 4, 5, or 6 ingredients with big 21px text!)
		for i in 0 ..< info.goal_count {
			g := info.goals[i]
			row := i / 3
			col := i % 3
			x := 14 + f32(col) * 276
			y := f32(589 + row * 25)
			done := g.found >= g.needed

			tag := fmt.tprintf("[%s]", climate_tag(g.def.climate))
			k2.draw_text(tag, {x, y}, 20, climate_color(g.def.climate))

			txt := fmt.tprintf("%s %d/%d", g.def.short_name, g.found, g.needed)
			col_txt := k2.YELLOW if done else k2.WHITE
			k2.draw_text(txt, {x + 74, y}, 21, col_txt)
		}
	}
}

is_word_lock_solved :: proc(lock: Word_Lock) -> bool {
	if !lock.active { return true }
	for i in 0 ..< lock.word_len {
		if !lock.revealed[i] { return false }
	}
	return true
}

is_door_locked :: proc(lock: Word_Lock) -> bool {
	return lock.active && !is_word_lock_solved(lock)
}

draw_word_lock_banner :: proc(lock: Word_Lock) {
	solved := is_word_lock_solved(lock)
	bg := k2.Color{48, 52, 34, 240} if solved else k2.Color{38, 34, 58, 240}
	border := k2.YELLOW if solved else k2.Color{140, 125, 180, 255}

	k2.draw_rect({138, 58, 688, 48}, border)
	k2.draw_rect({140, 60, 684, 44}, bg)

	if solved {
		k2.draw_text("DOORS UNLOCKED! Search the rooms!", {265, 70}, 25, k2.YELLOW)
		return
	}

	k2.draw_text(lock.prompt, {154, 70}, 23, k2.WHITE)

	next_blank_idx := -1
	for i in 0 ..< lock.word_len {
		if !lock.revealed[i] {
			next_blank_idx = i
			break
		}
	}

	// Right-align the letter slots cleanly inside the banner
	start_x := f32(805) - f32(lock.word_len) * 32
	for i in 0 ..< lock.word_len {
		x := start_x + f32(i) * 32
		if lock.revealed[i] {
			// Bright YELLOW for revealed letters (crisp & visible on dark!)
			k2.draw_text(lock.word[i], {x, 68}, 28, k2.YELLOW)
		} else if lock.require_order && i == next_blank_idx {
			// Highlight the exact NEXT letter slot in bright sky-blue!
			k2.draw_text("_", {x, 68}, 28, COLOR_COLD_TAG)
			k2.draw_rect({x - 2, 98, 22, 3}, COLOR_COLD_TAG)
		} else {
			col := k2.Color{165, 168, 195, 255} if lock.require_order else k2.WHITE
			k2.draw_text("_", {x, 68}, 28, col)
		}
	}
}

apply_platform_physics :: proc(
	player: ^k2.Rect,
	vel_y: ^f32,
	on_ground: ^bool,
	platforms: []k2.Rect,
	gravity: f32,
	jump_power: f32,
	dt: f32,
) {
	if on_ground^ && k2.key_went_down(.Space) {
		vel_y^ = jump_power
		on_ground^ = false
	}

	prev_bottom := player.y + player.h
	vel_y^ += gravity * dt
	player.y += vel_y^ * dt
	new_bottom := player.y + player.h

	on_ground^ = false
	if vel_y^ >= 0 {
		for plat in platforms {
			horiz_overlap := player.x + player.w > plat.x && player.x < plat.x + plat.w
			if horiz_overlap && prev_bottom <= plat.y + 8 && new_bottom >= plat.y {
				player.y = plat.y - player.h
				vel_y^ = 0
				on_ground^ = true
			}
		}
	}
}

draw_door :: proc(r: k2.Rect, label: string, frame_col, inside_col: k2.Color, locked := false) {
	k2.draw_rect({r.x - 6, r.y - 6, r.w + 12, r.h + 6}, frame_col)
	k2.draw_rect(r, inside_col)
	k2.draw_circle({r.x + r.w - 12, r.y + r.h/2 + 6}, 4, k2.YELLOW)
	k2.draw_rect({r.x + 4, r.y + 6, r.w - 8, 26}, {242, 232, 206, 255})
	k2.draw_text(label, {r.x + 11, r.y + 8}, 22, k2.BLACK)

	if locked {
		k2.draw_rect({r.x + 30, r.y + 44, 22, 18}, {235, 75, 75, 255})
		k2.draw_rect({r.x + 34, r.y + 36, 14, 10}, k2.YELLOW)
		k2.draw_rect({r.x + 38, r.y + 40, 6,  6},  inside_col)
	}
}

draw_item :: proc(item: Item) {
	r := item.rect
	switch item.kind {
	case .Blue_Corn:
		k2.draw_rect(r, {65, 145, 255, 255})
		k2.draw_rect({r.x + 5,  r.y + 6,  6, 6}, {180, 228, 255, 255})
		k2.draw_rect({r.x + 15, r.y + 16, 6, 6}, {180, 228, 255, 255})
	case .Orange_Cheese:
		k2.draw_rect(r, {255, 168, 32, 255})
		k2.draw_circle({r.x + 10, r.y + 10}, 3, {205, 115, 10, 255})
		k2.draw_circle({r.x + 20, r.y + 19}, 4, {205, 115, 10, 255})
	case .Purple_Onion:
		k2.draw_circle({r.x + 15, r.y + 16}, 14, {168, 72, 218, 255})
		k2.draw_circle({r.x + 15, r.y + 16}, 8,  {218, 155, 248, 255})
		k2.draw_rect({r.x + 12, r.y - 4, 6, 7}, {110, 200, 90, 255})
	case .Red_Pepper:
		k2.draw_rect(r, {240, 58, 58, 255})
		k2.draw_rect({r.x + 11, r.y - 5, 7, 7}, {75, 205, 85, 255})
	case .Hot_Sauce:
		k2.draw_rect({r.x + 4, r.y + 4, r.w - 8, r.h - 4}, {225, 42, 32, 255})
		k2.draw_rect({r.x + 9, r.y - 6, r.w - 18, 10}, k2.YELLOW)
		k2.draw_rect({r.x + 7, r.y + 13, r.w - 14, 8}, {255, 220, 120, 255})
	case .White_Beans:
		k2.draw_circle({r.x + 9,  r.y + 19}, 8, {242, 236, 220, 255})
		k2.draw_circle({r.x + 21, r.y + 19}, 8, {242, 236, 220, 255})
		k2.draw_circle({r.x + 15, r.y + 10}, 8, {252, 248, 235, 255})
	case .Green_Lettuce:
		k2.draw_circle({r.x + 15, r.y + 15}, 14, {62, 210, 92, 255})
		k2.draw_circle({r.x + 10, r.y + 12}, 8,  {125, 242, 142, 255})
	case .Yellow_Lemon:
		k2.draw_circle({r.x + 15, r.y + 16}, 13, {252, 222, 52, 255})
		k2.draw_rect({r.x + 1,  r.y + 12, 6, 8}, {252, 222, 52, 255})
		k2.draw_rect({r.x + 23, r.y + 12, 6, 8}, {252, 222, 52, 255})
		k2.draw_rect({r.x + 14, r.y + 1,  8, 5}, {75, 205, 85, 255})
	case .Pink_Radish:
		k2.draw_circle({r.x + 15, r.y + 17}, 12, {245, 96, 152, 255})
		k2.draw_circle({r.x + 15, r.y + 24}, 5,  {250, 238, 242, 255})
		k2.draw_rect({r.x + 10, r.y - 3, 10, 8}, {75, 205, 85, 255})
	case .Ice_Cube:
		k2.draw_rect(r, {175, 235, 255, 255})
		k2.draw_rect({r.x + 4, r.y + 4, 8, 8}, k2.WHITE)
	case .Frozen_Fish:
		k2.draw_rect(r, {140, 200, 235, 255})
		k2.draw_circle({r.x + 8, r.y + 8}, 3, k2.BLACK)
	case .Lava_Rock:
		k2.draw_circle({r.x + 16, r.y + 14}, 14, {90, 40, 35, 255})
		k2.draw_circle({r.x + 16, r.y + 14}, 7,  {255, 130, 30, 255})
	case .Old_Bucket:
		k2.draw_rect(r, {140, 145, 155, 255})
		k2.draw_rect({r.x - 2, r.y, r.w + 4, 5}, {180, 185, 195, 255})
	case .Rubber_Duck:
		k2.draw_rect({r.x, r.y + 8, 22, 14}, k2.YELLOW)
		k2.draw_circle({r.x + 18, r.y + 7}, 7, k2.YELLOW)
		k2.draw_rect({r.x + 23, r.y + 6, 6, 4}, {255, 130, 20, 255})
	}
}

rects_overlap :: proc(a, b: k2.Rect) -> bool {
	return a.x < b.x + b.w &&
	       a.x + a.w > b.x &&
	       a.y < b.y + b.h &&
	       a.y + a.h > b.y
}

// Returns `r` inset by `pad` pixels on all four sides (clamped so width/height stay >= 2).
// Policy: Used when testing collisions against .Off_Menu_Food so jumping over round food
// graphics (such as onions, lemons, or radishes) feels fair without corner-grazing hits.
shrink_rect :: proc(r: k2.Rect, pad: f32) -> k2.Rect {
	w := max(r.w - pad * 2, f32(2))
	h := max(r.h - pad * 2, f32(2))
	return k2.Rect{r.x + pad, r.y + pad, w, h}
}
