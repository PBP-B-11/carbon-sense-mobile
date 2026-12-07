import 'dart:convert';

import 'package:carbon_sense_mobile/modules/profil/profile_api.dart';
import 'package:carbon_sense_mobile/modules/profil/profile_dialogs.dart';
import 'package:flutter/material.dart';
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
}
