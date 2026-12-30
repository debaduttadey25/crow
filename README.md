# Crow's Cache

A crow-themed rooftop arcade game for portrait phones, built with Flutter.

**Steal shiny. Bank it. Don't get caught.**

You are a rooftop crow with sixty seconds on the clock. Drag anywhere in the
arena to fly, grab glowing shinies (coins, keys, diamonds), and carry up to
three at a time back to the nest at the top of the roof. Shinies are worth
points when banked (coin 10, key 20, diamond 30), with a full-load bonus and a
combo multiplier for consecutive banks. Bump into a rooftop cat or night guard
and you drop everything you are carrying — and lose a moment to the stagger.

## Screens

| # | Screen | Route | What it does |
|---|--------|-------|--------------|
| 1 | **Landing** | `/` | Full-bleed dusk rooftop illustration, crow emblem, "Crow's Cache" title, tagline, best-score chip, orange **PLAY** button, a quiet **Settings** link and a **Profile** shortcut in the top bar. |
| 2 | **Settings** | `/settings` | Sound / Music / Vibration toggles, Easy–Normal–Hard difficulty segmented control, Show Tutorial toggle, a **Profile, Stats & Collection** shortcut, two-tap **Reset Best Score** (clears personal bests, daily bests and lifetime stats), and the `v1.0` / "Made with Flutter" footer. Every row is a 48px+ touch target. |
| 3 | **Profile** | `/profile` | Feather wallet, personal bests (Easy / Normal / Hard, Marathon and today's Daily), lifetime stats and the cosmetics shop where feathers unlock and equip crow skins and nest styles. |
| 4 | **Ready** | `/ready` | Darkened preview of the arena with the HUD preview (score 0, carry 0/3, mode-dependent timer), a centred "Ready?" card, a 96px countdown ring that ticks 3 → 2 → 1 and starts the round automatically, and a **Classic / Marathon / Daily** mode selector with a one-line description and personal best for the selected mode. Tapping the card starts immediately. |
| 5 | **Playing zone** | `/game` | Translucent HUD pills (score with combo badge, timer, carry + three dots), the illustrated rooftop arena, a virtual joystick ring in the bottom-left, and a pause button in the bottom-right. Active power-ups, Marathon and Daily modifiers show as small badges in the arena. When "Show Tutorial" is on, a three-step coach-mark card appears before the round and holds the clock until dismissed. Pausing opens a menu with **Resume**, **Restart round** and **Quit to Home**. A round summary card with four stat tiles, feathers earned and best score appears when the clock reaches zero. |

There is no bottom navigation bar; the main flow is
Landing → Ready → Playing, with Settings and Profile as side trips.

## Gameplay

- **Controls** — press and drag anywhere on the arena. The drag offset from
  where your finger landed becomes the joystick vector (clamped to unit
  length), so the crow turns and accelerates smoothly. The bottom-left ring
  mirrors that vector.
- **Scoring** — every shiny carried back to the teal nest ring banks its
  value: coin **10**, key **20**, diamond **30** (carried shinies orbit the
  crow in their own colours). Banking a full load of three adds a **+20**
  bonus, and each consecutive bank without getting caught raises a combo
  multiplier by 0.25x (up to 2x). Any hazard hit resets the combo streak. The
  score is saved as the new best the moment it passes your stored best.
- **Hazards** — cats nap in cycles, wake up and lunge at a nearby crow, then
  cool down before pouncing again; guards patrol random waypoints and speed
  up while alerted by the crow entering their vision cone (shown as a
  flashlight cone with a pulsing "!"). A collision drops all carried shinies
  (they respawn on the roof), staggers the crow briefly, triggers a short
  hit-stop freeze and screen shake, and grants an invulnerability window so
  you can escape.
- **Power-ups** — special pickups appear periodically with a despawn timer
  ring: the **Golden Feather** grants a 5s speed boost (with a sparkle trail)
  plus a one-hit shield, the **Alarm Clock** adds 5 seconds to the clock, and
  the **Black Hole Feather** instantly banks whatever you are carrying (or
  pays a +15 bonus when your talons are empty). Active effects show as small
  badges in the arena.
- **Game modes** — **Classic** is the 60 second heist. **Marathon** starts
  with only 20 seconds and every bank adds **+4s** to the clock. **Daily**
  plays a 60 second round on a date-seeded shiny layout with one rotating
  modifier: Gold Rush (+50% shiny value), Diamond Rain (diamonds worth
  double), Feather Frenzy (power-ups appear twice as often), Golden Hour
  (full loads pay +40 and banks add +1s) or Clockwork (banks add +2s).
- **Round summary** — the round-over card lists points banked, shinies
  banked, shinies dropped, best streak, top bank, a "New best!" badge when
  earned, and the feathers awarded.
- **Meta progression** — finished rounds award **feathers** (1 per 10 points,
  plus +5 for Daily rounds). Feathers unlock cosmetic **crow skins**
  (Classic, Midnight, Ember, Frost, Royal) and **nest styles** (Twig, Moss,
  Sunset, Royal) on the Profile screen, and the equipped choices appear in
  the arena. The Profile screen also tracks per-difficulty, Marathon and
  daily bests plus lifetime stats (rounds played, shinies banked/collected,
  best bank streak, shinies dropped).
- **Tutorial** — the three-step coach-mark card (Drag to fly, Collect shinies,
  Bank at the nest) pauses the simulation until dismissed and can be turned
  off from Settings.
- **Difficulty** — Easy has 2 hazards at a gentle pace, Normal has 3, Hard has
  4 at a quicker pace.
- **Pause menu** — pausing (the pause button or leaving the app) freezes the
  simulation and offers Resume, Restart round and Quit to Home; the round
  also ends when the timer hits zero with **Play Again** or **Home**.
- **Audio & haptics** — synthesized WAV cues (pickup, bank, hit, power-up,
  countdown, round end, UI clicks), a looping music bed, and optional haptic
  pulses, all controlled by the Sound / Music / Vibration toggles in Settings.
- **Persistence** — best scores (overall, per difficulty, Marathon and daily),
  lifetime stats, feathers, unlocked/equipped cosmetics, mode choice and every
  preference are stored with `shared_preferences`. A fresh install starts from
  the design defaults: overall best score `120` (Normal), Sound on, Music on,
  Vibration off, Normal difficulty, Classic mode, Show Tutorial on.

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
    services/game_audio.dart    Pooled SFX, looping music and haptics (respects Settings)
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
  data/app_settings.dart        Difficulty / GameMode / DailyModifier / cosmetics enums,
                                AppSettings (bests, stats, feathers, unlocks), AppSettingsScope
  features/
    landing/landing_screen.dart
    settings/settings_screen.dart
    profile/profile_screen.dart Bests, lifetime stats and cosmetics shop
    ready/ready_screen.dart     Countdown card + Classic / Marathon / Daily selector
    game/
      game_controller.dart      ChangeNotifier simulation: tick, pickups, banking, hazards,
                                power-ups, modes, daily modifiers, hit-stop, round summary
      arena_painter.dart        Rooftop backdrop, entities, nest, shinies, power-ups, cat,
                                guard vision cones, crow skins
      widgets/joystick_ring.dart
      game_screen.dart          HUD, arena shake, joystick input, tutorial, pause/result overlays
assets/
  images/rooftop_bg.png         Landing / Settings rooftop illustration
  fonts/                        Baloo 2 and Nunito variable fonts
  audio/                        Synthesized WAV sound effects and music loop
test/
  app_settings_test.dart        Defaults, persistence, best-score rules, per-mode bests,
                                lifetime stats, feathers and cosmetics
  game_controller_test.dart     Timer, pickups, capacity, banking, combo, hazards, power-ups,
                                dynamic hazards, modes, daily modifiers, hit-stop, restart
  widget_test.dart              Screen flows, settings, countdown, HUD, pause menu, results,
                                tutorial, modes, profile and cosmetics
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
