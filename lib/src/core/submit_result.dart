/// Result of a form submission attempt.
///
/// ```dart
/// switch (await form.submit()) {
///   case SubmitSuccess():            context.go('/home');
///   case SubmitInvalid():            break;
///   case SubmitFailed(:final error): showError(error);
///   case SubmitTimeout():            showError('Timed out');
/// }
/// ```
sealed class SubmitResult {
  const SubmitResult();
}

final class SubmitSuccess extends SubmitResult {
  const SubmitSuccess() : super();
}

final class SubmitInvalid extends SubmitResult {
  const SubmitInvalid() : super();
}

final class SubmitFailed extends SubmitResult {
  final Object error;
  final StackTrace stackTrace;
  const SubmitFailed(this.error, this.stackTrace) : super();
}

final class SubmitTimeout extends SubmitResult {
  const SubmitTimeout() : super();
}