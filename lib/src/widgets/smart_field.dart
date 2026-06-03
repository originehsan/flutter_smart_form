import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/field_key.dart';
import '../core/field_config.dart';
import '../core/field_state.dart';
import '../core/smart_form_controller.dart';
import '../rules/rules.dart';
import 'smart_form.dart';

/// A text input field connected to [SmartFormController].
///
/// Label is inferred from the field key name automatically:
/// 'email' → 'Email', 'firstName' → 'First Name'
///
/// Keyboard type is inferred from rules:
/// [Rules.email] → [TextInputType.emailAddress]
/// [Rules.phone] → [TextInputType.phone]
///
/// ```dart
/// SmartField(field: LoginFields.email)
/// SmartField(field: LoginFields.password) // toggle shown automatically
/// SmartField(
///   field: LoginFields.email,
///   decoration: InputDecoration(labelText: 'Work Email'),
/// )
/// ```
class SmartField extends StatefulWidget {
  final FieldKey<dynamic> field;
  final InputDecoration? decoration;
  final FocusNode? focusNode;
  final Widget Function(BuildContext context)? validatingBuilder;
  final Widget Function(BuildContext context, String error)? errorBuilder;
  final Widget Function(BuildContext context)? successBuilder;
  final Widget Function(
    BuildContext context,
    bool isObscured,
    VoidCallback onToggle,
  )? obscureToggleBuilder;
  final bool showSuccessIcon;
  final int? maxLines;

  const SmartField({
    super.key,
    required this.field,
    this.decoration,
    this.focusNode,
    this.validatingBuilder,
    this.errorBuilder,
    this.successBuilder,
    this.obscureToggleBuilder,
    this.showSuccessIcon = false,
    this.maxLines = 1,
  });

  @override
  State<SmartField> createState() => _SmartFieldState();
}

class _SmartFieldState extends State<SmartField> {
  SmartFormController? _controller;
  TextEditingController? _textController;
  FocusNode? _focusNode;
  final bool  _ownsTextController = false;
  bool _ownsFocusNode = false;
  bool _isObscured = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // Assert not inside Hero — Bug 32
    assert(
      context.findAncestorWidgetOfExactType<Hero>() == null,
      'SmartField should not be placed inside a Hero widget. '
      'This causes double listener registration.',
    );

    final newController = SmartForm.of(context);

    // Only re-register listener when controller actually changes — Bug 04/29
    if (newController != _controller) {
      _unregisterListener();
      _controller = newController;
      _registerListener();
    }
  }

  void _registerListener() {
    final ctrl = _controller!;

    // Use controller's lazily created TextEditingController
    _textController = ctrl.controllerFor(widget.field);
    _textController!.addListener(_onTextChanged);

    // Use provided FocusNode or controller's lazily created one
    if (widget.focusNode != null) {
      _focusNode = widget.focusNode;
      _ownsFocusNode = false;
    } else {
      _focusNode = ctrl.focusNodeFor(widget.field);
      _ownsFocusNode = false; // controller owns it
    }

    _focusNode!.addListener(_onFocusChanged);
  }

  void _unregisterListener() {
    _textController?.removeListener(_onTextChanged);
    _focusNode?.removeListener(_onFocusChanged);
  }

  void _onTextChanged() {
    _controller?.onFieldChanged(widget.field, _textController!.text);
  }

  void _onFocusChanged() {
    if (_focusNode!.hasFocus) {
      _controller?.markFocused(widget.field);
    } else {
      _controller?.onFieldBlurred(widget.field);
    }
  }

  @override
  void dispose() {
    _unregisterListener();
    if (_ownsTextController) _textController?.dispose();
    if (_ownsFocusNode) _focusNode?.dispose();
    super.dispose();
  }

  // ── Label inference ────────────────────────────────────────

  String _inferLabel(String name) {
    // 'firstName' → 'First Name', 'email' → 'Email'
    final spaced = name.replaceAllMapped(
      RegExp(r'(?<=[a-z])(?=[A-Z])'),
      (_) => ' ',
    );
    return spaced[0].toUpperCase() + spaced.substring(1);
  }

  // ── Keyboard type inference ────────────────────────────────

  TextInputType _inferKeyboardType(List<dynamic> rules) {
  for (final raw in rules) {
    if (raw is! Rule) continue;
    switch (raw.keyboardHint) {
      case RuleKeyboardHint.email:
        return TextInputType.emailAddress;
      case RuleKeyboardHint.phone:
        return TextInputType.phone;
      case RuleKeyboardHint.number:
        return TextInputType.number;
      case RuleKeyboardHint.decimal:
        return const TextInputType.numberWithOptions(decimal: true);
      case RuleKeyboardHint.text:
        break;
    }
  }
  return TextInputType.text;
}

  // ── Input formatters ───────────────────────────────────────

  List<TextInputFormatter> _buildFormatters(FieldConfig config) {
    return [
      // Hard max length prevents UI freeze on massive paste — Bug 25
      _HardMaxLengthFormatter(config.hardMaxLength),
      // Strip zero-width and BiDi chars — Bug 23/24
      _SanitizingFormatter(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = SmartForm.of(context);
    final config = ctrl.fields[widget.field]!;

    return ValueListenableBuilder<FieldState>(
      valueListenable: ctrl.watch(widget.field),
      builder: (context, state, _) {
        final isObscure = config.obscure != ObscureMode.none;
        final showToggle = config.obscure == ObscureMode.toggle;
        final label = widget.decoration?.labelText ??
            _inferLabel(widget.field.name);
        final keyboardType = widget.decoration?.hintText != null
            ? TextInputType.text
            : _inferKeyboardType(config.rules);

        // Suffix icon — validating spinner OR toggle OR success
        Widget? suffixIcon;
        if (state.isValidating) {
          suffixIcon = widget.validatingBuilder?.call(context) ??
              const Padding(
                padding: EdgeInsets.all(12),
                child: SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              );
        } else if (showToggle) {
          suffixIcon = widget.obscureToggleBuilder?.call(
                context,
                _isObscured,
                () => setState(() => _isObscured = !_isObscured),
              ) ??
              IconButton(
                onPressed: () => setState(() => _isObscured = !_isObscured),
                icon: Icon(
                  _isObscured ? Icons.visibility_off : Icons.visibility,
                ),
              );
        } else if (widget.showSuccessIcon &&
            state.isTouched &&
            state.error == null &&
            !state.isValidating) {
          suffixIcon = widget.successBuilder?.call(context) ??
              const Icon(Icons.check_circle, color: Colors.green);
        }

        // Custom error widget or default Material error
        Widget? errorWidget;
        if (state.error != null && widget.errorBuilder != null) {
          errorWidget = widget.errorBuilder!(context, state.error!);
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _textController,
              focusNode: _focusNode,
              obscureText: isObscure && _isObscured,
              keyboardType: keyboardType,
              maxLines: isObscure ? 1 : widget.maxLines,
              inputFormatters: _buildFormatters(config),
              decoration: (widget.decoration ?? const InputDecoration())
                  .copyWith(
                labelText: label,
                errorText: widget.errorBuilder == null ? state.error : null,
                suffixIcon: suffixIcon,
              ),
            ),
            if (errorWidget != null) errorWidget,
          ],
        );
      },
    );
  }
}

// ── Input formatters ───────────────────────────────────────────

/// Prevents massive paste from freezing UI — Bug 25.
class _HardMaxLengthFormatter extends TextInputFormatter {
  final int max;
  const _HardMaxLengthFormatter(this.max);

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue old,
    TextEditingValue next,
  ) {
    if (next.text.length <= max) return next;
    return old;
  }
}

/// Strips zero-width and BiDi override characters — Bug 23/24.
class _SanitizingFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue old,
    TextEditingValue next,
  ) {
    final sanitized = next.text
        .replaceAll(RegExp(r'[\u200B\u200C\u200D\uFEFF]'), '')
        .replaceAll(RegExp(r'[\u200E\u200F\u202A-\u202E\u2066-\u2069]'), '');
    if (sanitized == next.text) return next;
    return next.copyWith(text: sanitized);
  }
}

// ── Rule type checks for keyboard inference ────────────────────
// These check rule types without exposing private classes.
// We use runtimeType string matching to avoid importing privates.
