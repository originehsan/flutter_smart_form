/// Customizable error messages for all built-in rules.
///
/// Pass to [SmartFormController] to override default messages globally:
/// ```dart
/// SmartFormController(
///   messages: SmartFormMessages(
///     required: 'this field is must',
///     email: 'enter vaild email',
///   ),
/// )
/// ```
final class SmartFormMessages {
  // ── Zero-arg rules ─────────────────────────────────────────
  final String required;
  final String email;
  final String url;
  final String noSpaces;
  final String alphanumeric;
  final String phone;
  final String indianPhone;
  final String integer;
  final String decimal;
  final String positive;
  final String negative;
  final String pan;
  final String pincode;
  final String date;
  final String luhn;

  // ── Parameterized rules — functions with value ──────────────
  final String Function(int min) minLength;
  final String Function(int max) maxLength;
  final String Function(num min) min;
  final String Function(num max) max;
  final String Function(num min, num max) range;
  final String Function(int years) minAge;
  final String Function(int years) maxAge;
  final String mustMatch;
  final String notSameAs;
  final String asyncTimeout;
  final String asyncFailed;

  const SmartFormMessages({
    this.required    = 'This field is required',
    this.email       = 'Enter a valid email address',
    this.url         = 'Enter a valid URL',
    this.noSpaces    = 'No spaces allowed',
    this.alphanumeric = 'Only letters and numbers allowed',
    this.phone       = 'Enter a valid phone number',
    this.indianPhone = 'Enter a valid 10-digit mobile number',
    this.integer     = 'Enter a valid integer',
    this.decimal     = 'Enter a valid number',
    this.positive    = 'Must be a positive number',
    this.negative    = 'Must be a negative number',
    this.pan         = 'Enter a valid PAN number',
    this.pincode     = 'Enter a valid 6-digit pincode',
    this.date        = 'Enter a valid date',
    this.luhn        = 'Enter a valid card number',
    this.mustMatch   = 'Values do not match',
    this.notSameAs   = 'Must be different from current value',
    this.asyncTimeout = 'Validation timed out. Please try again.',
    this.asyncFailed  = 'Validation failed. Please try again.',
    String Function(int min)? minLength,
    String Function(int max)? maxLength,
    String Function(num min)? min,
    String Function(num max)? max,
    String Function(num min, num max)? range,
    String Function(int years)? minAge,
    String Function(int years)? maxAge,
  })  : minLength = minLength ?? _defaultMinLength,
        maxLength = maxLength ?? _defaultMaxLength,
        min       = min       ?? _defaultMin,
        max       = max       ?? _defaultMax,
        range     = range     ?? _defaultRange,
        minAge    = minAge    ?? _defaultMinAge,
        maxAge    = maxAge    ?? _defaultMaxAge;
}

// ── Default message functions ──────────────────────────────────

String _defaultMinLength(int min) => 'Minimum $min characters required';
String _defaultMaxLength(int max) => 'Maximum $max characters allowed';
String _defaultMin(num min)       => 'Minimum value is $min';
String _defaultMax(num max)       => 'Maximum value is $max';
String _defaultRange(num min, num max) => 'Must be between $min and $max';
String _defaultMinAge(int years)  => 'Minimum age is $years years';
String _defaultMaxAge(int years)  => 'Maximum age is $years years';