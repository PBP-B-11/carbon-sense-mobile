import 'package:flutter/material.dart';

import '../../shared/auth_session.dart';
import '../../shared/cs_theme.dart';
import 'community_style.dart';

class CommunityMessage extends StatelessWidget {
  const CommunityMessage({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: communityText(15, color: csMuted),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: onRetry,
              style: OutlinedButton.styleFrom(
                foregroundColor: csInk,
                side: const BorderSide(color: csInk, width: 2),
              ),
              child: const Text('Coba lagi'),
            ),
          ],
        ],
      ),
    );
  }
}

/// Ajakan masuk untuk tamu, sama seperti di tab Challenges.
class CommunityGuestBanner extends StatelessWidget {
  const CommunityGuestBanner({super.key, this.onSignIn});

  /// Membuka tab Profil. Tombol disembunyikan jika `null`.
  final VoidCallback? onSignIn;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: csSurface,
        borderRadius: csCardRadius,
        border: Border.all(color: csInk, width: 2),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 21,
                backgroundColor: csLichen,
                foregroundColor: csInk,
                child: Icon(Icons.lock_outline, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Masuk untuk ikut bercerita',
                      style: communityText(14, weight: FontWeight.w700),
                    ),
                    Text(
                      'Masuk agar bisa menulis, menyukai, dan berkomentar.',
                      style: communityText(12, color: csMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (onSignIn != null) ...[
            const SizedBox(height: 14),
            CsPrimaryButton(label: 'Masuk', height: 46, onPressed: onSignIn),
          ],
        ],
      ),
    );
  }
}

/// Mengembalikan token jika pengguna sudah masuk. Jika tamu, menampilkan
/// ajakan masuk lalu mengembalikan null, jadi pemanggil cukup berhenti.
String? requireSignIn(BuildContext context, VoidCallback? onSignIn) {
  final token = AuthSession.token.value;
  if (token == null) showSignInPrompt(context, onSignIn);
  return token;
}

/// Pesan saat tamu mencoba aksi yang butuh akun.
void showSignInPrompt(BuildContext context, VoidCallback? onSignIn) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: communitySnackText(
          'Silakan masuk di tab Profil terlebih dahulu.',
        ),
        // Tanpa ini, snackbar bertombol tidak hilang sendiri.
        persist: false,
        action: onSignIn == null
            ? null
            : SnackBarAction(label: 'Masuk', onPressed: onSignIn),
      ),
    );
}
