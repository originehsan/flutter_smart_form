import 'package:meta/meta.dart';
import 'field_key.dart';

/// Immutable snapshot of all form field values at submit time.
///
/// ```dart
/// onSubmit: (values, handle) async {
///   final email    = values.get(StudentFields.email);
///   final password = values.get(StudentFields.password);
/// }
/// ```
final class FormValues {
  final Map<FieldKey<dynamic>, dynamic> _values;
  final Set<String> _sensitiveKeys;

  @internal
  FormValues.internal(this._values, this._sensitiveKeys);

  /// Returns typed value for [field].
  /// Throws [StateError] if field has no value and [T] is non-nullable.
  /// Use [maybe] for safe nullable access.
  T get<T>(FieldKey<T> field) {
    assert(
      _values.containsKey(field),
      'Field "${field.name}" is not registered in this form.',
    );
    final value = _values[field];
    if (value == null && null is! T) {
      throw StateError(
        'Field "${field.name}" has no value. '
        'Provide an initial value or use values.maybe().',
      );
    }
    return value as T;
  }

  /// Returns value for [field] or null if absent or unset.
  T? maybe<T>(FieldKey<T> field) => _values[field] as T?;

  /// Returns true if [field] is registered in this form.
  bool contains(FieldKey<dynamic> field) => _values.containsKey(field);

  /// Sensitive field values are masked as *** in debug output.
  @override
  String toString() {
    final masked = <String, String>{};
    for (final entry in _values.entries) {
      masked[entry.key.name] = _sensitiveKeys.contains(entry.key.name)
          ? '***'
          : entry.value?.toString() ?? 'null';
    }
    return 'FormValues($masked)';
  }
}