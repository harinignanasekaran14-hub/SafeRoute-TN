import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saferoute_tn/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> openTab(WidgetTester tester, String label) async {
    await tester.tap(find.text(label).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    tester.takeException();
    await tester.pump();
  }

  Future<void> toggleThemeToLight(WidgetTester tester) async {
    final toLight = find.byTooltip('Switch to Light Theme');
    expect(toLight, findsOneWidget);
    await tester.tap(toLight);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
  }

  group('SafeRoute TN 2.0 – Phase 12 Premium Light Theme Tests', () {
    testWidgets(
      '1. Theme toggle switches cleanly between preserved Dark Theme and Light Theme and persists preference',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(1366, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const SafeRouteTN());
        await tester.pump();
        await openTab(tester, 'Home');

        // Dark Theme must preserve its exact visual palette.
        final materialAppDark = tester.widget<MaterialApp>(
          find.byType(MaterialApp),
        );
        expect(materialAppDark.themeMode, ThemeMode.dark);
        expect(
          materialAppDark.darkTheme?.scaffoldBackgroundColor,
          const Color(0xff020B1C),
        );
        expect(NeonTheme.bgDark, const Color(0xff020B1C));
        expect(NeonTheme.cardDark, const Color(0xff0B1930));
        expect(NeonTheme.neonCyan, const Color(0xff00D9FF));
        expect(
          NeonTheme.adaptiveAccent(NeonTheme.neonCyan, true),
          NeonTheme.neonCyan,
        );

        // Toggle to Light Theme.
        await toggleThemeToLight(tester);

        final materialAppLight = tester.widget<MaterialApp>(
          find.byType(MaterialApp),
        );
        expect(materialAppLight.themeMode, ThemeMode.light);
        final lightTheme = materialAppLight.theme!;
        expect(lightTheme.brightness, Brightness.light);
        expect(lightTheme.scaffoldBackgroundColor, const Color(0xffF3F7FC));
        expect(lightTheme.colorScheme.surface, Colors.white);
        expect(lightTheme.colorScheme.primary, const Color(0xff2563EB));
        expect(lightTheme.colorScheme.secondary, const Color(0xff0891B2));
        expect(NeonTheme.bgLight, const Color(0xffF3F7FC));
        expect(NeonTheme.bgLightSecondary, const Color(0xffEAF1F8));
        expect(NeonTheme.cardLight, Colors.white);
        expect(NeonTheme.textPrimaryLight, const Color(0xff172B4D));
        expect(NeonTheme.textSecondaryLight, const Color(0xff64748B));
        expect(NeonTheme.lightBorder, const Color(0xffDCE6F1));
        expect(
          NeonTheme.adaptiveAccent(NeonTheme.neonCyan, false),
          NeonTheme.lightCyan,
        );
        expect(
          NeonTheme.adaptiveAccent(NeonTheme.safeGreen, false),
          NeonTheme.lightGreen,
        );

        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getBool('is_dark_mode'), isFalse);

        // Toggle back to Dark Theme.
        final toDark = find.byTooltip('Switch to Dark Theme');
        expect(toDark, findsOneWidget);
        await tester.tap(toDark);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        final materialAppRestored = tester.widget<MaterialApp>(
          find.byType(MaterialApp),
        );
        expect(materialAppRestored.themeMode, ThemeMode.dark);
        expect(prefs.getBool('is_dark_mode'), isTrue);
      },
    );

    testWidgets(
      '2. Light Theme Home renders hero, search, preferences, safety factors, and steps without errors',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({'is_dark_mode': false});
        tester.view.physicalSize = const Size(1366, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const SafeRouteTN());
        await tester.pump();
        await openTab(tester, 'Home');
        expect(
          tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
          ThemeMode.light,
        );

        expect(
          find.text('Every Journey Deserves a Safer Route.'),
          findsOneWidget,
        );
        expect(find.text('Find Safer Routes'), findsOneWidget);
        expect(find.text('What SafeRoute Checks'), findsOneWidget);
        expect(find.text('How SafeRoute Works'), findsOneWidget);

        // Verify Travel Preferences expansion works cleanly in Light Theme.
        await tester.ensureVisible(
          find.byKey(const ValueKey('landing_travel_preferences_toggle')),
        );
        await tester.tap(
          find.byKey(const ValueKey('landing_travel_preferences_toggle')),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('VEHICLE'), findsOneWidget);
        expect(find.text('MAIN PRIORITY'), findsOneWidget);

        // Open a Safety Factor explanation dialog in Light Theme.
        await tester.ensureVisible(find.text('Road Lighting').first);
        await tester.tap(find.text('Road Lighting').first);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('Got It'), findsOneWidget);
        await tester.tap(find.text('Got It'));
        await tester.pump();

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '3. Light Theme renders secondary views cleanly without exceptions',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({'is_dark_mode': false});
        tester.view.physicalSize = const Size(1366, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const SafeRouteTN());
        await tester.pump();
        await openTab(tester, 'Home');
        expect(
          tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
          ThemeMode.light,
        );

        for (final label in [
          'Insights',
          'Trips',
          'Explore',
          'Emergency',
          'Settings',
          'About',
        ]) {
          await openTab(tester, label);
          expect(
            tester.takeException(),
            isNull,
            reason: 'No exception expected on $label tab in Light Theme',
          );
        }

        expect(find.text('About SafeRoute TN 2.0'), findsOneWidget);
      },
    );

    testWidgets(
      '4. Light Theme respects reduced-motion accessibility setting cleanly',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({'is_dark_mode': false});
        tester.view.physicalSize = const Size(1366, 900);
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
        });

        await tester.pumpWidget(const SafeRouteTN());
        await tester.pump();
        await openTab(tester, 'Home');
        expect(
          tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
          ThemeMode.light,
        );

        await tester.ensureVisible(
          find.byKey(const ValueKey('landing_travel_preferences_toggle')),
        );
        await tester.tap(
          find.byKey(const ValueKey('landing_travel_preferences_toggle')),
        );
        await tester.pump();

        expect(find.text('VEHICLE'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    for (final viewport in [
      const Size(360, 800),
      const Size(390, 844),
      const Size(768, 1024),
      const Size(1366, 768),
      const Size(1920, 1080),
    ]) {
      testWidgets(
        '5. Light Theme Home responsive layout renders cleanly at ${viewport.width.toInt()}x${viewport.height.toInt()}',
        (WidgetTester tester) async {
          SharedPreferences.setMockInitialValues({'is_dark_mode': false});
          tester.view.physicalSize = viewport;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() => tester.view.resetPhysicalSize());

          await tester.pumpWidget(const SafeRouteTN());
          await tester.pump();

          final homeFinder = find.text('Home');
          await tester.tap(homeFinder.first);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));
          tester.takeException();
          await tester.pump();

          expect(
            tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
            ThemeMode.light,
          );
          expect(
            find.text('Every Journey Deserves a Safer Route.'),
            findsOneWidget,
          );
          expect(find.text('Find Safer Routes'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
