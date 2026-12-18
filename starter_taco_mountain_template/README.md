# (Starter) Restaurant Dungeon: Under The Mountain

Build on this starter template to add in the code you need.

**Restaurant Dungeon** is an educational 2D platformer built with **Odin** and **Karl2D** (using Gemini Neon).

In this game, you play as a little chef at **Mountain Tacos**. Lunchtime is coming and the kitchen is out of ingredients.

The design blends story-context and language-use with classic, time-tested "Video Game" / "TV-Game" modes. The "climb-up" game modes of Donkey Kong are inverted here.

Climb **down** into the dungeon under the mountain, dodge rolling barrels, read clues, solve word puzzles to unlock doors, collect what the restaurant needs, and climb back **up** to deliver it.

As the levels get deeper, the puzzles involve more reading, spelling, planning, and understanding.

---

## How to Run the Game

1. Make sure you have [Odin](https://odin-lang.org/) installed.
2. Download or git-clone the `karl2d` folder/package into the parent/root directory of your project from: https://github.com/karl-zylinski/karl2d

#### Run the game from your terminal:
```bash
odin run .
```
or

#### Build the executable binary, and run the binary:
```bash
odin build .
```

### Controls
* **Left / Right Arrows:** Walk
* **Up / Down Arrows:** Climb ladders
* **Up Arrow (at a door):** Enter or exit a room (Level 2+)
* **Spacebar:** Jump (and start/continue on story screens)

---

# Part A: Code-Along Guide (Build Your Game Step by Step)

Break the game-making project down into smaller bite-sized steps. Each step below matches the `// STEP 1` through `// STEP 6` scaffold notes inside your starter `main.odin` file, with something concrete you can run and check after every step. Beyond these steps, you can—and should—add more features of your own design.

After each step, run `odin run .` to see your creation come alive and evolve.

---

### Step 0: Run the Starter Template (Meet the Little Chef)
**Already built for you in `main.odin`:**
* Opens an `840 x 640` window with a dark mountain background and top floor.
* Draws the little chef (with chef hat and eyes).
* Moves left/right with the Arrow keys and jumps with `Space` using `apply_platform_physics`.
* Includes the `rects_overlap` collision helper, ready for ladders, barrels, items, and doors.

**Check-Point:** Run `odin run .`. Can your chef run around on the top platform and jump?
*Experiment: Try tweaking `PLAYER_COLOR`, `JUMP_POWER`, and `GRAVITY` in `STUDENT ZONE 1`.*

---

### Step 1: Build Mountain Tacos, Underground Floors & Ladders
**Goal:** Draw the restaurant at the top and add 3 underground floors with ladders so you can climb **down** and back **up**.

1. Add `TACO_SHOP_COL`, `LADDER_COLOR`, and `CLIMB_SPEED :: f32(170.0)` in `STUDENT ZONE 1`.
2. Add 3 more rectangles to `dungeon_platforms` at `y = 300`, `y = 440`, and `y = 580`.
3. Add `ladders := [?]k2.Rect{ ... }` connecting each floor to the one below it, and add `restaurant_door := k2.Rect{35, 85, 75, 75}`.
4. Add `on_ladder := false` to your player setup.
5. **The Climb-Down Trick:** When checking if the player overlaps a ladder, extend the ladder's check box **6 pixels upward** (`{lad.x, lad.y - 6, lad.w, lad.h + 6}`). Because your chef's feet rest on top of the floor just above the ladder, extending the check upward lets you press **Down** to climb right through the floor.
6. When `on_ladder` is `true`, turn off gravity and let **Up/Down** move `player.y`. Step cleanly off when reaching the top or bottom of the ladder.
7. In the Draw section, paint the Mountain Tacos shop and draw the ladder rails and rungs.

**Check-Point:** Run the game. Can you see Mountain Tacos at the top, climb all the way down to Floor 3, and climb all the way back up?
*Stretch Goal: Try changing `TACO_SHOP_COL` to your favorite color.*

---

### Step 2: Add the Rolling Barrels (with Level Reset)
**Goal:** Add moving hazards patrolling each underground floor.

1. Create a `Barrel` struct with `x, y, vx, radius, color`.
2. Put 3 barrels in an array—one patrolling Floor 1, one on Floor 2, and one on Floor 3.
3. Every frame, move each barrel (`b.x += b.vx * dt`). If it hits the left edge (`0`) or right edge (`SCREEN_W`), flip its direction (`b.vx = -b.vx`).
4. Check `rects_overlap` between the chef and each barrel. If they touch, reset the chef back to `START_X, START_Y` (and once you add items and letters in later steps, call `restart_level` so a barrel hit cleanly resets the entire level!).
5. Draw each barrel using `k2.draw_circle`.

**Check-Point:** Run the game. Practice climbing down the ladders and jumping over the rolling barrels.

---

### Step 3: Place the 3 Blue Corn & Deliver Them Home
**Goal:** Make Level 1 a complete, winnable gameplay loop.

1. Uncomment `import "core:fmt"` at the top of `main.odin`.
2. Add `Item_Kind` (`Blue_Corn`, etc.) and `Item` (`name`, `kind`, `room`, `rect`, `is_needed`, `collected`, `message`).
3. Create `items := make([dynamic]Item)` (with `defer delete(items)`), `found_count := 0`, and a fixed buffer for status messages: `status_buf: [128]u8`, `status_msg := ""`, `status_timer: f32 = 0`. *(Using `fmt.bprintf(status_buf[:], ...)` keeps status messages safe across multiple frames even when `free_all(context.temp_allocator)` runs!)*
4. Write `draw_item(item)` to draw Blue Corn using rectangles, and write `load_level` + `restart_level` to place 3 Blue Corn—one on each underground floor.
5. When the chef touches an uncollected Blue Corn, set `collected = true` and increment `found_count`.
6. Update the Top HUD Bar to display `LVL 1 | BLUE CORN: X/3` and your `status_msg`.
7. Check `restaurant_door`:
   * If `found_count >= needed_count`, the delivery is complete!
   * Otherwise, display `"Keep searching! Need X more BLUE CORN!"`.

**Check-Point:** Play Level 1 from start to finish. Try returning to Mountain Tacos with only 1 corn to see the "Keep searching!" prompt, and test getting bonked by a barrel to verify the level resets cleanly.

---

### Step 4: Add the Story Briefing & Congratulations Screens
**Goal:** Give your game a beginning, middle, and end using a **State Machine**.

1. Add `Game_State :: enum { Briefing, Playing, Level_Complete }` and `state := Game_State.Briefing`.
2. Wrap your Update and Draw sections inside `switch state`:
   * `.Briefing`: Display the "Under The Mountain" story and mission clues. Pressing `Space` switches `state = .Playing`.
   * `.Playing`: Run the dungeon gameplay. Delivering all ingredients switches `state = .Level_Complete`.
   * `.Level_Complete`: Show `"CONGRATULATIONS!"` and how many ingredients you brought back. Pressing `Space` advances to the next level and returns to `.Briefing`.

**Check-Point:** Level 1 is now a polished, complete game from briefing screen to victory screen.

---

### Step 5: Level 2 — Add HOT & COLD Doors + Interior Rooms
**Goal:** Hide the Blue Corn behind labeled doors so the player reads temperature clues and explores rooms.

1. Add `Room_Id` (`Main_Dungeon`, `Cold_Room_1`, `Cold_Room_2`, `Hot_Room_1`, `Hot_Room_2`) and `Door` (`rect`, `label`, `target`, `min_level`).
2. Add `has_doors: bool` to `Level_Info` so Level 1 stays super simple (no doors, no temperature) while Level 2 activates the doors.
3. Write `draw_door` so all doors share the same neutral wooden frame with a clear label (`HOT` or `COLD`)—making the player read the word rather than just following a door color.
4. When the chef stands at a door and taps **Up** (`k2.key_went_down(.Up)`):
   * Save `return_x` and `return_y` (that door's position).
   * Switch `current_room = d.target` and place the chef inside next to `room_exit_door`.
5. Inside side rooms:
   * Clear the screen with `COLD_ROOM_BG` (icy blue) or `HOT_ROOM_BG` (fiery red) and draw decorative snowflakes or embers.
   * Use `room_platforms` (floor + jumpable shelf).
   * Split the 3 Blue Corn across `Cold_Room_1` and `Cold_Room_2`, and add funny misc items (*Ice Cube*, *Frozen Fish*, *Red Pepper*, *Hot Sauce*, *Lava Rock*, *Old Bucket*).
   * Pressing **Up** at the `EXIT` door returns the chef to `(return_x, return_y)` in `Main_Dungeon`.

**Check-Point:** Set `START_LEVEL :: 2` in `STUDENT ZONE 1` to test Level 2 right away, then set it back to `1` and play both levels in order.

---

### Step 6: Levels 3 & 4 — Word-Locked Doors (Hangman & In-Sequence Spelling!)
**Goal:** Prevent "button mashing" by locking **all** dungeon doors until the player solves a literacy puzzle—and restarting the level on any spelling mistake!

1. Add `Wet_Room_1` and `Wet_Room_2` to `Room_Id`, plus `.Orange_Cheese`, `.Green_Lettuce`, and `.Rubber_Duck` to `Item_Kind` and `draw_item`.
2. Add two `WET` doors to `dungeon_doors` with `min_level = 4`.
3. Add `Letter_Pickup` and `Word_Lock` (including `require_order: bool`).
4. Add helpers `is_word_lock_solved`, `is_door_locked`, and `draw_word_lock_banner`, and add a padlock graphic to `draw_door`.
   * **Important design rule:** While `word_lock.active` is `true` and unsolved, **ALL dungeon doors are locked** and show the padlock icon. That way the padlock never acts as a cheat telling you which room holds the food!
5. Build **Level 3 (Hangman Completion — Orange Cheese):**
   * Prompt: `"Cheese color:"` with **`O _ A N _ E`** (`require_order = false`).
   * Place needed letters (`R`, `G`) and decoy letters (`B`, `T`) on the dungeon floors.
   * Any missing letter in the word works in either order, **but touching a wrong letter resets the level!**
   * Once solved, all doors open—search the two `COLD` rooms for **3 Orange Cheese** (2 in `Cold_Room_1`, 1 in `Cold_Room_2`).
6. Build **Level 4 (Answer the Question in Sequence — Green Lettuce):**
   * Prompt: `"What color is the lettuce?"` with **`_ _ _ _ _`** (`require_order = true`).
   * Highlight the exact next blank to spell in yellow on the banner.
   * Place **`G, R, E, E, N`** and decoy letters (`B`, `P`, `A`) on the dungeon floors—placing `R` before `G` on Floor 1 so the player must jump over `R` and `B` to grab `G` first!
   * Touching a wrong letter **or** touching a real letter out of order **resets the level!**
   * Once solved, all doors open—search the two `WET` rooms for **3 Green Lettuce** (2 in `Wet_Room_1`, 1 in `Wet_Room_2`, plus a Rubber Duck and Old Bucket).

**Check-Point:** Test Level 3 and Level 4! Verify that:
* Touching a decoy in Level 3 resets the level.
* Touching `R` before `G` in Level 4 resets the level.
* Solving the word unlocks all doors at once, and you still have to read `COLD`, `HOT`, and `WET` to find all 3 ingredients.

---

# Part B: Extra Goal Challenges (Student Quests)

Once all 4 levels work, pick any quest below to make the game uniquely yours!

---

## Tier 1: Easy Warm-Up Quests (Art, Humor & Tweaks)

* **Quest 1: Customize Your Chef**
  Change the chef's colors, give them an apron or bandana, or add a `facing_right: bool` variable so their eyes shift left when walking left and right when walking right.
* **Quest 2: Silly Physics Modes**
  In `STUDENT ZONE 1`, experiment with "Moon Gravity" (`GRAVITY :: 400.0`) or "Turbo Chef" (`MOVE_SPEED :: 360.0`).
* **Quest 3: Invent More Silly Misc Items**
  Add new entries to `Item_Kind`, `draw_item`, and `load_level`—for example:
  * A **Melting Snowman** in a Cold Room (*"Hi! Don't mind me, just chilling!"*)
  * A **Giant Chili Pepper** or **Burnt Toast** in a Hot Room
  * A **Soggy Boot** or **Frog** in a Wet Room
* **Quest 4: Animate the Room Weather**
  Right now the snowflakes, hot embers, and rain droplets sit still. Store their `(x, y)` positions in an array and animate them each frame (snowflakes drifting down, embers floating up, rain falling fast and wrapping around the screen!).

---

## Tier 2: Medium Quests (Signs, Polish & Variety)

* **Quest 5: Add Wooden Signs with Arrows**
  Create a `Sign` struct (`x, y: f32`, `text: string`) and draw wooden signposts near the ladders pointing toward rooms—for example `"<-- COLD"`, `"HOT -->"`, or `"WET v"`.
* **Quest 6: Make Every Side Room Unique**
  Right now every Cold, Hot, and Wet room shares the same `room_platforms`. Give different rooms their own layouts: two shelves to climb, a mini ladder, a puddle to jump over, or a slow rolling snowball inside `Cold_Room_2`!
* **Quest 7: Multi-Ingredient Lunch Orders**
  Update `Level_Info` so a single level can ask for **two** different ingredients at once—like **2 Orange Cheese (COLD)** AND **2 Green Lettuce (WET)**—and show both counters in the Top HUD Bar!
* **Quest 8: Record Your Own Sound Effects**
  Record your own voice as `.wav` files saying *"Boing!"* (jump), *"Yum!"* (collect item), *"Bonk!"* (hit barrel), *"Click!"* (unlock doors), and *"Woohoo!"* (victory), and play them with Karl2D's audio functions.
* **Quest 9: Practice Mode vs. Challenge Mode (Hearts / Lives)**
  Add a toggle in `STUDENT ZONE 1`: in **Challenge Mode**, one mistake resets the level (default); in **Hearts Mode**, draw 3 Hearts in the corner so you get 3 chances before resetting.

---

## Tier 3: Boss Quests (New Levels & Systems)

* **Quest 10: Build Level 5 — Full Taco Feast (Blue Corn, Brown Beans, White Rice)**
  * Add `.Brown_Beans` and `.White_Rice` to `Item_Kind` and `draw_item`, plus a new **`DRY`** door and `Dry_Room_1` (warm tan cavern for storing dry beans and rice!).
  * Add a multi-word lock or sequential spelling challenge (e.g., `"What color are the beans?"` -> `B R O W N`) before gathering all three taco ingredients across Cold and Dry rooms.
* **Quest 11: Build Level 6 — Reading & Math Quiz Popup Door**
  * Add a new `Game_State` called `.Quiz_Popup`.
  * When you press `UP` on a special gold vault door, open a question card on screen:
    * Reading: *"Which room keeps lettuce fresh? [1] Hot  [2] Wet  [3] Dry"*
    * Math: *"Mountain Tacos needs 2 corn and 3 beans. How many items is that? [1] 4  [2] 5  [3] 6"*
  * Pressing the right number key unlocks the vault; pressing the wrong key resets the level!
* **Quest 12: Lunch Rush Timer & Star Rating**
  * Add a countdown clock (e.g., 90 seconds before the lunch crowd arrives).
  * Award **3 Gold Stars** on the Victory screen for a fast delivery, **2 Stars** for medium speed, or **1 Star** for finishing just in time.
* **Quest 13: Create Your Own Spin-Off Restaurant**
  Once you know how the code works, re-theme the whole world:
  * **Volcano Pizza** (hunt for Red Tomatoes, Yellow Cheese, and Mushrooms)
  * **Space Ice Cream** (low-gravity planets hunting for Cold Scoops and Sweet Sprinkles)
  * **Underwater Sushi** (coral reef ladders dodging jellyfish!)

---

## Quick Odin + Karl2D Cheat Sheet

| What You Want to Do | Code Example |
| :--- | :--- |
| Draw a rectangle | `k2.draw_rect({x, y, width, height}, color)` |
| Draw a circle | `k2.draw_circle({center_x, center_y}, radius, color)` |
| Draw text | `k2.draw_text("Hello!", {x, y}, font_size, color)` |
| Make a custom RGB color | `k2.Color{red, green, blue, 255}` *(each number is 0 to 255)* |
| Check if a key is held down | `if k2.key_is_held(.Right) { ... }` |
| Check if a key was just tapped | `if k2.key_went_down(.Space) { ... }` |
| Format text for one frame (HUD) | `hud := fmt.tprintf("Corn: %d", found_count)` |
| Format text saved across frames | `msg = fmt.bprintf(status_buf[:], "Found %s!", name)` |
```
