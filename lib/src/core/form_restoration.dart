/// Configures automatic draft saving to device storage.
///
/// Sensitive fields are never persisted regardless of config.
///
/// ```dart
/// SmartFormController(
///   autoSave: AutoSave(key: 'student_registration'),
///   fields: {...},
/// )
/// ```
final class AutoSave {
  /// Unique key used to store and retrieve the draft.
  final String key;

  /// How long to wait after last change before saving.
  /// Prevents saving on every keystroke.
  final Duration debounce;

  /// Whether to restore saved values on controller init.
  final bool restoreOnInit;

  const AutoSave({
    required this.key,
    this.debounce = const Duration(seconds: 2),
    this.restoreOnInit = true,
  });
}