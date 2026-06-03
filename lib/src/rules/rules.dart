// ignore_for_file: unused_element_parameter
import 'package:characters/characters.dart';
import 'package:email_validator/email_validator.dart';
import '../core/field_key.dart';
import '../core/field_config.dart';
import '../core/form_values.dart';
import 'async_rule.dart';

export 'async_rule.dart' show AsyncRule;

/// Base class for all validation rules.
abstract class Rule {
  const Rule();
  String? validate(dynamic value, FormValues values);

  /// Hints the keyboard type for this rule.
  /// Widgets use this to infer [TextInputType] automatically.
  RuleKeyboardHint get keyboardHint => RuleKeyboardHint.text;
}

String _sanitize(String value) => value
    .replaceAll(RegExp(r'[\u200B\u200C\u200D\uFEFF]'), '')
    .replaceAll(RegExp(r'[\u200E\u200F\u202A-\u202E\u2066-\u2069]'), '');

class _RequiredRule extends Rule {
  const _RequiredRule();
  @override
  String? validate(dynamic value, FormValues values) {
    if (value == null) return 'This field is required';
    if (value is String) {
      return _sanitize(value).trim().isEmpty ? 'This field is required' : null;
    }
    if (value is Iterable) return value.isEmpty ? 'This field is required' : null;
    return null;
  }
}

class _EmailRule extends Rule {
  const _EmailRule();
  @override
  RuleKeyboardHint get keyboardHint => RuleKeyboardHint.email;
  @override
  String? validate(dynamic value, FormValues values) {
    if (value == null || (value as String).isEmpty) return null;
    return EmailValidator.validate(value) ? null : 'Enter a valid email address';
  }
}

class _UrlRule extends Rule {
  const _UrlRule();
  static final _regex = RegExp(
    r'^(https?:\/\/)?([\w-]+\.)+[\w-]{2,}(\/\S*)?$',
    caseSensitive: false,
  );
  @override
  String? validate(dynamic value, FormValues values) {
    if (value == null || (value as String).isEmpty) return null;
    return _regex.hasMatch(value) ? null : 'Enter a valid URL';
  }
}

class _NoSpacesRule extends Rule {
  const _NoSpacesRule();
  @override
  String? validate(dynamic value, FormValues values) {
    if (value == null || (value as String).isEmpty) return null;
    return value.contains(' ') ? 'No spaces allowed' : null;
  }
}

class _AlphanumericRule extends Rule {
  const _AlphanumericRule();
  static final _regex = RegExp(r'^[a-zA-Z0-9]+$');
  @override
  String? validate(dynamic value, FormValues values) {
    if (value == null || (value as String).isEmpty) return null;
    return _regex.hasMatch(value) ? null : 'Only letters and numbers allowed';
  }
}

class _PhoneRule extends Rule {
  const _PhoneRule();
  @override
  RuleKeyboardHint get keyboardHint => RuleKeyboardHint.phone;
  static final _regex = RegExp(r'^\+?[\d\s\-().]{7,15}$');
  @override
  String? validate(dynamic value, FormValues values) {
    if (value == null || (value as String).isEmpty) return null;
    return _regex.hasMatch(value) ? null : 'Enter a valid phone number';
  }
}

class _IndianPhoneRule extends Rule {
  const _IndianPhoneRule();
  @override
  RuleKeyboardHint get keyboardHint => RuleKeyboardHint.phone;
  static final _regex = RegExp(r'^[6-9]\d{9}$');
  @override
  String? validate(dynamic value, FormValues values) {
    if (value == null || (value as String).isEmpty) return null;
    final digits = value.replaceAll(RegExp(r'\D'), '');
    return _regex.hasMatch(digits) ? null : 'Enter a valid 10-digit mobile number';
  }
}

class _IntegerRule extends Rule {
  const _IntegerRule();
  @override
  RuleKeyboardHint get keyboardHint => RuleKeyboardHint.number;
  @override
  String? validate(dynamic value, FormValues values) {
    if (value == null || value.toString().isEmpty) return null;
    return int.tryParse(value.toString()) != null ? null : 'Enter a valid integer';
  }
}

class _DecimalRule extends Rule {
  const _DecimalRule();
  @override
  RuleKeyboardHint get keyboardHint => RuleKeyboardHint.decimal;
  @override
  String? validate(dynamic value, FormValues values) {
    if (value == null || value.toString().isEmpty) return null;
    return double.tryParse(value.toString()) != null ? null : 'Enter a valid number';
  }
}

class _PositiveRule extends Rule {
  const _PositiveRule();
  @override
  RuleKeyboardHint get keyboardHint => RuleKeyboardHint.number;
  @override
  String? validate(dynamic value, FormValues values) {
    if (value == null) return null;
    final n = num.tryParse(value.toString());
    if (n == null) return 'Enter a valid number';
    return n > 0 ? null : 'Must be a positive number';
  }
}

class _NegativeRule extends Rule {
  const _NegativeRule();
  @override
  RuleKeyboardHint get keyboardHint => RuleKeyboardHint.number;
  @override
  String? validate(dynamic value, FormValues values) {
    if (value == null) return null;
    final n = num.tryParse(value.toString());
    if (n == null) return 'Enter a valid number';
    return n < 0 ? null : 'Must be a negative number';
  }
}

class _PanRule extends Rule {
  const _PanRule();
  static final _regex = RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]$');
  @override
  String? validate(dynamic value, FormValues values) {
    if (value == null || (value as String).isEmpty) return null;
    return _regex.hasMatch(value.toUpperCase()) ? null : 'Enter a valid PAN number';
  }
}

class _PincodeRule extends Rule {
  const _PincodeRule();
  @override
  RuleKeyboardHint get keyboardHint => RuleKeyboardHint.number;
  static final _regex = RegExp(r'^[1-9][0-9]{5}$');
  @override
  String? validate(dynamic value, FormValues values) {
    if (value == null || (value as String).isEmpty) return null;
    return _regex.hasMatch(value) ? null : 'Enter a valid 6-digit pincode';
  }
}

class _DateRule extends Rule {
  const _DateRule();
  @override
  String? validate(dynamic value, FormValues values) {
    if (value == null) return null;
    if (value is DateTime) return null;
    if (value is String && value.isEmpty) return null;
    return DateTime.tryParse(value.toString()) != null ? null : 'Enter a valid date';
  }
}

class _LuhnRule extends Rule {
  const _LuhnRule();
  @override
  RuleKeyboardHint get keyboardHint => RuleKeyboardHint.number;
  @override
  String? validate(dynamic value, FormValues values) {
    if (value == null || (value as String).isEmpty) return null;
    final digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return 'Enter a valid card number';
    return _luhnCheck(digits) ? null : 'Enter a valid card number';
  }

  bool _luhnCheck(String number) {
    int sum = 0;
    bool alternate = false;
    for (int i = number.length - 1; i >= 0; i--) {
      int digit = int.parse(number[i]);
      if (alternate) {
        digit *= 2;
        if (digit > 9) digit -= 9;
      }
      sum += digit;
      alternate = !alternate;
    }
    return sum % 10 == 0;
  }
}

class _MinLengthRule extends Rule {
  final int min;
  final String? message;
  const _MinLengthRule(this.min, {this.message})
      : assert(min >= 0, 'min cannot be negative');
  @override
  String? validate(dynamic value, FormValues values) {
    if (value == null || (value as String).isEmpty) return null;
    final length = _sanitize(value).characters.length;
    return length >= min ? null : message ?? 'Minimum $min characters required';
  }
}

class _MaxLengthRule extends Rule {
  final int max;
  final String? message;
  const _MaxLengthRule(this.max, {this.message})
      : assert(max > 0, 'max must be greater than 0');
  @override
  String? validate(dynamic value, FormValues values) {
    if (value == null || (value as String).isEmpty) return null;
    final length = _sanitize(value).characters.length;
    return length <= max ? null : message ?? 'Maximum $max characters allowed';
  }
}

class _MinRule extends Rule {
  final num min;
  final String? message;
  const _MinRule(this.min, {this.message});
  @override
  String? validate(dynamic value, FormValues values) {
    if (value == null) return null;
    final n = num.tryParse(value.toString());
    if (n == null) return 'Enter a valid number';
    return n >= min ? null : message ?? 'Minimum value is $min';
  }
}

class _MaxRule extends Rule {
  final num max;
  final String? message;
  const _MaxRule(this.max, {this.message});
  @override
  String? validate(dynamic value, FormValues values) {
    if (value == null) return null;
    final n = num.tryParse(value.toString());
    if (n == null) return 'Enter a valid number';
    return n <= max ? null : message ?? 'Maximum value is $max';
  }
}

class _RangeRule extends Rule {
  final num min;
  final num max;
  final String? message;
  const _RangeRule(this.min, this.max, {this.message})
      : assert(min < max, 'min must be less than max');
  @override
  String? validate(dynamic value, FormValues values) {
    if (value == null) return null;
    final n = num.tryParse(value.toString());
    if (n == null) return 'Enter a valid number';
    return n >= min && n <= max ? null : message ?? 'Must be between $min and $max';
  }
}

class _MinAgeRule extends Rule {
  final int years;
  final String? message;
  const _MinAgeRule(this.years, {this.message});
  @override
  String? validate(dynamic value, FormValues values) {
    if (value == null) return null;
    final date = value is DateTime ? value : DateTime.tryParse(value.toString());
    if (date == null) return 'Enter a valid date';
    return _age(date) >= years ? null : message ?? 'Minimum age is $years years';
  }
}

class _MaxAgeRule extends Rule {
  final int years;
  final String? message;
  const _MaxAgeRule(this.years, {this.message});
  @override
  String? validate(dynamic value, FormValues values) {
    if (value == null) return null;
    final date = value is DateTime ? value : DateTime.tryParse(value.toString());
    if (date == null) return 'Enter a valid date';
    return _age(date) <= years ? null : message ?? 'Maximum age is $years years';
  }
}

int _age(DateTime dob) {
  final now = DateTime.now();
  int age = now.year - dob.year;
  if (now.month < dob.month ||
      (now.month == dob.month && now.day < dob.day)) {
    age--;
  }
  return age;
}

class _PatternRule extends Rule {
  final RegExp pattern;
  final String? message;
  const _PatternRule(this.pattern, {this.message});
  @override
  String? validate(dynamic value, FormValues values) {
    if (value == null || (value as String).isEmpty) return null;
    return pattern.hasMatch(value) ? null : message ?? 'Invalid format';
  }
}

class _MustMatchRule extends Rule {
  final FieldKey<dynamic> target;
  final String? message;
  const _MustMatchRule(this.target, {this.message});
  @override
  String? validate(dynamic value, FormValues values) {
    if (!values.contains(target)) return null;
    return value == values.maybe(target)
        ? null
        : message ?? 'Values do not match';
  }
}

class _NotSameAsRule extends Rule {
  final FieldKey<dynamic> target;
  final String? message;
  const _NotSameAsRule(this.target, {this.message});
  @override
  String? validate(dynamic value, FormValues values) {
    if (!values.contains(target)) return null;
    return value != values.maybe(target)
        ? null
        : message ?? 'Must be different from current value';
  }
}

class _RequiredIfRule extends Rule {
  final bool Function(FormValues) condition;
  final String? message;
  const _RequiredIfRule(this.condition, {this.message});
  @override
  String? validate(dynamic value, FormValues values) {
    bool met;
    try {
      met = condition(values);
    } catch (_) {
      assert(false, 'Rules.requiredIf condition threw.');
      return null;
    }
    if (!met) return null;
    if (value == null) return message ?? 'This field is required';
    if (value is String && _sanitize(value).trim().isEmpty) {
      return message ?? 'This field is required';
    }
    return null;
  }
}

class _RequiredUnlessRule extends Rule {
  final bool Function(FormValues) condition;
  final String? message;
  const _RequiredUnlessRule(this.condition, {this.message});
  @override
  String? validate(dynamic value, FormValues values) {
    bool met;
    try {
      met = condition(values);
    } catch (_) {
      assert(false, 'Rules.requiredUnless condition threw.');
      return null;
    }
    if (met) return null;
    if (value == null) return message ?? 'This field is required';
    if (value is String && _sanitize(value).trim().isEmpty) {
      return message ?? 'This field is required';
    }
    return null;
  }
}

class _CustomRule extends Rule {
  final String? Function(dynamic value, FormValues values) validator;
  const _CustomRule(this.validator);
  @override
  String? validate(dynamic value, FormValues values) {
    try {
      final result = validator(value, values);
      return (result?.isEmpty ?? true) ? null : result;
    } catch (_) {
      assert(false, 'Rules.custom validator threw.');
      return null;
    }
  }
}

// ── Public API ─────────────────────────────────────────────────

/// All built-in validation rules.
///
/// ```dart
/// rules: [Rules.required, Rules.email]
/// rules: [Rules.required, Rules.minLength(8)]
/// ```
abstract final class Rules {
  static const Rule required     = _RequiredRule();
  static const Rule email        = _EmailRule();
  static const Rule url          = _UrlRule();
  static const Rule noSpaces     = _NoSpacesRule();
  static const Rule alphanumeric = _AlphanumericRule();
  static const Rule phone        = _PhoneRule();
  static const Rule indianPhone  = _IndianPhoneRule();
  static const Rule integer      = _IntegerRule();
  static const Rule decimal      = _DecimalRule();
  static const Rule positive     = _PositiveRule();
  static const Rule negative     = _NegativeRule();
  static const Rule pan          = _PanRule();
  static const Rule pincode      = _PincodeRule();
  static const Rule date         = _DateRule();
  static const Rule luhn         = _LuhnRule();

  static Rule minLength(int min, {String? message}) =>
      _MinLengthRule(min, message: message);
  static Rule maxLength(int max, {String? message}) =>
      _MaxLengthRule(max, message: message);
  static Rule min(num min, {String? message}) =>
      _MinRule(min, message: message);
  static Rule max(num max, {String? message}) =>
      _MaxRule(max, message: message);
  static Rule range(num min, num max, {String? message}) =>
      _RangeRule(min, max, message: message);
  static Rule minAge(int years, {String? message}) =>
      _MinAgeRule(years, message: message);
  static Rule maxAge(int years, {String? message}) =>
      _MaxAgeRule(years, message: message);
  static Rule pattern(RegExp regex, {String? message}) =>
      _PatternRule(regex, message: message);
  static Rule mustMatch(FieldKey<dynamic> field, {String? message}) =>
      _MustMatchRule(field, message: message);
  static Rule notSameAs(FieldKey<dynamic> field, {String? message}) =>
      _NotSameAsRule(field, message: message);
  static Rule requiredIf(
    bool Function(FormValues) condition, {
    String? message,
  }) => _RequiredIfRule(condition, message: message);
  static Rule requiredUnless(
    bool Function(FormValues) condition, {
    String? message,
  }) => _RequiredUnlessRule(condition, message: message);
  static Rule custom(
    String? Function(dynamic value, FormValues values) validator,
  ) => _CustomRule(validator);

  /// Async validator with debounce and cancellation.
  ///
  /// ```dart
  /// Rules.async(
  ///   (value) async => await api.checkEmail(value) ? 'Taken' : null,
  ///   debounce: Duration(milliseconds: 500),
  /// )
  /// ```
  static AsyncRule async(
    Future<String?> Function(dynamic value) validator, {
    Duration debounce = const Duration(milliseconds: 400),
    Duration timeout = const Duration(seconds: 10),
    List<FieldKey<dynamic>> dependsOn = const [],
  }) => AsyncRule(
        validator: validator,
        debounce: debounce,
        timeout: timeout,
        dependsOn: dependsOn,
      );
}