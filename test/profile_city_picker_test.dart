import 'dart:convert';

import 'package:carbon_sense_mobile/modules/profil/profile_api.dart';
import 'package:carbon_sense_mobile/modules/profil/profile_dialogs.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets(
    'City picker highlights the current city and returns a signed city',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final client = MockClient((request) async {
        expect(request.url.path, '/api/v1/profile/cities/');
        expect(request.url.queryParameters['q'], 'bogor');
        return http.Response(
          jsonEncode({
            'results': [
              {'label': 'Bogor, Jawa Barat', 'token': 'signed-bogor'},
            ],
          }),
          200,
        );
      });
      addTearDown(client.close);
      ProfileCity? picked;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async => picked = await ProfileCityPicker.show(
                  context,
                  ProfileApi(client),
                  selectedCity: 'Depok',
                ),
                child: const Text('Pilih'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Pilih'));
      await tester.pumpAndSettle();
      expect(find.text('Pilih kota domisili'), findsOneWidget);
      expect(find.text('Depok'), findsOneWidget);
      expect(find.byIcon(Icons.check), findsOneWidget);
      expect(find.text('Gunakan lokasi saat ini'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Cari kota'),
        'bogor',
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bogor, Jawa Barat'));
      await tester.pumpAndSettle();
      expect(picked, (label: 'Bogor, Jawa Barat', token: 'signed-bogor'));
    },
  );

  testWidgets('Location offers a signed city for confirmation', (tester) async {
    const channel = MethodChannel('carbon_sense/profile_location');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var locationRequests = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'findCity');
      if (++locationRequests == 1) {
        throw PlatformException(code: 'permission_denied');
      }
      return ['Kota Depok'];
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final client = MockClient((request) async {
      expect(request.url.queryParameters['q'], 'Depok');
      return http.Response(
        jsonEncode({
          'results': [
            {'label': 'Depok, Jawa Barat', 'token': 'signed-depok'},
            {'label': 'Depok Jaya, Jawa Barat', 'token': 'other-city'},
          ],
        }),
        200,
      );
    });
    addTearDown(client.close);
    ProfileCity? picked;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => picked = await ProfileCityPicker.show(
                context,
                ProfileApi(client),
              ),
              child: const Text('Pilih'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Pilih'));
    await tester.pumpAndSettle();
    expect(locationRequests, 0);

    final locate = find.text('Gunakan lokasi saat ini');
    await tester.tap(locate);
    await tester.pumpAndSettle();
    expect(
      find.text('Izin lokasi belum diberikan. Cari kota secara manual.'),
      findsOneWidget,
    );
    expect(find.widgetWithText(TextField, 'Cari kota'), findsOneWidget);

    await tester.tap(locate);
    await tester.pumpAndSettle();
    expect(find.text('Depok Jaya, Jawa Barat'), findsNothing);
    expect(picked, isNull);
    await tester.tap(find.text('Depok, Jawa Barat'));
    await tester.pumpAndSettle();
    expect(picked, (label: 'Depok, Jawa Barat', token: 'signed-depok'));
  });
}
