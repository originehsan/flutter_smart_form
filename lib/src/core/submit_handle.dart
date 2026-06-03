import 'package:meta/meta.dart';
import 'field_key.dart';

/// Safe handle passed to [onSubmit] for post-submit mutations.
///
/// Always check [isCancelled] before navigation or side effects.
final class SubmitHandle {
  bool _cancelled = false;

  final void Function(FieldKey<dynamic> field, String message) _setFieldError;
  final void Function(String message) _setFormError;

  /// Created only by [SmartFormController].
  @internal
  SubmitHandle.create({
    required void Function(FieldKey<dynamic> field, String message) setFieldError,
    required void Function(String message) setFormError,
  })  : _setFieldError = setFieldError,
        _setFormError = setFormError;

  /// True when form was disposed or route was popped mid-submit.
  bool get isCancelled => _cancelled;

  /// Sets error on a specific field. No-op if cancelled.
  void setError(FieldKey<dynamic> field, String message) {
    if (_cancelled) return;
    try {
      _setFieldError(field, message);
    } catch (_) {}
  }

  /// Sets a form-level error. No-op if cancelled.
  void setFormError(String message) {
    if (_cancelled) return;
    try {
      _setFormError(message);
    } catch (_) {}
  }

  @internal
  void cancel() => _cancelled = true;
}