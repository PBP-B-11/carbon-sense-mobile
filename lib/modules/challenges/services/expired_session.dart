import '../../shared/auth_session.dart';

/// Signs the user out after the server rejected their token (401).
///
/// Clearing the saved token can fail (e.g. a broken Android keystore). The
/// user must still be signed out in memory, otherwise the page would keep
/// sending the dead token and never recover.
Future<void> expireSession() async {
  try {
    await AuthSession.set(null);
  } on Exception {
    AuthSession.token.value = null;
  }
}
