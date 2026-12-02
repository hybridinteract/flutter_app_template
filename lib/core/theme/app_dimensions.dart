abstract final class AppDimensions {
  // Padding & Margin
  static const double spacingXxs = 2.0;
  static const double spacingXs = 4.0;
  static const double spacingSm = 8.0;
  static const double spacingMd = 16.0;
  static const double spacingLg = 24.0;
  static const double spacingXl = 32.0;
  static const double spacingXxl = 48.0;

  // Border Radius
  static const double radiusXs = 4.0;
  static const double radiusSm = 8.0;
  static const double radiusMd = 12.0;
  static const double radiusLg = 16.0;
  static const double radiusXl = 24.0;
  static const double radiusFull = 999.0;

  // Heights & Sizes
  static const double buttonHeight = 48.0;
  static const double buttonHeightSm = 36.0;
  static const double inputHeight = 52.0;
  static const double iconXs = 16.0;
  static const double iconSm = 20.0;
  static const double iconMd = 24.0;
  static const double iconLg = 32.0;

  // Lists
  /// `AppPaginatedList` asks for the next page when the user is this close
  /// (logical pixels) to the end of the list.
  static const double loadMoreTriggerOffset = 300.0;

  // Elevation
  static const double elevationNone = 0.0;
  static const double elevationLow = 2.0;
  static const double elevationMedium = 4.0;
  static const double elevationHigh = 8.0;

  // Shared widgets (core/widgets)
  /// Width of the action button under `AppEmptyWidget` and `AppErrorWidget`.
  static const double stateActionButtonWidth = 160.0;

  /// Default stroke of the `AppLoader` spinner.
  static const double loaderStrokeWidth = 3.0;

  // Feature: auth
  /// Widest the login, register and verify-email forms grow on large screens.
  static const double authFormMaxWidth = 480.0;

  // Feature: home
  /// Widest the home content grows on large screens.
  static const double homeContentMaxWidth = 800.0;

  /// Radius of the signed-in user's avatar on the home screen.
  static const double homeAvatarRadius = 30.0;

  /// Font size of the initial inside the home avatar.
  static const double homeAvatarFontSize = 24.0;
}
