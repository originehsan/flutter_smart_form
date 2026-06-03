import 'package:flutter/widgets.dart';
import '../core/smart_form_controller.dart';

/// Provides [SmartFormController] to all descendant widgets.
///
/// Wrap your form fields inside [SmartForm]:
/// ```dart
/// SmartForm(
///   controller: _form,
///   child: Column(
///     children: [
///       SmartField(field: LoginFields.email),
///       SmartField(field: LoginFields.password),
///       SmartSubmitButton(label: 'Login'),
///     ],
///   ),
/// )
/// ```
class SmartForm extends InheritedNotifier<SmartFormController> {
  // Fixed
const SmartForm({
  super.key,
  required SmartFormController controller,
  required super.child,
}) : super(notifier: controller);

  /// Returns the nearest [SmartFormController] in the widget tree.
  ///
  /// Throws [FlutterError] if no [SmartForm] is found.
  /// Wrap your widgets inside [SmartForm] to fix this.
  static SmartFormController of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<SmartForm>();
    if (scope == null || scope.notifier == null) {
      throw FlutterError.fromParts([
        ErrorSummary('No SmartForm found in widget tree.'),
        ErrorHint(
          'Wrap your SmartField and SmartSubmitButton widgets '
          'inside a SmartForm widget.',
        ),
        ErrorHint(
          'SmartForm(\n'
          '  controller: _form,\n'
          '  child: Column(\n'
          '    children: [\n'
          '      SmartField(field: MyFields.email),\n'
          '    ],\n'
          '  ),\n'
          ')',
        ),
        context.describeElement('The context was'),
      ]);
    }
    return scope.notifier!;
  }

  /// Returns the nearest [SmartFormController] or null if not found.
  /// Use when you want to check existence without throwing.
  static SmartFormController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<SmartForm>()
        ?.notifier;
  }
}