# Build Schedule: Carnival Overhaul

Each item below is one commit on its own branch and one PR. Work top to bottom. Do not skip ahead.
The vision, rules, palette and architecture live in `Design/GAME_DESIGN.md`. Read it before each phase.

## Loop protocol (every item)

1. `git checkout main && git pull`. Read the top item and the relevant section of `Design/GAME_DESIGN.md`.
2. Branch `feature/<short-slug>` (or `fix/`, `chore/`, `refactor/`).
3. Implement: full MVVM stack, `#Preview` with realistic data, XCTest coverage for every engine/model/view-model change. No TODOs, no stubs.
4. Build and run the whole test suite on the iPhone 18 Pro (iOS 27) simulator. All tests must pass.
5. If the item changes anything visible: run `scripts/screenshots.sh`, look at every affected screenshot, critique it against the Design Bible (readability, palette, alignment, safe areas, clipping), and fix before committing. Note what you checked in the PR.
6. Delete the item's line from this file (and its phase heading if the phase is now empty) in the same commit.
7. Commit, push, `gh pr create`, `gh pr merge --merge --delete-branch=false`, `git checkout main && git pull`.
8. **Stop and ask Rick** if: tests still fail after two honest fix attempts, a design decision isn't covered by the Design Bible, or an item needs something only Rick can do (App Store Connect, Game Center setup, a real device).

---

## Phase 13: Verification tooling

- [ ] **Debug screen routing:** `DEBUG`-only `DEBUG_SCREEN` launch env in `App/` that jumps to `menu`, `game` or `gameover` with sample state. Compiled out of release builds. Tests for the parsing.
- [ ] **Screenshot script:** `scripts/screenshots.sh` builds, installs and boots the iPhone 18 Pro iOS 27 sim, launches each `DEBUG_SCREEN`, saves PNGs to `build/screenshots/`. Add `build/` to `.gitignore`.

---

## Phase 14: Deterministic engine foundation

- [ ] **SeededGenerator:** SplitMix64 `RandomNumberGenerator` in `Engine/`. Tests: same seed gives same sequence, different seeds differ.
- [ ] **GameEvent:** enum covering spawned, hit, cracked, escaped, bombHit, emptyTap, comboChanged, levelUp, roundEnded. Pure data, `Equatable`, `Sendable`.
- [ ] **GameEngine core:** value-type engine owning board occupants, elapsed time and score. `advance(by:)` handles spawn/despawn from explicit time; `tap(at:)` resolves hits. Both return `[GameEvent]`. Ports existing mole, hat mole and bomb rules exactly. Full tests with no sleeping.
- [ ] **GameLoop:** `@MainActor` single `Task` on `ContinuousClock` ticking about 60Hz with `pause()`, `resume()`, `stop()`. Uses an injectable clock protocol so tests drive it manually.
- [ ] **GameViewModel on engine:** rewrite `GameViewModel` to own `GameEngine` + `GameLoop` and publish state. Delete the per-occupant despawn `Task`s. Existing behaviour unchanged; migrate `GameViewModelTests` to drive time explicitly.
- [ ] **Event-driven audio:** route audio through an `AudioDirector` that consumes `GameEvent`s instead of `GameViewModel` calling `AudioManager` directly.
- [ ] **Debug autoplay + seed:** `DEBUG_AUTOPLAY=1` bot (taps visible non-bomb occupants after a 150–400ms human-ish delay, occasionally misses) and `DEBUG_SEED`. Extend `screenshots.sh` with a mid-game autoplay capture. Tests for the bot's target choice.
- [ ] **AppRouter:** `@Observable` router in `Router/` replacing the screen switching in `ContentView`, with cross-fade/slide transitions between screens. Tests for navigation state.

---

## Phase 15: Visual design system

- [ ] **Theme palette + typography:** replace `Theme` with the full palette from the Design Bible plus `Font` helpers for SF Rounded black. Preview swatch sheet.
- [ ] **CarnivalText:** outlined, drop-shadowed text view for titles and big numbers. Preview at several sizes.
- [ ] **CandyButton style:** chunky `ButtonStyle` (green primary, mustard secondary, red danger) with a 4pt sink on press and a selection haptic. Preview all variants.
- [ ] **SignPanel:** wooden signboard container (planks, nails, outline) for menus and dialogs. Preview with sample content.
- [ ] **Icon set:** vector heart (full/empty), coin, star (filled/empty), pause, speaker, music note, gear, all as SwiftUI shapes in `UI/Icons/`. Preview grid.

---

## Phase 16: Vector characters

- [ ] **Mole character:** vector mole in `Art/Characters/` (body, belly, teeth, eyes, nose, hard hat) with expression states idle, surprised, hit (X eyes + stars), dazed. Replaces the `Mole`/`MoleHit` sprites in `MoleView`. Preview every expression.
- [ ] **Mole idle life:** blink every 2–4s and a gentle bob while up. Squash & stretch pop-up (overshoot 1.15). Preview.
- [ ] **Helmet Mole:** green army helmet variant with a dented-helmet state after the first hit. Replaces the `MoleHat*` sprites. Preview states.
- [ ] **Bomb Mole:** black body, lit fuse with animated spark, blinking red eyes, slower 0.25s telegraphed rise. Replaces `Bomb1–4`. Engine: bomb not hittable until fully risen (tests). Blur-readability check via screenshot.
- [ ] **Remove raster character assets:** delete `Mole`, `MoleHit`, `MoleHat`, `MoleHatHit`, `MoleHatCracks`, `Bomb1–4` imagesets and update the asset list in `CLAUDE.md`.

---

## Phase 17: The board and scenery

- [ ] **Vector hole:** dirt mound with a dark opening and a front lip drawn as shapes (replaces `HoleBack`/`HoleFront`), and a dirt-puff shape for pop-ups. Preview.
- [ ] **Carnival machine board:** wooden machine body with a grass top deck framing the grid. Board scales to about 85% of screen height and holes grow accordingly. Screenshot check on iPhone 17e and iPhone 18 Pro Max sizes.
- [ ] **Carnival background scene:** layered vector sky, clouds (slow drift), distant tents, bunting and grass behind the machine. Used by the game screen.
- [ ] **Remove raster board assets:** delete `HoleBack`/`HoleFront` imagesets and update `CLAUDE.md`.

---

## Phase 18: Juice

- [ ] **Hammer swing:** vector wooden mallet appears at the tap point and swings down (rotation + squash on impact) for every tap, hit or miss. Tap handling moves to a `DragGesture(minimumDistance: 0)` for immediate response.
- [ ] **Hit particles:** `Canvas`-based particle system in `Effects/` (stars + dirt chunks on hit, dust on miss), driven by `GameEvent`. Particle model tested (lifetime, velocity, gravity).
- [ ] **Comic pops:** "POW!", "BONK!", "OW!", "MISS" speech-burst shapes on hits and misses, replacing the plain `+N` score pop. Points still float up.
- [ ] **Screen shake:** `EffectsViewModel` trauma-based shake (trauma decays, offset = trauma²) on bomb hit and King Mole hits. Tested.
- [ ] **Haptics:** `HapticsDirector` maps `GameEvent` to haptics per the Design Bible, with a settings toggle stored for later. Tests on the mapping.
- [ ] **Hit-stop:** a 50ms engine freeze on a successful hit, 120ms on a bomb (the engine honours a `hitStop` duration). Tested.

---

## Phase 19: New rules

- [ ] **Hearts:** 3 hearts, bomb hit costs 1, round ends at 0. `HeartView` row in the HUD with a crack-and-fall animation when one is lost. Engine tests.
- [ ] **Multiplier tiers:** replace `100 × combo` with the tiered ×1–×4 multiplier from the Design Bible. Migrate `ScoreModel` tests.
- [ ] **Perfect hits:** +50 and a "PERFECT!" pop for hits within 250ms of becoming hittable. Engine tests.
- [ ] **Round timer:** a 60s countdown replaces the count-up timer, with a final-10s urgency state (red pulse). Round ends at 0. Engine tests.
- [ ] **Golden Mole:** gold variant with sparkle particles and a 0.6s window, +500, coin burst. Art + engine + tests.
- [ ] **Ice Mole:** frosty variant that freezes the round timer for 3s on hit, with a frost-overlay effect on the timer. Art + engine + tests.
- [ ] **Fever mode:** combo 15 triggers 8s Fever (×2 points, glowing board border, ends early on a combo break). Engine + effects + tests.
- [ ] **SpawnDirector:** table-driven spawn weights and timings per mode and level, replacing the probabilities hard-coded in the engine. Tests with seeded generator verifying the distribution.

---

## Phase 20: HUD and screen redesign

- [ ] **Game HUD:** top bar with `CarnivalText` score, multiplier badge (×2/×3/×4 with a bounce on tier change), hearts, round timer and a pause button, all on the design system. Replaces `ScoreView` and the system "Menu" button.
- [ ] **Pause menu:** pause button and auto-pause on backgrounding (scenePhase) pause the `GameLoop`. `SignPanel` overlay with Resume / Restart / Quit. Tests for the pause state.
- [ ] **Results screen:** replaces `GameOverView`. Shows score count-up, stars awarded one by one with a sound, accuracy %, best combo, Perfects, coins earned and a "NEW BEST!" ribbon. Solid backdrop (no HUD bleed-through). View-model tests.
- [ ] **Main menu redesign:** vector carnival scene with a title sign, big Play `CandyButton`, mode buttons, coins and settings gear. Moles peek out of holes on the menu. Retires `LoadingScreenBackground` from the menu.
- [ ] **Loading screen redesign:** vector title with a mole popping out of the progress bar, then delete the `LoadingScreenBackground` imageset.
- [ ] **Countdown intro:** "3, 2, 1, WHACK!" before every round, with the engine paused until it finishes.

---

## Phase 21: Synthesized audio

- [ ] **AudioSynth engine:** `actor` wrapping `AVAudioEngine` with polyphonic voices (oscillators: sine/square/triangle/noise, ADSR envelope, pitch sweep, low-pass filter). `.ambient` audio session. Tests on envelope and parameter math.
- [ ] **Sound effects:** synthesized hit thump + squeak, miss knock, helmet clank, bomb blast, golden chime, ice shimmer, heart-lost wah-wah, Fever fanfare, button click, star ding, with ±6% pitch variation. `AudioDirector` mapping tests.
- [ ] **Carnival music:** step-sequencer oom-pah bass + calliope melody loop, with a Fever layer and a tempo-up in the final 10s. Menu and game variants.
- [ ] **Remove placeholder audio:** delete the WAV files and the `AVAudioPlayer` code. `AudioManager` is folded into `AudioDirector`/`AudioSynth`.

---

## Phase 22: Profile and settings

- [ ] **ProfileStore:** `actor` persisting a versioned `Profile` (coins, best scores per mode, stars per stage, owned/equipped hammer, settings, stats, achievements) as JSON in Application Support. Migrates the existing `UserDefaults` high score and mute flag. Tests with a temp directory.
- [ ] **Settings screen:** `SignPanel` with Music volume, SFX volume, Haptics toggle, Reduce Motion (disables shake and large particles; also honours the system setting), and Reset Progress with confirmation. View-model tests.
- [ ] **Coins:** award coins at round end, show the total on the menu and results with a coin fly-in animation. Tests.

---

## Phase 23: Modes and progression

- [ ] **ModeRules:** Classic / Endless / Daily configuration types (timer, hearts, escape penalty, spawn table, seed source) feeding the engine. Tests.
- [ ] **Classic stages:** 10 stages with star thresholds and difficulty curves. Stage-select map screen (path of signposts with stars, locked stages padlocked). Unlock rules tested.
- [ ] **Board growth:** 3 × 4 grid from stage 4. The board layout adapts. Tests on grid configuration.
- [ ] **King Mole boss:** finale for stages 5 and 10. Giant crowned mole, 10 hits, hops between holes, health bar, defeat cinematic. Engine + art + tests.
- [ ] **Endless mode:** no timer, speeds up every 20s, 5 escapes cost a heart, separate best score. Tests.
- [ ] **Daily Challenge:** seed from the calendar date (UTC), one fixed mix per day, best daily score and streak days on the menu. Tests for seed stability across launches.

---

## Phase 24: Shop and achievements

- [ ] **Hammer cosmetics:** Wooden, Golden, Squeaky Toy, Rubber Chicken and Frying Pan as vector art, each with its own hit sound and particle tint. `HammerCatalog` model tested.
- [ ] **Shop screen:** buy and equip hammers with coins. Purchase validation tested (insufficient coins, already owned).
- [ ] **Achievements:** the 12 achievements from the Design Bible, evaluated from `GameEvent`s and profile stats, with an unlock toast and an achievements list screen. Evaluator tests.
- [ ] **Game Center:** authenticate quietly, submit Endless and Daily leaderboard scores and report achievements. Must degrade gracefully when signed out. Stop and ask Rick to create the leaderboard/achievement IDs in App Store Connect before merging.

---

## Phase 25: Accessibility and polish

- [ ] **VoiceOver:** labels for every control and HUD element, round results read aloud, and an accessible game hint ("Golden mole, top left"). Screen-reader friendly menus.
- [ ] **Dynamic Type and contrast:** menus and results scale with Dynamic Type (HUD caps at a sane size). Check every text colour pair against 4.5:1.
- [ ] **Colour-blind safety:** every character distinguishable by shape alone (hat, helmet, fuse, crown, crystals). Screenshot check with a greyscale filter.
- [ ] **App icon:** vector mole-in-hard-hat icon rendered from a SwiftUI view to a 1024 PNG, with light, dark and tinted variants.
- [ ] **Localisation:** move every user-facing string to a String Catalog and add Spanish and French.
- [ ] **Performance pass:** profile a 60s Fever-heavy autoplay round. No dropped frames on iPhone 17e sim, cap the particle count, verify no task leaks after 20 restarts (test).
- [ ] **Final playtest balance:** run 50 seeded autoplay rounds per stage in a test, log score distributions, and tune star thresholds so a competent bot earns 2 stars on stages 1–3. Record the tuned numbers in the Design Bible.
