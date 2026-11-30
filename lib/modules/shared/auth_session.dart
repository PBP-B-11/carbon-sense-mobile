import 'package:flutter/foundation.dart';

/// Holds the active DRF auth token shared across modules during an app session.
class AuthSession {
  AuthSession._();

  static final ValueNotifier<String?> token = ValueNotifier<String?>(null);
}
