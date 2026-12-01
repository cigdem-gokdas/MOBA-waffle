# WAFFLE RUSH — GAME DESIGN & IMPLEMENTATION SPECIFICATION
**Document type:** Product / Game Design / Technical Implementation Brief  
**Target:** Claude Code  
**Engine:** Flutter + Flame  
**Platform:** Android and iOS  
**Game type:** 2D, single-player, fast-paced cooking / time-management / speedrun  
**Session length:** 180 seconds (3 minutes), including the initial 15-second preparation phase

---

## 0. PRIMARY GOAL

Build a simple, polished 2D mobile cooking game in which the player completes waffle orders as quickly and accurately as possible.

The game must feel like a **speedrun**: fast decisions, quick taps, increasing customer pressure, and a clear score/reward at the end of each 3-minute run.

### Non-negotiable design principles
1. The game is played using **taps only**. Do not add dragging, swiping, gestures, mini-games, or other control schemes.
2. Do not add mechanics that are not specified in this document.
3. Keep the first version simple and focused on the core order-preparation loop.
4. The first 15 seconds are a preparation phase. They are part of the total 180-second session.
5. The customer’s 20-second patience timer starts **when that customer places/receives their order**, not when the customer first enters the shop.
6. At most 3 customers may be waiting in the shop at once.
7. A customer leaves immediately after a successfully completed order is handed over.
8. Customer arrivals are random within controlled limits and become faster as the player's performance improves.
9. Locked ingredients must never appear on the active preparation counter or in generated orders.
10. Currency, purchases, and unlocked ingredients must persist on the device after the app closes.

---

# 1. GAME SESSION FLOW

## 1.1 Total duration
- A run lasts exactly **180 seconds**.
- The initial preparation phase lasts **15 seconds**.
- The active customer/order phase lasts the remaining **165 seconds**.
- The 15-second preparation phase is included in the 3-minute total; do not add it on top.

## 1.2 Phase A — Preparation (00:00–00:15)
- Show a visible 15-second countdown.
- No customers enter during this phase.
- The player prepares the shop for service using simple taps.
- Keep this phase limited to the basic preparation actions needed by the game (for example, preparing the initial batter and fruit stock).
- Do not introduce a separate preparation mini-game or complicated timing challenge.
- At 00:15, transition automatically into the customer service phase.

**Implementation note:** The exact visual sequence can be simple. If preparation actions are not yet implemented, use this phase as a clear 15-second setup/countdown and make the initial ingredients ready when the service phase begins. Do not block development on elaborate preparation animations.

## 1.3 Phase B — Customer service (00:15–03:00)
- Customers arrive at randomized intervals.
- Each customer displays an order ticket.
- The customer’s patience countdown begins as soon as the order is placed/displayed.
- Each customer has **20 seconds** to receive the completed order.
- If the timer reaches zero before the correct order is handed over, that customer leaves and counts as a missed/lost customer.
- Maximum waiting customers: **3**.
- When a customer leaves because they were served or because their patience expired, the next customer may enter if the waiting capacity allows.
- No new customer may enter while 3 customers are already waiting.
- The session ends at exactly 03:00. No new customers or orders may be created after the session ends.
- Decide and implement a consistent end-of-session rule for customers still waiting at 03:00: mark them as unfinished/missed for the end-of-run summary, but do not count them twice if they have already timed out.

## 1.4 Customer arrival and difficulty
Customer arrival intervals are randomized, but controlled by difficulty and performance.

- Start with relatively comfortable arrival intervals.
- As the player's performance improves, reduce the average arrival interval, within safe minimum/maximum limits.
- Use a controlled random range rather than a fixed interval, so arrivals feel varied.
- Never exceed 3 waiting customers.
- Do not create impossible situations by generating orders faster than the game can reasonably process.
- Difficulty should respond to the player's **recent performance**, not only the lifetime total.
- Use a smoothed performance value or a short rolling window to avoid difficulty jumping wildly after one good or bad order.
- Difficulty may increase during a run, but should not make the game unfair or impossible.
- The exact mathematical formula, interval ranges, and tuning constants are implementation/balancing decisions. Claude Code should choose sensible initial values, document them, and make them easy to tune from one configuration file.

**Suggested performance inputs:**
- Correctly completed orders.
- Order completion speed / remaining patience when served.
- Incorrect or incomplete submissions.
- Customers lost due to patience expiring.
- Current number of waiting customers.

Do not use random difficulty spikes unrelated to player performance.

---

# 2. CUSTOMER AND ORDER RULES

## 2.1 Customer capacity
- Maximum of 3 waiting customers at any moment.
- Each waiting customer has a visible order ticket and patience countdown.
- A served customer leaves immediately.
- A customer whose patience reaches zero leaves immediately.
- A free slot can then be filled by a new customer according to the arrival scheduler.

## 2.2 Order generation
- Generate orders randomly from the ingredients and drinks the player has unlocked.
- Orders must never request locked ingredients.
- Newly purchased ingredients become eligible for future orders after purchase.
- Keep order complexity reasonable, especially early in the game.
- Do not generate orders that require unavailable equipment or unsupported mechanics.
- Use a data-driven order model rather than hardcoding every possible combination.
- Avoid duplicate/contradictory ingredients in one order.
- The order should clearly specify:
  - Waffle base.
  - Required toppings and sauces.
  - Drink, if any.
- A drink may be optional or absent depending on the generated order.
- The customer’s 20-second timer starts when the order is placed/displayed.

## 2.3 Order correctness
- Compare the finished product with the customer's exact order.
- A correct order must contain all required ingredients and no unrequested ingredients.
- Missing, extra, or incorrect ingredients make the order incorrect.
- If the order includes a drink, the correct drink must also be prepared.
- If no drink is requested, do not require one.
- Only a fully correct order is counted as successfully completed and paid.
- An incorrect submission must not silently count as a correct order.
- Keep feedback simple and immediate (for example, a short visual indication). Do not add a new penalty mini-game.
- Define a clear reset/recovery behavior after an incorrect submission so the player can continue playing. Prefer clearing the submitted plate and allowing the player to prepare the next attempt, while the customer’s original patience timer continues. Do not reset the 20-second timer after a wrong attempt.

## 2.4 Serving
- Provide a clear **Serve / Complete Order** tap target.
- When tapped, validate the active prepared order against the selected customer/order.
- If correct:
  - Mark the order as completed.
  - Calculate and award its reward.
  - Update performance metrics.
  - Remove that customer immediately.
  - Clear the completed preparation state so the next order can be prepared.
- If incorrect:
  - Do not remove the customer.
  - Do not award the completion reward.
  - Keep the customer's patience timer running.
  - Give brief visual feedback.

**Important simplicity rule:** Use one active waffle preparation area at a time. The player may have up to 3 waiting customers/orders, but prepares and serves one order at a time. Do not implement parallel waffle machines or multi-plate juggling in the first version.

---

# 3. CORE COOKING INTERACTION — TAP ONLY

## 3.1 Waffle preparation
- The player taps the waffle machine / batter control to start preparing a waffle.
- The waffle takes exactly **4 seconds** to cook.
- Show a clear visual cooking state and a 4-second progress indicator.
- After 4 seconds, the waffle changes to its cooked/ready state.
- Do not allow toppings to be applied before the waffle is ready.
- Do not add a burning mechanic or extra cooking stages in the first version.
- The player taps the cooked waffle or the relevant machine control to move it to the preparation/serving area.
- Keep the process easy to understand with visual feedback.

## 3.2 Ingredient selection
- Every ingredient is selected with a single tap.
- Tapping an available ingredient automatically adds it to the active waffle.
- Do not use drag-and-drop.
- Show the selected ingredients visually on the waffle.
- Prevent duplicate additions unless the order/game design explicitly supports quantities. For version one, treat each ingredient as a single selectable item per waffle.
- Tapping a locked ingredient must not add it. Locked ingredients should not be shown on the active counter at all.
- The available ingredient buttons should be large enough for mobile touch input.

## 3.3 Drinks
- Drinks are prepared through simple taps.
- Tapping the requested drink selects/prepares it.
- Only one drink selection is allowed per order in version one.
- Show the selected drink visually in the serving area.
- Do not require mixing, pouring gestures, or additional drink-preparation mini-games.

## 3.4 Serving interaction
- The player taps the Serve button to submit the current waffle and drink.
- The game checks the selected customer/order and validates the exact contents.
- The entire interaction model must remain tap-only.

---

# 4. INGREDIENT CATALOG AND UNLOCKS

There are two states for every catalog item:
- **Unlocked:** visible on the preparation counter and eligible for order generation.
- **Locked:** visible only in the market/shop screen; never visible on the preparation counter and never eligible for order generation.

Purchased items remain unlocked permanently.

## 4.1 Available by default

### Fruits
- Banana
- Strawberry

### Toppings
- Chocolate chips
- Cake sprinkles

### Sauces
- Chocolate sauce
- White chocolate sauce

### Drinks
- Lemonade
- Tea
- Water

All default items are unlocked from the start and should be visible on the preparation counter when relevant.

## 4.2 Locked until purchased in the market

### Fruits
- Kiwi
- Blueberry

### Toppings
- Bonibon / candy-coated chocolate
- Lotus
- Oreo
- Coconut powder
- Pistachio pieces

### Drinks
- Coffee
- Matcha
- Soda / fizzy drink

### Sauces
- Pistachio sauce
- Sour cherry sauce
- Lemon sauce
- Dark chocolate sauce
- Caramel sauce

**Catalog clarification:** White chocolate sauce is a default item and must not be duplicated as a locked market item.

## 4.3 Ingredient data model
Each item should have data fields such as:
- Stable ID.
- Display name.
- Category (fruit, topping, sauce, drink).
- Asset path.
- Default-unlocked status.
- Market price.
- Unlock status (persisted).
- Whether it can appear in generated orders.

Keep the catalog data-driven so new items can be added without changing the core order-generation code.

---

# 5. MARKET AND ECONOMY

## 5.1 Market screen
Create a separate market screen accessible from the main menu and the end-of-run screen.

The market should:
- Show all unlockable items grouped by category.
- Show each item's image, name, and price.
- Clearly distinguish locked, affordable, and purchased items.
- Allow purchase with one tap and a confirmation/feedback state.
- Deduct currency only when the player can afford the item.
- Never allow a negative currency balance.
- Make purchased items permanently available.
- Keep locked items off the gameplay counter until purchased.

Do not add consumable stock, ingredient restocking, inventory depletion, daily deals, or additional currencies in version one.

## 5.2 Currency
- Use one simple in-game currency.
- Players earn currency from completed orders.
- Rewards should reflect successful completion, correctness, and performance.
- Lost customers should reduce the run's overall reward or performance bonus.
- Do not award a full completion reward for an incorrect or unfinished order.
- The precise reward formula is a balancing decision for Claude Code, but it must be transparent, deterministic, and testable.
- Keep all economy values in a central configuration file; do not scatter prices and reward constants throughout the code.

## 5.3 Economy balancing requirements
Claude Code must:
- Propose initial prices and rewards.
- Ensure early purchases are achievable without excessive grinding.
- Ensure later unlocks cost more in a sensible progression.
- Simulate multiple runs or write automated tests to check that currency progression is neither too slow nor trivially fast.
- Avoid negative rewards or negative balances.
- Avoid exploits such as repeatedly submitting an order for duplicate rewards.
- Award each order reward at most once.

Do not invent complicated upgrades, premium currencies, energy systems, ads, or in-app purchases for version one.

---

# 6. PERFORMANCE, SCORE, AND DIFFICULTY

## 6.1 Performance tracking
Track at minimum:
- Total customers/orders generated.
- Correctly completed orders.
- Incorrect submissions.
- Customers lost due to patience timeout.
- Orders still unfinished at the end of the 180-second run.
- Average order completion time or patience remaining at successful service.
- Currency earned in the current run.

## 6.2 Difficulty scaling
- The game starts relatively easy.
- As the player's recent performance improves, customers arrive more frequently.
- If the player is struggling, arrival frequency should ease or stop increasing.
- Use a smoothed performance metric to avoid erratic difficulty changes.
- Always respect the 3-customer cap.
- Keep the customer patience duration fixed at 20 seconds for version one; do not secretly shorten it as difficulty increases.
- Keep waffle cooking time fixed at 4 seconds.
- Difficulty scaling should primarily affect customer arrival frequency and order complexity within reasonable limits.
- Do not introduce new controls or mechanics as difficulty increases.

## 6.3 Speedrun feel
The game should reward fast and accurate play:
- Faster correct service should improve the performance/reward score.
- A correct order is more valuable than a rushed incorrect order.
- Customer arrivals should create increasing pressure without becoming impossible.
- Show a prominent session timer.
- Provide clear visual urgency when a customer is close to leaving.

---

# 7. END-OF-RUN SUMMARY

At exactly 180 seconds, stop gameplay and show a results screen.

Display:
1. Completed orders.
2. Correct orders.
3. Missed/lost customers.
4. Incorrect submissions (can be an additional statistic).
5. Currency earned in this run.
6. Total saved currency, if space allows.

Buttons:
- **Play Again:** starts a new 180-second run and preserves saved progress/currency.
- **Go to Market:** opens the market screen.
- A simple **Main Menu** option may also be provided if needed for navigation.

Do not continue the current run behind the results screen. Prevent late taps from submitting orders or awarding currency after the run has ended.

---

# 8. SAVE DATA AND PERSISTENCE

Persist locally on the device:
- Current currency balance.
- Purchased/unlocked ingredient IDs.
- Any permanent progression needed for the market.

Requirements:
- Data must survive app restarts and device reboots.
- Use an appropriate local persistence solution for Flutter.
- Save immediately after a successful purchase and after run rewards are awarded.
- Handle missing, corrupted, or older save data safely by falling back to sensible defaults.
- Do not require an account, backend, or internet connection for the core game.
- Do not store temporary in-run state as permanent progress unless explicitly needed.

---

# 9. SCREENS

Keep the screen architecture minimal.

## 9.1 Main menu
- Game title/logo.
- Play button.
- Market button.
- Current currency display.

## 9.2 Gameplay screen
- 3-minute session timer.
- Preparation countdown during the first 15 seconds.
- Up to 3 customer/order cards.
- Each customer's 20-second patience indicator.
- One waffle machine/preparation area.
- Available unlocked ingredients.
- Drink options.
- Serve button.
- Currency/performance feedback if useful.

## 9.3 Market screen
- Category tabs or a simple category list.
- Item image, name, price, and purchase state.
- Current currency.
- Back button.

## 9.4 Results screen
- Run statistics.
- Currency earned.
- Play Again.
- Go to Market.

Do not add extra screens unless required for basic navigation or settings.

---

# 10. VISUAL / ASSET REQUIREMENTS

## 10.1 Art direction
Use a consistent 2D cartoon game-art style:
- Friendly, colorful, polished, readable at mobile size.
- Consistent perspective, lighting, outlines, and proportions.
- Clear silhouettes and distinct ingredient colors.
- Avoid mixing assets from unrelated art styles.
- The game should look like one coherent product.

The final art style can be refined once reference images/assets are supplied. Do not assume that placeholder web images are production assets.

## 10.2 Required asset groups
Organize assets into clear folders:
- Backgrounds / shop environment.
- Counter and machine.
- Waffle states: empty machine, batter, cooking, cooked, ready/served.
- Individual fruit assets.
- Individual topping assets.
- Individual sauce assets / sauce overlays if needed.
- Individual drink assets.
- Customer characters and simple expressions.
- Order ticket UI.
- Buttons, timer, currency icon, progress indicators.
- Basic feedback effects.

## 10.3 Asset behavior
- Ingredients must be separate image assets so they can be layered on top of the waffle.
- The waffle should be built from a base image plus ingredient layers; do not require a unique pre-rendered image for every possible topping combination.
- Use transparent PNG or another suitable format for isolated sprites.
- Keep image dimensions, anchor points, and naming conventions consistent.
- Use sprite sheets or frame sequences for simple animations where appropriate.
- If final art assets are not yet supplied, create clearly labeled placeholders and a documented asset manifest. Do not silently substitute unrelated images.
- Never make the game depend on a generated image existing at an undocumented path.

---

# 11. TECHNICAL ARCHITECTURE — FLUTTER + FLAME

Use Flutter for app-level UI/navigation and Flame for the real-time 2D gameplay layer.

Suggested separation:
- **Flutter:** main menu, market, results, settings if needed, navigation, persistent-data access.
- **Flame:** gameplay scene, machine, waffle, customer visuals, order cards if rendered in-game, timers, tap interactions, animations, effects.
- **Game/domain layer:** order generation, order validation, customer state, difficulty, rewards, economy, session state.
- **Persistence layer:** local save/load for currency and unlocks.

Architecture requirements:
- Separate game rules from rendering.
- Use data-driven ingredient and order definitions.
- Keep timers and state transitions deterministic and testable.
- Avoid putting all game logic in one large widget or one Flame component.
- Avoid unnecessary abstractions and overengineering.
- Keep configuration values (session duration, prep duration, cook duration, patience, customer cap, spawn intervals, prices, rewards) centralized.
- Use stable IDs for ingredients and orders.
- Ensure pause/resume behavior is deliberate. If the app is backgrounded, pause the run rather than allowing timers to continue invisibly. Resume only when the player returns.
- Handle different mobile aspect ratios and safe areas.
- Ensure all tap targets are comfortably sized and do not overlap.
- Use a fixed logical game layout or responsive layout strategy so the gameplay remains readable on common phone sizes.
- Target smooth performance on ordinary modern phones.

---

# 12. SUGGESTED PROJECT STRUCTURE

```text
lib/
  main.dart
  app/
    app.dart
    navigation/
  game/
    waffle_game.dart
    components/
      waffle_machine.dart
      waffle.dart
      ingredient_button.dart
      customer.dart
      order_ticket.dart
      timer_display.dart
    systems/
      session_controller.dart
      customer_spawn_controller.dart
      order_generator.dart
      order_validator.dart
      difficulty_controller.dart
      reward_calculator.dart
  domain/
    models/
      ingredient.dart
      order.dart
      customer_state.dart
      run_result.dart
      player_progress.dart
    services/
      economy_service.dart
  data/
    ingredient_catalog.dart
    game_config.dart
  persistence/
    save_repository.dart
  screens/
    main_menu_screen.dart
    market_screen.dart
    results_screen.dart
  assets/
```

This is a suggested organization, not a requirement to create empty files mechanically. Keep the implementation proportionate to the game's actual complexity.

---

# 13. TESTING AND ACCEPTANCE CRITERIA

Do not consider the game complete merely because it launches. Verify the following.

## Session and timers
- [ ] A run lasts exactly 180 seconds.
- [ ] The first 15 seconds are preparation and are included in the 180 seconds.
- [ ] No customers spawn during the first 15 seconds.
- [ ] Customer patience starts when the order is placed/displayed.
- [ ] Customer patience is exactly 20 seconds in version one.
- [ ] Waffle cooking takes exactly 4 seconds.
- [ ] No more than 3 customers wait at once.
- [ ] A served customer leaves immediately.
- [ ] A timed-out customer leaves and is counted once.
- [ ] No orders or rewards can be processed after the run ends.

## Orders and ingredients
- [ ] Orders only contain unlocked ingredients.
- [ ] Purchasing an ingredient makes it eligible for future orders.
- [ ] Locked ingredients do not appear on the gameplay counter.
- [ ] Tapping an ingredient adds it automatically; no drag gesture is needed.
- [ ] A missing ingredient makes the order incorrect.
- [ ] An extra ingredient makes the order incorrect.
- [ ] A wrong ingredient makes the order incorrect.
- [ ] A requested drink is required.
- [ ] An unrequested drink is not required.
- [ ] An incorrect submission does not remove the customer or award the completion reward.
- [ ] An incorrect submission does not reset the customer's patience timer.
- [ ] A correct order is rewarded at most once.

## Difficulty and speedrun
- [ ] Customer arrival times vary randomly within configured limits.
- [ ] Better recent performance can increase arrival frequency.
- [ ] Poor recent performance prevents uncontrolled difficulty escalation.
- [ ] The 3-customer cap is always respected.
- [ ] Difficulty never changes the fixed 20-second patience or 4-second cook time.
- [ ] Difficulty does not introduce new controls or mechanics.

## Economy and persistence
- [ ] Currency is never negative.
- [ ] A purchase is impossible when the player cannot afford it.
- [ ] A successful purchase deducts currency exactly once.
- [ ] Purchased ingredients remain unlocked after app restart.
- [ ] Currency remains saved after app restart.
- [ ] Run rewards are saved exactly once.
- [ ] Repeated taps cannot duplicate a purchase or reward.

## UI and usability
- [ ] The game is playable using taps only.
- [ ] Touch targets are suitable for phone screens.
- [ ] The timer and customer urgency are easy to read.
- [ ] Results show completed orders, correct orders, missed customers, and run earnings.
- [ ] Play Again starts a fresh 180-second session.
- [ ] Market navigation works from the main menu and results screen.
- [ ] The layout works on common Android and iOS aspect ratios.

---

# 14. IMPLEMENTATION ORDER

Build incrementally. Do not attempt the entire game in one unverified step.

### Milestone 1 — Playable core prototype
- Create Flutter + Flame project.
- Build one gameplay screen.
- Implement the 180-second session and 15-second preparation phase.
- Implement one waffle machine.
- Implement 4-second cooking.
- Implement tap-to-add ingredients.
- Implement one customer/order and exact order validation.
- Implement 20-second patience.
- Implement serving and customer departure.

### Milestone 2 — Full customer loop
- Add randomized customer arrivals.
- Add maximum 3 waiting customers.
- Add order cards and multiple waiting customers.
- Add timeout and missed-customer handling.
- Add performance-based difficulty scaling.

### Milestone 3 — Catalog and market
- Add all default ingredients.
- Add locked catalog items.
- Add market purchases.
- Ensure only unlocked items appear in gameplay and generated orders.

### Milestone 4 — Economy and persistence
- Add reward calculation.
- Add currency balance.
- Add local save/load.
- Test progression and prevent duplicate rewards/purchases.

### Milestone 5 — Results and polish
- Add results screen.
- Add Play Again and Go to Market.
- Add animations, sound effects, feedback, and final art assets.
- Test on real device sizes and tune difficulty/economy.

After each milestone:
1. Run the app.
2. Run relevant automated tests.
3. Fix errors before proceeding.
4. Keep the project buildable.
5. Report what works, what remains, and any assumptions made.

---

# 15. IMPORTANT INSTRUCTIONS TO CLAUDE CODE

Before implementation:
1. Read this entire document.
2. Inspect the existing repository and preserve any working project setup.
3. If the repository is empty, initialize a Flutter project and add a compatible Flame version.
4. Propose a concise implementation plan and identify any genuine contradictions or missing requirements.
5. Do not silently invent new gameplay features.
6. Put tunable values in a central configuration file.
7. Build the smallest playable prototype first.
8. Use placeholder assets only when necessary and document every placeholder.
9. Do not claim a feature works until it has been run and tested.
10. Keep the code readable, modular, and easy to extend with more ingredients later.

**Priority order:** correct gameplay rules → responsive tap controls → stable timers/customer logic → order correctness → economy/persistence → visual polish.

The finished first version should remain a focused, fast, tap-only waffle speedrun game. Do not expand its scope beyond this specification without asking first.

**Language:**
-Oyun dili türkçe olacak. 

