# Evolo — Case Study

## The problem

Most habit trackers treat Arabic as a translation added at the end: the
layout stays left-to-right in spirit, the font is whatever the system
falls back to, digits and plurals are wrong in small ways, and the week
starts on the wrong day. Evolo set out to build the opposite — an
Arabic-first habit tracker that still feels native in English — at the
quality bar of a product a client could pay for: real error handling,
empty and loading states everywhere, accessibility, tests, and
documentation. The budget was zero, so every asset had to be licensed for
free use or drawn in code.

The core loop is deliberately small: define a habit (icon, colour, daily
target, due weekdays, optional reminder), check in from the Today screen,
and watch streaks, statistics, and a heatmap respond. The differentiators
are the Arabic experience, an earned **streak freeze**, and a heatmap in
the app's own visual language.

## Architectural decisions, and why

**Pragmatic Clean Architecture, feature-first.** Each feature
(`habits`, `stats`, `reminders`, `settings`, `onboarding`) has `domain`,
`data`, and `presentation` layers. The domain is pure Dart — no Flutter,
no infrastructure packages — so the rules that matter (streaks,
statistics, history) can be tested without a widget tree. The pragmatic
part: a use case is written only for real logic. Plain CRUD goes from the
Cubit to the repository interface directly, which keeps the file count
honest and the code easy to walk a client through.

**Errors as values.** Repositories return `Either<Failure, T>` (fpdart)
and never throw across their boundary; there is exactly one place in the
codebase that catches. Cubits `fold` results into state, so a failed save
shows a message and keeps the user's input instead of crashing or
silently losing it.

**Drift (SQLite) with committed generated code.** The schema is small
(habits, check-ins, settings) but the queries are relational — cascade
deletes, per-day lookups, migrations. Generated files are committed so
the project runs immediately after cloning. Check-ins store a snapshot
of the daily target, so history is judged by the goal that applied at
the time.

**Manual dependency injection.** `get_it` registrations are written by
hand per feature. No code generation, no magic — the wiring can be read
top to bottom.

**Design tokens, not scattered constants.** Colours are a
`ThemeExtension` that also feeds the `ColorScheme`, so framework widgets
pick up the right colours automatically and theme changes animate. The
font is part of the theme and switches with the language (Readex Pro for
Arabic, Outfit for English, both bundled for offline use). No
`flutter_screenutil`: sizes are fixed design tokens, responsiveness comes
from flexible layout, a maximum content width, and respecting the system
text scale.

**An entitlements seam.** A small `Entitlements` interface (today:
everything unlocked, no habit limit) is checked where a limit would
apply, so a future premium tier does not require rewriting the form.

## The hard parts

### RTL that is actually right

Every padding, alignment, and radius uses the directional variants, so
the Arabic UI is a true mirror — including the dotted timeline beside
the habit cards and the direction of the week-strip swipe. Digits were
subtler: `intl`'s defaults for `ar` vary by version and region, so the
app pins digit behaviour explicitly and offers Latin (123) or
Arabic-Indic (١٢٣) digits as a setting. The one place that ignored the
setting was the stock Material time picker, which formats from
`MaterialLocalizations` alone; handing it the `ar_EG` locale when
Arabic-Indic digits are chosen fixed it without a custom picker, and
typed input still parses because the picker reads localized numbers
back. User-entered text is never passed through the digit converter — a
habit name stays exactly as typed. Arabic plurals use all six ICU forms.

### Streak and freeze logic

A streak counts consecutive *due* days, not calendar days: rest days are
neutral, today is never counted as missed while it is still open, and a
partial day counts as missed once it passes. The freeze is earned —
one per 7 completed due days in a run, at most 2 stored — and spent
automatically on a missed day, which keeps the run alive without
extending it. Instead of a freeze table, the whole status is computed by
replaying the habit's history, so the streak, the freeze count, the
frozen days in the heatmap, and the statistics can never disagree. The
replay is covered by scenario tests plus invariant checks over hundreds
of randomized histories (for example: longest streak is never below the
current one). One documented limit: editing a habit's schedule re-judges
its whole history; a schedule history is planned future work.

### Notifications

Each habit can have a daily reminder. A planner in the domain decides
what *should* be scheduled; a scheduler diffs that against what the
system holds and only changes the difference, so editing one habit does
not churn every alarm. Sync runs at startup and after changes, reminders
return after reboot, notification text follows the app language, and
tapping one opens Today. Permission is asked at the moment the user
turns a reminder on — never in onboarding — and if scheduling fails, the
Today screen says so with a retry instead of failing silently. Verified
on an emulator, including after reboot; physical-device behaviour
(exact-alarm permission, battery restrictions) is still to be confirmed.

### Glass without jank

The floating navigation bar, sheets, dialogs, and menus use a
translucent blurred material. The pub.dev glass packages turned out to
be thin wrappers around `BackdropFilter`, so Evolo uses the framework
widget directly. Glass is restricted to floating surfaces — never
scrolling cards — and the heatmap sits behind a `RepaintBoundary`.
Performance was measured rather than assumed: replaying five years of
history for ten habits takes roughly 150–230 ms on the development
machine (a lab number, not a phone), bounded by a timing test, and one
tap produces exactly one state emission.

### Accessibility contrast

The reference design's orange with white text measures 2.67:1 — a fail.
Evolo uses dark brown text on orange (5.64:1), a darker orange for text
on light backgrounds, and darkened statistic bars and heatmap shades.
Colour pairs are asserted against WCAG ratios in the test suite (4.5:1
text, 3:1 components). Where a target was mathematically out of reach —
the lightest heatmap shades cannot reach 3:1 while keeping the steps
between shades distinguishable — each empty day got its own outlined
square instead, and the trade-off is documented in the tokens. State is
never carried by colour alone: check-ins have icons and counts, the
"at risk" warning has text, and the heatmap exposes previous/next-day
actions to screen readers. All animation respects Reduce Motion.

## What I learned

- **Decide the rules before the screens.** Writing the streak rules as
  pure functions first made every later screen — Today, statistics,
  heatmap — a rendering of the same truth.
- **A design reference is a starting point, not a spec.** Colours were
  sampled from it, then changed where contrast, dark mode, or RTL
  demanded; the designer's artwork was never copied.
- **No dead buttons.** Shipping the reminder card only together with
  working notifications kept the app honest at every step.
- **Tests are the safety net for refactoring.** Strict lints
  (`very_good_analysis`) plus a large suite made late changes — glass
  surfaces, motion, contrast fixes — routine instead of risky.
- **Document the limits.** Schedule history, import, iOS, and a
  physical-device pass are written down as known gaps rather than
  discovered later.

## Results

- A complete, offline habit tracker: onboarding, Today, all habits,
  statistics, habit details with heatmap, reminders, profile and
  settings, and JSON export.
- Arabic (RTL) and English (LTR), light/dark/system themes, 201
  localization keys kept in parity by test.
- 1,241 automated tests, all passing, with `flutter analyze` clean
  under strict lints — covering domain rules, database migrations,
  Cubits, widgets in both languages and themes, contrast ratios, and
  performance bounds.
- Screenshots and a walkthrough rendered from the real screens, plus
  this case study and a full README, so the project can be evaluated
  without running it.
