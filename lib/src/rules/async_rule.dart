import 'dart:async';
import 'package:async/async.dart';
import '../core/field_key.dart';

/// An async validation rule with debounce and cancellation.
///
/// ```dart
/// Rules.async(
///   (value) async {
///     final taken = await api.checkEmail(value);
///     return taken ? 'Email already registered' : null;
///   },
///   debounce: Duration(milliseconds: 500),
///   dependsOn: [RegisterFields.accountType],
/// )
/// ```
final class AsyncRule {
  final Future<String?> Function(dynamic value) validator;
  final Duration debounce;
  final Duration timeout;

  /// Fields that trigger revalidation of this field when they change.
  /// Fixes Bug 21 — cross-field async dependency.
  final List<FieldKey<dynamic>> dependsOn;

  CancelableOperation<String?>? _operation;
  Timer? _debounceTimer;

  AsyncRule({
    required this.validator,
    this.debounce = const Duration(milliseconds: 400),
    this.timeout = const Duration(seconds: 10),
    this.dependsOn = const [],
  });

  /// Runs the async validator with debounce and cancellation.
  ///
  /// Returns null if valid, error message if invalid.
  /// Returns null if cancelled by a newer call.
  Future<String?> run(dynamic value, int version, int Function() currentVersion) async {
    // Cancel previous debounce timer
    _debounceTimer?.cancel();

    // Cancel previous in-flight operation — Bug 07
    await _operation?.cancel();

    final completer = Completer<String?>();

    _debounceTimer = Timer(debounce, () async {
      // Version check — stale result guard — Bug 07
      if (version != currentVersion()) {
        if (!completer.isCompleted) completer.complete(null);
        return;
      }

      _operation = CancelableOperation.fromFuture(
        _runWithTimeout(value),
        onCancel: () {
          if (!completer.isCompleted) completer.complete(null);
        },
      );

      final result = await _operation?.valueOrCancellation(null);

      // Final version check before writing result
      if (version != currentVersion()) {
        if (!completer.isCompleted) completer.complete(null);
        return;
      }

      if (!completer.isCompleted) completer.complete(result);
    });

    return completer.future;
  }

  Future<String?> _runWithTimeout(dynamic value) async {
    try {
      final result = await validator(value).timeout(
        timeout,
        onTimeout: () => 'Validation timed out. Please try again.',
      );
      // Bug 20 — normalize empty string to null
      return (result?.isEmpty ?? true) ? null : result;
    } catch (_) {
      // Bug 42 — async exception never crashes form
      return 'Validation failed. Please try again.';
    }
  }

  /// Cancels any pending debounce or in-flight operation.
  /// Called by SmartFormController on reset() or dispose().
  void cancel() {
    _debounceTimer?.cancel();
    _debounceTimer = null;
    _operation?.cancel();
    _operation = null;
  }
}