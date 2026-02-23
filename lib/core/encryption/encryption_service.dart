import 'dart:math';
import 'dart:typed_data';

import 'package:encrypt/encrypt.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class EncryptionService {
  static final _storage = const FlutterSecureStorage();
  static const _keyName = "chat_encryption_key";

  // -----------------------------
  // Get or Create AES Key (32 bytes)
  // -----------------------------
  static Future<Key> _getKey() async {
    String? storedKey = await _storage.read(key: _keyName);

    if (storedKey != null) {
      return Key.fromBase64(storedKey);
    }

    final random = Random.secure();
    final keyBytes =
        Uint8List.fromList(List.generate(32, (_) => random.nextInt(256)));

    final key = Key(keyBytes);

    await _storage.write(
      key: _keyName,
      value: key.base64,
    );

    return key;
  }

  // -----------------------------
  // Encrypt Text
  // -----------------------------
  static Future<String> encryptText(String plainText) async {
    final key = await _getKey();
    final iv = IV.fromSecureRandom(16);

    final encrypter = Encrypter(AES(key));
    final encrypted = encrypter.encrypt(plainText, iv: iv);

    // Store IV + Cipher together
    return "${iv.base64}:${encrypted.base64}";
  }

  // -----------------------------
  // Decrypt Text
  // -----------------------------
  static Future<String> decryptText(String cipherText) async {
    try {
      final key = await _getKey();

      final parts = cipherText.split(":");
      if (parts.length != 2) {
        return "[Invalid Cipher Format]";
      }

      final iv = IV.fromBase64(parts[0]);
      final encrypted = Encrypted.fromBase64(parts[1]);

      final encrypter = Encrypter(AES(key));

      return encrypter.decrypt(encrypted, iv: iv);
    } catch (_) {
      return "[Decryption Failed]";
    }
  }
}
