import 'package:app_template/core/error/failure.dart';
import 'package:app_template/core/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));
  const fallback = 'Login failed.';

  group('failureMessage', () {
    test("shows the backend's own message when it sent one", () {
      const failure = AuthenticationFailure(
        serverMessage: 'Invalid email or password.',
      );
      expect(
        l10n.failureMessage(failure, fallback: fallback),
        'Invalid email or password.',
      );
    });

    test('shows the localized text for the failure type otherwise', () {
      expect(
        l10n.failureMessage(const NetworkFailure(), fallback: fallback),
        l10n.errorNetwork,
      );
    });

    test('shows the fallback for unexpected or missing failures', () {
      expect(
        l10n.failureMessage(const UnexpectedFailure(), fallback: fallback),
        fallback,
      );
      expect(l10n.failureMessage(null, fallback: fallback), fallback);
    });
  });
}
