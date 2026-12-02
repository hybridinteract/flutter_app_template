---
trigger: glob
globs: "lib/features/**/views/**, lib/core/widgets/**"
description: Views & UI Rules
---
# Views & UI Rules

- Import Material from `package:material_ui/material_ui.dart` (and Cupertino from `package:cupertino_ui/cupertino_ui.dart`). `package:flutter/material.dart` and `flutter/cupertino.dart` are deprecated since Flutter 3.47 and fail `flutter analyze --fatal-infos`.
- Views hold zero business logic and zero API, service or repository calls.
- Views interact with their feature only through BLoC events and `BlocBuilder` / `BlocListener` / `BlocConsumer`:
  - `BlocBuilder` to rebuild UI, `BlocListener` for side effects (navigation, snackbars), `BlocConsumer` for both.
- Read BLoCs with `context.read<XBloc>()`; never create them in a view or call `getIt` from a view. They are provided by the route (`<feature>_routes.dart`) or the app (`lib/app/app.dart`).
- Handle every state: loading (`AppLoader`), error (`AppErrorWidget` with retry), empty (`AppEmptyWidget`) and success.
- Show a failure as `l10n.failureMessage(state.failure, fallback: l10n.<feature>XFailed)` (server text, else ARB text for the failure type; errors.md). Never show `failure.message`: it is English, for logs. The audit fails on it.
- Reuse `core/widgets/`; do not duplicate them. Feature-only widgets go in `views/widgets/` (when to promote one: clean-code.md):
  - `AppButton`, `AppTextField`: buttons and form fields.
  - `AppLoader`, `AppErrorWidget`, `AppEmptyWidget`: loading, error (with retry) and empty states.
  - `AppNetworkImage`: every image from a URL (cached, decoded at display size).
  - `AppSvg`: every bundled SVG (`color` tints it; decorative unless `semanticLabel` is set).
  - `AppLottie`: every bundled Lottie animation (own `RepaintBoundary`; decorative unless `semanticLabel` is set).
  - `AppPaginatedList`: lists fed by a paginated API (infinite scroll, pull-to-refresh, load-more footer).
  - `AppConfirmDialog.show(...)`: yes/no before destructive actions; returns `Future<bool>`.
  - `Debouncer` (`core/utils/`): search and filter input.
- No hardcoded colors, sizes or spacing: use `Theme.of(context)` / `context.colorScheme` / `context.textTheme` and `AppDimensions` (see "Sizes, spacing and breakpoints" below).
  - Colors: `context.colorScheme`; a brand or status color the scheme lacks (success, warning) goes in `AppColors`. The audit fails on `Color(...)`, `Color.fromARGB/fromRGBO` and `Colors.x` in views (`Colors.transparent` is allowed).
  - Durations: animations and transitions use `AppDurations` (`fast`, `medium`, `slow`, or a named one added there); non-motion timings (debounce, timeouts) use `AppConstants`. The audit fails on `Duration(milliseconds: 300)` in views (`Duration.zero` is allowed).
- No hardcoded user-facing text: add the key to `lib/core/l10n/arb/app_en.arb` (prefixed by feature: `auth*`, `home*`, `common*` ...), run `flutter gen-l10n`, and read it with `context.l10n.key` (`final l10n = context.l10n;` at the top of `build`). The audit fails on a string with letters in `Text(...)` or a text argument (`label`, `hintText`, `title`, `message`, `tooltip` ...), fallbacks in `??` and ternaries included; strings of only interpolation and symbols (`'$count •'`) are fine.
- Pass localized messages to `Validators` (e.g. `Validators.email(v, requiredMessage: l10n.validationEmailRequired, message: l10n.validationEmailInvalid)`).
- Navigate with `context.go` / `context.push` and `RouteNames` constants only.
- Responsive: Compact phone < 360, Mobile < 600, Tablet 600–1023, Desktop ≥ 1024 (`ScreenBreakpoints`, `ResponsiveLayout`). No fixed screen widths or heights.
- `ListTile.trailing` has a capped height: keep it to one line (move chips/extra lines into `subtitle`).
- Rebuilds, lists, disposing controllers: performance.md.

## Sizes, spacing and breakpoints
`tool/check_architecture.dart` enforces this: it fails on a raw size in a view or in `core/widgets/`.
- No number literals for a width, height, size, padding, gap, radius, elevation, stroke, shadow blur/offset or font size. Every one is a named constant in `AppDimensions`.
- A screen-width cutoff (`width < 360`) is a constant in `ScreenBreakpoints` with an `isX(width)` helper (e.g. `ScreenBreakpoints.isCompact(width)`), never a number in a view.
- No offsets on a constant (`AppDimensions.spacingSm + 2`): a value that is not on the scale gets its own named constant. Proportions are fine (`iconLg * 2`, `avatarSize / 2`).
- Per-size variants (`compact ? 10.0 : 12.0`) are constants too: `fooCompact`, `foo`, `fooWide`.
- Name a constant by what it is for, give it a `///` comment and put it in its feature's section of `AppDimensions`. Reuse an existing constant only when its meaning matches, not just its number.
- The audit treats `width`, `height`, `size`, `radius`, `elevation`, `gap`, `left`/`top`/`right`/`bottom`, `horizontal`/`vertical` and any name ending in `Size`, `Width`, `Height`, `Radius`, `Spacing`, `Padding`, `Gap`, `Elevation`, `Extent`, `Indent` or `Thickness` (`tileSize = 158.0`) as a size, except item counts like `pageSize`.
- Exempt: `0`, and ratios that are not sizes (alpha, opacity, gradient stops, `TextStyle.height`, slide fractions, `flex`, `maxLines`).

## Design and reference parity
- If the project has a reference (web app, Figma, spec), every screen carries every feature of the matching reference page. Before calling a screen done, list the reference's features, port all of them, and end with a reference-vs-app table (✅ / ❌ with reason). Say what is hardcoded and what comes from the API.
- Use the reference's own terms in ARB strings, not a rewording.
- Production polish, mobile-first and compact: small avatars, compact chips, cards over big tiles, bottom sheets for pickers and filters, controls where users expect them. Text-scale safe and responsive.
