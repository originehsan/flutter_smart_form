import 'package:flutter/widgets.dart';
import '../core/field_key.dart';
import '../core/field_config.dart';

/// Owns all [TextEditingController]s and [FocusNode]s for a form.
///
/// Controllers and nodes are created lazily on first access.
/// All are disposed when [dispose] is called.
final class FieldManager {
  final Map<FieldKey<dynamic>, FieldConfig> _fields;
  final Map<FieldKey<dynamic>, dynamic> _values;

  final Map<FieldKey<dynamic>, TextEditingController> _controllers = {};
  final Map<FieldKey<dynamic>, FocusNode> _focusNodes = {};

  FieldManager(this._fields, this._values);

  /// Returns or creates a [TextEditingController] for [field].
  /// Initializes text from current field value.
  TextEditingController controllerFor(FieldKey<dynamic> field) {
    assert(
      _fields.containsKey(field),
      'controllerFor() called on "${field.name}" which is not registered.',
    );
    return _controllers.putIfAbsent(field, () {
      final initialText = _values[field]?.toString() ?? '';
      return TextEditingController(text: initialText);
    });
  }

  /// Returns or creates a [FocusNode] for [field].
  FocusNode focusNodeFor(FieldKey<dynamic> field) {
    assert(
      _fields.containsKey(field),
      'focusNodeFor() called on "${field.name}" which is not registered.',
    );
    return _focusNodes.putIfAbsent(field, () => FocusNode());
  }

  /// True if a controller has been created for [field].
  bool hasController(FieldKey<dynamic> field) =>
      _controllers.containsKey(field);

  /// Syncs controller text with [value] if controller exists.
  /// No-op if controller has not been created yet.
  void syncText(FieldKey<dynamic> field, dynamic value) {
    final ctrl = _controllers[field];
    if (ctrl == null) return;
    final text = value?.toString() ?? '';
    if (ctrl.text != text) ctrl.text = text;
  }

  /// Focuses [field] if its FocusNode exists.
  void requestFocus(FieldKey<dynamic> field) {
    _focusNodes[field]?.requestFocus();
  }

  /// Disposes all controllers and focus nodes.
  void dispose() {
    for (final ctrl in _controllers.values) {
      ctrl.dispose();
    }
    for (final node in _focusNodes.values) {
      node.dispose();
    }
    _controllers.clear();
    _focusNodes.clear();
  }
}