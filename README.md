# Crow's Cache

A crow-themed rooftop arcade game for portrait phones, built with Flutter.

**Steal shiny. Bank it. Don't get caught.**

You are a rooftop crow with sixty seconds on the clock. Drag anywhere in the
arena to fly, grab glowing shinies (coins, keys, diamonds), and carry up to
three at a time back to the nest at the top of the roof. Each shiny you bank is
worth 10 points. Bump into a rooftop cat or night guard and you drop everything
you are carrying — and lose a moment to the stagger.

## Screens

| # | Screen | Route | What it does |
|---|--------|-------|--------------|
| 1 | **Landing** | `/` | Full-bleed dusk rooftop illustration, crow emblem, "Crow's Cache" title, tagline, best-score chip, orange **PLAY** button and a quiet **Settings** link. |
| 2 | **Settings** | `/settings` | Sound / Music / Vibration toggles, Easy–Normal–Hard difficulty segmented control, Show Tutorial toggle, two-tap **Reset Best Score**, and the `v1.0` / "Made with Flutter" footer. Every row is a 48px+ touch target. |
| 3 | **Ready** | `/ready` | Darkened preview of the arena with the HUD in its starting state (score 0, carry 0/3, timer 60s), a centred "Ready?" card, and a 96px countdown ring that ticks 3 → 2 → 1 and starts the round automatically. Tapping the card starts immediately. |
| 4 | **Playing zone** | `/game` | Translucent HUD pills (score, timer, carry + three dots), the illustrated rooftop arena, a virtual joystick ring in the bottom-left that brightens while touched, and a pause button in the bottom-right. A round summary card appears only when the clock reaches zero. |

There is no bottom navigation bar; the four screens form a single flow —
Landing → Ready → Playing — with Settings as a side trip from Landing.

## Gameplay

- **Controls** — press and drag anywhere on the arena. The drag offset from
  where your finger landed becomes the joystick vector (clamped to unit
  length), so the crow turns and accelerates smoothly. The bottom-left ring
  mirrors that vector.
- **Scoring** — every shiny carried back to the teal nest ring banks
  **+10 points** per item (`+30` for a full load). The score is saved as the
  new best the moment it passes your stored best.
- **Hazards** — cats and guards patrol fixed loops. A collision drops all
  carried shinies (they respawn on the roof), staggers the crow briefly and
  grants a short invulnerability window so you can escape.
- **Difficulty** — Easy has 2 hazards at a gentle pace, Normal has 3, Hard has
  4 at a quicker pace.
- **Round** — 60 seconds. Pausing (the pause button or leaving the app) freezes
  the simulation; the round ends when the timer hits zero with a summary card
  offering **Play Again** or **Home**.
- **Persistence** — best score and every preference are stored with
  `shared_preferences`. A fresh install starts from the design defaults:
  best score `120`, Sound on, Music on, Vibration off, Normal difficulty,
  Show Tutorial on.

## Running the app

```bash
flutter pub get
flutter run
```

The app is locked to portrait orientation on Android and iOS, draws
edge-to-edge behind transparent system bars, and uses a deep-indigo native
launch background so there is no white flash at startup.

```bash
flutter analyze
flutter test
```

## Project structure

```
lib/
  main.dart                     Boot: portrait lock, system UI style, settings load
  app.dart                      MaterialApp + AppSettingsScope
  core/
    navigation/app_routes.dart  Named routes, fade/slide transitions, route args
    theme/
      app_colors.dart           Palette (indigo, dusk purple, orange, gold, cream, teal)
      app_typography.dart       Baloo 2 display + Nunito body/label text styles
      app_theme.dart            Motion, spacing, radius tokens and Material theme
    widgets/
      rooftop_background.dart   Full-bleed rooftop image + scrim
      crow_mascot.dart          Crow emblem and glint helpers (CustomPainter + Widget)
      app_buttons.dart          PressableScale, primary button, text button, icon button
      hud_chip.dart             HUD pill, best-score chip, carry dots
      setting_controls.dart     Settings card, toggle row, animated switch
  data/app_settings.dart        Difficulty enum, AppSettings, AppSettingsScope
  features/
    landing/landing_screen.dart
    settings/settings_screen.dart
    ready/ready_screen.dart
    game/
      game_controller.dart      ChangeNotifier simulation: tick, pickups, banking, hazards
      arena_painter.dart        Rooftop backdrop, entities, nest, shinies, cat, guard, crow
      widgets/joystick_ring.dart
      game_screen.dart          HUD, arena, joystick input, pause/result overlays
test/
  app_settings_test.dart        Defaults, persistence, best-score rules
  game_controller_test.dart     Timer, pickups, capacity, banking, hazards, joystick
  widget_test.dart              Screen flows, settings, countdown, HUD, pause, results
```

## Design notes

- **Palette** — deep indigo `#1B1B3A`, dusk purple `#3D2C5A`, sunset orange
  `#FF8C42` (with a `#BE5B10` button base shadow), gold `#FFC857`, cream
  `#FFF4E0`, muted teal `#2EC4B6`, error `#FF897D`, surface-container
  `#2D2D4D`, on-surface-variant `#CFC5B3`, outline `#8E8DB3`,
  outline-variant `#444465`.
- **Typography** — Baloo 2 for display and headline styles, Nunito for body
  and labels. Both ship in `assets/fonts/` as variable fonts and are pinned to
  explicit weights.
- **Shape & spacing** — 16px corner radii on cards and buttons, 24px screen
  margins, pill-shaped chips, soft ink shadows and a chunky 6px orange base on
  the primary button.
- **Artwork** — the landing and settings screens reuse the supplied rooftop
  illustration (`assets/images/rooftop_bg.png`). The arena is painted entirely
  in Flutter (`ArenaBackdropPainter` / `ArenaEntitiesPainter`): a dusk sky with
  a half-set sun, two layered skylines with lit windows, a brick parapet with
  warm string lights, a perspective rooftop floor, and vector shinies, cats,
  guards and the crow mascot. Painting the arena keeps it crisp at any size and
  lets the static backdrop be cached in its own `RepaintBoundary`.
- **Motion** — 120ms state changes (toggles, presses, joystick ring) and 220ms
  screen entrances; the crow tilts and bobs while flying and the joystick knob
  follows your thumb.

## Credits

Illustration and UI reference: supplied Crow's Cache design mock-ups.
Fonts: [Baloo 2](https://fonts.google.com/specimen/Baloo+2) and
[Nunito](https://fonts.google.com/specimen/Nunito) (SIL Open Font License).
