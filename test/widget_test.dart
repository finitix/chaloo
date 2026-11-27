import 'package:chaloo/core/theme/app_theme.dart';
import 'package:chaloo/core/widgets/buttons.dart';
import 'package:chaloo/data/repositories/auth_repository.dart';
import 'package:chaloo/data/repositories/prefs_repository.dart';
import 'package:chaloo/features/auth/otp_screen.dart';
import 'package:chaloo/services/phone_auth_service.dart';
import 'package:chaloo/state/session_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Primary button renders and handles taps', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: Center(
            child: PrimaryButton(
              label: 'Continue',
              expand: false,
              onPressed: () => tapped = true,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Continue'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    expect(tapped, isTrue);
  });

  testWidgets('OTP screen shows the number and accepts six digits',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: const OtpScreen(
          challenge: PhoneOtpChallenge(
            phone: '9876543210',
            cookie: 'PHPSESSID=test',
            existingAccount: false,
            allowAuthName: '0',
            codeAlreadySent: false,
          ),
        ),
      ),
    );

    expect(find.text('Enter the 6-digit code'), findsOneWidget);
    expect(find.textContaining('+91 98765 43210'), findsOneWidget);
    expect(find.text('Verify and continue'), findsOneWidget);
    expect(find.textContaining('Resend code in'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '123456');
    expect(find.text('123456'), findsOneWidget);

    // Unmount so the resend countdown timer is cancelled.
    await tester.pumpWidget(const SizedBox());
  });

  test('demo session signs in locally without a cloud profile', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final session = SessionController(
      auth: MockAuthRepository(prefs),
      prefs: SharedPrefsRepository(prefs),
    );
    await session.init();

    expect(session.isLoggedIn, isFalse);
    await session.startDemoSession();

    expect(session.isLoggedIn, isTrue);
    expect(session.isDemoSession, isTrue);
    expect(session.profile?.fullName, 'Demo Traveller');
    expect(session.profile?.phone, SessionController.demoPhone);
    expect(session.cloudSynced, isFalse);

    // The demo profile is persisted locally, so a restart lands on Home.
    final restored = SessionController(
      auth: MockAuthRepository(prefs),
      prefs: SharedPrefsRepository(prefs),
    );
    await restored.init();
    expect(restored.isLoggedIn, isTrue);
    expect(restored.isDemoSession, isTrue);
  });
}
