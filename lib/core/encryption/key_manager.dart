import 'dart:convert';
import 'dart:math';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class KeyManager {

  static const _storage = FlutterSecureStorage();
  static const _keyName = 'aes_encryption_key';

  /// Get or create AES key (32 bytes for AES-256)
  static Future<String> getKey() async {

    final existingKey = await _storage.read(key: _keyName);

    if (existingKey != null) {
      return existingKey;
    }

    // Generate random 32-byte key
    final random = Random.secure();
    final values = List<int>.generate(
      32,
      (_) => random.nextInt(256),
    );

    final newKey = base64UrlEncode(values);

    await _storage.write(
      key: _keyName,
      value: newKey,
    );

    return newKey;
  }

}
