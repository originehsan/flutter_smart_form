import 'package:flutter/services.dart';

/// Haptic feedback intensity for a form event.
enum SmartHapticType {
  light,
  medium,
  heavy,
  selection,
  none,
}

/// Configures haptic feedback for form lifecycle events.
///
/// ```dart
/// SmartFormController(
///   haptics: const FormHaptics(),
///   fields: {...},
/// )
/// ```
final class FormHaptics {
  final SmartHapticType onValidationError;
  final SmartHapticType onSubmitSuccess;
  final SmartHapticType onSubmitError;
  final SmartHapticType onSubmitTimeout;

  const FormHaptics({
    this.onValidationError = SmartHapticType.light,
    this.onSubmitSuccess   = SmartHapticType.medium,
    this.onSubmitError     = SmartHapticType.heavy,
    this.onSubmitTimeout   = SmartHapticType.heavy,
  });

  /// Disables all haptic feedback.
  const FormHaptics.silent()
      : onValidationError = SmartHapticType.none,
        onSubmitSuccess   = SmartHapticType.none,
        onSubmitError     = SmartHapticType.none,
        onSubmitTimeout   = SmartHapticType.none;

  /// Triggers haptic for [type].
  /// No-op when [type] is [SmartHapticType.none].
  static Future<void> trigger(SmartHapticType type) async {
    switch (type) {
      case SmartHapticType.light:
        await HapticFeedback.lightImpact();
      case SmartHapticType.medium:
        await HapticFeedback.mediumImpact();
      case SmartHapticType.heavy:
        await HapticFeedback.heavyImpact();
      case SmartHapticType.selection:
        await HapticFeedback.selectionClick();
      case SmartHapticType.none:
        break;
    }
  }
}