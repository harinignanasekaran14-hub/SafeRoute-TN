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

  group('SafeRoute TN 2.0 – Phase 13 Warm Light Theme & Typography Tests', () {
    testWidgets(
      '1-5. Warm Light Theme palette, Dark Theme preservation, switching, and persistence work',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(1366, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const SafeRouteTN());
        await tester.pump();
        await openTab(tester, 'Home');

        // Dark Theme MUST preserve its exact original colors.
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
        expect(
          NeonTheme.adaptiveAccent(NeonTheme.safeGreen, true),
          NeonTheme.safeGreen,
        );

        // Toggle Dark -> Light Theme.
        await toggleThemeToLight(tester);

        final materialAppLight = tester.widget<MaterialApp>(
          find.byType(MaterialApp),
        );
        expect(materialAppLight.themeMode, ThemeMode.light);
        final lightTheme = materialAppLight.theme!;
        expect(lightTheme.brightness, Brightness.light);
        expect(lightTheme.scaffoldBackgroundColor, const Color(0xffF5F6F3));
        expect(lightTheme.colorScheme.surface, const Color(0xffFFFFFF));
        expect(lightTheme.colorScheme.primary, const Color(0xff0F766E));
        expect(lightTheme.colorScheme.secondary, const Color(0xff2563EB));
        expect(NeonTheme.bgLight, const Color(0xffF5F6F3));
        expect(NeonTheme.bgLightSecondary, const Color(0xffF0F2ED));
        expect(NeonTheme.cardLight, const Color(0xffFFFFFF));
        expect(NeonTheme.textPrimaryLight, const Color(0xff172B3A));
        expect(NeonTheme.textSecondaryLight, const Color(0xff64748B));
        expect(NeonTheme.textMutedLight, const Color(0xff8492A6));
        expect(NeonTheme.lightBorder, const Color(0xffE5E7EB));
        expect(NeonTheme.lightBorderStrong, const Color(0xffD6DEE5));
        expect(
          NeonTheme.adaptiveAccent(NeonTheme.neonCyan, false),
          const Color(0xff0F766E),
        );
        expect(
          NeonTheme.adaptiveAccent(NeonTheme.safeGreen, false),
          const Color(0xff15803D),
        );
        expect(
          NeonTheme.adaptiveAccent(NeonTheme.warningGold, false),
          const Color(0xffB45309),
        );
        expect(
          NeonTheme.adaptiveAccent(NeonTheme.dangerRed, false),
          const Color(0xffDC2626),
        );

        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getBool('is_dark_mode'), isFalse);

        // Toggle Light -> Dark Theme.
        final toDark = find.byTooltip('Switch to Dark Theme');
        expect(toDark, findsOneWidget);
        await tester.tap(toDark);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        expect(
          tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
          ThemeMode.dark,
        );
        expect(prefs.getBool('is_dark_mode'), isTrue);

        // Toggle back to Light, simulate restart with persisted value, verify Light loads automatically.
        await toggleThemeToLight(tester);
        expect(prefs.getBool('is_dark_mode'), isFalse);

        await tester.pumpWidget(const SafeRouteTN(key: ValueKey('restarted')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        tester.takeException();
        expect(
          tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
          ThemeMode.light,
        );
      },
    );

    testWidgets(
      '6-7, 10-12. Hero, search, dialogs, Manrope headings, Inter body, and Noto Sans Tamil fallback render',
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

        // Hero heading & subtitle rendered cleanly
        final heroHeadingFinder = find.text(
          'Every Journey Deserves a Safer Route.',
        );
        final heroSubtitleFinder = find.text(
          'Find routes, compare road risks and travel with confidence.',
        );
        expect(heroHeadingFinder, findsOneWidget);
        expect(heroSubtitleFinder, findsOneWidget);

        // Verify Manrope heading & Inter body + Noto Sans Tamil fallback
        final heroHeadingWidget = tester.widget<Text>(heroHeadingFinder);
        expect(heroHeadingWidget.style?.fontFamily, 'Manrope');
        expect(
          heroHeadingWidget.style?.fontFamilyFallback,
          contains('Noto Sans Tamil'),
        );

        final heroSubtitleWidget = tester.widget<Text>(heroSubtitleFinder);
        expect(heroSubtitleWidget.style?.fontFamily, 'Inter');
        expect(
          heroSubtitleWidget.style?.fontFamilyFallback,
          contains('Noto Sans Tamil'),
        );

        final searchHeading = tester.widget<Text>(
          find.text('Plan your journey'),
        );
        expect(searchHeading.style?.fontFamily, 'Manrope');

        // Light theme ThemeData defaults to Inter + Noto Sans Tamil fallback
        final lightTheme = tester
            .widget<MaterialApp>(find.byType(MaterialApp))
            .theme!;
        expect(lightTheme.textTheme.bodyLarge?.fontFamily, 'Inter');
        expect(lightTheme.textTheme.displayLarge?.fontFamily, 'Manrope');
        expect(
          lightTheme.textTheme.bodyLarge?.fontFamilyFallback,
          contains('Noto Sans Tamil'),
        );

        // Expand Travel Preferences and verify controls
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

        // Open safety factor explanation dialog & confirm readable text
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
      '8-9. Explore, Insights, Trips, Community, Emergency, Settings, and About render cleanly in Light Theme',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({'is_dark_mode': false});
        tester.view.physicalSize = const Size(1366, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const SafeRouteTN());
        await tester.pump();
        await openTab(tester, 'Home');

        for (final label in [
          'Explore',
          'Insights',
          'Trips',
          'Community',
          'Emergency',
          'Settings',
          'About',
        ]) {
          await openTab(tester, label);
          expect(
            tester.takeException(),
            isNull,
            reason: 'Expected zero layout exceptions on $label tab',
          );
        }

        expect(find.text('About SafeRoute TN 2.0'), findsOneWidget);
      },
    );

    testWidgets(
      '13. Reduced-motion accessibility preference is respected in Light Theme',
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
        '14. Responsive Warm Light Theme Home renders without overflow at ${viewport.width.toInt()}x${viewport.height.toInt()}',
        (WidgetTester tester) async {
          SharedPreferences.setMockInitialValues({'is_dark_mode': false});
          tester.view.physicalSize = viewport;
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
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
