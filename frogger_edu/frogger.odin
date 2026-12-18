package main

import "core:fmt"
import k2 "karl2d" // Adjust import path if karl2d is in a subfolder

// A moving block in a lane
Block :: struct {
	rect:  k2.Rect,
	color: k2.Color,
	is_safe: bool,
}

main :: proc() {
	SCREEN_W :: 800
	SCREEN_H :: 600
	GRID_SIZE :: 50

	k2.init(SCREEN_W, SCREEN_H, "Color Hopper MVP")
	defer k2.shutdown()

	// 1. Setup the Frog (Player)
	frog := k2.Rect{
		x = SCREEN_W / 2 - GRID_SIZE / 2,
		y = SCREEN_H - GRID_SIZE,
		w = GRID_SIZE - 6, // Slightly smaller than grid for nice spacing
		h = GRID_SIZE - 6,
	}

	// 2. Setup 1 Lane of moving blocks (halfway up the screen)
	LANE_Y :: 300
	LANE_SPEED :: 150.0

	blocks := [4]Block{
		{rect = {0,   LANE_Y, 120, GRID_SIZE}, color = k2.BLUE, is_safe = true},
		{rect = {200, LANE_Y, 120, GRID_SIZE}, color = k2.RED,  is_safe = false},
		{rect = {400, LANE_Y, 120, GRID_SIZE}, color = k2.BLUE, is_safe = true},
		{rect = {600, LANE_Y, 120, GRID_SIZE}, color = k2.RED,  is_safe = false},
	}

	won := false

	for k2.update() {
		dt := k2.get_frame_time()

		// --- INPUT (Hopping on a grid) ---
		if !won {
			if k2.key_went_down(.Up)    { frog.y -= GRID_SIZE }
			if k2.key_went_down(.Down)  { frog.y += GRID_SIZE }
			if k2.key_went_down(.Left)  { frog.x -= GRID_SIZE }
			if k2.key_went_down(.Right) { frog.x += GRID_SIZE }
		} else {
			// Press Space to play again after winning
			if k2.key_went_down(.Space) {
				frog.x = SCREEN_W / 2 - GRID_SIZE / 2
				frog.y = SCREEN_H - GRID_SIZE
				won = false
			}
		}

		// Keep frog inside the screen
		if frog.x < 0 { frog.x = 0 }
		if frog.x > SCREEN_W - frog.w { frog.x = SCREEN_W - frog.w }
		if frog.y > SCREEN_H - frog.h { frog.y = SCREEN_H - frog.h }

		// --- UPDATE BLOCKS ---
		for &b in blocks {
			b.rect.x += LANE_SPEED * dt
			// Wrap around the screen
			if b.rect.x > SCREEN_W {
				b.rect.x = -b.rect.w
			}
		}

		// --- CHECK RULES ---
		// Are we in the water lane?
		if frog.y >= LANE_Y && frog.y < LANE_Y + GRID_SIZE {
			on_safe_block := false

			for b in blocks {
				if rects_overlap(frog, b.rect) && b.is_safe {
					on_safe_block = true
					// Ride the block!
					frog.x += LANE_SPEED * dt
				}
			}

			// If we missed the blue block (or hit red), reset to bottom!
			if !on_safe_block {
				frog.x = SCREEN_W / 2 - GRID_SIZE / 2
				frog.y = SCREEN_H - GRID_SIZE
			}
		}

		// Did we reach the top?
		if frog.y < GRID_SIZE {
			won = true
		}

		// --- DRAW ---
		k2.clear(k2.BLACK)

		// Draw the "Water" background for the lane
		k2.draw_rect({0, LANE_Y, SCREEN_W, GRID_SIZE}, {20, 40, 100, 255})

		// Draw the moving blocks
		for b in blocks {
			k2.draw_rect(b.rect, b.color)
		}

		// Draw the Frog
		k2.draw_rect(frog, k2.GREEN)

		// Draw the Prompt / Win text
		if won {
			k2.draw_text("YOU WIN! Press SPACE", {220, 20}, 32, k2.YELLOW)
		} else {
			k2.draw_text("HOP ON THE BLUE BLOCKS!", {200, 20}, 28, k2.WHITE)
		}

		k2.present()
	}
}

// Simple AABB collision helper
rects_overlap :: proc(a, b: k2.Rect) -> bool {
	return a.x < b.x + b.w &&
	       a.x + a.w > b.x &&
	       a.y < b.y + b.h &&
	       a.y + a.h > b.y
}
