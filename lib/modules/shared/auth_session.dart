import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthSession {
  AuthSession._();

  static const _storage = FlutterSecureStorage();
  static const _key = 'auth_token';

  static final ValueNotifier<String?> token = ValueNotifier<String?>(null);

  static Future<void> restore() async {
    try {
      token.value = await _storage.read(key: _key);
    } on MissingPluginException {
      token.value = null;
    }
  }

  static Future<void> set(String? value) async {
    try {
      if (value == null) {
        await _storage.delete(key: _key);
      } else {
        await _storage.write(key: _key, value: value);
      }
    } on MissingPluginException {
      // Keep widget tests functional when the native plugin isn't registered.
    }
    token.value = value;
  }
}
