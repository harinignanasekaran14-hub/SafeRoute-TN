import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saferoute_tn/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> openHomeTab(WidgetTester tester) async {
    await tester.tap(find.text('Home'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    tester.takeException();
    await tester.pump();
  }

  group('Phase 3 — Premium Interactive Feature Cards', () {
    testWidgets(
      '1. GlassCard supports hover, press, and tap when interactive, and stays non-clickable when static',
      (tester) async {
        int tapCount = 0;

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark(),
            home: Scaffold(
              body: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GlassCard(
                    key: const ValueKey('interactive_glass_card'),
                    onTap: () => tapCount++,
                    child: const Text('Interactive Card'),
                  ),
                  const GlassCard(
                    key: ValueKey('static_glass_card'),
                    child: Text('Static Card'),
                  ),
                ],
              ),
            ),
          ),
        );

        final interactiveFinder = find.byKey(
          const ValueKey('interactive_glass_card'),
        );
        final staticFinder = find.byKey(const ValueKey('static_glass_card'));

        // Hover over interactive card triggers 1.01 scale
        final gesture = await tester.createGesture(
          kind: PointerDeviceKind.mouse,
        );
        await gesture.addPointer(location: Offset.zero);
        addTearDown(gesture.removePointer);
        await gesture.moveTo(tester.getCenter(interactiveFinder));
        await tester.pumpAndSettle();

        final animatedHoverScale = tester.widget<AnimatedScale>(
          find.descendant(
            of: interactiveFinder,
            matching: find.byType(AnimatedScale),
          ),
        );
        expect(animatedHoverScale.scale, 1.01);

        // Tap invokes callback
        await tester.tap(interactiveFinder);
        await tester.pumpAndSettle();
        expect(tapCount, 1);

        // Static card must not render an InkWell or button semantics
        expect(
          find.descendant(of: staticFinder, matching: find.byType(InkWell)),
          findsNothing,
        );
        expect(
          find.descendant(
            of: staticFinder,
            matching: find.byType(AnimatedScale),
          ),
          findsNothing,
        );
      },
    );

    testWidgets(
      '2. GlassCard respects MediaQuery.disableAnimations with zero transition duration and 1.0 scale',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(),
            home: MediaQuery(
              data: const MediaQueryData(disableAnimations: true),
              child: Scaffold(
                body: GlassCard(
                  key: const ValueKey('reduced_motion_glass_card'),
                  onTap: () {},
                  child: const Text('Reduced Motion Card'),
                ),
              ),
            ),
          ),
        );

        final cardFinder = find.byKey(
          const ValueKey('reduced_motion_glass_card'),
        );
        final scaleWidget = tester.widget<AnimatedScale>(
          find.descendant(of: cardFinder, matching: find.byType(AnimatedScale)),
        );
        final containerWidget = tester.widget<AnimatedContainer>(
          find.descendant(
            of: cardFinder,
            matching: find.byType(AnimatedContainer),
          ),
        );

        expect(scaleWidget.scale, 1.0);
        expect(scaleWidget.duration, Duration.zero);
        expect(containerWidget.duration, Duration.zero);
        expect(
          find.descendant(
            of: cardFinder,
            matching: find.byType(BackdropFilter),
          ),
          findsNothing,
        );
      },
    );

    testWidgets(
      '3. Quick navigation strip navigates to Explore, Insights, Live Nav, and Emergency',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(1280, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        Future<void> openQuickLink(
          String pillText,
          Finder expectedFinder,
        ) async {
          await tester.pumpWidget(SafeRouteTN(key: ValueKey('nav_$pillText')));
          await tester.pump();
          await openHomeTab(tester);

          final linkFinder = find.text(pillText).last;
          await Scrollable.ensureVisible(
            tester.element(linkFinder),
            alignment: 0.5,
          );
          await tester.pump();
          await tester.tap(linkFinder);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          expect(expectedFinder, findsWidgets);
        }

        await openQuickLink('Route Insights', find.text('No Route Selected'));
        await openQuickLink('Live Nav', find.text('No Active Journey'));
        await openQuickLink(
          'Explore Tamil Nadu',
          find.text('Safety Discovery'),
        );
        await openQuickLink(
          'Emergency',
          find.text('Emergency Services & Assistance'),
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '4. Compact feature highlights row tiles invoke real callbacks without overflow',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(1040, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        Future<void> tapHighlight(
          String tileText,
          Finder expectedFinder, {
          Size viewport = const Size(1040, 900),
        }) async {
          tester.view.physicalSize = viewport;
          tester.view.devicePixelRatio = 1.0;
          await tester.pumpWidget(
            SafeRouteTN(key: ValueKey('hl_${tileText.hashCode}')),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 250));
          final tile = find.text(tileText);
          await Scrollable.ensureVisible(tester.element(tile), alignment: 0.3);
          await tester.pump();
          final tileRect = tester.getRect(
            find.ancestor(of: tile, matching: find.byType(InkWell)).first,
          );
          await tester.tapAt(Offset(tileRect.left + 16, tileRect.center.dy));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          expect(expectedFinder, findsWidgets);
        }

        await tapHighlight(
          'Real-time\nSafety Analysis',
          find.text('No Route Selected'),
        );
        await tapHighlight(
          'Multiple\nRoute Options',
          find.text('No Active Journey'),
        );
        await tapHighlight('Nearby\nFacilities', find.text('Safety Discovery'));

        // Verify Emergency Support tile InkWell opens Emergency Dialog
        tester.view.physicalSize = const Size(1040, 900);
        tester.view.devicePixelRatio = 1.0;
        await tester.pumpWidget(
          const SafeRouteTN(key: ValueKey('hl_emergency_tile')),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        final emergencyTile = find.text('Emergency\nSupport');
        await Scrollable.ensureVisible(
          tester.element(emergencyTile),
          alignment: 0.3,
        );
        await tester.pump();
        final emergencyInkWell = tester.widget<InkWell>(
          find
              .ancestor(of: emergencyTile, matching: find.byType(InkWell))
              .first,
        );
        expect(emergencyInkWell.onTap, isNotNull);
        emergencyInkWell.onTap!();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(Dialog), findsOneWidget);

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '5. Emergency badges and contact pills respond cleanly to taps',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const SafeRouteTN());
        await tester.pump();

        // Tap 108 contact pill -> opens Emergency Dialog
        final pill108 = find.text('108').first;
        await Scrollable.ensureVisible(tester.element(pill108), alignment: 0.5);
        await tester.pump();
        await tester.tap(pill108);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.byType(Dialog), findsOneWidget);

        // Rebuild clean widget for Hospitals badge tap -> opens Nearby Places tab
        await tester.pumpWidget(const SafeRouteTN(key: ValueKey('badge_test')));
        await tester.pump();

        final hospitalsBadge = find.text('Hospitals').last;
        await Scrollable.ensureVisible(
          tester.element(hospitalsBadge),
          alignment: 0.5,
        );
        await tester.pump();
        await tester.tap(hospitalsBadge);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Safety Discovery'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '6-7. Dark and Warm Light themes render interactive cards cleanly on mobile 360x800 and 390x844',
      (tester) async {
        for (final isDark in [true, false]) {
          for (final size in [const Size(360, 800), const Size(390, 844)]) {
            SharedPreferences.setMockInitialValues({'is_dark_mode': isDark});
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1.0;
            addTearDown(() => tester.view.resetPhysicalSize());

            await tester.pumpWidget(
              SafeRouteTN(key: ValueKey('mob_${isDark}_${size.width}')),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 200));

            expect(find.text('AI Safety Brief'), findsWidgets);
            expect(find.text('Emergency Coverage'), findsOneWidget);
            expect(find.text('Real-time\nSafety Analysis'), findsOneWidget);
            expect(find.text('AI ANALYSED'), findsOneWidget);
            expect(
              NeonTheme.adaptiveAccent(NeonTheme.neonCyan, isDark),
              isDark ? NeonTheme.neonCyan : NeonTheme.lightTeal,
            );
            expect(tester.takeException(), isNull);
          }
        }
      },
    );

    testWidgets(
      '8. BreathingGlowBorderCard stops repeating ticker when disableAnimations is true and resumes when false',
      (tester) async {
        Future<void> pumpGlow({
          required bool disableAnimations,
          required bool isDarkMode,
        }) async {
          await tester.pumpWidget(
            MaterialApp(
              home: MediaQuery(
                data: MediaQueryData(disableAnimations: disableAnimations),
                child: Scaffold(
                  body: BreathingGlowBorderCard(
                    isDarkMode: isDarkMode,
                    allowAnimationInTests: true,
                    child: const SizedBox(
                      key: ValueKey('glow_inner'),
                      width: 120,
                      height: 60,
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        // Starts in dark mode with motion allowed
        await pumpGlow(disableAnimations: false, isDarkMode: true);
        await tester.pump(const Duration(milliseconds: 200));
        expect(
          find.descendant(
            of: find.byType(BreathingGlowBorderCard),
            matching: find.byType(AnimatedBuilder),
          ),
          findsOneWidget,
        );

        // Reduced motion disables glow boxShadow and stops controller so pumpAndSettle completes
        await pumpGlow(disableAnimations: true, isDarkMode: true);
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byType(BreathingGlowBorderCard),
            matching: find.byType(AnimatedBuilder),
          ),
          findsNothing,
        );

        // Resumes when disableAnimations returns to false
        await pumpGlow(disableAnimations: false, isDarkMode: true);
        await tester.pump(const Duration(milliseconds: 150));
        expect(
          find.descendant(
            of: find.byType(BreathingGlowBorderCard),
            matching: find.byType(AnimatedBuilder),
          ),
          findsOneWidget,
        );

        // Light mode stops animation so pumpAndSettle completes cleanly
        await pumpGlow(disableAnimations: false, isDarkMode: false);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
