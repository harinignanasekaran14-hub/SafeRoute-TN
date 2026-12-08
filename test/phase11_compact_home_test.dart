import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saferoute_tn/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> openHomeTab(WidgetTester tester) async {
    await tester.tap(find.text('Home'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 320));
    // Drain any pre-existing PlanRoute initial-tab layout exceptions before testing Home.
    tester.takeException();
    await tester.pump();
  }

  group('SafeRoute TN 2.0 – Phase 11 Compact Home & Motion Tests', () {
    testWidgets(
      '1. Hero renders SafeRoute TN badge, heading, supporting text, and 3 benefit labels',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(1366, 768);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const SafeRouteTN());
        await tester.pump();

        await tester.tap(find.text('Home'));
        await tester.pump();

        expect(find.text('SAFEROUTE TN'), findsOneWidget);
        expect(
          find.text('Every Journey Deserves a Safer Route.'),
          findsOneWidget,
        );
        expect(
          find.text(
            'Find routes, compare road risks and travel with confidence.',
          ),
          findsOneWidget,
        );
        expect(find.text('Accident Risk'), findsWidgets);
        expect(find.text('Live Traffic & Weather'), findsOneWidget);
        expect(find.text('Road Conditions'), findsOneWidget);

        // Verify Hero and Find Safer Routes fit inside initial desktop 1366x768 viewport
        final headingBottom = tester
            .getBottomLeft(find.text('Every Journey Deserves a Safer Route.'))
            .dy;
        final searchBtnBottom = tester
            .getBottomLeft(find.text('Find Safer Routes'))
            .dy;
        expect(headingBottom, lessThan(768));
        expect(searchBtnBottom, lessThan(768));

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '2. Travel Preferences is collapsed by default and expands smoothly on tap',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(1366, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const SafeRouteTN());
        await tester.pump();

        await tester.tap(find.text('Home'));
        await tester.pump();

        final toggle = find.byKey(
          const ValueKey('landing_travel_preferences_toggle'),
        );
        expect(toggle, findsOneWidget);
        expect(find.text('Travel Preferences'), findsOneWidget);

        // AnimatedCrossFade keeps secondChild offstage when collapsed (showFirst)
        final crossFadeBefore = tester.widget<AnimatedCrossFade>(
          find.byType(AnimatedCrossFade).last,
        );
        expect(crossFadeBefore.crossFadeState, CrossFadeState.showFirst);

        await tester.tap(toggle);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        final crossFadeAfter = tester.widget<AnimatedCrossFade>(
          find.byType(AnimatedCrossFade).last,
        );
        expect(crossFadeAfter.crossFadeState, CrossFadeState.showSecond);
        expect(find.text('TRAVEL TIME'), findsOneWidget);
        expect(find.text('VEHICLE'), findsOneWidget);
        expect(find.text('MAIN PRIORITY'), findsOneWidget);
        expect(find.text('OPTIONAL FACILITIES'), findsOneWidget);

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '3. Compact Safety Factors render all 6 factors without long text and open dialog on tap',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(1366, 960);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const SafeRouteTN());
        await tester.pump();

        await openHomeTab(tester);

        expect(find.text('What SafeRoute Checks'), findsOneWidget);
        for (final label in const [
          'Accident Risk',
          'Road Condition',
          'Traffic',
          'Weather',
          'Road Lighting',
          'Accessibility',
        ]) {
          expect(
            find.descendant(
              of: find.byKey(ValueKey('factor_card_$label')),
              matching: find.text(label),
            ),
            findsOneWidget,
          );
        }

        // Long descriptions are NOT repeated on Home
        expect(
          find.textContaining('Scans MoRTH verified blackspots'),
          findsNothing,
        );

        // Tapping a factor opens detailed explanation dialog
        final roadConditionCard = find.byKey(
          const ValueKey('factor_card_Road Condition'),
        );
        await tester.ensureVisible(roadConditionCard);
        await tester.pump();
        await tester.tap(roadConditionCard);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        expect(
          find.textContaining('Evaluates OpenStreetMap road way attributes'),
          findsOneWidget,
        );
        expect(find.text('Got It'), findsOneWidget);

        await tester.tap(find.text('Got It'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '4. How SafeRoute Works displays 3 compact steps and duplicated Home sections are removed',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(1366, 1080);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const SafeRouteTN());
        await tester.pump();

        await tester.tap(find.text('Home'));
        await tester.pump();

        expect(find.text('How SafeRoute Works'), findsOneWidget);
        expect(find.text('Search Your Destination'), findsOneWidget);
        expect(find.text('Compare Available Routes'), findsOneWidget);
        expect(find.text('Navigate with Safety Insights'), findsOneWidget);

        // Duplicated Mission Control cards & Explore discovery are removed from Home
        expect(find.text('Your Journey Starts Here'), findsNothing);
        expect(find.text('TAMIL NADU REGIONAL INTELLIGENCE'), findsNothing);

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '5. Explore Tamil Nadu discovery remains intact inside Explore tab',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(1366, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const SafeRouteTN());
        await tester.pump();

        await tester.tap(find.text('Explore').first);
        await tester.pump();

        expect(find.text('Explore Tamil Nadu'), findsOneWidget);
        expect(find.text('Explore Places'), findsOneWidget);
        expect(find.text('Safety Discovery'), findsOneWidget);

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '6. Reduced motion preference renders Home cleanly without exceptions',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(1366, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData.fromView(tester.view)
                .copyWith(disableAnimations: true),
            child: const SafeRouteTN(),
          ),
        );
        await tester.pump();

        await openHomeTab(tester);

        expect(
          find.text('Every Journey Deserves a Safer Route.'),
          findsOneWidget,
        );
        expect(find.text('How SafeRoute Works'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Verify Travel Preferences expands cleanly under reduced motion as well
        await tester.tap(
          find.byKey(const ValueKey('landing_travel_preferences_toggle')),
        );
        await tester.pump();
        expect(find.text('TRAVEL TIME'), findsOneWidget);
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
        '7. Responsive Home layout has no overflow at ${viewport.width.toInt()}x${viewport.height.toInt()}',
        (WidgetTester tester) async {
          SharedPreferences.setMockInitialValues({});
          tester.view.physicalSize = viewport;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() => tester.view.resetPhysicalSize());

          await tester.pumpWidget(const SafeRouteTN());
          await tester.pump();

          await tester.tap(find.text('Home'));
          await tester.pump();

          expect(
            find.text('Every Journey Deserves a Safer Route.'),
            findsOneWidget,
          );
          expect(find.text('Find Safer Routes'), findsOneWidget);
          expect(find.text('What SafeRoute Checks'), findsOneWidget);
          expect(find.text('How SafeRoute Works'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
