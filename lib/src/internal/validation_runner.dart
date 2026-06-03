// import '../core/field_key.dart';
// import '../core/field_config.dart';
// import '../core/form_values.dart';
// import '../rules/rules.dart';

// /// Runs sync and async validation rules for form fields.
// ///
// /// Manages version tokens to discard stale async results.
// /// Zero knowledge of widgets or UI — fully unit testable.
// final class ValidationRunner {
//   final Map<FieldKey<dynamic>, FieldConfig> _fields;
//   final Map<FieldKey<dynamic>, AsyncRule> _asyncRules = {};
//   final Map<FieldKey<dynamic>, int> _versions = {};
//   final Set<FieldKey<dynamic>> _validating = {};

//   ValidationRunner(this._fields) {
//     for (final entry in _fields.entries) {
//       _versions[entry.key] = 0;

//       // Extract async rules from field config
//       for (final rule in entry.value.rules) {
//         if (rule is AsyncRule) {
//           _asyncRules[entry.key] = rule;
//         }
//       }
//     }
//   }

//   /// True if [field] has an async rule defined.
//   bool hasAsyncRule(FieldKey<dynamic> field) =>
//       _asyncRules.containsKey(field);

//   /// True if [field] is currently running async validation.
//   bool isValidatingField(FieldKey<dynamic> field) =>
//       _validating.contains(field);

//   /// True if any field is currently running async validation.
//   bool get isAnyValidating => _validating.isNotEmpty;

//   /// Returns all fields that depend on [field] for revalidation.
//   /// Used by SmartFormController to revalidate on value change.
//   Set<FieldKey<dynamic>> dependentsOf(FieldKey<dynamic> field) {
//     final result = <FieldKey<dynamic>>{};
//     for (final entry in _fields.entries) {
//       for (final rule in entry.value.rules) {
//         if (rule is AsyncRule && rule.dependsOn.contains(field)) {
//           result.add(entry.key);
//         }
//       }
//     }
//     return result;
//   }

//   /// Runs all sync rules for [field].
//   /// Returns first error message or null if all pass.
//   String? runSync(
//     FieldKey<dynamic> field,
//     dynamic value,
//     FormValues values,
//   ) {
//     final config = _fields[field];
//     if (config == null) return null;

//     for (final rule in config.rules) {
//       if (rule is AsyncRule) continue;
//       // Safe cast — all non-async rules extend Rule
//       final error = (rule as Rule).validate(value, values);
//       if (error != null && error.isNotEmpty) return error;
//     }
//     return null;
//   }

//   /// Runs async rule for [field] with version token guard.
//   /// Returns null if no async rule, stale, or cancelled.
//   Future<String?> runAsync(
//     FieldKey<dynamic> field,
//     dynamic value,
//   ) async {
//     final rule = _asyncRules[field];
//     if (rule == null) return null;

//     final version = ++_versions[field]!;
//     _validating.add(field);

//     try {
//       final result = await rule.run(
//         value,
//         version,
//         () => _versions[field] ?? 0,
//       );

//       // Stale result — newer validation already started
//       if (version != _versions[field]) return null;

//       return result;
//     } finally {
//       // Only remove from validating if this is still the latest version
//       if (version == _versions[field]) {
//         _validating.remove(field);
//       }
//     }
//   }

//   /// Resets version tokens for all fields.
//   /// Call on form reset to discard in-flight results.
//   void resetVersions() {
//     for (final field in _versions.keys) {
//       _versions[field] = 0;
//     }
//     _validating.clear();
//   }

//   /// Cancels all in-flight async validators and resets versions.
//   void cancelAll() {
//     for (final rule in _asyncRules.values) {
//       rule.cancel();
//     }
//     resetVersions();
//   }
// }