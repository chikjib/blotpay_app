import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:blotpay/widgets/gift_catalog_grid.dart';
import 'package:blotpay/widgets/profile_avatar.dart';

void main() {
  testWidgets('catalogue shows provider prices and filters by search', (
    tester,
  ) async {
    dynamic selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: GiftCatalogGrid(
              items: const [
                {
                  'id': '1',
                  'name': 'Steam',
                  'from_price': '2500',
                  'category': 'Games',
                },
                {'id': '2', 'name': 'Amazon', 'category': 'Shopping'},
              ],
              nameOf: (item) => item['name'],
              onSelect: (item) => selected = item,
            ),
          ),
        ),
      ),
    );
    expect(find.text('From ₦2,500'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Steam');
    await tester.pump();
    expect(find.text('Amazon'), findsNothing);
    await tester.tap(find.text('Steam').last);
    expect(selected['id'], '1');
    expect(tester.takeException(), isNull);
  });
  testWidgets('missing profile uses attached default avatar', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: ProfileAvatar())),
    );
    expect(find.byType(Image), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('backend default URL uses the supplied offline avatar', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ProfileAvatar(
            url: 'https://example.com/media/defaults/profile.png',
          ),
        ),
      ),
    );
    expect(find.byType(Image), findsOneWidget);
    final image = tester.widget<Image>(find.byType(Image));
    expect(image.image, isA<AssetImage>());
    expect(tester.takeException(), isNull);
  });
}
