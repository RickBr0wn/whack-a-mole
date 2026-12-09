# Whack-a-Mole: Carnival · Design Bible

This is the source of truth for every `SCHEDULE.md` item. When an item is ambiguous, this document decides. If this document does not cover a decision, stop and ask Rick.

---

## 1. Critique of the current build (2026-12-08 screenshots)

What a player sees today, ranked by how much it hurts the game.

1. **Three art styles that don't belong together.** The menu is a painted carnival scene. The reference sheet shows hard-hat cartoon moles. In-game is a tiny flat black mole on a flat brown rectangle. The moment you press Start, the game looks like a different, cheaper app.
2. **The board is tiny and the screen is empty.** In landscape the holes cover roughly 10% of the screen. Moles are about 40pt tall: hard to read, hard to hit, nothing to look at.
3. **No juice.** Tapping a hole gives no hammer, no impact, no haptic and no screen reaction. Hitting a mole and missing one feel almost the same.
4. **Unfair death.** One bomb tap ends the run instantly, with no warning, no lives and no recovery. Bombs and moles share a silhouette size and pop up the same way, so a fast player gets punished for being fast.
5. **No goal.** The timer counts up forever. There are no rounds, no targets and no reason to play "one more".
6. **The score system breaks.** Points are `100 × combo`, uncapped, so one long streak decides the whole game and the numbers balloon meaninglessly.
7. **HUD and menus are stock iOS.** System font, blue system buttons, and black text on brown that is hard to read. The game-over overlay lets the HUD text show through behind "Game Over".
8. **Placeholder audio.** Three beeps.

On the engineering side:

- `GameViewModel` (272 lines) is the rules, the spawner, the clock and the effects trigger all at once.
- Time is driven by `Task.sleep` loops, so it can't be paused, it drifts, and tests have to wait in real time.
- Randomness is `Double.random`, so gameplay can't be reproduced or tested.
- Effects (audio) are fired ad hoc from inside the rules.
- Nothing lets us screenshot gameplay automatically, so visual work can't be self-verified.

---

## 2. Vision

A pocket-sized carnival game booth. Every hit feels like a chunky wooden mallet on a squeaky rubber mole. Short 60-second rounds, a clear star target, and a reason to come back tomorrow.

### Pillars

1. **Juicy.** Every tap gets visible feedback within one frame: hammer swing, squash, particles, sound, haptic. Hits feel heavy, misses feel light.
2. **Readable in 200ms.** Each character's role is clear from silhouette and colour alone. Never rely on small details to tell "hit me" from "don't hit me".
3. **Fair.** Danger is always telegraphed. Mistakes cost a heart, not the run.
4. **One more go.** Rounds are short, goals are clear, and rewards come every session.

---

## 3. Game rules

### Board
- Landscape only (existing app setting).
- The board is a wooden carnival machine filling about 85% of the screen height.
- Classic starts at **3 × 3** holes. From stage 4 it grows to **3 × 4** (`GameConstants` becomes per-mode configuration).

### Characters

| Character | Look | Behaviour | On hit | If it escapes |
|---|---|---|---|---|
| **Mole** | Brown, big teeth, yellow hard hat | Up 1.2s (scales with difficulty) | +100 × multiplier | Breaks combo |
| **Helmet Mole** | Green army helmet | Needs 2 hits. First hit dents the helmet | Second hit: +250 × multiplier | Breaks combo |
| **Golden Mole** | Gold, sparkles, chime on appear | Up only 0.6s | +500 × multiplier, coin burst | Nothing |
| **Bomb Mole** | Black, lit fuse, red blinking eyes | Rises slower (0.25s telegraph with fuse sizzle before it can be hit) | **Lose 1 heart**, combo breaks, screen shake | Nothing (it's good to leave it) |
| **Ice Mole** | Pale blue, frosty breath | Up 1.0s | Freezes the round timer for 3s, +150 | Nothing |
| **King Mole** (boss) | Huge, crown, cape | Classic stage 5 & 10 finale: 10 hits, hops between holes | +2000, stage clear fanfare | Boss phase fails, no stars bonus |

### Hearts
- 3 hearts per round. Hitting a Bomb Mole costs 1. Zero hearts ends the round early (stars still awarded for score reached).
- Tapping an empty hole costs nothing except the combo.

### Scoring
- Multiplier tiers come from the combo count: 0–4 → ×1, 5–9 → ×2, 10–19 → ×3, 20+ → ×4 (cap).
- **Perfect**: hitting within 250ms of a mole becoming hittable gives +50 and a "PERFECT!" pop.
- **Fever**: at combo 15, an 8-second Fever starts. All points ×2 on top of the multiplier, music intensifies, the board border glows. Fever ends early if the combo breaks.
- Round end: accuracy bonus = `accuracy% × 10` points.

### Modes
- **Classic** (main mode): 10 stages of 60s each. Each stage has 1/2/3-star score thresholds. 1 star unlocks the next stage. Stages 5 and 10 end with a King Mole.
- **Endless**: no timer, 3 hearts, speeds up every 20s. In Endless, every 5 escaped moles also costs a heart.
- **Daily Challenge**: one 60s round seeded from the date, with a fixed character mix. Best daily score is shown on the menu.

### Progression
- Coins: `score / 100`, rounded down, plus Golden Mole bursts.
- Shop (cosmetic only): hammers (Wooden default, Golden, Squeaky Toy, Rubber Chicken, Frying Pan), each with its own swing sound and hit particles.
- Achievements: 12 (for example: first Fever, 50-combo, defeat King Mole, 3-star all stages, play 7 days in a row).
- Game Center: leaderboards for Endless and Daily, plus achievements.

---

## 4. Art direction

All art is **vector, drawn in SwiftUI** (`Shape`, `Path`, `Canvas`). No raster sprites except the app icon export.

- **Style:** bold cartoon. 3pt dark-brown outline on every character, flat fill, one shade (lower-left), one highlight (upper-right). Rounded, squashy, no sharp corners except explosions.
- **Palette** (`Theme`):
  - Outline `#3B2314` · Wood `#A0673A` / dark `#6F4423` · Grass `#6A994E` / dark `#386641`
  - Tent red `#E63946` · Mustard `#FFB703` · Cream `#FFF3D6` · Sky `#8ECAE6` / deep `#219EBC`
  - Mole fur `#9C6B3F` / belly `#E8C39E` · Gold `#FFD23F` · Ice `#BDE0FE` · Bomb `#2B2D42`
- **Typography:** SF Rounded, `.black` weight. Big numbers use the `CarnivalText` style: cream fill, 3pt outline, 2pt drop shadow.
- **UI:** chunky "candy" buttons with a pressed state that sinks 4pt. Wooden signboard panels. No stock iOS button styles anywhere in the game.
- **Motion:** squash & stretch on every pop-up (overshoot 1.15, settle 1.0). Springs, not linear easing. Characters blink and idle-bob.
- **Readability rule:** Bomb Mole must be distinguishable from Mole when blurred (dark body, red eyes, spark). Verify with a blurred screenshot.
- The existing `LoadingScreenBackground` painting is retired once the vector carnival scene exists.

## 5. Audio direction

Everything is **synthesized at runtime** with `AVAudioEngine` (`AudioSynth` + `AudioDirector`). No audio files.

- Sound effects get random pitch variation (±6%) so repeats don't fatigue.
- Hit = low thump + rubber squeak. Miss = light wooden knock. Bomb = noise burst with low-pass sweep. Golden = rising arpeggio chime. Ice = shimmery high sine cluster. Heart lost = descending "wah-wah". Fever start = short fanfare.
- Music: a procedural carnival loop (oom-pah bass + calliope melody) on a step sequencer. A 2nd layer is added during Fever, and tempo goes up in the last 10s of a round.
- Separate Music and SFX volume settings. Respect the silent switch (the `.ambient` session category).

## 6. Haptics
- Hit: `.impact(.medium)`. Helmet first hit: `.impact(.rigid)`. Bomb: `.error` notification plus a heavy impact. Fever start: `.success`. Button press: `.selection`. Honour a Haptics toggle in settings.

---

## 7. Architecture (target)

```
Engine/              pure, deterministic, no SwiftUI, no concurrency
  GameEngine.swift        struct: advance(by:), tap(at:) -> [GameEvent]
  GameEvent.swift         enum of everything that happened in a step
  SpawnDirector.swift     table-driven spawn rules per mode/stage
  SeededGenerator.swift   SplitMix64 RandomNumberGenerator
  ModeRules.swift         Classic / Endless / Daily configuration
Game/
  GameLoop.swift          @MainActor: one Task, ContinuousClock, ~60Hz, pause/resume
  GameViewModel.swift     owns engine + loop, publishes state, fans out events
Effects/
  EffectsViewModel        particles, pops, screen shake driven by GameEvent
  HapticsDirector         GameEvent -> haptics
Audio/
  AudioManager (actor)    front door: mute setting, plays cues and music
  AudioSynth (actor)      AVAudioEngine voices, sequencer on the audio thread
  AudioDirector           GameEvent -> sounds (combo-pitched hits)
  SoundBank, Songs        the sound design and music, as data
Profile/
  ProfileStore (actor)    coins, stars, unlocks, settings, stats; JSON in Application Support; migrates old UserDefaults high score
Router/
  AppRouter               @Observable screen state and transitions
Art/
  Characters, board, scenery, effects as vector views (no logic)
UI/
  CandyButton, CarnivalText, SignPanel, HeartView, etc.
```

Key rules:
- `GameEngine` is a value type advanced by explicit time. Tests call `advance(by: 0.5)` and never sleep.
- Rules never call audio, haptics or UI. They emit `GameEvent`s. Directors subscribe.
- All randomness goes through an injected `SeededGenerator`.
- MVVM still holds: Engine = Model, `GameViewModel` = ViewModel, Art/UI = Views.

## 8. Verification tooling

- `DEBUG`-only launch environment `DEBUG_SCREEN` (`loading`, `menu`, `game`, `gameover`, `pause`, `shop`, `stages`, `results`, `settings`) jumps straight to a screen with sample state.
- `DEBUG_AUTOPLAY=1` runs a bot that taps holes with human-ish timing, so gameplay screenshots show hits, combos and Fever.
- `DEBUG_SEED=<n>` fixes randomness.
- `scripts/screenshots.sh` builds, installs on the iPhone 18 Pro (iOS 27) simulator, captures every screen into `build/screenshots/` (gitignored), and prints the paths.
