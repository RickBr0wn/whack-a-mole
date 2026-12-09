# Whack-a-Mole iOS - Claude Instructions

## Build schedule

Before starting any new work, read `SCHEDULE.md` in the project root. It defines the exact order of commits. Always work on the next item. When a commit is done, delete that line from `SCHEDULE.md` entirely. Also delete any phase heading that has no remaining items beneath it.

## Project overview

This is an iOS game built with SwiftUI and pure Apple frameworks. It starts as a classic Whack-a-Mole game and will grow into an enterprise-level product over many iterations. Scope includes: core gameplay (moles and bombs), a scoring system, difficulty progression, and sound effects.

## Stack

- **Language:** Swift (latest)
- **UI:** SwiftUI
- **Concurrency:** async/await and actors — never use callbacks or DispatchQueue unless bridging legacy APIs
- **Audio:** AVFoundation (`AVAudioEngine`): every sound and all music is synthesized in code by `Audio/Synth` and `Audio/Music`. There are no audio files; add new sounds as `SoundBank` recipes.
- **No third-party packages** — use only Apple frameworks

## Architecture: MVVM

Every feature must follow MVVM strictly:

- **Model:** Plain Swift structs/classes. Pure data and business logic, no SwiftUI imports.
- **ViewModel:** `@Observable` classes (Swift 5.9+). Owns state and game logic. Injected into views via the environment or initialiser.
- **View:** SwiftUI structs. Thin — no logic beyond presentation. Reads from the ViewModel only.

```
// Correct
struct MoleView: View {
    var viewModel: MoleViewModel
}

// Wrong — logic does not belong in a View
struct MoleView: View {
    func calculateScore() { ... }
}
```

## File and folder organisation

Group files by feature, not by type. Each feature folder contains its Model, ViewModel, and View together.

```
whack-a-mole/
  App/
    whack_a_moleApp.swift
    ContentView.swift
  Game/
    GameModel.swift
    GameViewModel.swift
    GameView.swift
  Mole/
    MoleModel.swift
    MoleViewModel.swift
    MoleView.swift
  Bomb/
    BombModel.swift
    BombViewModel.swift
    BombView.swift
  Scoring/
    ScoreModel.swift
    ScoreViewModel.swift
    ScoreView.swift
  Audio/
    AudioManager.swift
  Shared/
    (shared utilities, extensions, constants)
```

Create this structure proactively when adding new features. Do not dump new files into the root of the project folder.

## Code comments

Write no comments by default. Well-named types, properties, and functions should be self-explanatory. Only add a comment when the logic is genuinely complex and the WHY would not be obvious to another Swift developer reading it cold.

## SwiftUI Previews

Every view file must include a `#Preview` block with realistic sample data. Never use an empty or placeholder preview.

```swift
#Preview {
    MoleView(viewModel: MoleViewModel.preview)
}
```

Define a static `.preview` factory on every ViewModel to supply sample data:

```swift
extension MoleViewModel {
    /// A pre-configured instance for use in SwiftUI Previews.
    static var preview: MoleViewModel {
        let vm = MoleViewModel(mole: .init(position: .init(column: 1, row: 1), visibleDuration: 1.5))
        return vm
    }
}
```

## Concurrency

- Use `async/await` for all asynchronous work.
- Use `actor` to protect shared mutable state (e.g. score tracking, game timer).
- Mark UI updates with `@MainActor`.
- Never use `DispatchQueue.main.async` — use `await MainActor.run { }` or `@MainActor` annotations instead.

## Testing

Write unit tests alongside every new piece of game logic. Tests live in the `whack-a-moleTests` target.

- Test every ViewModel method that affects state.
- Test every Model computed property or function.
- Do not test Views directly.
- Use `XCTest` — no third-party testing frameworks.
- Name tests descriptively: `test_score_incrementsBy100_whenMoleIsWhacked()`

## Assets

Everything in the game is drawn in code, not images. The mole, Helmet Mole and Bomb Mole live in `Art/Characters/` as SwiftUI shapes (see `Design/GAME_DESIGN.md` for the art direction). Check them with `scripts/screenshots.sh characters`, and check every character stays recognisable by shape alone with `scripts/screenshots.sh lineup` (colour, greyscale and blurred rows).

Holes (`Board/HoleViews.swift`), the machine (`Board/MachineView.swift`) and the fairground scene (`Scenery/`) are vector too.

There are no hand-made raster images: `Assets.xcassets` holds only the app icon and accent colour. The icon PNGs are rendered from `AppIcon/AppIconView.swift`: change the view, then run `scripts/render-app-icon.sh` to regenerate them. Add new art as SwiftUI shapes, not imagesets.

## Performance

Profile with Time Profiler on the simulator: launch with `DEBUG_SCREEN=game DEBUG_AUTOPLAY=expert` (a bot that never misses, so Fever runs most of the round). Avoid effects that SwiftUI renders on the CPU every frame: `.blur`, a `.shadow` with a non-zero radius on animating content (use radius 0 when a glow is off), `.contentTransition(.numericText)` on outlined text, and gradients that change every frame without `.drawingGroup()`.

## Localisation

The app ships in English, Spanish and French from `whack-a-mole/Localizable.xcstrings`.

- Every player-facing string must be localisable: a string literal passed to a SwiftUI view (`Text("…")`, `Button("…")`, `.accessibilityLabel("…")`) already is; anywhere else (models, view models, `CarnivalText`, `SignPanel` titles) use `String(localized: "…")`.
- Translate whole phrases, never glue words together: word order differs between languages.
- Use a plural variation in the catalog for any count ("1 coin" / "3 coins"), not `count == 1 ? … : …`.
- Add the Spanish and French for every new key in the same commit. `LocalisationTests` fails if a language is missing a key or a translation drops a placeholder.
- Check layouts with `LANGUAGE=fr DEVICE_NAME="iPhone 17e" scripts/screenshots.sh`: French runs about 30% longer than English.

## General rules

- Never use `var` when `let` will do.
- Prefer `@Observable` over `ObservableObject`/`@Published` (requires iOS 17+).
- Use Swift's structured concurrency (`async let`, `TaskGroup`) for parallel work.
- Do not introduce any third-party dependencies. If you think one is needed, flag it and ask first.
- When adding a new feature, create the full MVVM stack (Model + ViewModel + View + Tests) in one pass.
- Do not leave `TODO` comments or stub implementations. Either implement it fully or ask for scope clarification.

## Visual verification

Run `scripts/screenshots.sh` (optionally with screen names, e.g. `scripts/screenshots.sh game gameover`) to build, install and capture each `DEBUG_SCREEN` on the iPhone 18 Pro (iOS 27) simulator. Screenshots land in `build/screenshots/` (gitignored). Use `DEVICE_NAME="iPhone 17e"` to check small screens. Look at the images after every visible change.
