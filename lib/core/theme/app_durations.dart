/// Motion timings for animations and transitions in views
/// (`AnimatedContainer`, `AnimatedSwitcher`, page and sheet transitions).
///
/// Views never write `Duration(milliseconds: ...)`; the architecture check
/// fails on it. Pick the closest step, or add a named one here with a `///`
/// comment. Timings that are not motion (search debounce, network timeouts)
/// live in `AppConstants`.
abstract final class AppDurations {
  /// Small state changes: a checkbox, a chip, a color or icon swap.
  static const Duration fast = Duration(milliseconds: 150);

  /// Most transitions: expanding a card, switching content, fading in.
  static const Duration medium = Duration(milliseconds: 300);

  /// Large movements: full-screen or sheet transitions, onboarding.
  static const Duration slow = Duration(milliseconds: 500);
}
