import 'package:meta/meta.dart';

/// A typed compile-time safe key that identifies a form field.
///
/// The type parameter [T] represents the value type of the field.
/// Two keys with the same [name] but different types are
/// considered completely different keys — they will never collide.
///
/// Always declare field keys as static const members of an
/// abstract class:
///
/// ```dart
/// abstract class LoginFields {
///   static const email    = FieldKey<String>('email');
///   static const password = FieldKey<String>('password');
/// }
/// ```
@immutable
final class FieldKey<T> {
  /// The string identifier for this field.
  ///
  /// Used for label inference — 'firstName' becomes 'First Name'.
  final String name;

  /// Creates a typed field key with the given [name].
  ///
  /// The name must be unique within a form.
  const FieldKey(this.name);

  /// Two [FieldKey]s are equal only if both [name] AND [T] match.
  ///
  /// This prevents silent collisions between:
  /// ```dart
  /// FieldKey<String>('email') // not equal to
  /// FieldKey<int>('email')    // this
  /// ```
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FieldKey<T> && other.name == name);

  /// hashCode includes [T] to prevent map collisions
  /// between keys with same name but different types.
  @override
  int get hashCode => Object.hash(name, T);

  @override
  String toString() => 'FieldKey<$T>($name)';
}