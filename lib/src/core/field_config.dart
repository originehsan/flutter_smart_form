/// Controls when validation runs on a field.
enum ValidateOn {
  /// Validates on every keystroke.
  onChange,

  /// Validates when field loses focus.
  onBlur,

  /// Validates only on form submit.
  onSubmit,

  /// No errors while typing first time.
  /// Live validation after first blur. Best UX default.
  onChangeAfterBlur,
}

/// Controls password visibility behavior.
enum ObscureMode {
  /// Plain text field.
  none,

  /// Always obscured — no toggle button.
  permanent,

  /// Obscured with show/hide toggle button.
  toggle,
}

/// Validation and security config for a single form field.
///
/// Owns only validation logic — no UI concerns.
///
/// ```dart
/// StudentFields.email: FieldConfig(
///   rules: [Rules.required, Rules.email],
///   validateOn: ValidateOn.onChangeAfterBlur,
/// ),
/// ```
final class FieldConfig {
  final List<dynamic> rules;
  final ValidateOn validateOn;
  final ObscureMode obscure;
  final bool sensitive;
  final int hardMaxLength;

  const FieldConfig({
    this.rules = const [],
    this.validateOn = ValidateOn.onChangeAfterBlur,
    this.obscure = ObscureMode.none,
    this.sensitive = false,
    this.hardMaxLength = 10000,
  });
}


/// Tracks form submission phase.
enum SubmitPhase {
  idle,
  validating,
  submitting,
}

/// Keyboard type hint returned by validation rules.
enum RuleKeyboardHint { text, email, phone, number, decimal }