import 'dart:async';
import 'dart:convert';

import 'package:carbon_sense_mobile/modules/komunitas/services/community_api.dart';
import 'package:carbon_sense_mobile/modules/komunitas/models/community_models.dart';
import 'package:carbon_sense_mobile/modules/komunitas/widgets/comment_tile.dart';
import 'package:carbon_sense_mobile/modules/komunitas/widgets/community_format.dart';
import 'package:carbon_sense_mobile/modules/komunitas/widgets/news_launcher.dart';
import 'package:carbon_sense_mobile/modules/komunitas/widgets/news_preview.dart';
import 'package:carbon_sense_mobile/modules/komunitas/widgets/post_card.dart';
import 'package:carbon_sense_mobile/modules/komunitas/screens/komunitas_page.dart';
import 'package:carbon_sense_mobile/modules/shared/auth_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  http.Response jsonResponse(
    Object data, [
    int status = 200,
    Map<String, String> headers = const {},
  ]) => http.Response.bytes(
    utf8.encode(jsonEncode(data)),
    status,
    headers: {'content-type': 'application/json', ...headers},
  );

  const postJson = {
    'id': '11111111-1111-1111-1111-111111111111',
    'author': 'rani',
    'category': 'berita',
    'content': '',
    'news_title': 'Hutan kota bertambah',
    'news_source': 'Media Hijau',
    'news_url': 'https://example.com/hutan',
    'news_snippet': 'Ringkasan berita.',
    'created_at': '2026-10-30T07:01:12.133046Z',
    'updated_at': '2026-10-30T07:01:12.133060Z',
    'like_count': 3,
    'comment_count': 1,
    'is_liked': true,
  };

  const commentJson = {
    'id': 7,
    'post': '11111111-1111-1111-1111-111111111111',
    'author': 'budi',
    'content': 'Setuju 🌱',
    'created_at': '2026-10-30T08:00:00Z',
  };

  Matcher apiError(String message, [int? status]) => throwsA(
    isA<CommunityApiException>()
        .having((e) => e.message, 'message', message)
        .having((e) => e.statusCode, 'statusCode', status),
  );

  test('fetchPosts sends filters and parses one page', () async {
    late http.Request sent;
    final api = CommunityApi(
      MockClient((request) async {
        sent = request;
        return jsonResponse({
          'count': 11,
          'next': 'http://example.com/?page=3',
          'previous': null,
          'results': [postJson],
        });
      }),
    );

    final page = await api.fetchPosts(
      page: 2,
      category: PostCategory.berita,
      query: ' hutan ',
      token: 'abc',
    );

    expect(sent.url.path, endsWith('/community/posts/'));
    expect(sent.url.queryParameters, {
      'page': '2',
      'category': 'berita',
      'q': 'hutan',
    });
    expect(sent.headers['Authorization'], 'Token abc');
    expect(page.hasNext, isTrue);
    expect(page.items.single.category, PostCategory.berita);
    expect(page.items.single.hasNews, isTrue);
    expect(page.items.single.likeCount, 3);
    expect(page.items.single.isLiked, isTrue);
  });

  test('guests send no token and the last page has no next', () async {
    late http.Request sent;
    final api = CommunityApi(
      MockClient((request) async {
        sent = request;
        return jsonResponse({
          'next': null,
          'results': [commentJson],
        });
      }),
    );

    final page = await api.fetchComments('p1');

    expect(sent.headers.containsKey('Authorization'), isFalse);
    expect(page.hasNext, isFalse);
    expect(page.items.single.content, 'Setuju 🌱');
  });

  test('writes use the expected method, path, and body', () async {
    final sent = <http.Request>[];
    final api = CommunityApi(
      MockClient((request) async {
        sent.add(request);
        if (request.method == 'DELETE' && !request.url.path.endsWith('like/')) {
          return http.Response('', 204);
        }
        if (request.url.path.endsWith('like/')) {
          return jsonResponse({'liked': false, 'count': 2});
        }
        if (request.url.path.contains('comment')) {
          return jsonResponse(commentJson, 201);
        }
        return jsonResponse(postJson, 201);
      }),
    );

    await api.createPost(
      category: PostCategory.tips,
      content: 'Bawa tumbler',
      token: 't',
    );
    await api.updateComment(7, content: 'Ubah', token: 't');
    final like = await api.setLike('p1', liked: false, token: 't');
    await api.shareNews(url: 'https://example.com/hutan', token: 't');
    await api.deletePost('p1', token: 't');

    expect(
      [for (final r in sent) '${r.method} ${r.url.path.split('/v1/').last}'],
      [
        'POST community/posts/',
        'PUT community/comments/7/',
        'DELETE community/posts/p1/like/',
        'POST community/news/share/',
        'DELETE community/posts/p1/',
      ],
    );
    expect(jsonDecode(sent.first.body), {
      'category': 'tips',
      'content': 'Bawa tumbler',
    });
    expect(like, (isLiked: false, likeCount: 2));
  });

  test('news without a publish date is accepted', () async {
    final api = CommunityApi(
      MockClient(
        (_) async => jsonResponse({
          'results': [
            {
              'title': 'Judul',
              'snippet': '',
              'url': 'https://example.com',
              'source': '',
              'published_at': null,
            },
          ],
        }),
      ),
    );

    expect((await api.fetchNews()).single.publishedAt, isNull);
  });

  test('server errors become readable messages', () async {
    CommunityApi failing(
      int status,
      Object body, [
      Map<String, String> headers = const {},
    ]) => CommunityApi(
      MockClient((_) async => jsonResponse(body, status, headers)),
    );

    await expectLater(
      failing(400, {
        'content': ['Bidang ini wajib diisi.'],
      }).createComment('p1', content: '', token: 't'),
      apiError('Bidang ini wajib diisi.', 400),
    );
    await expectLater(
      failing(
        429,
        {'detail': 'Request was throttled.'},
        {'retry-after': '8'},
      ).createComment('p1', content: 'a', token: 't'),
      apiError('Tunggu 8 detik sebelum mencoba lagi.', 429),
    );
    await expectLater(
      failing(401, {'detail': 'Invalid token.'}).fetchPosts(token: 'lama'),
      apiError('Sesi berakhir. Silakan masuk lagi.', 401),
    );
    await expectLater(
      failing(404, {'detail': 'Not found.'}).fetchPost('p1'),
      apiError('Data tidak ditemukan.', 404),
    );
    await expectLater(
      failing(500, {}).fetchPosts(),
      apiError('Server sedang tidak tersedia. Coba lagi.', 500),
    );
    await expectLater(
      failing(200, {'results': 'bukan daftar'}).fetchPosts(),
      apiError('Respons server tidak dapat dibaca.'),
    );
  });

  group('feed', () {
    const storage = MethodChannel(
      'plugins.it_nomads.com/flutter_secure_storage',
    );
    setUp(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(storage, (_) async => null);
    });
    tearDown(() {
      AuthSession.token.value = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(storage, null);
    });

    Map<String, Object> post(int number) => {
      ...postJson,
      'id': 'post-$number',
      'category': 'tips',
      'content': 'Postingan $number',
      'news_title': '',
    };

    http.Response page(List<int> numbers, {bool hasNext = false}) =>
        jsonResponse({
          'next': hasNext ? 'http://example.com/?page=2' : null,
          'results': [for (final number in numbers) post(number)],
        });

    const article = {
      'title': 'Mangrove ditanam lagi',
      'snippet': 'Warga pesisir menanam mangrove.',
      'url': 'https://example.com/mangrove',
      'source': 'Media Hijau',
      'published_at': null,
    };

    /// Permintaan berita dijawab dengan [news], tidak diteruskan ke [handler].
    Future<void> pumpFeed(
      WidgetTester tester,
      MockClientHandler handler, {
      List<Object> news = const [],
    }) async {
      final client = MockClient(
        (request) async => request.url.path.endsWith('/community/news/')
            ? jsonResponse({'results': news})
            : handler(request),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: KomunitasPage(client: client)),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('loads the next page on scroll without duplicates', (
      tester,
    ) async {
      final pages = <String>[];
      await pumpFeed(tester, (request) async {
        final number = request.url.queryParameters['page']!;
        pages.add(number);
        return number == '1'
            ? page([1, 2, 3, 4, 5, 6], hasNext: true)
            : page([6, 7]);
      });
      expect(find.text('Postingan 1'), findsOneWidget);

      await tester.drag(find.byType(ListView), const Offset(0, -3000));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -3000));
      await tester.pumpAndSettle();

      expect(pages, ['1', '2']);
      expect(find.text('Postingan 6'), findsOneWidget);
      expect(find.text('Postingan 7'), findsOneWidget);
    });

    testWidgets('shows an error, retries, then shows the empty state', (
      tester,
    ) async {
      var calls = 0;
      await pumpFeed(tester, (_) async {
        calls++;
        return calls == 1 ? jsonResponse({}, 500) : page([]);
      });
      expect(
        find.text('Server sedang tidak tersedia. Coba lagi.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();

      expect(find.text('Belum ada postingan.'), findsOneWidget);
    });

    testWidgets('an expired token falls back to the guest feed', (
      tester,
    ) async {
      AuthSession.token.value = 'lama';
      final authorizations = <String?>[];
      await pumpFeed(tester, (request) async {
        final authorization = request.headers['Authorization'];
        authorizations.add(authorization);
        return authorization == null ? page([1]) : jsonResponse({}, 401);
      });

      expect(authorizations, ['Token lama', null]);
      expect(AuthSession.token.value, isNull);
      expect(find.text('Postingan 1'), findsOneWidget);
    });

    testWidgets('category and search reload from page one and combine', (
      tester,
    ) async {
      final queries = <Map<String, String>>[];
      await pumpFeed(tester, (request) async {
        final query = request.url.queryParameters;
        queries.add(query);
        if (query['q'] != null) return page([]);
        return page([query['category'] == null ? 1 : 2]);
      });

      await tester.tap(find.widgetWithText(ChoiceChip, 'Diskusi'));
      await tester.pumpAndSettle();
      expect(find.text('Postingan 1'), findsNothing);
      expect(find.text('Postingan 2'), findsOneWidget);

      await tester.tap(find.byTooltip('Cari postingan'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), ' sepeda ');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text('Hasil untuk "sepeda"'), findsOneWidget);
      expect(find.text('Tidak ada postingan yang cocok.'), findsOneWidget);

      await tester.tap(find.byTooltip('Tutup pencarian'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Postingan 2'), findsOneWidget);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Semua'));
      await tester.pumpAndSettle();

      expect(queries, [
        {'page': '1'},
        {'page': '1', 'category': 'diskusi'},
        {'page': '1', 'category': 'diskusi', 'q': 'sepeda'},
        {'page': '1', 'category': 'diskusi'},
        {'page': '1'},
      ]);
    });

    testWidgets('guests are asked to sign in before liking', (tester) async {
      final methods = <String>[];
      await pumpFeed(tester, (request) async {
        methods.add(request.method);
        return page([1]);
      });

      await tester.tap(find.byTooltip('Batal suka'));
      await tester.pumpAndSettle();

      expect(
        find.text('Silakan masuk di tab Profil terlebih dahulu.'),
        findsOneWidget,
      );
      expect(methods, ['GET']);
    });

    testWidgets('like shows at once, ignores repeat taps, and reverts', (
      tester,
    ) async {
      AuthSession.token.value = 'abc';
      final response = Completer<http.Response>();
      final methods = <String>[];
      await pumpFeed(tester, (request) async {
        if (request.url.path.endsWith('/profile/')) {
          return jsonResponse({'username': 'budi'});
        }
        methods.add(request.method);
        return request.method == 'GET' ? page([1]) : response.future;
      });
      expect(find.text('3'), findsOneWidget);

      await tester.tap(find.byTooltip('Batal suka'));
      await tester.pump();
      expect(find.text('2'), findsOneWidget);
      await tester.tap(find.byTooltip('Suka'));
      await tester.pump();

      response.complete(jsonResponse({}, 500));
      await tester.pumpAndSettle();

      expect(methods, ['GET', 'DELETE']);
      expect(find.text('3'), findsOneWidget);
      expect(
        find.text('Server sedang tidak tersedia. Coba lagi.'),
        findsOneWidget,
      );
    });

    testWidgets('a successful like uses the count from the server', (
      tester,
    ) async {
      AuthSession.token.value = 'abc';
      await pumpFeed(
        tester,
        (request) async => request.method == 'GET'
            ? page([1])
            : jsonResponse({'liked': false, 'count': 9}),
      );

      await tester.tap(find.byTooltip('Batal suka'));
      await tester.pumpAndSettle();

      expect(find.text('9'), findsOneWidget);
      expect(find.byTooltip('Suka'), findsOneWidget);
    });

    testWidgets('guests get a button that leads to sign in', (tester) async {
      var signIns = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: KomunitasPage(
              client: MockClient(
                (request) async => request.url.path.endsWith('/news/')
                    ? jsonResponse({'results': <Object>[]})
                    : page([1]),
              ),
              onSignIn: () => signIns++,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Masuk'));
      expect(signIns, 1);
    });

    testWidgets('guests are asked to sign in before writing', (tester) async {
      await pumpFeed(tester, (_) async => page([1]));

      await tester.tap(find.text('Tulis'));
      await tester.pumpAndSettle();

      expect(
        find.text('Silakan masuk di tab Profil terlebih dahulu.'),
        findsOneWidget,
      );
      expect(find.text('Tulis postingan'), findsNothing);
    });

    testWidgets('writing a post keeps the text on cooldown, then sends it', (
      tester,
    ) async {
      AuthSession.token.value = 'abc';
      final bodies = <Object?>[];
      var feedRequests = 0;
      await pumpFeed(tester, (request) async {
        if (request.url.path.endsWith('/profile/')) {
          return jsonResponse({'username': 'rani'});
        }
        if (request.method == 'GET') {
          feedRequests++;
          return page([feedRequests]);
        }
        bodies.add(jsonDecode(request.body));
        return bodies.length == 1
            ? jsonResponse({}, 429, {'retry-after': '8'})
            : jsonResponse(post(9), 201);
      });

      await tester.tap(find.text('Tulis'));
      await tester.pumpAndSettle();
      expect(find.text('rani'), findsOneWidget);

      // Teks kosong tidak bisa dikirim.
      await tester.enterText(find.byType(TextField), '   ');
      await tester.tap(find.text('Posting'));
      await tester.pumpAndSettle();
      expect(bodies, isEmpty);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Diskusi'));
      await tester.enterText(find.byType(TextField), ' Naik sepeda yuk ');
      await tester.pump();
      await tester.tap(find.text('Posting'));
      await tester.pumpAndSettle();
      expect(find.text('Tunggu 8 detik sebelum mencoba lagi.'), findsOneWidget);
      expect(find.text(' Naik sepeda yuk '), findsOneWidget);

      await tester.tap(find.text('Posting'));
      await tester.pumpAndSettle();

      expect(bodies.last, {
        'category': 'diskusi',
        'content': 'Naik sepeda yuk',
      });
      expect(find.text('Tulis postingan'), findsNothing);
      expect(find.text('Postingan terkirim.'), findsOneWidget);
      expect(find.text('Postingan 2'), findsOneWidget);
      // Snackbar tidak boleh menutupi tombol "Tulis".
      expect(
        tester.getRect(find.text('Postingan terkirim.')).bottom,
        lessThanOrEqualTo(
          tester.getRect(find.byType(FloatingActionButton)).top,
        ),
      );
    });

    testWidgets('closing a draft asks before discarding it', (tester) async {
      AuthSession.token.value = 'abc';
      await pumpFeed(
        tester,
        (request) async => request.url.path.endsWith('/profile/')
            ? jsonResponse({'username': 'rani'})
            : page([1]),
      );
      await tester.tap(find.text('Tulis'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Draf');
      await tester.pump();

      await tester.tap(find.byTooltip('Tutup'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lanjut menulis'));
      await tester.pumpAndSettle();
      expect(find.text('Draf'), findsOneWidget);

      await tester.tap(find.byTooltip('Tutup'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buang'));
      await tester.pumpAndSettle();

      expect(find.text('Tulis postingan'), findsNothing);
      expect(find.text('Postingan 1'), findsOneWidget);
    });

    group('news', () {
      Future<http.Response> Function(http.Request) respond(
        List<http.Request> shared,
      ) => (request) async {
        if (request.url.path.endsWith('/profile/')) {
          return jsonResponse({'username': 'rani'});
        }
        if (request.method == 'GET') return page([1]);
        shared.add(request);
        return jsonResponse(post(9), 201);
      };

      testWidgets('is hidden for other categories and during search', (
        tester,
      ) async {
        await pumpFeed(tester, respond([]), news: [article]);
        expect(find.text('Berita hangat'), findsOneWidget);
        expect(find.text('Mangrove ditanam lagi'), findsOneWidget);

        await tester.tap(find.widgetWithText(ChoiceChip, 'Tips'));
        await tester.pumpAndSettle();
        expect(find.text('Berita hangat'), findsNothing);

        await tester.tap(find.widgetWithText(ChoiceChip, 'Berita'));
        await tester.pumpAndSettle();
        expect(find.text('Berita hangat'), findsOneWidget);
      });

      testWidgets('opens the article from the carousel and from a post', (
        tester,
      ) async {
        // Layar tinggi supaya postingan di bawah carousel ikut terbangun.
        tester.view.physicalSize = const Size(800, 1400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final opened = <Uri>[];
        final original = launchNewsUrl;
        addTearDown(() => launchNewsUrl = original);
        var succeed = true;
        launchNewsUrl = (url) async {
          opened.add(url);
          return succeed;
        };
        await pumpFeed(
          tester,
          (_) async => jsonResponse({
            'next': null,
            'results': [postJson],
          }),
          news: [article],
        );

        await tester.tap(find.text('Mangrove ditanam lagi'));
        await tester.pumpAndSettle();
        succeed = false;
        await tester.tap(find.text('Baca berita'));
        await tester.pumpAndSettle();

        expect(opened, [
          Uri.parse('https://example.com/mangrove'),
          Uri.parse('https://example.com/hutan'),
        ]);
        expect(find.text('Berita tidak bisa dibuka.'), findsOneWidget);
        // Mengetuk berita tidak membuka detail postingan.
        expect(find.byTooltip('Kembali'), findsNothing);
      });

      testWidgets('shares an article from the carousel without a caption', (
        tester,
      ) async {
        AuthSession.token.value = 'abc';
        final shared = <http.Request>[];
        await pumpFeed(tester, respond(shared), news: [article]);

        await tester.tap(find.text('Bagikan ke feed'));
        await tester.pumpAndSettle();
        expect(find.byType(NewsPreview), findsOneWidget);
        expect(shared, isEmpty);

        await tester.tap(find.text('Posting'));
        await tester.pumpAndSettle();

        expect(shared.single.url.path, endsWith('/community/news/share/'));
        expect(jsonDecode(shared.single.body), {
          'url': 'https://example.com/mangrove',
          'content': '',
        });
        expect(find.text('Postingan terkirim.'), findsOneWidget);
      });

      testWidgets('attaches and detaches an article while writing', (
        tester,
      ) async {
        // Layar tinggi supaya lampiran di bawah kolom teks ikut terlihat.
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        AuthSession.token.value = 'abc';
        final shared = <http.Request>[];
        await pumpFeed(tester, respond(shared), news: [article]);
        await tester.tap(find.text('Tulis'));
        await tester.pumpAndSettle();

        Future<void> attach() async {
          await tester.tap(find.text('Lampirkan berita'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Mangrove ditanam lagi').last);
          await tester.pumpAndSettle();
        }

        await attach();
        await tester.tap(find.text('Batalkan berita'));
        await tester.pumpAndSettle();
        expect(find.byType(NewsPreview), findsNothing);

        await attach();
        await tester.enterText(find.byType(TextField), 'Keren');
        await tester.pump();
        await tester.tap(find.text('Posting'));
        await tester.pumpAndSettle();

        expect(jsonDecode(shared.single.body), {
          'url': 'https://example.com/mangrove',
          'content': 'Keren',
        });
      });
    });

    group('own posts', () {
      late List<String> sent;

      Future<void> pumpOwn(
        WidgetTester tester, {
        Map<String, Object>? own,
        http.Response Function(http.Request request)? write,
      }) async {
        AuthSession.token.value = 'abc';
        sent = [];
        await pumpFeed(tester, (request) async {
          if (request.url.path.endsWith('/profile/')) {
            return jsonResponse({'username': 'rani'});
          }
          if (request.method == 'GET') {
            return jsonResponse({
              'next': null,
              'results': [
                own ?? post(1),
                {...post(2), 'author': 'budi'},
              ],
            });
          }
          sent.add('${request.method} ${request.body}'.trim());
          return write!(request);
        });
      }

      Future<void> choose(WidgetTester tester, String action) async {
        await tester.tap(find.byTooltip('Menu postingan'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(action));
        await tester.pumpAndSettle();
      }

      testWidgets('only own posts have a menu', (tester) async {
        await pumpOwn(tester);

        expect(find.byType(PostCard), findsNWidgets(2));
        expect(find.byTooltip('Menu postingan'), findsOneWidget);
      });

      testWidgets('delete asks first, then removes the post', (tester) async {
        await pumpOwn(tester, write: (_) => http.Response('', 204));

        await choose(tester, 'Hapus postingan');
        await tester.tap(find.text('Batal'));
        await tester.pumpAndSettle();
        expect(sent, isEmpty);

        await choose(tester, 'Hapus postingan');
        await tester.tap(find.text('Hapus'));
        await tester.pumpAndSettle();

        expect(sent, ['DELETE']);
        expect(find.text('Postingan 1'), findsNothing);
        expect(find.text('Postingan 2'), findsOneWidget);
      });

      testWidgets('a failed delete keeps the post', (tester) async {
        await pumpOwn(tester, write: (_) => jsonResponse({}, 500));

        await choose(tester, 'Hapus postingan');
        await tester.tap(find.text('Hapus'));
        await tester.pumpAndSettle();

        expect(find.text('Postingan 1'), findsOneWidget);
        expect(
          find.text('Server sedang tidak tersedia. Coba lagi.'),
          findsOneWidget,
        );
      });

      testWidgets('edit prefills the form and updates the card', (
        tester,
      ) async {
        await pumpOwn(
          tester,
          write: (_) => jsonResponse({...post(1), 'content': 'Sudah diubah'}),
        );

        await choose(tester, 'Edit postingan');
        expect(find.widgetWithText(TextField, 'Postingan 1'), findsOneWidget);
        await tester.enterText(find.byType(TextField), 'Sudah diubah');
        await tester.pump();
        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle();

        expect(sent, ['PUT {"category":"tips","content":"Sudah diubah"}']);
        expect(find.text('Sudah diubah'), findsOneWidget);
        expect(find.text('Postingan 1'), findsNothing);
      });

      testWidgets('only an edited post is marked as edited', (tester) async {
        await pumpOwn(
          tester,
          own: postJson,
          write: (_) => jsonResponse({
            ...postJson,
            'content': 'Caption baru',
            'updated_at': '2026-10-30T09:00:00Z',
          }),
        );
        expect(find.textContaining('diedit'), findsNothing);

        // Menyimpan tanpa perubahan tidak mengirim apa pun.
        await choose(tester, 'Edit postingan');
        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle();
        expect(sent, isEmpty);
        expect(find.textContaining('diedit'), findsNothing);

        await choose(tester, 'Edit postingan');
        await tester.enterText(find.byType(TextField), 'Caption baru');
        await tester.pump();
        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle();

        expect(find.textContaining('· diedit'), findsOneWidget);
      });

      testWidgets('a news post can be saved without caption', (tester) async {
        final news = {...postJson, 'content': 'Menarik'};
        await pumpOwn(tester, own: news, write: (_) => jsonResponse(postJson));

        await choose(tester, 'Edit postingan');
        expect(find.byType(ChoiceChip), findsNothing);
        await tester.enterText(find.byType(TextField), '');
        await tester.pump();
        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle();

        expect(sent, ['PUT {"category":"berita","content":""}']);
        expect(find.text('Menarik'), findsNothing);
      });
    });

    group('detail', () {
      Map<String, Object> comment(int id) => {
        ...commentJson,
        'id': id,
        'content': 'Komentar $id',
      };

      http.Response comments(List<int> ids, {bool hasNext = false}) =>
          jsonResponse({
            'next': hasNext ? 'http://example.com/?page=2' : null,
            'results': [for (final id in ids) comment(id)],
          });

      Future<void> openDetail(
        WidgetTester tester,
        Future<http.Response> Function(http.Request request) respond,
      ) async {
        await pumpFeed(tester, (request) async {
          final path = request.url.path;
          if (path.endsWith('/profile/')) {
            return jsonResponse({'username': 'sari'});
          }
          if (path.endsWith('/community/posts/')) return page([1]);
          if (request.method == 'GET' && path.endsWith('/post-1/')) {
            return jsonResponse(post(1));
          }
          return respond(request);
        });
        await tester.tap(find.text('1 komentar'));
        await tester.pumpAndSettle();
      }

      testWidgets('shows comments oldest first and loads older ones', (
        tester,
      ) async {
        await openDetail(
          tester,
          (request) async => request.url.queryParameters['page'] == '1'
              ? comments([3, 2], hasNext: true)
              : comments([2, 1]),
        );
        double top(String text) => tester.getTopLeft(find.text(text)).dy;
        expect(top('Komentar 2'), lessThan(top('Komentar 3')));
        expect(
          find.text('Masuk lewat tab Profil untuk berkomentar.'),
          findsOneWidget,
        );

        await tester.tap(find.text('Lihat komentar sebelumnya'));
        await tester.pumpAndSettle();

        expect(top('Komentar 1'), lessThan(top('Komentar 2')));
        expect(find.text('Komentar 2'), findsOneWidget);
        expect(find.text('Lihat komentar sebelumnya'), findsNothing);
      });

      testWidgets('keeps the text on cooldown, then sends and updates counts', (
        tester,
      ) async {
        AuthSession.token.value = 'abc';
        var posts = 0;
        await openDetail(tester, (request) async {
          if (request.method == 'GET') return comments([]);
          posts++;
          return posts == 1
              ? jsonResponse({}, 429, {'retry-after': '5'})
              : jsonResponse(comment(9), 201);
        });
        expect(find.text('Belum ada komentar.'), findsOneWidget);

        await tester.enterText(find.byType(TextField), 'Komentar 9');
        await tester.pump();
        await tester.tap(find.byTooltip('Kirim komentar'));
        await tester.pumpAndSettle();
        expect(
          find.text('Tunggu 5 detik sebelum mencoba lagi.'),
          findsOneWidget,
        );
        expect(find.widgetWithText(TextField, 'Komentar 9'), findsOneWidget);

        await tester.tap(find.byTooltip('Kirim komentar'));
        await tester.pumpAndSettle();
        expect(find.widgetWithText(CommentTile, 'Komentar 9'), findsOneWidget);
        expect(find.text('Komentar (2)'), findsOneWidget);
        expect(find.text('Komentar terkirim.'), findsOneWidget);
        // Snackbar tidak boleh menutupi kolom ketik.
        expect(
          tester.getRect(find.text('Komentar terkirim.')).bottom,
          lessThanOrEqualTo(
            tester.getRect(find.byTooltip('Kirim komentar')).top,
          ),
        );

        await tester.tap(find.byTooltip('Kembali'));
        await tester.pumpAndSettle();
        expect(find.text('2 komentar'), findsOneWidget);
      });

      testWidgets('edits own comment and keeps the unsent draft', (
        tester,
      ) async {
        AuthSession.token.value = 'abc';
        await openDetail(tester, (request) async {
          if (request.method == 'GET') {
            return jsonResponse({
              'next': null,
              'results': [
                {...comment(2), 'author': 'budi'},
                {...comment(1), 'author': 'sari'},
              ],
            });
          }
          expect(request.method, 'PUT');
          expect(request.url.path, endsWith('/community/comments/1/'));
          return jsonResponse({
            ...comment(1),
            'author': 'sari',
            'content': 'Sudah diubah',
          });
        });
        // Hanya komentar sendiri yang punya menu.
        expect(find.byTooltip('Menu komentar'), findsOneWidget);
        await tester.enterText(find.byType(TextField), 'Draf baru');

        await tester.tap(find.byTooltip('Menu komentar'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Edit komentar'));
        await tester.pumpAndSettle();
        expect(find.widgetWithText(TextField, 'Komentar 1'), findsOneWidget);

        await tester.enterText(find.byType(TextField), 'Sudah diubah');
        await tester.pump();
        await tester.tap(find.byTooltip('Simpan komentar'));
        await tester.pumpAndSettle();

        expect(
          find.widgetWithText(CommentTile, 'Sudah diubah'),
          findsOneWidget,
        );
        expect(find.text('Mengedit komentar'), findsNothing);
        expect(find.widgetWithText(TextField, 'Draf baru'), findsOneWidget);
        expect(find.text('Komentar diperbarui.'), findsOneWidget);
      });

      testWidgets('deletes own comment after confirmation', (tester) async {
        AuthSession.token.value = 'abc';
        var deletes = 0;
        await openDetail(tester, (request) async {
          if (request.method == 'GET') {
            return jsonResponse({
              'next': null,
              'results': [
                {...comment(1), 'author': 'sari'},
              ],
            });
          }
          expect(request.method, 'DELETE');
          deletes++;
          return http.Response('', 204);
        });

        Future<void> chooseDelete() async {
          await tester.tap(find.byTooltip('Menu komentar'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Hapus komentar'));
          await tester.pumpAndSettle();
        }

        await chooseDelete();
        await tester.tap(find.text('Batal'));
        await tester.pumpAndSettle();
        expect(deletes, 0);

        await chooseDelete();
        await tester.tap(find.text('Hapus'));
        await tester.pumpAndSettle();

        expect(deletes, 1);
        expect(find.byType(CommentTile), findsNothing);
        expect(find.text('Komentar (0)'), findsOneWidget);

        await tester.tap(find.byTooltip('Kembali'));
        await tester.pumpAndSettle();
        expect(find.text('0 komentar'), findsOneWidget);
      });

      testWidgets('a deleted post shows a message', (tester) async {
        await openDetail(tester, (_) async => jsonResponse({}, 404));

        expect(find.text('Data tidak ditemukan.'), findsOneWidget);
      });
    });

    testWidgets('a news post without caption shows the article', (
      tester,
    ) async {
      await pumpFeed(
        tester,
        (_) async => jsonResponse({
          'next': null,
          'results': [postJson],
        }),
      );

      expect(find.byType(PostCard), findsOneWidget);
      expect(find.text('Hutan kota bertambah'), findsOneWidget);
      expect(find.text('Media Hijau'), findsOneWidget);
    });
  });

  test('timeAgo uses Indonesian units', () {
    final now = DateTime(2026, 12, 7, 12);
    String ago(Duration duration) => timeAgo(now.subtract(duration), now: now);

    expect(ago(const Duration(seconds: 5)), 'baru saja');
    expect(ago(const Duration(minutes: 5)), '5 menit lalu');
    expect(ago(const Duration(hours: 2)), '2 jam lalu');
    expect(ago(const Duration(days: 3)), '3 hari lalu');
    expect(timeAgo(DateTime(2026, 10, 30, 9), now: now), '30 Okt 2026');
  });
}
