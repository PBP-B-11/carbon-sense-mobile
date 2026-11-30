import 'dart:convert';

import 'package:carbon_sense_mobile/core/api_client.dart';
import 'package:carbon_sense_mobile/core/session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response jsonResponse(Object data, [int status = 200]) => http.Response(
  jsonEncode(data),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  setUp(() => AppSession.token.value = null);

  test('sends the shared token and JSON body', () async {
    late http.Request sent;
    final api = ApiClient(
      MockClient((request) async {
        sent = request;
        return jsonResponse({'ok': true}, 201);
      }),
    );
    AppSession.token.value = 'abc123';

    final data = await api.request(
      'POST',
      'tracker/activities/',
      body: {'activity_type': 'beef', 'quantity': '150'},
      query: {'page': '2'},
    );

    expect(data, {'ok': true});
    expect(sent.url.path, '/api/v1/tracker/activities/');
    expect(sent.url.queryParameters, {'page': '2'});
    expect(sent.headers['Authorization'], 'Token abc123');
    expect(jsonDecode(sent.body), {'activity_type': 'beef', 'quantity': '150'});
  });

  test('omits the Authorization header for guests', () async {
    late http.Request sent;
    final api = ApiClient(
      MockClient((request) async {
        sent = request;
        return jsonResponse({});
      }),
    );

    await api.request('GET', 'challenges/');

    expect(sent.headers.containsKey('Authorization'), isFalse);
  });

  test('a rejected token clears the shared session', () async {
    final api = ApiClient(
      MockClient(
        (_) async => jsonResponse({'detail': 'Token tidak valid.'}, 401),
      ),
    );
    AppSession.token.value = 'expired';

    await expectLater(
      api.request('GET', 'tracker/dashboard/'),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 401)),
    );
    expect(AppSession.token.value, isNull);
  });

  test('validation errors keep per-field messages', () async {
    final api = ApiClient(
      MockClient(
        (_) async => jsonResponse({
          'quantity': ['Quantity must be greater than zero.'],
          '__all__': ['Gagal menghitung emisi. Coba lagi.'],
        }, 400),
      ),
    );

    final error = await api
        .request('POST', 'tracker/estimate/', body: {})
        .then<ApiException?>(
          (_) => null,
          onError: (Object e) => e as ApiException,
        );

    expect(error!.statusCode, 400);
    expect(error.fieldError('quantity'), 'Quantity must be greater than zero.');
    expect(error.fieldError('__all__'), 'Gagal menghitung emisi. Coba lagi.');
    expect(error.fieldError('date'), isNull);
    expect(error.message, contains('Gagal menghitung emisi.'));
  });

  test('204 responses return an empty map', () async {
    final api = ApiClient(MockClient((_) async => http.Response('', 204)));
    AppSession.token.value = 'abc123';

    expect(await api.request('DELETE', 'tracker/activities/1/'), isEmpty);
  });
}
