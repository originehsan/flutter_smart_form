import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/field_key.dart';
import '../core/form_restoration.dart';

/// Handles draft saving and restoration via SharedPreferences.
///
/// Sensitive fields are never persisted.
/// If storage backend changes — only this file needs updating.
final class AutoSaveManager {
  final AutoSave config;
  final Set<String> sensitiveKeys;

  Timer? _timer;

  AutoSaveManager(this.config, this.sensitiveKeys);

  /// Schedules a save after [config.debounce] delay.
  /// Resets timer on every call — saves once after user stops typing.
  void schedule(void Function() onSave) {
    _timer?.cancel();
    _timer = Timer(config.debounce, onSave);
  }

  /// Persists non-sensitive field values to SharedPreferences.
  Future<void> save(Map<FieldKey<dynamic>, dynamic> values) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = <String, String>{};

      for (final entry in values.entries) {
        // Never persist sensitive fields — Bug 41
        if (sensitiveKeys.contains(entry.key.name)) continue;
        if (entry.value != null) {
          data[entry.key.name] = entry.value.toString();
        }
      }

      // Store as valid JSON — parseable on restore
      await prefs.setString(config.key, jsonEncode(data));
    } catch (_) {
      // Save failure never crashes the form
    }
  }

  /// Restores previously saved field values.
  /// Returns empty map if no draft exists or parsing fails.
  Future<Map<String, String>> restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(config.key);
      if (raw == null || raw.isEmpty) return {};

      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};

      // Cast to Map<String, String> safely
      return decoded.map(
        (key, value) => MapEntry(key.toString(), value.toString()),
      );
    } catch (_) {
      // Corrupt data — start fresh
      return {};
    }
  }

  /// Clears the saved draft from storage.
  Future<void> clearDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(config.key);
    } catch (_) {}
  }

  /// Cancels pending save timer.
  void cancel() {
    _timer?.cancel();
    _timer = null;
  }
}