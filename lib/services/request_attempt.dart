import 'dart:convert';
import 'dart:math';

import 'request_attempt_storage.dart'
    if (dart.library.js_interop) 'request_attempt_storage_web.dart'
    as storage;

/// Persist only a random operation key, never the mailing details or receipt.
abstract final class RequestAttempt {
  static String getOrCreate() {
    final existing = storage.read();
    if (existing != null && RegExp(r'^[A-Za-z0-9_-]{43}$').hasMatch(existing)) {
      return existing;
    }
    final random = Random.secure();
    final key = base64UrlEncode(
      List.generate(32, (_) => random.nextInt(256)),
    ).replaceAll('=', '');
    storage.write(key);
    return key;
  }

  static void complete(String key) {
    if (storage.read() == key) storage.clear();
  }
}
