package main

import "core:fmt"
import k2 "karl2d" // Adjust if your karl2d folder is somewhere else

Letter_Item :: struct {
	text:      string,
	rect:      k2.Rect,
	color:     k2.Color,
	collected: bool,
}

Barrel :: struct {
	x, y:   f32,
	vx, vy: f32,
	radius: f32,
	color:  k2.Color,
}

main :: proc() {
	SCREEN_W :: 800
	SCREEN_H :: 600

	k2.init(SCREEN_W, SCREEN_H, "Word Climber MVP")
	defer k2.shutdown()

	// =========================================================================
	// STUDENT ZONE 1: COLORS & PHYSICS
	// =========================================================================
	BG_COLOR       :: k2.Color{20, 20, 35, 255}
	PLATFORM_COLOR :: k2.Color{200, 60, 80, 255}
	LADDER_COLOR   :: k2.Color{100, 220, 255, 255}
	PLAYER_COLOR   :: k2.Color{80, 230, 120, 255}
	LETTER_BG      :: k2.Color{255, 220, 90, 255}

	GRAVITY     :: f32(1100.0)
	JUMP_POWER  :: f32(-480.0)
	MOVE_SPEED  :: f32(220.0)
	CLIMB_SPEED :: f32(160.0)

	// =========================================================================
	// STUDENT ZONE 2: BUILD YOUR PLAYGROUND (Platforms & Ladders)
	// =========================================================================
	platforms := [?]k2.Rect{
		{0,   560, 800, 40}, // Bottom Floor
		{150, 440, 650, 20}, // Level 1
		{0,   320, 650, 20}, // Level 2
		{150, 200, 650, 20}, // Level 3
	}

	ladders := [?]k2.Rect{
		{650, 440, 44, 120}, // Floor -> Level 1
		{200, 320, 44, 120}, // Level 1 -> Level 2
		{550, 200, 44, 120}, // Level 2 -> Level 3
	}

	// =========================================================================
	// STUDENT ZONE 3: PICK THE WORD & ADD REAL + DECOY LETTERS!
	// =========================================================================
	target_word := [?]string{"D", "O", "G"}

	letters := [?]Letter_Item{
		// Level 1: Real "D" vs Decoy "B"
		{text = "D", rect = {340, 395, 36, 36}, color = LETTER_BG},
		{text = "B", rect = {520, 395, 36, 36}, color = LETTER_BG},

		// Level 2: Real "O" (left of ladder) vs Decoy "P" (right of ladder)
		{text = "O", rect = {80,  275, 36, 36}, color = LETTER_BG},
		{text = "P", rect = {390, 275, 36, 36}, color = LETTER_BG},

		// Level 3: Real "G" (left of ladder) vs Decoy "T" (right of ladder)
		{text = "G", rect = {320, 155, 36, 36}, color = LETTER_BG},
		{text = "T", rect = {660, 155, 36, 36}, color = LETTER_BG},
	}
	next_letter_idx := 0

	// Feedback message when touching a wrong letter
	oops_timer: f32 = 0
	oops_wrong_letter := ""

	// =========================================================================
	// STUDENT ZONE 4: ADD MORE ROLLING BARRELS!
	// =========================================================================
	barrels := [?]Barrel{
		{x = 750, y = 175, vx = -160, vy = 0, radius = 16, color = {255, 130, 0, 255}},
		{x = 120, y = 295, vx =  160, vy = 0, radius = 16, color = {255, 70, 180, 255}},
	}

	// Player setup
	START_X :: f32(60)
	START_Y :: f32(510)
	player := k2.Rect{START_X, START_Y, 32, 42}
	vel_y: f32 = 0
	on_ground := false
	on_ladder := false
	won := false

	for k2.update() {
		dt := k2.get_frame_time()
		if dt > 0.05 { dt = 0.05 }

		if oops_timer > 0 {
			oops_timer -= dt
		}

		// --- RESTART IF WON ---
		if won {
			if k2.key_went_down(.Space) {
				player.x, player.y = START_X, START_Y
				vel_y = 0
				next_letter_idx = 0
				oops_timer = 0
				for &l in letters { l.collected = false }
				won = false
			}
		} else {
			// --- PLAYER MOVEMENT ---
			if k2.key_is_held(.Left)  { player.x -= MOVE_SPEED * dt }
			if k2.key_is_held(.Right) { player.x += MOVE_SPEED * dt }

			if player.x < 0 { player.x = 0 }
			if player.x > SCREEN_W - player.w { player.x = SCREEN_W - player.w }

			// Check if touching a ladder
			touching_ladder := false
			for lad in ladders {
				if rects_overlap(player, lad) {
					touching_ladder = true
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
			} else {
				if on_ground && k2.key_went_down(.Space) {
					vel_y = JUMP_POWER
					on_ground = false
				}

				prev_bottom := player.y + player.h
				vel_y += GRAVITY * dt
				player.y += vel_y * dt
				new_bottom := player.y + player.h

				on_ground = false
				if vel_y >= 0 {
					for plat in platforms {
						horiz_overlap := player.x + player.w > plat.x && player.x < plat.x + plat.w
						if horiz_overlap && prev_bottom <= plat.y + 8 && new_bottom >= plat.y {
							player.y = plat.y - player.h
							vel_y = 0
							on_ground = true
						}
					}
				}
			}

			// --- CHECK LETTER COLLECTION (REAL vs DECOY) ---
			if next_letter_idx < len(target_word) {
				needed_letter := target_word[next_letter_idx]

				for &l in letters {
					if !l.collected && rects_overlap(player, l.rect) {
						if l.text == needed_letter {
							// Correct letter!
							l.collected = true
							next_letter_idx += 1
							oops_timer = 0
							if next_letter_idx == len(target_word) {
								won = true
							}
							break
						} else {
							// Wrong letter (decoy or out of order)!
							if oops_timer <= 0 {
								if !on_ladder {
									vel_y = -260 // Silly little bounce!
								}
							}
							oops_wrong_letter = l.text
							oops_timer = 1.2
						}
					}
				}
			}

			// --- UPDATE ROLLING BARRELS ---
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

				prev_b_bottom := b.y + b.radius
				b.vy += GRAVITY * dt
				b.y += b.vy * dt
				new_b_bottom := b.y + b.radius

				for plat in platforms {
					if b.x > plat.x && b.x < plat.x + plat.w {
						if prev_b_bottom <= plat.y + 8 && new_b_bottom >= plat.y {
							b.y = plat.y - b.radius
							b.vy = 0
						}
					}
				}

				if b.y > 500 && b.x <= b.radius + 5 {
					b.x = 750
					b.y = 175
					b.vx = -160
					b.vy = 0
				}

				barrel_box := k2.Rect{b.x - b.radius, b.y - b.radius, b.radius * 2, b.radius * 2}
				if rects_overlap(player, barrel_box) {
					player.x, player.y = START_X, START_Y
					vel_y = 0
				}
			}
		}

		// --- DRAW EVERYTHING ---
		k2.clear(BG_COLOR)

		// Draw Platforms
		for plat in platforms {
			k2.draw_rect(plat, PLATFORM_COLOR)
		}

		// Draw Ladders
		for lad in ladders {
			k2.draw_rect({lad.x, lad.y, 6, lad.h}, LADDER_COLOR)
			k2.draw_rect({lad.x + lad.w - 6, lad.y, 6, lad.h}, LADDER_COLOR)
			for rung_y := lad.y + 12; rung_y < lad.y + lad.h; rung_y += 20 {
				k2.draw_rect({lad.x, rung_y, lad.w, 5}, LADDER_COLOR)
			}
		}

		// Draw Letters (Real + Decoys all look the same so you have to read them!)
		for l in letters {
			if !l.collected {
				k2.draw_rect(l.rect, l.color)
				k2.draw_text(l.text, {l.rect.x + 8, l.rect.y + 4}, 28, k2.BLACK)
			}
		}

		// Draw Barrels
		for b in barrels {
			k2.draw_circle({b.x, b.y}, b.radius, b.color)
			k2.draw_circle({b.x, b.y}, 5, k2.WHITE)
		}

		// Draw Player
		k2.draw_rect(player, PLAYER_COLOR)
		k2.draw_rect({player.x + 6,  player.y + 8, 6, 6}, k2.WHITE)
		k2.draw_rect({player.x + 20, player.y + 8, 6, 6}, k2.WHITE)

		// Draw the Target Word at the top
		k2.draw_text("SPELL:", {240, 20}, 32, k2.WHITE)
		for ch, i in target_word {
			x := 380 + f32(i) * 48
			if i < next_letter_idx {
				// Already collected!
				k2.draw_text(ch, {x, 20}, 36, k2.GREEN)
			} else if i == next_letter_idx {
				// Current letter to find (highlighted + underlined)
				k2.draw_text(ch, {x, 20}, 36, k2.YELLOW)
				k2.draw_rect({x - 2, 60, 28, 4}, k2.YELLOW)
			} else {
				// Upcoming letter
				k2.draw_text(ch, {x, 20}, 36, {100, 100, 120, 255})
			}
		}

		// Draw "Oops!" feedback if they touched a wrong letter
		if oops_timer > 0 && next_letter_idx < len(target_word) {
			msg := fmt.tprintf("Not %s! Find %s!", oops_wrong_letter, target_word[next_letter_idx])
			k2.draw_text(msg, {270, 78}, 26, {255, 120, 120, 255})
		}

		if won {
			k2.draw_rect({160, 240, 480, 100}, {0, 0, 0, 220})
			k2.draw_text("YOU SPELLED IT! Press SPACE", {195, 275}, 28, k2.YELLOW)
		}

		k2.present()
		free_all(context.temp_allocator)
	}
}

rects_overlap :: proc(a, b: k2.Rect) -> bool {
	return a.x < b.x + b.w &&
	       a.x + a.w > b.x &&
	       a.y < b.y + b.h &&
	       a.y + a.h > b.y
}
