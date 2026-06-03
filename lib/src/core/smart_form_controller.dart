import 'dart:async';
import 'dart:convert';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'field_key.dart';
import 'field_config.dart';
import 'field_state.dart';
import 'form_analytics.dart';
import 'form_haptics.dart';
import 'form_restoration.dart';
import 'form_values.dart';
import 'submit_handle.dart';
import 'submit_result.dart';
import '../rules/rules.dart';
import '../localization/smart_form_messages.dart';

const _kMaxConcurrent = 5;

/// The brain of every SmartForm.
///
/// Create once in [initState] and dispose in [dispose].
/// Never create inside [build] — it recreates on every rebuild.
///
/// ```dart
/// late final _form = SmartFormController(
///   fields: {
///     LoginFields.email: FieldConfig(
///       rules: [Rules.required, Rules.email],
///     ),
///     LoginFields.password: FieldConfig(
///       rules: [Rules.required, Rules.minLength(8)],
///       obscure: ObscureMode.toggle,
///       sensitive: true,
///     ),
///   },
///   onSubmit: (values, handle) async {
///     try {
///       await api.login(
///         email: values.get(LoginFields.email),
///         password: values.get(LoginFields.password),
///       );
///       if (handle.isCancelled) return;
///       if (context.mounted) context.go('/home');
///     } on ApiException catch (e) {
///       handle.setError(LoginFields.email, e.message);
///     }
///   },
/// );
/// ```
final class SmartFormController extends ChangeNotifier {
  final Map<FieldKey<dynamic>, FieldConfig> fields;
  final Future<void> Function(FormValues values, SubmitHandle handle)? onSubmit;
  final Duration submitTimeout;
  final FormHaptics? haptics;
  final FormAnalytics? analytics;
  final AutoSave? autoSave;
  final SmartFormMessages messages;

  bool _isDisposed = false;
  SubmitPhase _phase = SubmitPhase.idle;
  String? _formError;
  SubmitHandle? _activeHandle;

  final Map<FieldKey<dynamic>, ValueNotifier<FieldState>> _fieldNotifiers = {};
  final Map<FieldKey<dynamic>, dynamic> _values = {};
  final Map<FieldKey<dynamic>, TextEditingController> _controllers = {};
  final Map<FieldKey<dynamic>, FocusNode> _focusNodes = {};
  final Map<FieldKey<dynamic>, int> _versions = {};
  final Map<FieldKey<dynamic>, AsyncRule> _asyncRules = {};
  final Set<String> _sensitiveKeys = {};
  final Set<FieldKey<dynamic>> _dirtyFields = {};
  final Set<FieldKey<dynamic>> _touchedFields = {};
  final Map<FieldKey<dynamic>, Set<FieldKey<dynamic>>> _dependents = {};

  bool _batching = false;
  bool _pendingNotify = false;
  bool _pendingReset = false;
  Map<FieldKey<dynamic>, dynamic>? _pendingResetValues;

  Timer? _autoSaveTimer;
  DateTime? _formStartTime;

  SmartFormController({
    required this.fields,
    this.onSubmit,
    this.submitTimeout = const Duration(seconds: 30),
    this.haptics,
    this.analytics,
    this.autoSave,
    this.messages = const SmartFormMessages(),
  }) {
    _init();
  }

  void _init() {
    assert(
      () {
        final keys = fields.keys.map((k) => k.name).toList();
        assert(
          keys.length == keys.toSet().length,
          'Duplicate FieldKey names found. Each field name must be unique.',
        );
        return true;
      }(),
    );

    for (final entry in fields.entries) {
      final field = entry.key;
      final config = entry.value;

      _fieldNotifiers[field] = ValueNotifier(const FieldState());
      _values[field] = null;
      _versions[field] = 0;

      if (config.sensitive) _sensitiveKeys.add(field.name);

      for (final rule in config.rules) {
        if (rule is AsyncRule) {
          _asyncRules[field] = rule;
          for (final dep in rule.dependsOn) {
            _dependents.putIfAbsent(dep, () => {}).add(field);
          }
        }
      }
    }

    if (autoSave?.restoreOnInit == true) _restoreDraft();
  }

  // ── Public state ────────────────────────────────────────────

  SubmitPhase get phase => _phase;
  bool get isSubmitting => _phase == SubmitPhase.submitting;
  bool get isValidating => _phase == SubmitPhase.validating;
  String? get formError => _formError;
  bool get isDirty => _dirtyFields.isNotEmpty;
  Set<FieldKey<dynamic>> get dirtyFields => Set.unmodifiable(_dirtyFields);
  Set<FieldKey<dynamic>> get touchedFields => Set.unmodifiable(_touchedFields);

  bool get isValid => _fieldNotifiers.values
      .every((n) => n.value.error == null && !n.value.isValidating);

  // ── Reactive ────────────────────────────────────────────────

  /// Listens to state changes for a single field.
  ValueListenable<FieldState> watch(FieldKey<dynamic> field) {
    assert(
      _fieldNotifiers.containsKey(field),
      'watch() called on unregistered field "${field.name}".',
    );
    return _fieldNotifiers[field]!;
  }

  T? valueOf<T>(FieldKey<T> field) => _values[field] as T?;
  String? errorOf(FieldKey<dynamic> field) =>
      _fieldNotifiers[field]?.value.error;
  bool isTouched(FieldKey<dynamic> field) => _touchedFields.contains(field);
  bool isDirtyField(FieldKey<dynamic> field) => _dirtyFields.contains(field);

  // ── Controller and FocusNode ────────────────────────────────

  TextEditingController controllerFor(FieldKey<dynamic> field) {
    assert(_values.containsKey(field), '"${field.name}" is not registered.');
    return _controllers.putIfAbsent(field, () {
      return TextEditingController(text: _values[field]?.toString() ?? '');
    });
  }

  FocusNode focusNodeFor(FieldKey<dynamic> field) {
    assert(_values.containsKey(field), '"${field.name}" is not registered.');
    return _focusNodes.putIfAbsent(field, () => FocusNode());
  }

  // ── Value mutation ──────────────────────────────────────────

  /// Updates [field] value and triggers validation if configured.
  void setValue<T>(FieldKey<T> field, T value) {
    if (_isDisposed) return;
    assert(_values.containsKey(field), '"${field.name}" is not registered.');

    final previous = _values[field];
    _values[field] = value;

    if (previous != value) {
      _dirtyFields.add(field);
      final ctrl = _controllers[field];
      if (ctrl != null) {
        final text = value.toString();
        if (ctrl.text != text) ctrl.text = text;
      }
      for (final dep in _dependents[field] ?? {}) {
        _maybeValidate(dep, trigger: ValidateOn.onChange);
      }
      _scheduleSave();
      _notifyOrBatch();
    }
  }

  /// Injects a server-side error onto [field].
  void setError(FieldKey<dynamic> field, String message) {
    if (_isDisposed) return;
    _fieldNotifiers[field]?.value =
        _fieldNotifiers[field]!.value.copyWith(error: message);
  }

  void clearError(FieldKey<dynamic> field) {
    if (_isDisposed) return;
    _fieldNotifiers[field]?.value =
        _fieldNotifiers[field]!.value.copyWith(clearError: true);
  }

  void clearErrors() {
    if (_isDisposed) return;
    for (final n in _fieldNotifiers.values) {
      n.value = n.value.copyWith(clearError: true);
    }
    _formError = null;
    _notifyOrBatch();
  }

  void markTouched(FieldKey<dynamic> field) {
    if (_isDisposed) return;
    if (_touchedFields.add(field)) {
      _fieldNotifiers[field]?.value =
          _fieldNotifiers[field]!.value.copyWith(isTouched: true);
      analytics?.onFieldBlurred?.call(
        field,
        _fieldNotifiers[field]?.value.error != null,
      );
    }
  }

  void markFocused(FieldKey<dynamic> field) {
    _formStartTime ??= DateTime.now();
    analytics?.onFieldFocused?.call(field);
  }

  // ── Batch ───────────────────────────────────────────────────

  /// Groups multiple [setValue] calls into one UI update.
  void batch(void Function() updates) {
    _batching = true;
    try {
      updates();
    } finally {
      _batching = false;
      if (_pendingNotify) {
        _pendingNotify = false;
        notifyListeners();
      }
    }
  }

  // ── Validation ──────────────────────────────────────────────

  /// Validates one field or all fields when [field] is null.
  Future<bool> validate({FieldKey<dynamic>? field}) async {
    if (_isDisposed) return false;
    if (field != null) return _validateField(field);

    bool allValid = true;
    final fieldList = fields.keys.toList();

    for (int i = 0; i < fieldList.length; i += _kMaxConcurrent) {
      final batch = fieldList.skip(i).take(_kMaxConcurrent);
      final results = await Future.wait(
        batch.map(_validateField),
        eagerError: false,
      );
      if (results.any((r) => !r)) allValid = false;
    }
    return allValid;
  }

  Future<bool> _validateField(FieldKey<dynamic> field) async {
    if (_isDisposed) return true;
    final config = fields[field];
    if (config == null) return true;

    final value = _values[field];
    final formValues = _buildFormValues();

    for (final raw in config.rules) {
      if (raw is AsyncRule) continue;
      final rule = raw as Rule;
      final error = rule.validate(value, formValues);
      if (error != null && error.isNotEmpty) {
        _setFieldError(field, error);
        return false;
      }
    }

    final asyncRule = _asyncRules[field];
    if (asyncRule != null) {
      final connectivity = await Connectivity().checkConnectivity();
      if (connectivity.contains(ConnectivityResult.none)) {
        return _fieldNotifiers[field]?.value.error == null;
      }
      
      _versions[field] = (_versions[field] ?? 0) + 1;
     final version = _versions[field]!;
      _fieldNotifiers[field]?.value =
          _fieldNotifiers[field]!.value.copyWith(isValidating: true);

      final error = await asyncRule.run(
        value,
        version,
        () => _versions[field] ?? 0,
      );

      if (_isDisposed) return true;
      if (version != _versions[field]) return true;

      _fieldNotifiers[field]?.value = _fieldNotifiers[field]!.value.copyWith(
        isValidating: false,
        error: error,
        clearError: error == null,
      );

      if (error != null) {
        _onValidationError(field, error);
        return false;
      }
    }

    _fieldNotifiers[field]?.value =
        _fieldNotifiers[field]!.value.copyWith(clearError: true);
    return true;
  }

  void onFieldChanged(FieldKey<dynamic> field, dynamic value) {
    if (_isDisposed) return;
    _values[field] = value;
    _dirtyFields.add(field);
    final ctrl = _controllers[field];
    if (ctrl != null) {
      final text = value?.toString() ?? '';
      if (ctrl.text != text) ctrl.text = text;
    }
    _maybeValidate(field, trigger: ValidateOn.onChange);

    final notifier = _fieldNotifiers[field];
    if (notifier != null && notifier.value.error != null) {
      if (fields[field]?.validateOn == ValidateOn.onBlur) {
        notifier.value = notifier.value.copyWith(clearError: true);
      }
    }
    _scheduleSave();
    _notifyOrBatch();
  }

  void onFieldBlurred(FieldKey<dynamic> field) {
    if (_isDisposed) return;
    markTouched(field);
    _maybeValidate(field, trigger: ValidateOn.onBlur);
  }

  void _maybeValidate(
    FieldKey<dynamic> field, {
    required ValidateOn trigger,
  }) {
    final config = fields[field];
    if (config == null) return;

    final should = switch (config.validateOn) {
      ValidateOn.onChange => trigger == ValidateOn.onChange,
      ValidateOn.onBlur => trigger == ValidateOn.onBlur,
      ValidateOn.onSubmit => false,
      ValidateOn.onChangeAfterBlur =>
        (trigger == ValidateOn.onChange &&
                _touchedFields.contains(field)) ||
            trigger == ValidateOn.onBlur,
    };

    if (should) _validateField(field);
  }

  // ── Submit ──────────────────────────────────────────────────

  /// Validates all fields then calls [onSubmit].
  ///
  /// ```dart
  /// switch (await form.submit()) {
  ///   case SubmitSuccess():               context.go('/home');
  ///   case SubmitInvalid():               break;
  ///   case SubmitFailed(:final error):    showError(error);
  ///   case SubmitTimeout():               showError('Timed out');
  /// }
  /// ```
  Future<SubmitResult> submit() async {
    if (_isDisposed) return const SubmitInvalid();
    if (_phase != SubmitPhase.idle) return const SubmitInvalid();
    assert(onSubmit != null, 'submit() called but onSubmit is not set.');

    analytics?.onSubmitAttempted?.call();
    _formError = null;
    _setPhase(SubmitPhase.validating);

    final valid = await validate();
    if (!valid) {
      _setPhase(SubmitPhase.idle);
      focusFirstError();
      unawaited(FormHaptics.trigger(
        haptics?.onValidationError ?? SmartHapticType.none,
      ));
      analytics?.onSubmitValidationFailed?.call(
        _fieldNotifiers.entries
            .where((e) => e.value.value.error != null)
            .map((e) => e.key)
            .toList(),
      );
      return const SubmitInvalid();
    }

    _setPhase(SubmitPhase.submitting);

    final handle = SubmitHandle.create(
      setFieldError: setError,
      setFormError: (msg) {
        if (!_isDisposed) {
          _formError = msg;
          notifyListeners();
        }
      },
    );
    _activeHandle = handle;

    try {
      await onSubmit!(_buildFormValues(), handle).timeout(
        submitTimeout,
        onTimeout: () => throw TimeoutException(
          'Submit timed out after ${submitTimeout.inSeconds}s',
        ),
      );

      if (_isDisposed) return const SubmitSuccess();
      unawaited(FormHaptics.trigger(
        haptics?.onSubmitSuccess ?? SmartHapticType.none,
      ));
      analytics?.onSubmitSuccess?.call();
      _recordDuration();
      return const SubmitSuccess();
    } on TimeoutException {
      unawaited(FormHaptics.trigger(
        haptics?.onSubmitTimeout ?? SmartHapticType.none,
      ));
      analytics?.onSubmitFailed?.call(TimeoutException('Submit timed out'));
      return const SubmitTimeout();
    } catch (e, st) {
      if (!_isDisposed) {
        unawaited(FormHaptics.trigger(
          haptics?.onSubmitError ?? SmartHapticType.none,
        ));
        analytics?.onSubmitFailed?.call(e);
      }
      return SubmitFailed(e, st);
    } finally {
      if (!_isDisposed) {
        _setPhase(SubmitPhase.idle);
        handle.cancel();
        _activeHandle = null;
        if (_pendingReset) {
          _pendingReset = false;
          final vals = _pendingResetValues;
          _pendingResetValues = null;
          _executeReset(vals);
        }
      }
    }
  }

  // ── Reset ───────────────────────────────────────────────────

  /// Resets all fields. Deferred automatically if called during submit.
  void reset({Map<FieldKey<dynamic>, dynamic>? values}) {
    if (_isDisposed) return;
    if (_phase == SubmitPhase.submitting) {
      _pendingReset = true;
      _pendingResetValues = values;
      return;
    }
    _executeReset(values);
  }

  void _executeReset(Map<FieldKey<dynamic>, dynamic>? values) {
    for (final rule in _asyncRules.values) {
      rule.cancel();
    }
    for (final field in fields.keys) {
      final newValue = values?[field];
      _values[field] = newValue;
      final ctrl = _controllers[field];
      if (ctrl != null) ctrl.text = newValue?.toString() ?? '';
      _fieldNotifiers[field]?.value = const FieldState();
      _versions[field] = 0;
    }
    _dirtyFields.clear();
    _touchedFields.clear();
    _formError = null;
    _notifyOrBatch();
  }

  // ── Focus ───────────────────────────────────────────────────

  void focusFirstError() {
    for (final field in fields.keys) {
      if (_fieldNotifiers[field]?.value.error != null) {
        focusField(field);
        return;
      }
    }
  }

  void focusField(FieldKey<dynamic> field) {
    _focusNodes[field]?.requestFocus();
  }

  // ── Helpers ─────────────────────────────────────────────────

  void _setPhase(SubmitPhase phase) {
    if (_isDisposed) return;
    _phase = phase;
    _notifyOrBatch();
  }

  void _setFieldError(FieldKey<dynamic> field, String error) {
    _fieldNotifiers[field]?.value =
        _fieldNotifiers[field]!.value.copyWith(error: error);
    _onValidationError(field, error);
  }

  void _onValidationError(FieldKey<dynamic> field, String error) {
    analytics?.onValidationFailed?.call(field, error);
    unawaited(FormHaptics.trigger(
      haptics?.onValidationError ?? SmartHapticType.none,
    ));
  }

  void _notifyOrBatch() {
    if (_batching) {
      _pendingNotify = true;
    } else {
      notifyListeners();
    }
  }

  FormValues _buildFormValues() => FormValues.internal(
        Map.unmodifiable(_values),
        Set.unmodifiable(_sensitiveKeys),
      );

  // ── AutoSave ────────────────────────────────────────────────

  void _scheduleSave() {
    if (autoSave == null) return;
    _autoSaveTimer?.cancel();
    _autoSaveTimer = Timer(autoSave!.debounce, _saveDraft);
  }

  Future<void> _saveDraft() async {
    if (_isDisposed || autoSave == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = <String, String>{};
      for (final entry in _values.entries) {
        if (_sensitiveKeys.contains(entry.key.name)) continue;
        if (entry.value != null) {
          data[entry.key.name] = entry.value.toString();
        }
      }
      await prefs.setString(autoSave!.key, jsonEncode(data));
    } catch (_) {}
  }

  Future<void> _restoreDraft() async {
    if (autoSave == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(autoSave!.key);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return;
      for (final entry in decoded.entries) {
        final key = fields.keys.firstWhere(
          (k) => k.name == entry.key.toString(),
          orElse: () => FieldKey(entry.key.toString()),
        );
        _values[key] = entry.value?.toString();
        _controllers[key]?.text = entry.value?.toString() ?? '';
      }
    } catch (_) {}
  }

  void _recordDuration() {
    if (_formStartTime != null) {
      analytics?.onFormDuration?.call(
        DateTime.now().difference(_formStartTime!),
      );
    }
  }

  // ── Dispose ─────────────────────────────────────────────────

  @override
  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    _activeHandle?.cancel();
    for (final rule in _asyncRules.values) {
      rule.cancel();
    }
    _autoSaveTimer?.cancel();
    if (_dirtyFields.isNotEmpty) {
      analytics?.onFormAbandoned?.call(
        _values.values.where((v) => v != null).length,
        fields.length,
      );
      _recordDuration();
    }
    for (final ctrl in _controllers.values) {
      ctrl.dispose();
    }
    for (final node in _focusNodes.values) {
      node.dispose();
    }
    for (final notifier in _fieldNotifiers.values) {
      notifier.dispose();
    }
    super.dispose();
  }
}