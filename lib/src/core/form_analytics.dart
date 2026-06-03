import 'field_key.dart';

/// Analytics callbacks for form lifecycle events.
///
/// All callbacks are optional. Pass only what you need.
///
/// ```dart
/// SmartFormController(
///   analytics: FormAnalytics(
///     onSubmitSuccess: () => Firebase.logEvent('form_submitted'),
///     onFormAbandoned: (filled, total) =>
///         Firebase.logEvent('form_abandoned', {'completion': filled / total}),
///   ),
/// )
/// ```
final class FormAnalytics {
  /// Called when user focuses a field.
  final void Function(FieldKey<dynamic> field)? onFieldFocused;

  /// Called when user leaves a field.
  /// [hasError] is true if field currently has a validation error.
  final void Function(FieldKey<dynamic> field, bool hasError)? onFieldBlurred;

  /// Called when a field fails validation.
  final void Function(FieldKey<dynamic> field, String error)?
      onValidationFailed;

  /// Called when submit button is tapped — before validation runs.
  final void Function()? onSubmitAttempted;

  /// Called when submit fails validation.
  /// [failedFields] contains all fields with errors.
  final void Function(List<FieldKey<dynamic>> failedFields)?
      onSubmitValidationFailed;

  /// Called when [onSubmit] completes without error.
  final void Function()? onSubmitSuccess;

  /// Called when [onSubmit] throws an error.
  final void Function(Object error)? onSubmitFailed;

  /// Called when form is disposed with unsaved changes.
  /// [filledCount] — number of fields with a value.
  /// [totalCount]  — total number of fields in form.
  final void Function(int filledCount, int totalCount)? onFormAbandoned;

  /// Called on submit or abandon with total time spent on form.
  /// Timer starts on first field focus.
  final void Function(Duration duration)? onFormDuration;

  const FormAnalytics({
    this.onFieldFocused,
    this.onFieldBlurred,
    this.onValidationFailed,
    this.onSubmitAttempted,
    this.onSubmitValidationFailed,
    this.onSubmitSuccess,
    this.onSubmitFailed,
    this.onFormAbandoned,
    this.onFormDuration,
  });
}