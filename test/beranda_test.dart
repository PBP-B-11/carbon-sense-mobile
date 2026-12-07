import 'dart:convert';

import 'package:carbon_sense_mobile/modules/beranda/beranda_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('Beranda loads weekly emissions, tip, and news from API', (
    tester,
  ) async {
    final client = MockClient((request) async {
      if (request.url.path == '/api/v1/home/') {
        return http.Response(
          jsonEncode({
            'weekly_emissions': 14.2,
            'tip': {
              'id': 'tip-1',
              'title': 'Matikan lampu siang hari',
              'description': 'Manfaatkan cahaya matahari untuk ruangan.',
            },
            'news': [
              {
                'title': 'Transportasi Publik Makin Diminati',
                'source': 'Carbon Sense News',
                'url': '/community/',
                'time_str': 'Hari ini',
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      return http.Response('{}', 404);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: BerandaPage(client: client)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Jejak karbonmu'), findsOneWidget);
    expect(find.text('14.2 kg CO2e'), findsOneWidget);
    expect(find.text('Matikan lampu siang hari'), findsOneWidget);
    expect(find.text('Transportasi Publik Makin Diminati'), findsOneWidget);
  });
}
