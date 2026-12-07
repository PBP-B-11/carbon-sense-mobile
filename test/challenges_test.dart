import 'dart:convert';

import 'package:carbon_sense_mobile/modules/challenges/challenges_page.dart';
import 'package:carbon_sense_mobile/modules/challenges/challenges_widgets.dart';
import 'package:carbon_sense_mobile/modules/shared/auth_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  tearDown(() {
    AuthSession.token.value = null;
  });

  http.Response jsonResponse(Object data, [int status = 200]) => http.Response(
    jsonEncode(data),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );

  final sampleChallenges = [
    {
      'id': '11111111-1111-1111-1111-111111111111',
      'title': 'Pekan Tanpa Kendaraan Pribadi',
      'description': 'Gunakan transportasi umum atau sepeda selama 7 hari.',
      'category': 'transportasi',
      'category_display': 'Transportasi',
      'duration_days': 7,
      'points': 100,
      'estimated_saving_kg': 12.5,
      'badge': 'Komuter Hijau',
      'icon': 'bike',
      'tone': 'moss',
      'participants': 14,
      'is_joined': false,
    },
    {
      'id': '22222222-2222-2222-2222-222222222222',
      'title': 'Hemat Listrik Malam',
      'description': 'Matikan perangkat elektronik yang tidak terpakai.',
      'category': 'energi',
      'category_display': 'Energi',
      'duration_days': 5,
      'points': 60,
      'estimated_saving_kg': 4.0,
      'badge': null,
      'icon': 'zap',
      'tone': 'amber',
      'participants': 8,
      'is_joined': false,
    },
  ];

  final sampleBadges = [
    {
      'id': 'aaaa1111-1111-1111-1111-111111111111',
      'name': 'Komuter Hijau',
      'requirement': 'Selesaikan Pekan Tanpa Kendaraan Pribadi',
      'icon': 'bike',
      'tone': 'moss',
      'earned_at': '2026-11-29T10:00:00Z',
    },
    {
      'id': 'bbbb2222-2222-2222-2222-222222222222',
      'name': 'Hijau 7 hari',
      'requirement': 'Check-in 7 hari berturut-turut',
      'icon': 'flame',
      'tone': 'amber',
      'earned_at': null,
    },
  ];

  testWidgets(
    'Guest can view challenges, open C3 badges, and filter category',
    (tester) async {
      final recordedQueries = <Map<String, String>>[];
      final client = MockClient((request) async {
        if (request.url.path == '/api/v1/challenges/') {
          recordedQueries.add(request.url.queryParameters);
          final kategori = request.url.queryParameters['kategori'];
          final filtered = kategori == null || kategori.isEmpty
              ? sampleChallenges
              : sampleChallenges
                    .where((c) => c['category'] == kategori)
                    .toList();
          return jsonResponse(filtered);
        }
        if (request.url.path == '/api/v1/challenges/badges/') {
          return jsonResponse(sampleBadges);
        }
        return jsonResponse({'error': 'not found'}, 404);
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ChallengesPage(client: client)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tantangan hijau'), findsOneWidget);
      expect(find.text('Modul 3, Eco-Challenges'), findsOneWidget);
      expect(find.text('Masuk untuk mulai tantangan'), findsOneWidget);
      expect(find.text('Komuter Hijau'), findsOneWidget);

      // Navigate to C3 Lencana screen
      await tester.tap(find.text('1 dari 2 · Lihat semua'));
      await tester.pumpAndSettle();
      expect(find.text('Sudah didapat & terkunci'), findsOneWidget);
      expect(find.text('1 dari 2 didapat'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pumpAndSettle();

      // Filter by Energi
      final verticalList = find.byType(Scrollable).first;
      final energiChip = find.widgetWithText(ChoiceChip, 'Energi');
      await tester.scrollUntilVisible(
        energiChip,
        200,
        scrollable: verticalList,
      );
      await tester.tap(energiChip);
      await tester.pumpAndSettle();

      expect(recordedQueries.last['kategori'], 'energi');
      expect(find.text('Hemat Listrik Malam'), findsOneWidget);
      expect(find.text('Pekan Tanpa Kendaraan Pribadi'), findsNothing);
    },
  );

  testWidgets(
    'Authenticated user can join via C2 detail, check in on C1, and leave',
    (tester) async {
      AuthSession.token.value = 'test-token-123';

      var joined = false;
      var checkedToday = false;
      var doneDays = 0;

      final client = MockClient((request) async {
        final path = request.url.path;
        if (path == '/api/v1/challenges/') {
          return jsonResponse([
            {...sampleChallenges[0], 'is_joined': joined},
          ]);
        }
        if (path == '/api/v1/challenges/badges/') {
          return jsonResponse(sampleBadges);
        }
        if (path == '/api/v1/challenges/progress/') {
          return jsonResponse({
            'stats': {
              'poin': 120,
              'streak': doneDays,
              'diikuti': joined ? 1 : 0,
              'selesai': 2,
              'lencana': 1,
              'total_lencana': 8,
            },
            'streak_at_risk': false,
            'active': joined
                ? {
                    'participation_id': 'part-1',
                    'challenge_id': '11111111-1111-1111-1111-111111111111',
                    'title': 'Pekan Tanpa Kendaraan Pribadi',
                    'started_at': '2026-11-29',
                    'done_days': doneDays,
                    'total_days': 7,
                    'percent': (doneDays * 100) ~/ 7,
                    'checked_today': checkedToday,
                  }
                : null,
          });
        }
        if (path ==
            '/api/v1/challenges/11111111-1111-1111-1111-111111111111/join/') {
          joined = true;
          return jsonResponse({
            'status': 'success',
            'message': 'Kamu mengikuti "Pekan Tanpa Kendaraan Pribadi".',
          });
        }
        if (path ==
            '/api/v1/challenges/11111111-1111-1111-1111-111111111111/checkin/') {
          checkedToday = true;
          doneDays = 1;
          return jsonResponse({
            'status': 'success',
            'completed': false,
            'message': 'Check-in hari ini tercatat.',
            'data': {
              'done_days': 1,
              'total_days': 7,
              'percent': 14,
              'completed': false,
              'badge': null,
              'badge_earned': null,
              'streak_badges': <String>[],
              'points_earned': 0,
              'total_points': 120,
              'streak': 1,
            },
          });
        }
        if (path ==
            '/api/v1/challenges/11111111-1111-1111-1111-111111111111/leave/') {
          joined = false;
          checkedToday = false;
          doneDays = 0;
          return jsonResponse({
            'status': 'success',
            'message': 'Kamu berhenti dari "Pekan Tanpa Kendaraan Pribadi".',
          });
        }
        return jsonResponse({'error': 'not found'}, 404);
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ChallengesPage(client: client)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('120'), findsOneWidget);
      expect(find.text('0 aktif'), findsOneWidget);

      // Open C2 detail page by tapping challenge card
      final verticalList = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('Pekan Tanpa Kendaraan Pribadi'),
        200,
        scrollable: verticalList,
      );
      await tester.tap(find.text('Pekan Tanpa Kendaraan Pribadi'));
      await tester.pumpAndSettle();

      expect(find.text('Detail tantangan'), findsOneWidget);
      await tester.tap(find.text('Ikuti Tantangan'));
      await tester.pumpAndSettle();

      expect(find.byType(ActiveChallengeCard), findsOneWidget);
      expect(find.text('0 dari 7 hari'), findsOneWidget);

      // Check-in from C1 active card
      await tester.scrollUntilVisible(
        find.text('Check-in hari ini'),
        -200,
        scrollable: verticalList,
      );
      await tester.tap(find.text('Check-in hari ini'));
      await tester.pumpAndSettle();

      expect(find.text('1 dari 7 hari'), findsOneWidget);
      expect(find.text('Sudah check-in hari ini'), findsOneWidget);

      // Leave from the C2 detail bottom bar
      await tester.ensureVisible(find.byType(ActiveChallengeCard));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(ActiveChallengeCard));
      await tester.pumpAndSettle();
      expect(find.text('Detail tantangan'), findsOneWidget);
      expect(find.text('Sen'), findsOneWidget);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Berhenti'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Berhenti'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('0 aktif'),
        -200,
        scrollable: verticalList,
      );
      expect(find.text('0 aktif'), findsOneWidget);
    },
  );
}
