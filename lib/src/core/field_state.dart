import 'package:meta/meta.dart';

/// Current runtime state of a single form field.
@immutable
final class FieldState {
  final String? error;
  final bool isValidating;
  final bool isTouched;
  final bool isDirty;

  const FieldState({
    this.error,
    this.isValidating = false,
    this.isTouched = false,
    this.isDirty = false,
  });

  bool get isValid => error == null && !isValidating;

  /// Pass [clearError] true to explicitly set error to null.
  FieldState copyWith({
    String? error,
    bool clearError = false,
    bool? isValidating,
    bool? isTouched,
    bool? isDirty,
  }) {
    return FieldState(
      error: clearError ? null : error ?? this.error,
      isValidating: isValidating ?? this.isValidating,
      isTouched: isTouched ?? this.isTouched,
      isDirty: isDirty ?? this.isDirty,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FieldState &&
          other.error == error &&
          other.isValidating == isValidating &&
          other.isTouched == isTouched &&
          other.isDirty == isDirty);

  @override
  int get hashCode => Object.hash(error, isValidating, isTouched, isDirty);

  @override
  String toString() =>
      'FieldState(error: $error, isValidating: $isValidating, '
      'isTouched: $isTouched, isDirty: $isDirty)';
}