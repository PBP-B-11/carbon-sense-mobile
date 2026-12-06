import 'dart:convert';

import 'package:carbon_sense_mobile/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('Guests can browse and sign in from Profile', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    var requestCount = 0;
    final client = MockClient((request) async {
      requestCount++;
      switch ((request.method, request.url.path)) {
        case ('POST', '/api/v1/auth/login/'):
          expect(jsonDecode(request.body), {
            'username': 'rani',
            'password': 'sandi-tes',
          });
          return http.Response(jsonEncode({'token': 'token-rani'}), 200);
        case ('GET', '/api/v1/profile/'):
          expect(request.headers['authorization'], 'Token token-rani');
          return http.Response(jsonEncode({'username': 'rani'}), 200);
        case ('POST', '/api/v1/auth/logout/'):
          expect(request.headers['authorization'], 'Token token-rani');
          return http.Response('', 204);
      }
      fail('Unexpected request ${request.method} ${request.url.path}');
    });
    addTearDown(client.close);
    await tester.pumpWidget(MyApp(client: client));

    expect(find.text('Jejak karbonmu'), findsOneWidget);
    expect(find.text('Mulai gratis'), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);

    const destinations = [
      ('Tracker', 'Carbon Tracker'),
      ('Challenges', 'Eco-Challenges'),
      ('Komunitas', 'Green Community'),
      ('Beranda', 'Jejak karbonmu'),
    ];
    for (final (tab, title) in destinations) {
      await tester.tap(find.text(tab));
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
    }

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(
      find.text('Masuk untuk melihat profil dan aktivitasmu.'),
      findsOneWidget,
    );
    expect(find.byType(PageView), findsNothing);
    expect(requestCount, 0);

    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();
    expect(
      find.text('Kenali jejak karbon dari aktivitas harianmu.'),
      findsOneWidget,
    );
    expect(find.text('42,6'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    await tester.drag(find.byType(PageView), const Offset(-350, 0));
    await tester.pumpAndSettle();
    expect(find.text('Mulai dari kebiasaan kecil.'), findsOneWidget);

    await tester.tap(find.text('Mulai gratis'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Buat akun'), findsOneWidget);
    expect(find.text('Pilih kota'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Profil kamu'), findsOneWidget);
    expect(requestCount, 0);

    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saya sudah punya akun'));
    await tester.pumpAndSettle();
    expect(find.text('Selamat datang kembali'), findsOneWidget);
    expect(find.text('Pilih kota'), findsNothing);
    final username = find.byKey(const ValueKey('Nama pengguna'));
    final password = find.byKey(const ValueKey('Kata sandi'));
    final passwordInput = find.descendant(
      of: password,
      matching: find.byType(EditableText),
    );
    final submit = find.widgetWithText(FilledButton, 'Masuk');
    expect(tester.getBottomLeft(submit).dy, greaterThan(740));

    await tester.tap(find.text('Lupa kata sandi?'));
    await tester.pumpAndSettle();
    expect(find.text('Pemulihan kata sandi belum tersedia.'), findsOneWidget);
    expect(requestCount, 0);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    await tester.enterText(username, 'rani');
    await tester.enterText(password, 'sandi-tes');
    expect(tester.widget<EditableText>(passwordInput).obscureText, isTrue);
    await tester.tap(find.text('Lihat'));
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(passwordInput).obscureText, isFalse);
    await tester.tap(find.text('Sembunyikan'));
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(passwordInput).obscureText, isTrue);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('@rani'), findsOneWidget);
    await tester.tap(find.text('Beranda'));
    await tester.pumpAndSettle();
    expect(find.text('Jejak karbonmu'), findsOneWidget);

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('@rani'), findsOneWidget);
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(find.text('@rani'), findsNothing);
    expect(find.text('Profil kamu'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('Mulai gratis'), findsNothing);
    await tester.tap(find.text('Beranda'));
    await tester.pumpAndSettle();
    expect(find.text('Jejak karbonmu'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
