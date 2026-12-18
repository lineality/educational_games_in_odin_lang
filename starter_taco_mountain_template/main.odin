package main

// STEP 3: Uncomment the line below when you add text with numbers (like "BLUE CORN: 1/3"):
// import "core:fmt"

import k2 "karl2d" // Adjust if your karl2d folder is somewhere else

// =============================================================================
// DATA STRUCTURES (STRUCTS & ENUMS)
// Add new game "blueprints" here as you build each step!
// =============================================================================

// STEP 2: Add Barrel :: struct { x, y, vx, radius, color }

// STEP 3: Add Item_Kind :: enum { Blue_Corn, ... }
//         Add Item :: struct { name, kind, room, rect, is_needed, collected, message }

// STEP 4: Add Game_State :: enum { Briefing, Playing, Level_Complete }

// STEP 5 (Level 2): Add Room_Id :: enum { Main_Dungeon, Cold_Room_1, Cold_Room_2, Hot_Room_1, Hot_Room_2, Wet_Room_1, Wet_Room_2 }
//                   Add Door :: struct { rect, label, target, min_level }

// STEP 6 (Levels 3 & 4): Add Letter_Pickup :: struct { char_str, rect, collected }
//                        Add Word_Lock :: struct { active, require_order, prompt, word, revealed, word_len }
//                        Add Level_Info :: struct { title, story_lines, hud_hint, needed_name, needed_count, has_doors, word_lock }

main :: proc() {
	SCREEN_W :: 840
	SCREEN_H :: 640

	k2.init(SCREEN_W, SCREEN_H, "Restaurant Dungeon - Starter")
	defer k2.shutdown()

	// =========================================================================
	// STUDENT ZONE 1: QUICK SETTINGS, COLORS & PHYSICS
	// Try changing these numbers right now and run the game!
	// =========================================================================
	// STEP 5+: Add START_LEVEL :: 1 and MAX_LEVEL :: 4 here

	DUNGEON_BG   :: k2.Color{28, 26, 36, 255}
	FLOOR_COLOR  :: k2.Color{110, 95, 85, 255}
	PLAYER_COLOR :: k2.Color{245, 245, 245, 255}

	// STEP 1: Add TACO_SHOP_COL and LADDER_COLOR here
	// STEP 5: Add COLD_ROOM_BG, HOT_ROOM_BG, WET_ROOM_BG, DOOR_FRAME, DOOR_INSIDE here

	GRAVITY    :: f32(1100.0)
	JUMP_POWER :: f32(-460.0) // More negative = higher jump!
	MOVE_SPEED :: f32(220.0)
	// STEP 1: Add CLIMB_SPEED :: f32(170.0) here

	// =========================================================================
	// STUDENT ZONE 2: BUILD YOUR DUNGEON (Platforms, Ladders, Barrels & Doors)
	// =========================================================================
	dungeon_platforms := [?]k2.Rect{
		{0, 160, SCREEN_W, 20}, // Top Floor: Mountain Tacos
		// STEP 1: Add 3 underground floors here (at y = 300, y = 440, y = 580)!
	}

	// STEP 1: Add `ladders := [?]k2.Rect{ ... }` connecting each floor!
	// STEP 1: Add `restaurant_door := k2.Rect{35, 85, 75, 75}` for Mountain Tacos!

	// STEP 2: Add `barrels := [?]Barrel{ ... }` (one patrolling each underground floor)!

	// STEP 5 (Level 2+): Add `dungeon_doors`, `room_platforms`, and `room_exit_door` here!

	// =========================================================================
	// GAME STATE & PLAYER SETUP
	// =========================================================================
	START_X :: f32(145)
	START_Y :: f32(120)
	player := k2.Rect{START_X, START_Y, 30, 40}
	vel_y: f32 = 0
	on_ground := false

	// STEP 1: Add `on_ladder := false`
	// STEP 3: Add `items := make([dynamic]Item)` + `defer delete(items)` + `found_count := 0`
	//         Add `status_buf: [128]u8`, `status_msg := ""`, `status_timer: f32 = 0`
	// STEP 4: Add `state := Game_State.Briefing`
	// STEP 5: Add `current_room := Room_Id.Main_Dungeon`, `return_x, return_y: f32 = START_X, START_Y`
	// STEP 6: Add `letters := make([dynamic]Letter_Pickup)` + `defer delete(letters)`
	//         Add `current_level := START_LEVEL` and `level_info := load_level(...)`

	// =========================================================================
	// MAIN GAME LOOP (Runs ~60 times every second!)
	// =========================================================================
	for k2.update() {
		dt := k2.get_frame_time()
		if dt > 0.05 { dt = 0.05 } // Keeps physics smooth if you drag the window

		// STEP 3: Count down `status_timer` here (`if status_timer > 0 { status_timer -= dt }`)

		// =====================================================================
		// UPDATE (Handle keys, movement, ladders, barrels, doors & rules)
		// STEP 4: Later, wrap this whole UPDATE section inside `switch state`
		//         for `.Briefing`, `.Level_Complete`, and `.Playing`!
		// =====================================================================

		// --- HORIZONTAL MOVEMENT ---
		if k2.key_is_held(.Left)  { player.x -= MOVE_SPEED * dt }
		if k2.key_is_held(.Right) { player.x += MOVE_SPEED * dt }

		// Keep chef inside the left & right edges of the screen
		if player.x < 0 { player.x = 0 }
		if player.x > SCREEN_W - player.w { player.x = SCREEN_W - player.w }

		// --- JUMPING, GRAVITY & FLOOR LANDING ---
		// STEP 1: Add ladder check BEFORE this!
		//   Tip: Check `{lad.x, lad.y - 6, lad.w, lad.h + 6}` so you can climb DOWN from a floor!
		//   Only run `apply_platform_physics` when `!on_ladder`.
		apply_platform_physics(&player, &vel_y, &on_ground, dungeon_platforms[:], GRAVITY, JUMP_POWER, dt)

		// STEP 2: Move each barrel (`b.x += b.vx * dt`), bounce off screen edges,
		//         and if `rects_overlap(player, barrel_box)` -> reset the level!

		// STEP 3: Loop through `items`—if the chef touches a needed item (Blue Corn),
		//         collect it (`found_count += 1`)!
		//         Also check `restaurant_door`: all found -> Win! Otherwise -> "Keep searching!"

		// STEP 5 (Level 2+): Split Main Dungeon vs Side Room (`if current_room == .Main_Dungeon`).
		//         Press `UP` (`k2.key_went_down(.Up)`) at a HOT/COLD/WET door to enter,
		//         and press `UP` at `room_exit_door` to return to `(return_x, return_y)`.

		// STEP 6 (Levels 3 & 4): Check `letters` pickups for `word_lock`!
		//         - Level 3 (Hangman): `require_order = false` (any missing letter; wrong letter resets level!)
		//         - Level 4 (Spelling): `require_order = true` (must be in sequence; mistake resets level!)
		//         - Keep ALL doors locked while `is_door_locked(level_info.word_lock)` is true!

		// =====================================================================
		// DRAW (Paint everything onto the screen from back to front)
		// STEP 4: Later, wrap this DRAW section inside `switch state`!
		// =====================================================================

		// 1. Background
		// STEP 5: Pick background color based on `current_room` (Dungeon / Cold / Hot / Wet)
		k2.clear(DUNGEON_BG)

		// 2. Mountain Tacos Restaurant
		// STEP 1: Draw the Mountain Tacos building, doorway, and text sign at the top-left!

		// 3. Dungeon Floors (or Side Room Floors in STEP 5)
		for plat in dungeon_platforms {
			k2.draw_rect(plat, FLOOR_COLOR)
		}

		// 4. Ladders
		// STEP 1: Draw the two side rails and rungs for each ladder in `ladders`!

		// 5. Doors (HOT / COLD / WET)
		// STEP 5: Call `draw_door(...)` for each door + show `"[UP] ENTER"` or `"[LOCKED]"`!

		// 6. Collectible Letters
		// STEP 6: Draw uncollected yellow letter tiles while the word lock is unsolved!

		// 7. Items (Blue Corn, Cheese, Lettuce, & Silly Misc Items)
		// STEP 3: Loop through `items` in `current_room` and call `draw_item(item)`!

		// 8. Rolling Barrels
		// STEP 2: Draw each barrel with `k2.draw_circle`!

		// 9. Player (Little Chef with hat and eyes!)
		k2.draw_rect(player, PLAYER_COLOR)
		k2.draw_rect({player.x + 4,  player.y - 10, 22, 12}, k2.WHITE) // Chef hat
		k2.draw_rect({player.x + 6,  player.y + 8,  5,  5},  k2.BLACK) // Left eye
		k2.draw_rect({player.x + 19, player.y + 8,  5,  5},  k2.BLACK) // Right eye

		// 10. Word Lock Puzzle Banner
		// STEP 6: If `level_info.word_lock.active`, call `draw_word_lock_banner(level_info.word_lock)`!

		// 11. Top HUD Bar
		k2.draw_rect({0, 0, SCREEN_W, 52}, {15, 15, 22, 255})
		k2.draw_text("STARTER TEMPLATE  |  ARROWS: Move  |  SPACE: Jump", {20, 15}, 20, k2.YELLOW)
		// STEP 3: Replace the text above with your live item counter & `status_msg`!

		k2.present()
		free_all(context.temp_allocator)
	}
}

// =============================================================================
// HELPER PROCEDURES (Reusable building blocks!)
// =============================================================================

// Handles jumping, gravity, and landing on top of platforms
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

// Returns true when two rectangles are touching (Ready for Ladders, Barrels, Items & Doors!)
rects_overlap :: proc(a, b: k2.Rect) -> bool {
	return a.x < b.x + b.w &&
	       a.x + a.w > b.x &&
	       a.y < b.y + b.h &&
	       a.y + a.h > b.y
}

// =============================================================================
// STUDENT ZONE 3: FUTURE HELPER PROCEDURES (Add as you reach each step!)
// =============================================================================

// STEP 3: Add `draw_item :: proc(item: Item)`
// STEP 3: Add `load_level :: proc(...) -> Level_Info`
// STEP 3: Add `restart_level :: proc(...) -> Level_Info`

// STEP 5: Add `draw_door :: proc(r: k2.Rect, label: string, frame_col, inside_col: k2.Color, locked := false)`

// STEP 6: Add `is_word_lock_solved :: proc(lock: Word_Lock) -> bool`
// STEP 6: Add `is_door_locked :: proc(lock: Word_Lock) -> bool`
// STEP 6: Add `draw_word_lock_banner :: proc(lock: Word_Lock)`
