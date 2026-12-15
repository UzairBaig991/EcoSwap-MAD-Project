import 'dart:async';

import 'package:ecoswap/core/utils/app_exception.dart';
import 'package:ecoswap/core/utils/formatters.dart';
import 'package:ecoswap/core/widgets/listing_card.dart';
import 'package:ecoswap/core/widgets/state_views.dart';
import 'package:ecoswap/data/models/listing_model.dart';
import 'package:ecoswap/data/providers.dart';
import 'package:ecoswap/features/auth/widgets/auth_widgets.dart';
import 'package:ecoswap/features/listing/listing_form_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

ListingModel _listing(String id, {String type = 'Free', double? price, String status = 'Active'}) {
  final now = DateTime.now();
  return ListingModel(
    id: id,
    ownerId: 'owner',
    ownerName: 'Sam Green',
    title: 'A fairly long item title that should be truncated nicely',
    description: 'desc',
    category: 'Furniture',
    condition: 'Good',
    type: type,
    price: price,
    address: 'Downtown neighbourhood, near the park',
    status: status,
    images: const ['', ''],
    createdAt: now,
    updatedAt: now,
  );
}

Widget _host(Widget child) => ProviderScope(
  overrides: [
    currentUidProvider.overrideWithValue('me'),
    favoriteIdsProvider.overrideWithValue(const AsyncValue.data(['b'])),
  ],
  child: MaterialApp(home: Scaffold(body: child)),
);

void main() {
  for (final width in [320.0, 412.0, 1024.0]) {
    testWidgets('listing grid lays out without overflow at ${width.toInt()}px', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final items = [
        _listing('a'),
        _listing('b', type: 'Paid', price: 1250),
        _listing('c', type: 'Swap', status: 'Reserved'),
        _listing('d', status: 'Completed'),
      ];
      await tester.pumpWidget(
        _host(
          CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.all(20),
                sliver: SliverGrid(
                  gridDelegate: listingGridDelegate,
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => ListingCard(listing: items[i]),
                    childCount: items.length,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(ListingCard), findsWidgets);
      expect(find.text('Reserved'), findsOneWidget);
      expect(find.text('Swapped'), findsOneWidget);
      expect(find.byIcon(Icons.favorite_rounded), findsOneWidget); // 'b' is saved
    });
  }

  testWidgets('empty and error states render', (tester) async {
    await tester.pumpWidget(
      _host(
        EmptyState(
          icon: Icons.inventory_2_outlined,
          title: 'Nothing here yet',
          message: 'Be the first to share something.',
          actionLabel: 'Post an item',
          onAction: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Nothing here yet'), findsOneWidget);
    expect(find.text('Post an item'), findsOneWidget);

    await tester.pumpWidget(_host(ErrorView(error: Exception('x'), onRetry: () {})));
    await tester.pumpAndSettle();
    expect(find.text('Try again'), findsOneWidget);
  });

  test('password strength score', () {
    expect(PasswordStrength.score(''), 0);
    expect(PasswordStrength.score('abc'), 1);
    expect(PasswordStrength.score('abcdef'), 1);
    expect(PasswordStrength.score('abcdef12'), 2);
    expect(PasswordStrength.score('Abcdefgh12'), 4);
  });

  test('device errors get friendly messages', () {
    expect(friendlyError(PlatformException(code: 'camera_access_denied')), contains('Camera access'));
    expect(friendlyError(TimeoutException('x')), contains('too long'));
  });

  test('whole CO2 amounts have no trailing zero', () {
    expect(Fmt.co2(0), '0 kg');
    expect(Fmt.co2(45), '45 kg');
    expect(Fmt.co2(2.5), '2.5 kg');
  });

  testWidgets('post form checks every field and shows each error on its own field', (tester) async {
    tester.view.physicalSize = const Size(400, 600); // the form is taller than this
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [currentUserProvider.overrideWithValue(const AsyncValue.data(null))],
        child: const MaterialApp(home: ListingFormScreen()),
      ),
    );
    await tester.ensureVisible(find.text('Post item'));
    await tester.tap(find.text('Post item'));
    await tester.pumpAndSettle();

    Finder inField(String key, String text) =>
        find.descendant(of: find.byKey(ValueKey(key)), matching: find.text(text));
    expect(inField('title', 'Please enter a title'), findsOneWidget);
    expect(inField('address', 'Let people know where to pick it up'), findsOneWidget);
    expect(inField('description', 'Let people know where to pick it up'), findsNothing);
    expect(find.text('Please choose a category'), findsOneWidget);
  });
}
