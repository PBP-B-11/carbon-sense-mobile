import 'package:carbon_sense_mobile/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Bottom navigation opens each module', (tester) async {
    await tester.pumpWidget(const MyApp());

    // Urutan tab mengikuti Figma: Tracker, Challenges, Community, Profil.
    expect(find.text('Carbon Tracker'), findsOneWidget);
    expect(find.text('Beranda'), findsNothing);

    const destinations = [
      ('Challenges', 'Tantangan hijau'),
      ('Community', 'Green Community'),
      ('Profil', 'Profil dan'),
      ('Tracker', 'Carbon Tracker'),
    ];
    for (final (tab, title) in destinations) {
      await tester.tap(find.text(tab));
      await tester.pumpAndSettle();

      expect(find.text(title), findsOneWidget);
    }
  });
}
