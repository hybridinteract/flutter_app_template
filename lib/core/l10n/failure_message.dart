import '../error/failure.dart';
import 'generated/app_localizations.dart';

/// Turns a [Failure] into text for the user, in the user's language.
///
/// Use it wherever a view shows an error (snackbar, `AppErrorWidget`):
/// `l10n.failureMessage(state.failure, fallback: l10n.productLoadFailed)`.
/// BLoCs put the [Failure] in their failure state, never a string, because
/// they have no `BuildContext` to localize with.
extension FailureMessage on AppLocalizations {
  /// The backend's own message when it sent one (written for users), else
  /// the localized text for the failure's type, else [fallback] (also used
  /// when [failure] is null, i.e. an unexpected error).
  String failureMessage(Failure? failure, {required String fallback}) {
    final serverMessage = failure?.serverMessage?.trim();
    if (serverMessage != null && serverMessage.isNotEmpty) return serverMessage;
    return switch (failure) {
      NetworkFailure() => errorNetwork,
      AuthenticationFailure() => errorSessionExpired,
      ForbiddenFailure() => errorForbidden,
      NotFoundFailure() => errorNotFound,
      ValidationFailure() => errorValidation,
      ConflictFailure() => errorConflict,
      RateLimitFailure() => errorRateLimit,
      ServerFailure() => errorServer,
      ServerUnavailableFailure() => errorServiceUnavailable,
      _ => fallback,
    };
  }
}
