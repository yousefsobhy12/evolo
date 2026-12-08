<p align="center">
  <img src="docs/logo.svg" alt="Evolo logo" width="160">
</p>

<h1 align="center">Evolo</h1>

**Evolo** is an Arabic-first habit tracker built with Flutter. It helps you
build habits that last: plan each habit on the days it is due, check in with
one tap, protect your streak with earned streak freezes, and see your
progress in statistics and a per-habit heatmap. Everything is stored on the
device — no account, no server, works fully offline.

The interface is bilingual (Arabic RTL and English LTR), with a warm,
hand-tuned design system, light and dark themes, and accessibility treated
as a feature: contrast-checked colours, screen-reader labels and actions,
keyboard navigation where it matters, and motion that respects the system
Reduce Motion setting.

## Screenshots

| Onboarding (English) | Today (Arabic) | Today (dark) |
| --- | --- | --- |
| ![Onboarding](docs/screenshots/onboarding-en-light.png) | ![Today in Arabic](docs/screenshots/today-ar-light.png) | ![Today in dark mode](docs/screenshots/today-en-dark.png) |

| Statistics | Habit details and heatmap | Profile and settings |
| --- | --- | --- |
| ![Statistics](docs/screenshots/stats-en-light.png) | ![Habit details](docs/screenshots/habit-details-en-light.png) | ![Profile](docs/screenshots/profile-en-light.png) |

More captures (Arabic and dark variants) live in
[`docs/screenshots/`](docs/screenshots/), together with a short
[walkthrough GIF](docs/evolo-walkthrough.gif). The screenshots are rendered
from the real screens with sample data; see
[Regenerating the screenshots](#regenerating-the-screenshots).

## Features

- **Habits your way** — name, icon (33 to choose from), colour, a daily
  target (one tap, or a counter such as 8 glasses of water), the weekdays
  it is due, and an optional daily reminder time. Full validation, delete
  confirmation, and a discard-changes guard.
- **Today screen** — a swipeable week strip (past days stay editable),
  one-tap check-in with a progress ring for counter habits, streak and
  freeze badges, an "at risk" warning when today could break a streak, and
  loading, empty, and error states on every screen.
- **Streaks with streak freeze** — a streak counts consecutive *due* days.
  Every 7 completed due days in a run earns a freeze (up to 2 stored); a
  missed day spends one instead of breaking the streak. Today never breaks
  a streak while it is still open.
- **Statistics** — weekly and monthly completion rates as pill bars, best
  streak, and total check-ins.
- **Habit details** — current and longest streak, freezes available, and a
  heatmap of recent weeks where every day can be inspected, including
  frozen and partial days.
- **Reminders** — a local notification per habit at its chosen time,
  rescheduled as habits change, restored after reboot, in the app's
  language, with honest permission prompts and a visible warning if
  scheduling ever fails.
- **Arabic-first, properly** — full RTL layout, Readex Pro for Arabic and
  Outfit for English (bundled, offline), Arabic plural forms, a choice of
  Latin (123) or Arabic-Indic (١٢٣) digits that the whole app follows —
  including the reminder time picker — and a configurable first day of the
  week (Saturday by default).
- **Light, dark, or system theme**, saved across restarts, along with the
  language, digit style, and week start.
- **Local profile** — an optional name (used in the greeting) and one of 12
  avatar illustrations. No password, no account.
- **Onboarding** — three screens with live language and theme switching
  before you start.
- **Data export** — your habits, check-ins, profile, and settings as a
  versioned JSON file, saved wherever you choose.
- **Glass surfaces** — the floating navigation bar, bottom sheets, dialogs,
  and menus use a translucent blurred material built on Flutter's own
  `BackdropFilter`, with no extra package.
- **Motion with restraint** — check-in pop and haptic, sliding week strip,
  rising statistic bars, staggered list entry, skeleton loading — all of it
  switched off when the system asks for reduced motion.

## Tech stack

Built with **Flutter 3.50.0 / Dart 3.14.0** (Android first). Versions below
are the ones resolved in `pubspec.lock`.

| Area | Package | Version |
| --- | --- | --- |
| UI | `material_ui` | 1.11.1 |
| State management | `flutter_bloc` (Cubit) | 9.1.1 |
| Navigation | `go_router` | 18.1.4 |
| Dependency injection | `get_it` (manual registration) | 9.3.0 |
| Local database | `drift` + `drift_flutter` (SQLite) | 2.35.4 / 0.3.1 |
| Errors | `fpdart` (`Either<Failure, T>`) | 1.2.0 |
| Entities | `equatable` | 3.0.0 |
| Notifications | `flutter_local_notifications` | 23.0.4 |
| Time zones | `timezone` + `flutter_timezone` | 0.11.2 / 5.1.1 |
| Localization | `flutter_localizations` + `intl` (ARB) | SDK / 0.20.3 |
| Animation | `flutter_animate` (loading shimmer) | 4.5.2 |
| Avatars | `flutter_svg` | 2.5.1 |
| Export | `file_picker` | 13.5.0 |
| IDs / paths | `uuid` / `path_provider` | 4.6.0 / 2.1.6 |
| Tests | `bloc_test` + `mocktail` | 10.0.0 / 1.0.5 |
| Lints | `very_good_analysis` (strict) | 11.0.0 |
| Code generation | `build_runner` + `drift_dev` | 2.17.1 / 2.35.3 |

## Architecture

Evolo uses **pragmatic Clean Architecture**, feature-first. Each feature is
split into `domain` (pure Dart: entities, repository interfaces, and use
cases for real logic such as streaks and statistics), `data` (Drift tables,
DAOs, mappers, repository implementations), and `presentation` (Cubits,
pages, widgets). Simple CRUD goes from the Cubit straight to the repository
interface — a use case is only written when there is logic worth isolating
and testing.

Repositories never throw across their boundary: they return
`Either<Failure, T>` from `fpdart`, and Cubits `fold` the result into state.
The domain layer imports no Flutter and no infrastructure packages — only
`fpdart`, `equatable`, and the shared `Failure` types.

```mermaid
flowchart TD
    subgraph Presentation
        Pages["Pages & widgets"]
        Cubits["Cubits (flutter_bloc)"]
    end
    subgraph Domain["Domain (pure Dart)"]
        UseCases["Use cases<br/>streaks · statistics · history"]
        Entities["Entities"]
        RepoInterfaces["Repository interfaces"]
    end
    subgraph Data
        RepoImpls["Repository implementations"]
        Drift["Drift DAOs & tables (SQLite)"]
        Scheduler["Notification scheduler"]
    end
    Pages --> Cubits
    Cubits --> UseCases
    Cubits --> RepoInterfaces
    UseCases --> Entities
    UseCases --> RepoInterfaces
    RepoImpls -. implements .-> RepoInterfaces
    RepoImpls --> Drift
    RepoImpls --> Scheduler
    DI["get_it (manual DI)"] -. wires .-> Cubits
    DI -. wires .-> RepoImpls
```

### Project structure

```
lib/
├── core/
│   ├── database/       # Drift AppDatabase (tables live in their features)
│   ├── di/             # get_it setup
│   ├── entitlements/   # Feature limits (all unlocked today)
│   ├── errors/         # Sealed Failure types + the one catch site
│   ├── l10n/           # ARB files, generated localizations, formatters
│   ├── licenses/       # Font and artwork license registration
│   ├── preferences/    # Language, theme, digits, week start, profile
│   ├── router/         # go_router routes and the tab shell
│   ├── theme/          # Design tokens: colours, type, spacing, radius
│   ├── utils/          # CalendarDay, breakpoints
│   └── widgets/        # Shared widgets (glass, nav bar, skeletons…)
├── features/
│   ├── habits/         # Habits, check-ins, streaks, heatmap
│   ├── onboarding/     # Three-screen introduction
│   ├── reminders/      # Notification planning, scheduling, prompts
│   ├── settings/       # Profile tab, export
│   └── stats/          # Weekly/monthly statistics
├── app.dart            # MaterialApp: theme, locale, router
└── main.dart           # Startup: preferences, DI, licenses
```

## Getting started

You need Flutter 3.50.0 (Dart 3.14.0) or a compatible stable release.

```bash
flutter pub get
flutter run
```

The generated Drift and localization files are committed, so the project
runs straight after cloning. If you change a table or an ARB file,
regenerate:

```bash
dart run build_runner build
flutter gen-l10n
```

### Running the tests

```bash
flutter analyze
flutter test
```

The suite covers the domain rules (streak and freeze replay, including
invariant checks over randomized histories), repositories against an
in-memory Drift database (including schema migrations), Cubits, widgets in
Arabic and English, light and dark, at narrow widths and large text scales,
colour-contrast ratios, and ARB parity between the two languages.

### Regenerating the screenshots

```bash
flutter test test/screenshots/generate_screenshots_test.dart --update-goldens --dart-define=GENERATE_SCREENSHOTS=true
```

This renders the real screens with sample data and the bundled fonts into
`docs/screenshots/`. It is skipped in a normal test run.

## Decisions worth knowing

- **Arabic-first RTL.** Layout uses directional padding, alignment, and
  radii throughout, so Arabic is a mirror image, not an afterthought. The
  font is part of the theme and switches with the language; user-entered
  text (a habit name) is never rewritten by the digit converter.
- **Streak freeze is earned, not bought.** It is computed by replaying the
  habit's history — no extra table — so the streak, the freezes, and the
  heatmap can never disagree with each other.
- **History is judged by the goal at the time.** Each check-in stores a
  snapshot of the daily target, so raising today's goal does not rewrite
  last month.
- **Glass without a package.** The blur packages on pub.dev are thin
  wrappers around `BackdropFilter`; Evolo uses the framework widget
  directly, on floating surfaces only (navigation bar, sheets, dialogs),
  never on scrolling cards.
- **Accessibility is tested.** Colour pairs are checked against WCAG
  ratios in the test suite (4.5:1 for text, 3:1 for components); where the
  original design failed, the colour was darkened and the trade-off
  documented in the tokens.
- **No dead buttons.** A feature appears in the UI only when it works end
  to end; the reminder card, for example, shipped together with real
  notifications, not before.

## Honest limits and roadmap

- **Android first.** The project is set up for Android; iOS can be added
  with `flutter create --platforms=ios .` but has not been verified.
- **No cloud sync, accounts, or import.** Export is JSON out; import and
  backup restore are future work.
- **Schedule changes apply to the whole history.** Editing which weekdays
  a habit is due re-judges past days. A schedule history is planned.
- **Verified on an emulator**, including notifications after reboot; a
  physical-device pass (exact alarms, battery restrictions) is still owed.
- Planned next: preset habits (including prayer and adhkar sets), notes on
  check-ins, archive instead of delete, a home-screen widget, and insights
  from simple rules.

## Case study

The story behind the architecture and the hard parts — RTL, streak logic,
notifications, glass performance, and contrast — is in
[`docs/case-study.md`](docs/case-study.md).

## Licenses

Fonts (Outfit, Readex Pro) are under the SIL Open Font License; the avatar
illustrations are DiceBear Line Face (CC0). Both are credited in the app's
license page.
