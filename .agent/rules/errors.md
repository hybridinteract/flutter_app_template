---
trigger: glob
globs: "lib/features/**/repositories/**, lib/core/error/**"
description: Error Handling Rules
---
# Error Handling Rules

- Every repository method wraps its body in `try { ... } catch (e) { throw mapExceptionToFailure(e); }`.
- Only typed `Failure`s (`NetworkFailure`, `AuthenticationFailure`, `ValidationFailure`, `ServerFailure`, ...) leave a repository. Raw Dio, socket, parsing or storage exceptions never reach BLoCs or UI.
- `mapExceptionToFailure` (`core/error/failure.dart`) is the single mapping point. Never build user messages from `e.toString()` or Dio's `error.message`.
- User-facing messages are friendly and actionable ("No internet connection", "Session expired"). Server-provided `message` fields may be shown because the backend writes them for users.
- No empty catch blocks. An intentional fallback (e.g. remote logout failing while local sign-out must still happen) catches the narrowest type possible and carries a comment explaining why it is safe to ignore.
- Technical details (stack traces, raw payloads) go to `CrashReportingService`, never to the UI.
- `Failure.message` is English, for logs and crash reports only. `serverMessage` holds the text the backend wrote for the user (null when the app made the message up). Views show errors only through `l10n.failureMessage(failure, fallback: l10n.<feature>XFailed)` (`core/l10n/failure_message.dart`): the server's text, else the ARB text for the failure type, else the screen's fallback. A new `Failure` type that needs its own text gets an ARB key and a case there.
