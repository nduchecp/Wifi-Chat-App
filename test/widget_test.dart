import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_flutter_app/main.dart';
import 'package:my_flutter_app/data/models.dart';
import 'package:my_flutter_app/data/repositories/settings_repository.dart';
import 'package:my_flutter_app/providers/settings_provider.dart';


void main() {
  testWidgets('App smoke and 3-step onboarding flow test', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      const ProviderScope(
        child: CopyAndPasteApp(),
      ),
    );
    // Initially on SplashScreen
    expect(find.text('copy&paste'), findsOneWidget);

    // Let the splash timer settle to advance to StartScreen
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pumpAndSettle();

    // On StartScreen Step 1: Name entry and Continue button
    expect(find.text('copy&paste'), findsAtLeastNWidgets(1));
    expect(find.text('Continue'), findsOneWidget);


    // Enter name to advance
    await tester.enterText(find.byType(TextField), 'Sister Grace');
    await tester.pumpAndSettle();


    // Tap Continue to go to Step 2 (Profile Selection)
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Verify Step 2: "How will you use copy&paste?" with COPIER & PASTER
    expect(find.text('How will you use copy&paste?'), findsOneWidget);
    expect(find.text('AS COPIER'), findsOneWidget);
    expect(find.text('AS PASTER'), findsOneWidget);

    // Continue to Step 3 as Copier
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Verify Copier Host Screen has both "Back" and "Enter Room Dashboard"
    expect(find.text('Enter Room Dashboard'), findsOneWidget);
    expect(find.text('Back'), findsOneWidget);

    // Tap Back to return to Step 2
    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(find.text('How will you use copy&paste?'), findsOneWidget);

    // Switch to Paster role
    await tester.tap(find.text('AS PASTER'));
    await tester.pumpAndSettle();

    // Continue to Step 3 as Paster
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Verify Paster Join Screen has both "Back" and "Join Room" side-by-side
    expect(find.text('Join Room'), findsOneWidget);
    expect(find.text('Back'), findsOneWidget);

    // Tap Back to return to Step 2
    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(find.text('How will you use copy&paste?'), findsOneWidget);
  });

  testWidgets('Returning user with saved name bypasses name step and directly shows Copier/Paster role and lobby', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);

    final testRepo = InMemorySettingsRepository();
    await testRepo.saveDisplayName('Brother John');
    await testRepo.saveSelectedRole(UserRole.copier);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(testRepo),
          settingsProvider.overrideWith((ref) => SettingsNotifier(
            testRepo,
            const SettingsState(
              displayName: 'Brother John',
              selectedRole: UserRole.copier,
            ),
          )),
        ],
        child: const CopyAndPasteApp(),
      ),
    );

    // Let splash settle
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pumpAndSettle();

    // Directly shows Copier & Paster option screen!
    expect(find.text('How will you use copy&paste?'), findsOneWidget);
    expect(find.text('AS COPIER'), findsOneWidget);
    expect(find.text('AS PASTER'), findsOneWidget);
    expect(find.text('Brother John'), findsOneWidget);
    expect(find.text('Signed in as '), findsOneWidget);

    // Stepper shows 2 steps: Role & Lobby
    expect(find.text('Role'), findsOneWidget);
    expect(find.text('Lobby'), findsOneWidget);

    // Name entry field is NOT present
    expect(find.text('Your Name'), findsNothing);

    // Tap Continue into Copier Lobby
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Enter Room Dashboard'), findsOneWidget);
    expect(find.text('Back'), findsOneWidget);

    // Tap Back -> returns directly to Copier/Paster option screen
    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(find.text('How will you use copy&paste?'), findsOneWidget);
  });
}

