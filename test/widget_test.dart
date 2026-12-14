import 'package:ecoswap/core/constants/app_constants.dart';
import 'package:ecoswap/core/providers/core_providers.dart';
import 'package:ecoswap/core/utils/app_exception.dart';
import 'package:ecoswap/core/utils/formatters.dart';
import 'package:ecoswap/data/repositories/chat_repository.dart';
import 'package:ecoswap/data/models/review_model.dart';
import 'package:ecoswap/features/onboarding/onboarding_screen.dart';
import 'package:ecoswap/features/settings/settings_providers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('formatters', () {
    test('initials', () {
      expect(Fmt.initials('Uzair Baig'), 'UB');
      expect(Fmt.initials('eco'), 'E');
      expect(Fmt.initials('  '), '?');
    });

    test('co2', () {
      expect(Fmt.co2(4.25), '4.3 kg');
      expect(Fmt.co2(150), '150 kg');
      expect(Fmt.co2(2500), '2.5 t');
    });

    test('price drops trailing zeros', () {
      expect(Fmt.price(45), '\$45');
      expect(Fmt.price(12.5), '\$12.50');
    });
  });

  group('constants', () {
    test('legacy "Claimed" status maps to Reserved', () {
      expect(AppConstants.normalizeStatus('Claimed'), AppConstants.statusReserved);
      expect(AppConstants.normalizeStatus('Active'), AppConstants.statusActive);
    });

    test('Paid is shown as Sell', () {
      expect(AppConstants.typeLabel('Paid'), 'Sell');
      expect(AppConstants.typeLabel('Swap'), 'Swap');
    });

    test('unknown categories fall back to Other', () {
      expect(AppConstants.categoryOf('Spaceships').name, 'Other');
      expect(AppConstants.co2For('Furniture'), 45);
    });
  });

  group('ids', () {
    test('chat id is the same regardless of who opens it', () {
      expect(
        ChatRepository.chatIdFor('item1', 'bob', 'alice'),
        ChatRepository.chatIdFor('item1', 'alice', 'bob'),
      );
    });

    test('one review per user per listing', () {
      expect(ReviewModel.idFor('item1', 'alice'), 'item1_alice');
    });
  });

  group('friendlyError', () {
    test('maps auth errors', () {
      final msg = friendlyError(FirebaseAuthException(code: 'email-already-in-use'));
      expect(msg, contains('already exists'));
    });

    test('maps permission errors to a rules hint', () {
      final msg = friendlyError(FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'));
      expect(msg, contains('firestore.rules'));
    });

    test('passes AppException through', () {
      expect(friendlyError(const AppException('Hello')), 'Hello');
    });
  });

  testWidgets('onboarding completes and is remembered', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(overrides: [sharedPrefsProvider.overrideWithValue(prefs)]);
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: OnboardingScreen()),
      ),
    );

    expect(find.text('Give things a second life'), findsOneWidget);
    expect(container.read(onboardingDoneProvider), isFalse);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(container.read(onboardingDoneProvider), isTrue);
    expect(prefs.getBool('onboarding_completed'), isTrue);
  });
}
