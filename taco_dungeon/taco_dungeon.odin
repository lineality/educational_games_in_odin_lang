package main

import "core:fmt"
import k2 "karl2d" // Adjust if your karl2d folder is somewhere else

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
	Wet_Room_1, // Added for Level 4!
	Wet_Room_2, // Second wet room for Level 4!
}

Item_Kind :: enum {
	Blue_Corn,     // Needed in Levels 1 & 2
	Orange_Cheese, // Needed in Level 3
	Green_Lettuce, // Needed in Level 4
	Ice_Cube,      // Misc cold item (Level 2+)
	Frozen_Fish,   // Misc cold item (Level 2+)
	Red_Pepper,    // Misc hot item (Level 2+)
	Hot_Sauce,     // Misc hot item (Level 2+)
	Lava_Rock,     // Misc hot item (Level 2+)
	Old_Bucket,    // Misc hallway / wet item (Level 2+)
	Rubber_Duck,   // Misc wet item (Level 4)
}

Item :: struct {
	name:      string,
	kind:      Item_Kind,
	room:      Room_Id,
	rect:      k2.Rect,
	is_needed: bool,
	collected: bool,
	message:   string,
}

Door :: struct {
	rect:      k2.Rect,
	label:     string,
	target:    Room_Id,
	min_level: int, // Which level this door first appears on
}

Barrel :: struct {
	x, y:   f32,
	vx:     f32,
	radius: f32,
	color:  k2.Color,
}

// Collectible letter floating in the dungeon (Levels 3 & 4)
Letter_Pickup :: struct {
	char_str:  string,
	rect:      k2.Rect,
	collected: bool,
}

// Handles BOTH Level 3 (Hangman partial word) and Level 4 (Answer the Question in sequence!)
// Locks ALL dungeon doors until solved so the lock icon never gives away which room to pick!
Word_Lock :: struct {
	active:        bool,
	require_order: bool, // false = Hangman (any order, right letters only); true = must spell in sequence!
	prompt:        string,
	word:          [8]string,
	revealed:      [8]bool,
	word_len:      int,
}

Level_Info :: struct {
	title:        string,
	story_lines:  [4]string,
	hud_hint:     string,
	needed_name:  string,
	needed_count: int,
	has_doors:    bool,
	word_lock:    Word_Lock,
}

main :: proc() {
	SCREEN_W :: 840
	SCREEN_H :: 640

	k2.init(SCREEN_W, SCREEN_H, "Restaurant Dungeon: Mountain Tacos")
	defer k2.shutdown()

	// =========================================================================
	// STUDENT ZONE 1: QUICK SETTINGS, COLORS & PHYSICS
	// =========================================================================
	START_LEVEL :: 1 // Change to 2, 3, or 4 to test that level right away!
	MAX_LEVEL   :: 4

	DUNGEON_BG    :: k2.Color{28, 26, 36, 255}
	COLD_ROOM_BG  :: k2.Color{28, 68, 118, 255}
	HOT_ROOM_BG   :: k2.Color{115, 34, 28, 255}
	WET_ROOM_BG   :: k2.Color{24, 90, 92, 255}
	FLOOR_COLOR   :: k2.Color{110, 95, 85, 255}
	LADDER_COLOR  :: k2.Color{210, 165, 95, 255}
	DOOR_FRAME    :: k2.Color{150, 105, 65, 255}
	DOOR_INSIDE   :: k2.Color{45, 30, 22, 255}
	PLAYER_COLOR  :: k2.Color{245, 245, 245, 255}
	TACO_SHOP_COL :: k2.Color{185, 90, 50, 255}

	GRAVITY     :: f32(1100.0)
	JUMP_POWER  :: f32(-460.0)
	MOVE_SPEED  :: f32(220.0)
	CLIMB_SPEED :: f32(170.0)

	// =========================================================================
	// STUDENT ZONE 2: MAIN DUNGEON FLOORS, LADDERS & DOORS
	// =========================================================================
	dungeon_platforms := [?]k2.Rect{
		{0, 160, SCREEN_W, 20}, // Top Floor: Mountain Tacos
		{0, 300, SCREEN_W, 20}, // Dungeon Floor 1
		{0, 440, SCREEN_W, 20}, // Dungeon Floor 2
		{0, 580, SCREEN_W, 60}, // Dungeon Floor 3
	}

	ladders := [?]k2.Rect{
		{730, 160, 44, 140}, // Top Floor -> Floor 1
		{95,  300, 44, 140}, // Floor 1   -> Floor 2
		{710, 440, 44, 140}, // Floor 2   -> Floor 3
	}

	// Only appear starting in Level 2 (and WET doors appear in Level 4)!
	dungeon_doors := [?]Door{
		{rect = {270, 225, 72, 75}, label = "HOT",  target = .Hot_Room_1,  min_level = 2},
		{rect = {515, 225, 72, 75}, label = "COLD", target = .Cold_Room_1, min_level = 2},
		{rect = {390, 365, 72, 75}, label = "HOT",  target = .Hot_Room_2,  min_level = 2},
		{rect = {515, 365, 72, 75}, label = "WET",  target = .Wet_Room_2,  min_level = 4},
		{rect = {260, 505, 72, 75}, label = "COLD", target = .Cold_Room_2, min_level = 2},
		{rect = {515, 505, 72, 75}, label = "WET",  target = .Wet_Room_1,  min_level = 4},
	}

	// Layout inside side rooms (Level 2+)
	room_platforms := [?]k2.Rect{
		{0,   520, SCREEN_W, 120}, // Room Floor
		{420, 445, 260, 20},       // Shelf to jump onto
	}
	room_exit_door := k2.Rect{65, 445, 72, 75}

	// Mountain Tacos door on Top Floor
	restaurant_door := k2.Rect{35, 85, 75, 75}

	// Rolling Barrels in the main dungeon
	barrels := [?]Barrel{
		{x = 400, y = 284, vx =  150, radius = 16, color = {200, 110, 40, 255}},
		{x = 520, y = 424, vx = -170, radius = 16, color = {200, 110, 40, 255}},
		{x = 450, y = 564, vx =  190, radius = 16, color = {220, 80, 40, 255}},
	}

	// Load starting level items, letters & briefing text
	items := make([dynamic]Item)
	defer delete(items)

	letters := make([dynamic]Letter_Pickup)
	defer delete(letters)

	current_level := START_LEVEL
	level_info := load_level(current_level, &items, &letters)

	// Player & Game state
	START_X :: f32(145)
	START_Y :: f32(120)
	player := k2.Rect{START_X, START_Y, 30, 40}
	vel_y: f32 = 0
	on_ground := false
	on_ladder := false

	state := Game_State.Briefing
	current_room := Room_Id.Main_Dungeon
	return_x, return_y: f32 = START_X, START_Y

	found_count := 0
	status_buf: [128]u8
	status_msg := ""
	status_timer: f32 = 0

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
			if k2.key_went_down(.Space) {
				state = .Playing
			}

		case .Level_Complete:
			if k2.key_went_down(.Space) {
				// Advance to the next level (loops back to Level 1 after MAX_LEVEL)
				current_level = current_level + 1 if current_level < MAX_LEVEL else 1
				level_info = restart_level(
					current_level, &items, &letters,
					&player, &vel_y, &on_ladder, &on_ground,
					&current_room, &found_count, START_X, START_Y,
				)
				status_timer = 0
				state = .Briefing
			}

		case .Playing:
			// --- HORIZONTAL MOVEMENT ---
			if k2.key_is_held(.Left)  { player.x -= MOVE_SPEED * dt }
			if k2.key_is_held(.Right) { player.x += MOVE_SPEED * dt }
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

				if touching_ladder && (k2.key_is_held(.Up) || k2.key_is_held(.Down)) {
					on_ladder = true
					vel_y = 0
				}
				if !touching_ladder {
					on_ladder = false
				}

				if on_ladder {
					if k2.key_is_held(.Up)   { player.y -= CLIMB_SPEED * dt }
					if k2.key_is_held(.Down) { player.y += CLIMB_SPEED * dt }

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

				// --- CHECK COLLECTING LETTERS TO UNLOCK DOORS (Levels 3 & 4) ---
				if level_info.word_lock.active && !is_word_lock_solved(level_info.word_lock) {
					for &lp in letters {
						if !lp.collected && rects_overlap(player, lp.rect) {
							matched := false

							if level_info.word_lock.require_order {
								// Level 4 (Spelling): MUST match the exact NEXT blank in sequence!
								for i in 0 ..< level_info.word_lock.word_len {
									if !level_info.word_lock.revealed[i] {
										if level_info.word_lock.word[i] == lp.char_str {
											level_info.word_lock.revealed[i] = true
											matched = true
										}
										break // Only check the next letter in sequence!
									}
								}
							} else {
								// Level 3 (Hangman): Any missing letter in the word works,
								// but touching a wrong/decoy letter still resets the level!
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
									status_msg = fmt.bprintf(status_buf[:], "WORD COMPLETE! All doors are OPEN!")
									status_timer = 2.5
								} else {
									status_msg = fmt.bprintf(status_buf[:], "Nice! Found letter %s!", lp.char_str)
									status_timer = 1.5
								}
							} else {
								// Mistake! Reset and restart the level!
								wrong_char := lp.char_str
								needs_order := level_info.word_lock.require_order
								level_info = restart_level(
									current_level, &items, &letters,
									&player, &vel_y, &on_ladder, &on_ground,
									&current_room, &found_count, START_X, START_Y,
								)
								if needs_order {
									status_msg = fmt.bprintf(status_buf[:], "Wrong order/letter (%s)! Level reset!", wrong_char)
								} else {
									status_msg = fmt.bprintf(status_buf[:], "Wrong letter (%s)! Level reset!", wrong_char)
								}
								status_timer = 2.4
								break
							}
						}
					}
				}

				// --- CHECK HOT / COLD / WET DOORS (Level 2+) ---
				if level_info.has_doors && !on_ladder && k2.key_went_down(.Up) {
					for d in dungeon_doors {
						if current_level < d.min_level { continue }
						if rects_overlap(player, d.rect) {
							if is_door_locked(level_info.word_lock) {
								status_msg = fmt.bprintf(status_buf[:], "Doors are LOCKED! Find the letters first!")
								status_timer = 1.8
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
						// Hit by a barrel! Reset and restart the level!
						level_info = restart_level(
							current_level, &items, &letters,
							&player, &vel_y, &on_ladder, &on_ground,
							&current_room, &found_count, START_X, START_Y,
						)
						status_msg = fmt.bprintf(status_buf[:], "Bonked by a barrel! Level reset!")
						status_timer = 2.0
						break
					}
				}

				// --- CHECK RETURN TO MOUNTAIN TACOS ---
				if rects_overlap(player, restaurant_door) {
					if found_count >= level_info.needed_count {
						state = .Level_Complete
					} else {
						remaining := level_info.needed_count - found_count
						status_msg = fmt.bprintf(status_buf[:], "Keep searching! Need %d more %s!", remaining, level_info.needed_name)
						status_timer = 1.4
					}
				}

			} else {
				// --- INSIDE A SIDE ROOM (Level 2+) ---
				on_ladder = false
				apply_platform_physics(&player, &vel_y, &on_ground, room_platforms[:], GRAVITY, JUMP_POWER, dt)

				if k2.key_went_down(.Up) && rects_overlap(player, room_exit_door) {
					current_room = .Main_Dungeon
					player.x = return_x
					player.y = return_y
					vel_y = 0
					on_ground = true
					status_timer = 0
				}
			}

			// --- CHECK ITEMS IN THE CURRENT ROOM ---
			for &item in items {
				if item.room == current_room && !item.collected && rects_overlap(player, item.rect) {
					if item.is_needed {
						item.collected = true
						found_count += 1
						status_msg = fmt.bprintf(status_buf[:], "%s (%d / %d)", item.message, found_count, level_info.needed_count)
						status_timer = 1.8
					} else {
						status_msg = fmt.bprintf(status_buf[:], "%s", item.message)
						status_timer = 1.5
					}
				}
			}
		}

		// =====================================================================
		// DRAW
		// =====================================================================
		switch state {
		case .Briefing:
			k2.clear(DUNGEON_BG)
			k2.draw_rect({65, 65, SCREEN_W - 130, SCREEN_H - 130}, {40, 42, 60, 255})
			k2.draw_text(level_info.title, {110, 105}, 36, k2.YELLOW)

			for line, i in level_info.story_lines {
				col := k2.WHITE if i < 3 else k2.Color{130, 210, 255, 255}
				k2.draw_text(line, {110, 185 + f32(i) * 48}, 22, col)
			}

			if level_info.has_doors {
				k2.draw_text("ARROWS: Move / Climb / Open Doors   |   SPACE: Jump", {110, 435}, 20, {200, 200, 220, 255})
			} else {
				k2.draw_text("ARROWS: Move & Climb Ladders   |   SPACE: Jump", {110, 435}, 20, {200, 200, 220, 255})
			}
			k2.draw_text("Press SPACE to start!", {255, 495}, 32, k2.GREEN)

		case .Level_Complete:
			k2.clear(DUNGEON_BG)
			k2.draw_rect({80, 120, SCREEN_W - 160, 380}, {32, 72, 48, 255})
			k2.draw_text("CONGRATULATIONS!", {225, 170}, 42, k2.YELLOW)

			done_msg := fmt.tprintf("You brought all %d %s back!", level_info.needed_count, level_info.needed_name)
			k2.draw_text(done_msg, {150, 250}, 27, k2.WHITE)
			k2.draw_text("Mountain Tacos is ready for lunch!", {180, 300}, 26, {180, 255, 200, 255})

			if current_level < MAX_LEVEL {
				next_msg := fmt.tprintf("Press SPACE for Level %d!", current_level + 1)
				k2.draw_text(next_msg, {240, 405}, 28, k2.YELLOW)
			} else {
				k2.draw_text("YOU BEAT ALL LEVELS! Press SPACE!", {175, 405}, 26, k2.YELLOW)
			}

		case .Playing:
			if current_room == .Main_Dungeon {
				k2.clear(DUNGEON_BG)
			} else if current_room == .Cold_Room_1 || current_room == .Cold_Room_2 {
				k2.clear(COLD_ROOM_BG)
			} else if current_room == .Wet_Room_1 || current_room == .Wet_Room_2 {
				k2.clear(WET_ROOM_BG)
			} else {
				k2.clear(HOT_ROOM_BG)
			}

			if current_room == .Main_Dungeon {
				// Mountain Tacos entrance
				k2.draw_rect({20, 65, 105, 95}, TACO_SHOP_COL)
				k2.draw_rect(restaurant_door, DOOR_INSIDE)
				k2.draw_text("MOUNTAIN", {26, 70}, 15, k2.YELLOW)
				k2.draw_text("TACOS",    {42, 88}, 15, k2.YELLOW)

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

				// HOT / COLD / WET Doors (Level 2+ only!)
				if level_info.has_doors {
					locked := is_door_locked(level_info.word_lock)
					for d in dungeon_doors {
						if current_level < d.min_level { continue }
						draw_door(d.rect, d.label, DOOR_FRAME, DOOR_INSIDE, locked)
						if rects_overlap(player, d.rect) {
							if locked {
								k2.draw_text("[LOCKED]", {d.rect.x - 4, d.rect.y - 26}, 17, {255, 110, 110, 255})
							} else {
								k2.draw_text("[UP] ENTER", {d.rect.x - 12, d.rect.y - 26}, 17, k2.YELLOW)
							}
						}
					}
				}

				// Collectible Letters for Word Lock (Levels 3 & 4)
				if level_info.word_lock.active && !is_word_lock_solved(level_info.word_lock) {
					for lp in letters {
						if !lp.collected {
							k2.draw_rect(lp.rect, {255, 225, 95, 255})
							k2.draw_text(lp.char_str, {lp.rect.x + 7, lp.rect.y + 3}, 24, k2.BLACK)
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
				title_col  := k2.Color{255, 180, 120, 255}
				if is_cold {
					room_title = "COLD ROOM"
					title_col  = {170, 230, 255, 255}
				} else if is_wet {
					room_title = "WET ROOM"
					title_col  = {140, 245, 235, 255}
				}
				k2.draw_text(room_title, {310, 120}, 40, title_col)

				if is_cold {
					k2.draw_circle({180, 210}, 5, {200, 240, 255, 255})
					k2.draw_circle({640, 180}, 6, {200, 240, 255, 255})
					k2.draw_circle({420, 250}, 4, {200, 240, 255, 255})
					k2.draw_circle({740, 310}, 5, {200, 240, 255, 255})
				} else if is_wet {
					// Water droplets + little puddle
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
					k2.draw_text("[UP] EXIT", {room_exit_door.x - 4, room_exit_door.y - 26}, 17, k2.YELLOW)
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

			// Draw Word Lock Puzzle Banner (Levels 3 & 4)
			if level_info.word_lock.active {
				draw_word_lock_banner(level_info.word_lock)
			}

			// Top HUD Bar
			k2.draw_rect({0, 0, SCREEN_W, 52}, {15, 15, 22, 255})
			hud := fmt.tprintf("LVL %d | %s: %d/%d", current_level, level_info.needed_name, found_count, level_info.needed_count)
			k2.draw_text(hud, {16, 15}, 20, {120, 195, 255, 255})

			if found_count >= level_info.needed_count {
				k2.draw_text("ALL FOUND! Climb back to Mountain Tacos!", {375, 15}, 20, k2.GREEN)
			} else if status_timer > 0 {
				k2.draw_text(status_msg, {375, 15}, 20, {255, 210, 130, 255})
			} else {
				k2.draw_text(level_info.hud_hint, {375, 15}, 20, k2.WHITE)
			}
		}

		k2.present()
		free_all(context.temp_allocator)
	}
}

// Resets player, room, items, letters, and word lock for the current level
restart_level :: proc(
	current_level: int,
	items: ^[dynamic]Item,
	letters: ^[dynamic]Letter_Pickup,
	player: ^k2.Rect,
	vel_y: ^f32,
	on_ladder: ^bool,
	on_ground: ^bool,
	current_room: ^Room_Id,
	found_count: ^int,
	start_x, start_y: f32,
) -> Level_Info {
	player.x, player.y = start_x, start_y
	vel_y^ = 0
	on_ladder^ = false
	on_ground^ = false
	current_room^ = .Main_Dungeon
	found_count^ = 0
	return load_level(current_level, items, letters)
}

// =============================================================================
// STUDENT ZONE 3: DESIGN YOUR LEVELS HERE!
// =============================================================================
load_level :: proc(level_num: int, list: ^[dynamic]Item, letters: ^[dynamic]Letter_Pickup) -> Level_Info {
	clear(list)
	clear(letters)

	if level_num == 1 {
		// LEVEL 1: Super simple! Just 3 Blue Corn right out on the dungeon floors.
		append(list, Item{
			name = "Blue Corn", kind = .Blue_Corn, room = .Main_Dungeon,
			rect = {360, 268, 26, 30}, is_needed = true,
			message = "Found Blue Corn!",
		})
		append(list, Item{
			name = "Blue Corn", kind = .Blue_Corn, room = .Main_Dungeon,
			rect = {450, 408, 26, 30}, is_needed = true,
			message = "Found Blue Corn!",
		})
		append(list, Item{
			name = "Blue Corn", kind = .Blue_Corn, room = .Main_Dungeon,
			rect = {200, 548, 26, 30}, is_needed = true,
			message = "Found Blue Corn!",
		})

		return Level_Info{
			title = "Under The Mountain - Level 1",
			story_lines = {
				"Mountain Tacos has no more BLUE CORN.",
				"Many people will come for lunch.",
				"Climb down the ladders and dodge the barrels.",
				"Find 3 BLUE CORN and bring them back up!",
			},
			hud_hint     = "Climb DOWN & collect 3 Blue Corn!",
			needed_name  = "BLUE CORN",
			needed_count = 3,
			has_doors    = false,
		}
	}

	if level_num == 2 {
		// LEVEL 2: Introduces HOT & COLD doors, interior rooms, and misc items!
		append(list, Item{
			name = "Blue Corn", kind = .Blue_Corn, room = .Cold_Room_1,
			rect = {330, 488, 26, 30}, is_needed = true,
			message = "Found Blue Corn!",
		})
		append(list, Item{
			name = "Blue Corn", kind = .Blue_Corn, room = .Cold_Room_1,
			rect = {540, 413, 26, 30}, is_needed = true,
			message = "Found Blue Corn on the shelf!",
		})
		append(list, Item{
			name = "Ice Cube", kind = .Ice_Cube, room = .Cold_Room_1,
			rect = {710, 490, 28, 28}, is_needed = false,
			message = "Brrr! An Ice Cube! Definitely a cold room!",
		})
		append(list, Item{
			name = "Blue Corn", kind = .Blue_Corn, room = .Cold_Room_2,
			rect = {530, 413, 26, 30}, is_needed = true,
			message = "Found Blue Corn!",
		})
		append(list, Item{
			name = "Frozen Fish", kind = .Frozen_Fish, room = .Cold_Room_2,
			rect = {320, 494, 34, 22}, is_needed = false,
			message = "A Frozen Fish! Not on the taco menu!",
		})
		append(list, Item{
			name = "Red Pepper", kind = .Red_Pepper, room = .Hot_Room_1,
			rect = {340, 490, 24, 28}, is_needed = false,
			message = "Spicy Red Pepper! Too hot for blue corn!",
		})
		append(list, Item{
			name = "Hot Sauce", kind = .Hot_Sauce, room = .Hot_Room_1,
			rect = {535, 413, 22, 30}, is_needed = false,
			message = "Hot Sauce! Look in a COLD room instead!",
		})
		append(list, Item{
			name = "Red Pepper", kind = .Red_Pepper, room = .Hot_Room_2,
			rect = {350, 490, 24, 28}, is_needed = false,
			message = "Red Pepper! No blue corn in this hot room!",
		})
		append(list, Item{
			name = "Lava Rock", kind = .Lava_Rock, room = .Hot_Room_2,
			rect = {580, 490, 32, 28}, is_needed = false,
			message = "A glowing Lava Rock! Way too hot!",
		})
		append(list, Item{
			name = "Old Bucket", kind = .Old_Bucket, room = .Main_Dungeon,
			rect = {220, 412, 26, 26}, is_needed = false,
			message = "An old bucket. Try opening a COLD door!",
		})

		return Level_Info{
			title = "Under The Mountain - Level 2",
			story_lines = {
				"Mountain Tacos has no more BLUE CORN.",
				"Many people will come for lunch.",
				"Search behind the dungeon doors to find it.",
				"The blue corn will be in a COLD place. Find 3.",
			},
			hud_hint     = "Find a COLD door and press UP!",
			needed_name  = "BLUE CORN",
			needed_count = 3,
			has_doors    = true,
		}
	}

	if level_num == 3 {
		// LEVEL 3: Hangman Word Lock! Complete "O _ A N _ E" (any order, NO wrong letters!)
		// All doors are locked until solved; cheese is distributed across BOTH Cold Rooms!
		append(letters, Letter_Pickup{char_str = "R", rect = {415, 268, 30, 30}}) // Needed!
		append(letters, Letter_Pickup{char_str = "B", rect = {635, 268, 30, 30}}) // Decoy (jump over!)
		append(letters, Letter_Pickup{char_str = "G", rect = {550, 408, 30, 30}}) // Needed!
		append(letters, Letter_Pickup{char_str = "T", rect = {160, 548, 30, 30}}) // Decoy (jump over!)

		// 2 Orange Cheese in Cold Room 1 + 1 Orange Cheese in Cold Room 2!
		append(list, Item{
			name = "Orange Cheese", kind = .Orange_Cheese, room = .Cold_Room_1,
			rect = {330, 490, 28, 26}, is_needed = true,
			message = "Found Orange Cheese!",
		})
		append(list, Item{
			name = "Orange Cheese", kind = .Orange_Cheese, room = .Cold_Room_1,
			rect = {540, 415, 28, 26}, is_needed = true,
			message = "Found Orange Cheese on the shelf!",
		})
		append(list, Item{
			name = "Ice Cube", kind = .Ice_Cube, room = .Cold_Room_1,
			rect = {710, 490, 28, 28}, is_needed = false,
			message = "Brrr! An Ice Cube! Definitely a cold room!",
		})
		append(list, Item{
			name = "Orange Cheese", kind = .Orange_Cheese, room = .Cold_Room_2,
			rect = {535, 415, 28, 26}, is_needed = true,
			message = "Found Orange Cheese!",
		})
		append(list, Item{
			name = "Frozen Fish", kind = .Frozen_Fish, room = .Cold_Room_2,
			rect = {320, 494, 34, 22}, is_needed = false,
			message = "A Frozen Fish! Not on the taco menu!",
		})
		// Misc items in the Hot rooms
		append(list, Item{
			name = "Hot Sauce", kind = .Hot_Sauce, room = .Hot_Room_1,
			rect = {535, 413, 22, 30}, is_needed = false,
			message = "Hot Sauce! Cheese belongs in a COLD room!",
		})
		append(list, Item{
			name = "Red Pepper", kind = .Red_Pepper, room = .Hot_Room_2,
			rect = {350, 490, 24, 28}, is_needed = false,
			message = "Spicy Pepper! Try checking the COLD rooms!",
		})

		return Level_Info{
			title = "Under The Mountain - Level 3",
			story_lines = {
				"Mountain Tacos needs ORANGE CHEESE (Find 3)!",
				"All doors are locked! Complete the color: O _ A N _ E",
				"The cheese will be in COLD places once doors open.",
				"Jump over wrong letters—a mistake restarts the level!",
			},
			hud_hint     = "Find ONLY the missing letters for O_AN_E!",
			needed_name  = "CHEESE",
			needed_count = 3,
			has_doors    = true,
			word_lock = Word_Lock{
				active        = true,
				require_order = false, // Hangman: right letters only, any order
				prompt        = "Cheese color:",
				word          = {"O", "R", "A", "N", "G", "E", "", ""},
				revealed      = {true, false, true, true, false, true, false, false},
				word_len      = 6,
			},
		}
	}

	// LEVEL 4: Answer the Question IN SEQUENCE! "What color is the lettuce?" -> G -> R -> E -> E -> N
	// Notice R is placed before G on Floor 1, so you must jump over R & B, grab G first, then come back for R!
	// All doors are locked until solved; lettuce is distributed across BOTH Wet Rooms!
	append(letters, Letter_Pickup{char_str = "G", rect = {185, 268, 30, 30}}) // 1st letter!
	append(letters, Letter_Pickup{char_str = "B", rect = {420, 268, 30, 30}}) // Decoy (jump over!)
	append(letters, Letter_Pickup{char_str = "R", rect = {620, 268, 30, 30}}) // 2nd letter! (jump over until after G!)
	append(letters, Letter_Pickup{char_str = "P", rect = {195, 408, 30, 30}}) // Decoy (jump over!)
	append(letters, Letter_Pickup{char_str = "E", rect = {305, 408, 30, 30}}) // 3rd letter!
	append(letters, Letter_Pickup{char_str = "E", rect = {635, 408, 30, 30}}) // 4th letter!
	append(letters, Letter_Pickup{char_str = "N", rect = {170, 548, 30, 30}}) // 5th letter!
	append(letters, Letter_Pickup{char_str = "A", rect = {420, 548, 30, 30}}) // Decoy (jump over!)

	// 2 Green Lettuce in Wet Room 1 + 1 Green Lettuce in Wet Room 2!
	append(list, Item{
		name = "Green Lettuce", kind = .Green_Lettuce, room = .Wet_Room_1,
		rect = {300, 488, 30, 30}, is_needed = true,
		message = "Found Green Lettuce!",
	})
	append(list, Item{
		name = "Green Lettuce", kind = .Green_Lettuce, room = .Wet_Room_1,
		rect = {540, 413, 30, 30}, is_needed = true,
		message = "Found crisp Green Lettuce!",
	})
	append(list, Item{
		name = "Rubber Duck", kind = .Rubber_Duck, room = .Wet_Room_1,
		rect = {680, 492, 26, 24}, is_needed = false,
		message = "Quack! A Rubber Duck! Definitely a WET room!",
	})
	append(list, Item{
		name = "Green Lettuce", kind = .Green_Lettuce, room = .Wet_Room_2,
		rect = {535, 413, 30, 30}, is_needed = true,
		message = "Found Green Lettuce!",
	})
	append(list, Item{
		name = "Old Bucket", kind = .Old_Bucket, room = .Wet_Room_2,
		rect = {310, 492, 26, 26}, is_needed = false,
		message = "A dripping bucket! Check the shelf!",
	})
	// Misc items in Cold & Hot rooms
	append(list, Item{
		name = "Ice Cube", kind = .Ice_Cube, room = .Cold_Room_1,
		rect = {520, 490, 28, 28}, is_needed = false,
		message = "Too cold for lettuce! Try a WET room!",
	})
	append(list, Item{
		name = "Lava Rock", kind = .Lava_Rock, room = .Hot_Room_2,
		rect = {580, 490, 32, 28}, is_needed = false,
		message = "Lava Rock! Lettuce needs a WET room!",
	})

	return Level_Info{
		title = "Under The Mountain - Level 4",
		story_lines = {
			"Mountain Tacos needs GREEN LETTUCE (Find 3)!",
			"All doors are locked! QUESTION: What color is the lettuce?",
			"Spell the answer IN ORDER, then search the WET rooms.",
			"Jump over wrong/later letters—a mistake resets the level!",
		},
		hud_hint     = "Spell the answer IN ORDER to unlock doors!",
		needed_name  = "LETTUCE",
		needed_count = 3,
		has_doors    = true,
		word_lock = Word_Lock{
			active        = true,
			require_order = true, // Spelling: MUST collect letters strictly in sequence!
			prompt        = "What color is the lettuce?",
			word          = {"G", "R", "E", "E", "N", "", "", ""},
			revealed      = {false, false, false, false, false, false, false, false},
			word_len      = 5,
		},
	}
}

is_word_lock_solved :: proc(lock: Word_Lock) -> bool {
	if !lock.active { return true }
	for i in 0 ..< lock.word_len {
		if !lock.revealed[i] { return false }
	}
	return true
}

// Locks ALL dungeon doors while the word puzzle is active & unsolved
is_door_locked :: proc(lock: Word_Lock) -> bool {
	return lock.active && !is_word_lock_solved(lock)
}

draw_word_lock_banner :: proc(lock: Word_Lock) {
	solved := is_word_lock_solved(lock)
	bg := k2.Color{28, 65, 42, 235} if solved else k2.Color{38, 34, 58, 235}
	k2.draw_rect({175, 58, 535, 44}, bg)
	k2.draw_text(lock.prompt, {190, 69}, 20, k2.WHITE)

	// Find the index of the next blank (used to highlight sequence in require_order mode)
	next_blank_idx := -1
	for i in 0 ..< lock.word_len {
		if !lock.revealed[i] {
			next_blank_idx = i
			break
		}
	}

	start_x: f32 = 475
	for i in 0 ..< lock.word_len {
		x := start_x + f32(i) * 26
		if lock.revealed[i] {
			k2.draw_text(lock.word[i], {x, 67}, 24, k2.GREEN)
		} else if lock.require_order && i == next_blank_idx {
			// Highlight the exact NEXT letter slot to spell!
			k2.draw_text("_", {x, 67}, 24, k2.YELLOW)
			k2.draw_rect({x - 1, 95, 18, 3}, k2.YELLOW)
		} else {
			col := k2.Color{150, 150, 175, 255} if lock.require_order else k2.YELLOW
			k2.draw_text("_", {x, 67}, 24, col)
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
	k2.draw_circle({r.x + r.w - 12, r.y + r.h/2 + 4}, 4, k2.YELLOW)
	k2.draw_rect({r.x + 4, r.y + 6, r.w - 8, 22}, {235, 225, 200, 255})
	k2.draw_text(label, {r.x + 12, r.y + 9}, 16, k2.BLACK)

	// Draw a little red/gold padlock if this door is locked!
	if locked {
		k2.draw_rect({r.x + 25, r.y + 42, 22, 18}, {235, 70, 70, 255})
		k2.draw_rect({r.x + 29, r.y + 34, 14, 10}, k2.YELLOW)
		k2.draw_rect({r.x + 33, r.y + 38, 6,  6},  inside_col)
	}
}

draw_item :: proc(item: Item) {
	r := item.rect
	switch item.kind {
	case .Blue_Corn:
		k2.draw_rect(r, {60, 140, 255, 255})
		k2.draw_rect({r.x + 5,  r.y + 6,  5, 5}, {175, 225, 255, 255})
		k2.draw_rect({r.x + 15, r.y + 15, 5, 5}, {175, 225, 255, 255})
	case .Orange_Cheese:
		k2.draw_rect(r, {255, 165, 30, 255})
		k2.draw_circle({r.x + 9,  r.y + 10}, 3, {210, 120, 10, 255})
		k2.draw_circle({r.x + 19, r.y + 18}, 4, {210, 120, 10, 255})
	case .Green_Lettuce:
		k2.draw_circle({r.x + 15, r.y + 15}, 14, {60, 210, 90, 255})
		k2.draw_circle({r.x + 10, r.y + 12}, 8,  {110, 240, 130, 255})
	case .Ice_Cube:
		k2.draw_rect(r, {175, 235, 255, 255})
		k2.draw_rect({r.x + 4, r.y + 4, 8, 8}, k2.WHITE)
	case .Frozen_Fish:
		k2.draw_rect(r, {140, 200, 235, 255})
		k2.draw_circle({r.x + 8, r.y + 8}, 3, k2.BLACK)
	case .Red_Pepper:
		k2.draw_rect(r, {235, 55, 55, 255})
		k2.draw_rect({r.x + 9, r.y - 5, 6, 6}, {60, 190, 70, 255})
	case .Hot_Sauce:
		k2.draw_rect(r, {220, 40, 30, 255})
		k2.draw_rect({r.x + 6, r.y - 8, 10, 8}, k2.YELLOW)
	case .Lava_Rock:
		k2.draw_circle({r.x + 16, r.y + 14}, 14, {90, 40, 35, 255})
		k2.draw_circle({r.x + 16, r.y + 14}, 7,  {255, 130, 30, 255})
	case .Old_Bucket:
		k2.draw_rect(r, {140, 145, 155, 255})
		k2.draw_rect({r.x - 2, r.y, r.w + 4, 5}, {180, 185, 195, 255})
	case .Rubber_Duck:
		k2.draw_rect({r.x, r.y + 8, 22, 14}, k2.YELLOW)
		k2.draw_circle({r.x + 18, r.y + 7}, 7, k2.YELLOW)
		k2.draw_rect({r.x + 23, r.y + 6, 6, 4}, {255, 130, 20, 255}) // Beak
	}
}

rects_overlap :: proc(a, b: k2.Rect) -> bool {
	return a.x < b.x + b.w &&
	       a.x + a.w > b.x &&
	       a.y < b.y + b.h &&
	       a.y + a.h > b.y
}
