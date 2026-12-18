# Restaurant Dungeon: "Under The Mountain" 🌮⛰️

*See Modding-Guides below; thoughtful software-development is a primary aim.*

**Restaurant Dungeon**, an educational 2D platformer built with **Odin** and **Karl2D** (using Gemini Neon).

In this game, you play as a little chef at **Mountain Tacos**. Lunchtime is coming and the kitchen is out of ingredients.

The design is to blend story-context and language-use with classic, time-tested, 'Video Game' 'TV-Game' modes. The 'climb-up' game-modes of Donkey-Kong are inverted here.

Climb **down** into the dungeon under the mountain, dodge rolling barrels, read clues and doors, collect what the restaurant needs, and climb back **up** to deliver it.

As the levels get deeper, the puzzles will involve more language, planning, and understanding.

---

## How to Run the Game

1. Make sure you have [Odin](https://odin-lang.org/) "installed":
2. Download or git-clone the `karl2d` folder/directory/package into the parent/root directory of your project, from: https://github.com/karl-zylinski/karl2d 

#### Run the game from your terminal:
```bash
odin run .
```
or
#### Build the executible binaary, and run the binary:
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

Break down the game-making project into smaller bite-sized steps; below are seven such steps with something concrete you can check and see after each step. And beyond these steps you can, and should, add more features of your own design. After each step, run `odin run .` to see your creation come alive and evolve.

---

### Step 1: Open the Window & Draw Mountain Tacos
**Goal:** Get a window on screen with a dark mountain background, the top floor, and your restaurant.

1. Call `k2.init(840, 640, "Restaurant Dungeon")` and `defer k2.shutdown()`.
2. Create the main game loop: `for k2.update() { ... }`.
3. Inside the loop, clear the screen with `k2.clear(DUNGEON_BG)` and finish with `k2.present()`.
4. Draw the top floor rectangle (`{0, 160, 840, 20}`) and the Mountain Tacos shop using `k2.draw_rect` and `k2.draw_text`.

**Check-Point:** Run the game! Can you see Mountain Tacos sitting on the top floor? 
*Stetch-Goal: Try changing `TACO_SHOP_COL` to your favorite color.*

---

### Step 2: Meet the Little Chef (Movement, Gravity & Jumping)
**Goal:** Put a character on screen who can walk left/right, jump, and land on platforms.

1. Create a `player := k2.Rect{145, 120, 30, 40}` plus `vel_y: f32 = 0` and `on_ground := false`.
2. Get the time since the last frame: `dt := k2.get_frame_time()`. *(Multiplying speeds by `dt` makes the game run at the same speed on every computer!)*
3. Check `k2.key_is_held(.Left)` and `k2.key_is_held(.Right)` to move `player.x`.
4. Build `apply_platform_physics`:
   * If `on_ground` and `k2.key_went_down(.Space)`, set `vel_y = JUMP_POWER` (a negative number pushes you *up*!).
   * Every frame, pull the chef down with `vel_y += GRAVITY * dt` and `player.y += vel_y * dt`.
   * If falling (`vel_y >= 0`) and the chef's feet cross a platform's top edge, snap `player.y = plat.y - player.h`, reset `vel_y = 0`, and set `on_ground = true`.
5. Draw the chef rectangle, a white chef hat on top, and two little black squares for eyes!

✅ **Check-Point:** Run the game! Can your chef run around and jump? 
*Experiment: Try tweaking `JUMP_POWER` and `GRAVITY` in `STUDENT ZONE 1`.*

---

### Step 3: Build the Underground Dungeon & Ladders
**Goal:** Add 3 underground floors and ladders so you can climb **down** and back **up**.

1. Add 3 more rectangles to `dungeon_platforms` at `y = 300`, `y = 440`, and `y = 580`.
2. Add 3 rectangles to `ladders` connecting each floor to the one below it.
3. Write a collision helper `rects_overlap(a, b)` to check when two rectangles touch.
4. **The Clever Climb-Down Trick:** When checking if the player is touching a ladder, extend the ladder's hitbox **6 pixels upward** (`{lad.x, lad.y - 6, lad.w, lad.h + 6}`). Why? Because when you stand on top of a floor, your feet are *just above* the ladder—extending it upward lets you press **Down** to climb right through the floor!
5. When `on_ladder` is `true`, turn off gravity and let **Up/Down** move `player.y` smoothly. When your feet reach the top or bottom of the ladder, step off cleanly (`on_ladder = false`).

✅ **Check-Point:** Run the game! Can you climb all the way down to Floor 3 and climb all the way back up to Mountain Tacos?

---

### Step 4: Add the Rolling Barrels
**Goal:** Add moving hazards patrolling each underground floor.

1. Create a `Barrel` struct with `x, y, vx, radius, color`.
2. Put 3 barrels in an array—one on Floor 1, one on Floor 2, and one on Floor 3.
3. Every frame, move each barrel (`b.x += b.vx * dt`). If it hits the left edge (`0`) or right edge (`SCREEN_W`), flip its direction (`b.vx = -b.vx`).
4. Check `rects_overlap` between the player and the barrel. If they touch, send the chef back up to `START_X, START_Y` and show a `"Bonked by a barrel!"` message!

✅ **Check-Point:** Run the game! Practice jumping over the rolling barrels as you climb down.

---

### Step 5: Place the 3 Blue Corn & Deliver Them Home
**Goal:** Make Level 1 a complete, winnable game!

1. Create an `Item` struct (`name`, `kind`, `room`, `rect`, `is_needed`, `collected`, `message`).
2. Write `draw_item(item)` to draw Blue Corn using rectangles (a blue ear of corn with light-blue kernels!).
3. In `load_level(1, &items)`, place 3 Blue Corn—one on each underground floor.
4. When the chef touches an uncollected Blue Corn, mark `collected = true` and add `1` to `corn_found`.
5. Draw a Top HUD Bar showing `BLUE CORN: X / 3` using `fmt.tprintf` *(remember `free_all(context.temp_allocator)` at the end of the loop!)*.
6. Check if the chef walks back into `restaurant_door`:
   * If `corn_found >= 3`, you win!
   * Otherwise, display `"Keep searching! Need X more Blue Corn!"`.

✅ **Check-Point:** Play Level 1 from start to finish! Try returning to Mountain Tacos with only 1 corn to see the *"Keep searching!"* message.

---

### Step 6: Add the Story Briefing & Congratulations Screens
**Goal:** Give your game a beginning, middle, and end using a **State Machine**.

1. Create an `enum`:
   ```odin
   Game_State :: enum {
       Briefing,
       Playing,
       Level_Complete,
   }
   ```
2. Use a `switch state` block for both **Update** and **Draw**:
   * `.Briefing`: Show the "Under The Mountain" story text. Pressing `Space` switches `state = .Playing`.
   * `.Playing`: Run the dungeon gameplay!
   * `.Level_Complete`: Show `"CONGRATULATIONS!"`. Pressing `Space` loads the next level and goes back to `.Briefing`.

✅ **Check-Point:** Level 1 is now a polished, complete mini-game!

---

### Step 7: Level 2 — Add HOT & COLD Doors + Interior Rooms
**Goal:** Hide the Blue Corn behind doors labeled `HOT` and `COLD` so the player has to read and explore!

1. Create a `Room_Id` enum (`Main_Dungeon`, `Cold_Room_1`, `Cold_Room_2`, `Hot_Room_1`, `Hot_Room_2`) and a `Door` struct (`rect`, `label`, `target`).
2. Add `has_doors: bool` to `Level_Info` so doors stay hidden in Level 1 and appear in Level 2!
3. Draw all doors in the same neutral wood/stone color with a white sign reading `HOT` or `COLD` (so the player reads the word instead of just guessing by door color!).
4. When the chef stands in front of a door and taps **Up** (`k2.key_went_down(.Up)`):
   * Save `return_x` and `return_y` (the exact spot of that dungeon door).
   * Switch `current_room = d.target` and place the chef next to the room's `EXIT` door.
5. Inside a side room:
   * Change the background to **Icy Blue** (Cold) or **Fiery Red** (Hot) and draw little snowflakes or embers!
   * Use `room_platforms` (a floor + a jumpable shelf!) and hide **Blue Corn** in the Cold rooms and silly **misc items** (*Ice Cube, Frozen Fish, Red Pepper, Hot Sauce, Lava Rock*) everywhere.
   * Pressing **Up** at the `EXIT` door teleports the chef right back to `return_x, return_y` in `Main_Dungeon`.

✅ **Check-Point:** Change `START_LEVEL :: 2` in `STUDENT ZONE 1` to test Level 2 right away—then change it back to `1` and play both levels back to back!

---

# Part B: Extra Goal Challenges (Student Quests!)

Once both levels work, pick any quest below to make the game uniquely yours!

---

## Tier 1: Easy Warm-Up Quests (Art, Humor & Tweaks)

* **🎨 Quest 1: Customize Your Chef**
  Change the chef's colors, give them a colored bandana or apron, or track a `facing_right: bool` variable so their eyes look left when walking left and right when walking right!
* **🦘 Quest 2: Silly Physics Modes**
  In `STUDENT ZONE 1`, try making a "Moon Gravity" mode (`GRAVITY :: 400.0`) or "Turbo Chef" (`MOVE_SPEED :: 360.0`).
* **🐟 Quest 3: Invent 3 More Silly Misc Items**
  Add new entries to `Item_Kind`, `draw_item`, and `load_level`—for example:
  * A **Melting Snowman** in a Cold Room (*"Hi! Don't mind me, just chilling!"*)
  * A **Rubber Duck** or **Old Boot** in the dungeon hallway
  * A **Giant Chili Pepper** in a Hot Room
* **❄️ Quest 4: Animate the Snowflakes & Embers**
  In Level 2 side rooms, the snowflakes and embers sit still. Put their `(x, y)` positions in an array and move them each frame (`y += 30 * dt` for falling snow, `y -= 40 * dt` for rising hot embers, wrapping around when they leave the screen!).

---

## Tier 2: Medium Quests (New Levels, Signs & Polish)

* **🪧 Quest 5: Add Wooden Signs with Arrows**
  Create a `Sign` struct (`x, y: f32`, `text: string`) and draw wooden signposts in the dungeon pointing the player toward rooms, like:
  * `"<-- COLD ROOM"`
  * `"HOT ROOM -->"`
  * `"WET CAVE v"`
* **🧀🥬 Quest 6: Build Level 3 — Orange Cheese, Green Lettuce & `WET` Doors!**
  Expand `load_level` to support `level_num == 3`:
  * **Story Clue:** *"Mountain Tacos needs ORANGE CHEESE and GREEN LETTUCE! The orange cheese will be in a COLD place. The green lettuce will be in a WET place."*
  * Add `Wet_Room_1` and `Wet_Room_2` to `Room_Id` (draw them with a watery teal background and falling blue rain droplets!).
  * Add `WET` doors to `dungeon_doors`.
  * Add `.Orange_Cheese` and `.Green_Lettuce` to `Item_Kind` and `draw_item`.
  * Update the HUD so it tracks both items (e.g., `CHEESE: 1/2 | LETTUCE: 0/2`)!
* **🏗️ Quest 7: Make Every Side Room Unique**
  Right now every Cold and Hot room shares the same `room_platforms`. Give `Cold_Room_2` a second high shelf, a mini ladder, or even a tiny slow-rolling snowball to jump over!
* **🔊 Quest 8: Record Your Own Silly Sound Effects!**
  Record your own voice as `.wav` files saying *"Boing!"* (jump), *"Yum!"* (collect corn), *"Bonk!"* (hit barrel), *"Creak!"* (open door), and *"Woohoo!"* (victory), and play them with Karl2D's audio functions!
* **❤️ Quest 9: Add Hearts (Lives) or a Shield**
  Instead of sending you straight back to the top on one barrel hit, give the chef **3 Hearts** drawn in the top-right corner, with 1 second of blinking invincibility after getting bonked!

---

## Tier 3: Boss Quests (Big Educational Features!)

* **🔤 Quest 10: Build Level 4 — Taco Feast (Blue Corn, Brown Beans, White Rice) + Hangman Locked Doors!**
  * Add `.Brown_Beans` and `.White_Rice` so Mountain Tacos can make a full taco feast!
  * Add a `locked: bool` and `word: string` (like `"CORN"`, `"BEANS"`, or `"RICE"`) to `Door`.
  * Scatter collectible **Letters** (`C`, `O`, `R`, `N`—plus a few decoy letters!) on the dungeon platforms.
  * Draw the word progress right on the locked door (e.g., `C _ R _`). Once all letters for that word are found, the door flashes green and unlocks!
* **❓ Quest 11: Build Level 5 — Question-Gate Doors!**
  * Add a new `Game_State` called `.Quiz_Popup`.
  * Put a special locked door in the dungeon. When you press `UP` on it, open a question box on screen:
    > **"What color is the lettuce?"**  
    > **`[1] Red`   `[2] Green`   `[3] Blue`**
  * If the player presses `2` (correct!), unlock the door and let them inside! If they press `1` or `3`, show *"Try again! Think about salad!"*.
  * Add your own questions for math (`"What is 3 + 4?"`), colors, or reading!
* **⏱️ Quest 12: Lunch Rush Timer & Star Rating**
  * Add a timer counting down from 90 seconds before the lunch crowd arrives!
  * On the Victory screen, award **3 Gold Stars** if you finish fast, **2 Stars** if you finish in medium time, or **1 Star** for making it just in time!
* **🍕 Quest 13: Create Your Own Theme!**
  Once you know how the code works, make a spin-off game!
  * **Volcano Pizza** (hunt for Red Tomatoes, Yellow Cheese, and Mushrooms)
  * **Space Ice Cream** (float with low gravity on alien planets finding Cold Scoops and Sweet Sprinkles)
  * **Underwater Sushi** (swim between coral reefs dodging jellyfish!)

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
| Build text with a number inside | `msg := fmt.tprintf("Corn: %d", corn_found)` |

Have fun building, experimenting, and inventing new dungeons!


---


# Modding Guide 2

*Educational Spelling & Puzzle Games in Odin + Karl2D*

Welcome, Junior Game Developer!

This folder contains two mini-games built with the **Odin** programming language and the **Karl2D** graphics library. Both games are designed like LEGO kits: you can play them right away, **and** you can open the code to add your own silly foods, animals, colors, river rafts, and spelling puzzles!

* **Newspaper Detective** (`news.odin`) — A storm blew today's headlines into a wild forest! Hop across color-coded rivers, dodge wrong letters, and collect the missing letters to print the newspaper.
* **Taco Dungeon** (`taco_dungeon.odin`) — Mountain Tacos ran out of ingredients! Solve word locks to open the **HOT**, **COLD**, and **WET** rooms, dodge rolling barrels, and collect more and more ingredients as you climb through deeper levels.

---

## How to Run a Game

Open a terminal inside the game's folder and type:

```bash
odin run .
```

### Controls
* **Move / Climb / Enter Doors:** Arrow Keys or `W A S D`
* **Jump (Taco Dungeon) / Start:** `Space`
* **New Random Puzzle:** Press `N` (works anytime in Newspaper Detective, and on Level 4+ in Taco Dungeon!)
* **Retry Current Puzzle (Newspaper Detective):** Press `R`

> **Quick Testing Tip (Taco Dungeon):** Want to jump straight to the endless modular levels without playing Levels 1–3 first? Open `taco_dungeon.odin`, find `START_LEVEL :: 1` near the top, and change `1` to `4`, `5`, or `6`!

---

## Quest 1 (Easy): Add New Food & Story Words to Newspaper Detective

Open `news.odin` and look near the top for **SECTION 1: STUDENT WORKSHOP**.

You will see word lists that look like this:

```odin
HEADLINE_FOODS := [?]string{
	"apple", "banana", "pizza", "taco", "melon",
	"cookie", "carrot", "pretzel", "mango", "donut",
}
```

### Try It!
1. Pick any list (`HEADLINE_FOODS`, `HEADLINE_ANIMALS`, `HEADLINE_COLORS`, `HEADLINE_TASTES`, `HEADLINE_ADJECTIVES`, `HEADLINE_VERBS`, or `HEADLINE_NOUNS`).
2. Add your own words inside quotes `"..."`, separated by commas `,`:

```odin
HEADLINE_FOODS := [?]string{
	"apple", "banana", "pizza", "taco", "melon",
	"cookie", "carrot", "pretzel", "mango", "donut",
	"burrito", "waffle", "pickle", "noodle",
}
```

3. Save the file and run `odin run .` — press `N` a few times until you spot your new headline!

> **Cool Bonus:** The game automatically picks `"A"` or `"An"` for you (like *"An orange otter eats an icy waffle."*), so you don't have to worry about grammar!

---

## Quest 2 (Easy): Add a New Color-Coded River Object to Newspaper Detective

In `news.odin`, find `RIVER_OBJECTS`:

```odin
RIVER_OBJECTS := [?]River_Object_Def{
	{
		color_name  = "yellow",
		object_name = "bananas",
		color       = {248, 216, 58, 255},
		accent      = {115, 76, 36, 255},
		shape       = .Banana,
	},
	// ... more objects ...
}
```

### Try Adding `"purple boats"` or `"pink sausages"`!
Copy one `{ ... },` block, paste it before the closing `}`, and change the values:

```odin
	{
		color_name  = "pink",
		object_name = "sausages",
		color       = {240, 128, 168, 255},
		accent      = {255, 220, 110, 255},
		shape       = .Hotdog,
	},
```

You can pick any existing shape: `.Log`, `.Hotdog`, `.Banana`, `.Turtle`, or `.Crocodile`.

---

## Quest 3 (Medium): Add a Brand-New Food Ingredient to Taco Dungeon!

In **Taco Dungeon**, every level past Level 3 adds **more ingredients** to find across the **COLD**, **HOT**, and **WET** rooms—and automatically turns your ingredient into a spelling puzzle!

Adding a new food (like **Brown Beans**, **Gold Pineapple**, or **Lime Avocado**) takes **3 quick steps** in `taco_dungeon.odin`:

### Step 1: Give your food a name in `Item_Kind`
Find `Item_Kind :: enum` near the top and add your new food name (use underscores `_` instead of spaces):

```odin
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
	Gold_Pineapple, // <--- NEW!
```

### Step 2: Add its puzzle card to `TACO_INGREDIENTS`
Find `TACO_INGREDIENTS` right below it and add a new entry!
* Choose which room climate it belongs in: `.Cold`, `.Hot`, or `.Wet`.
* Write `puzzle_word` in **ALL CAPS**, with **no spaces**, and **8 letters or fewer**!

```odin
	{
		name          = "Gold Pineapple",
		short_name    = "PINEAPPLE",
		kind          = .Gold_Pineapple,
		climate       = .Wet,
		puzzle_prompt = "What color is the pineapple?",
		hangman_label = "Pineapple color:",
		puzzle_word   = "GOLD",
	},
```

### Step 3: Draw your new food in `draw_item`
Scroll to `draw_item :: proc(item: Item)` at the bottom of `taco_dungeon.odin` and add a matching `case`!
Everything inside an item fits inside a `30 x 30` box starting at `(r.x, r.y)`.

```odin
	case .Gold_Pineapple:
		// Golden oval/circle body
		k2.draw_circle({r.x + 15, r.y + 18}, 12, {245, 195, 45, 255})
		// Little crisscross pineapple spots
		k2.draw_rect({r.x + 10, r.y + 14, 4, 4}, {180, 120, 20, 255})
		k2.draw_rect({r.x + 17, r.y + 20, 4, 4}, {180, 120, 20, 255})
		// Spiky green leaves on top!
		k2.draw_rect({r.x + 10, r.y - 2, 10, 8}, {60, 200, 80, 255})
```

Save and run `odin run .` (with `START_LEVEL :: 4` or `5`)—your new ingredient will now appear in the shopping list, inside rooms, and even as a door-unlock spelling puzzle!

> **Extra Challenge:** Once you add more ingredients, you can raise `MAX_GOAL_TYPES :: 6` at the top of `taco_dungeon.odin` to `7`, `8`, or `9` for giant late-game taco orders!

---

## Quest 4 (Boss Level!): Invent a New Mad-Lib Headline Formula

In `news.odin`, find `build_madlib_headline` (in Section 3). Right now it picks between 2 patterns (`rand.int_max(2)`):
* `case 0:` `"{A/An} {color} {animal} eats {a/an} {taste} {food}."`
* `case 1:` `"{A/An} {adjective} {animal} {verb} on the {noun}."`

Try changing `rand.int_max(2)` to `rand.int_max(3)` and adding your own `case 2:`!

```odin
	case 1:
		// Form 2: "{A/An} {adjective} {animal} {verb} on the {noun}."
		adj    := pick_random(HEADLINE_ADJECTIVES[:])
		animal := pick_random(HEADLINE_ANIMALS[:])
		verb   := pick_random(HEADLINE_VERBS[:])
		noun   := pick_random(HEADLINE_NOUNS[:])

		art := article_for(adj, true)
		return fmt.bprintf(buf, "%s %s %s %s on the %s.", art, adj, animal, verb, noun)

	case:
		// Form 3 (YOUR NEW PATTERN!): "{A/An} {adjective} {animal} hides {a/an} {color} {food}!"
		adj    := pick_random(HEADLINE_ADJECTIVES[:])
		animal := pick_random(HEADLINE_ANIMALS[:])
		color  := pick_random(HEADLINE_COLORS[:])
		food   := pick_random(HEADLINE_FOODS[:])

		art1 := article_for(adj, true)
		art2 := article_for(color, false)
		return fmt.bprintf(buf, "%s %s %s hides %s %s %s!", art1, adj, animal, art2, color, food)
```

---

## Color Mixing Cheat Sheet (RGBA)

Colors in Karl2D look like `{Red, Green, Blue, Alpha}` where every number goes from **0** (none) to **255** (full brightness). Keep the 4th number at **255** for solid colors!

| Color Name | `{R, G, B, A}` Value |
| :--- | :--- |
| Red | `{235, 65, 65, 255}` |
| Orange | `{245, 145, 45, 255}` |
| Yellow | `{250, 220, 60, 255}` |
| Lime Green | `{90, 215, 75, 255}` |
| Sky Blue | `{95, 195, 250, 255}` |
| Purple | `{165, 85, 220, 255}` |
| Hot Pink | `{245, 100, 165, 255}` |
| Chocolate Brown | `{135, 82, 46, 255}` |
| Cream / Off-White | `{235, 228, 212, 255}` |

---

## Helpful Troubleshooting Tips

If `odin run .` prints an error after an edit, don't worry—Odin tells you the exact line number! Check these 4 common slips:

1. **Missing comma `,`:** Every word in a list and every field inside `{ ... }` needs a comma after it.
2. **Missing quotes `"..."`:** Text words must always be wrapped in double quotes (like `"pizza"`).
3. **Uppercase puzzle words:** In Taco Dungeon, `puzzle_word` should be `"UPPERCASE"` (like `"GOLD"`) with **8 letters or fewer** and no spaces.
4. **Forgot `draw_item` or `draw_river_item`:** If you add a new name to an `enum` (like `.Gold_Pineapple`), Odin will remind you to add a matching `case .Gold_Pineapple:` to the drawing `switch`!
