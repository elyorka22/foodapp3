import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

String encodeJson(Object? value) => jsonEncode(value);

/// Last successful JSON responses, so a screen can open without waiting for the network.
class JsonCache {
  JsonCache(this._prefs);

  final SharedPreferences _prefs;

  Object? read(String key) {
    final raw = _prefs.getString('foodapp.cache.$key');
    if (raw == null || raw.isEmpty) return null;
    try {
      return jsonDecode(raw);
    } catch (_) {
      return null;
    }
  }

  Future<void> write(String key, Object? value) async {
    try {
      final encoded = await compute(encodeJson, value);
      await _prefs.setString('foodapp.cache.$key', encoded);
    } catch (_) {}
  }

  List<T>? readList<T>(String key, T Function(Map<String, dynamic> json) decode) {
    final raw = read(key);
    if (raw is! List) return null;
    try {
      return raw
          .whereType<Map>()
          .map((item) => decode(Map<String, dynamic>.from(item)))
          .toList();
    } catch (_) {
      return null;
    }
  }
}

/// Shows [cached] at once when it exists, then replaces it after [load] finishes.
/// A failed refresh keeps the cached screen instead of turning it into an error.
Future<T> showCachedThenRefresh<T>({
  required T? cached,
  required Future<T> Function() load,
  required void Function(T value) publish,
}) async {
  final pending = load();
  if (cached != null) {
    pending.then<void>((fresh) {
      try {
        publish(fresh);
      } catch (_) {}
    }, onError: (Object _) {});
    return cached;
  }
  return pending;
}
