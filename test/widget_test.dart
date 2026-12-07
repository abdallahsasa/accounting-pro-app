import 'package:accounting_pro/core/design.dart';
import 'package:accounting_pro/core/owner_api.dart';
import 'package:accounting_pro/features/login.dart';
import 'package:accounting_pro/core/owner_state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Background lock removes the active session immediately', (
    tester,
  ) async {
    final owner = OwnerState(OwnerApi(), OwnerVault())
      ..session = OwnerSession(
        server: serverUri(defaultServer),
        token: 'test-token',
        owner: {'id': 1},
        organization: {'id': 2},
      )
      ..biometricEnabled = true
      ..lockMinutes = 0;
    addTearDown(owner.dispose);

    owner.lifecycle(AppLifecycleState.inactive);
    expect(owner.privacyCover, isTrue);
    expect(owner.session, isNotNull);
    owner.lifecycle(AppLifecycleState.paused);
    owner.lifecycle(AppLifecycleState.resumed);
    expect(owner.privacyCover, isFalse);
    expect(owner.locked, isTrue);
    expect(owner.session, isNull);
  });

  test('Rejects an invalid server and preserves signed money', () {
    expect(() => serverUri('https://user@example.com'), throwsFormatException);
    expect(() => serverUri('https://example.com/other'), throwsFormatException);
    expect(amount(-45.25, 'USD'), r'-$45.25');
    expect(amount(-45.250125, 'SYP'), '-45.250125 SYP');
    expect(amount(null, 'SYP'), '—');
  });

  testWidgets('Login stacks on phones and uses two columns on wide screens', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final owner = OwnerState(OwnerApi(), OwnerVault());
    addTearDown(owner.dispose);
    for (final (width, language, direction, title) in [
      (360.0, 'ar', TextDirection.rtl, 'تسجيل الدخول'),
      (360.0, 'en', TextDirection.ltr, 'Sign in'),
      (1100.0, 'ar', TextDirection.rtl, 'تسجيل الدخول'),
      (1100.0, 'en', TextDirection.ltr, 'Sign in'),
    ]) {
      await tester.binding.setSurfaceSize(Size(width, 800));
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(language),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: LoginScreen(owner: owner),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
      expect(Directionality.of(tester.element(find.text(title))), direction);
      final logo = tester.getRect(find.byType(Image));
      final field = tester.getRect(find.byType(TextField).first);
      if (width < 800) {
        expect(logo.bottom, lessThan(field.top));
      } else if (direction == TextDirection.rtl) {
        expect(logo.left, greaterThan(field.right));
      } else {
        expect(logo.right, lessThan(field.left));
      }
      expect(
        find.text('© 2026 Three Digit Software. All rights reserved.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    }
  });
}
