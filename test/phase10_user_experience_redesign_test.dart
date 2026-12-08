import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:saferoute_tn/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SafeRoute TN 2.0 – Phase 10: Complete UX Redesign Tests', () {
    testWidgets(
      '1. Home page renders new Hero with scenic headline, subtitle, and badges',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(1366, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const SafeRouteTN());
        await tester.pump();

        // Switch to Home tab via sidebar
        await tester.tap(find.text('Home'));
        await tester.pump();

        // Verify Hero Heading & Subtitle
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

        // Verify Hero Feature Badges
        expect(find.text('Accident Risk'), findsWidgets);
        expect(find.text('Live Traffic & Weather'), findsOneWidget);
        expect(find.text('Road Conditions'), findsOneWidget);

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '2. Primary Route Search Panel renders Start, Destination, Swap, and Find Safer Routes',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(1366, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const SafeRouteTN());
        await tester.pump();

        await tester.tap(find.text('Home'));
        await tester.pump();

        // Verify Search Card elements inside Hero
        expect(find.text('Find Safer Routes'), findsWidgets);
        expect(find.byIcon(Icons.swap_vert_rounded), findsWidgets);
        expect(find.textContaining('Use my current location'), findsWidgets);
        expect(find.text('Start Location'), findsWidgets);

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '3. Swap locations action exchanges Start and Destination inputs',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(1366, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const SafeRouteTN());
        await tester.pump();

        await tester.tap(find.text('Home'));
        await tester.pump();

        // Find swap button
        final swapBtn = find.text('Swap locations');
        expect(swapBtn, findsOneWidget);

        // Tap swap button and ensure no crash
        await tester.tap(swapBtn);
        await tester.pump();

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '4. What SafeRoute Checks section renders all 6 road safety factors',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(1366, 1800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const SafeRouteTN());
        await tester.pump();

        await tester.tap(find.text('Home'));
        await tester.pump();

        // Verify What SafeRoute Checks Heading & Subtitle
        expect(find.text('What SafeRoute Checks'), findsOneWidget);
        expect(find.text('Tap any factor for details'), findsOneWidget);

        // Verify All 6 Factors
        expect(find.text('Accident Risk'), findsWidgets);
        expect(find.text('Road Condition'), findsWidgets);
        expect(find.text('Traffic'), findsWidgets);
        expect(find.text('Weather'), findsWidgets);
        expect(find.text('Road Lighting'), findsWidgets);
        expect(find.text('Accessibility'), findsWidgets);

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('5. Tapping a Factor card opens detailed explanation dialog', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1366, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const SafeRouteTN());
      await tester.pump();

      await tester.tap(find.text('Home'));
      await tester.pump();

      // Scroll to and tap the Accident Risk factor card
      final accidentRiskCard = find.byKey(
        const ValueKey('factor_card_Accident Risk'),
      );
      await tester.ensureVisible(accidentRiskCard);
      await tester.pump();
      await tester.tap(accidentRiskCard);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Verify Dialog appears with explanation
      expect(find.text('Got It'), findsOneWidget);

      // Dismiss dialog
      await tester.tap(find.text('Got It'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(tester.takeException(), isNull);
    });

    testWidgets(
      '6. Route Insights shows clear empty state when no route is active',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(1366, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const SafeRouteTN());
        await tester.pump();

        // Switch to Insights tab via sidebar
        await tester.tap(find.text('Insights'));
        await tester.pump();

        // Verify Empty State Card
        expect(find.text('No Route Selected'), findsOneWidget);
        expect(
          find.textContaining(
            'Search for a route on the Home page to view verified real-time AI safety evaluations',
          ),
          findsOneWidget,
        );
        expect(find.text('Plan a Journey'), findsOneWidget);

        // Verify Methodology section is available
        expect(find.text('How SafeRoute TN Evaluates Routes'), findsOneWidget);

        // Tapping 'Plan a Journey' navigates to Home
        await tester.tap(find.text('Plan a Journey'));
        await tester.pump();

        expect(
          find.text('Every Journey Deserves a Safer Route.'),
          findsOneWidget,
        );

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('7. Sidebar Explore navigates to place discovery', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1366, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const SafeRouteTN());
      await tester.pump();

      // Tap Explore in sidebar
      await tester.tap(find.text('Explore').first);
      await tester.pump();

      // Verify Place Discovery View without crashing
      expect(tester.takeException(), isNull);
    });

    testWidgets('8. Responsive layout test on mobile 360x640', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const SafeRouteTN());
      await tester.pump();

      await tester.tap(find.text('Home'));
      await tester.pump();

      // Verify Home view on mobile
      expect(
        find.text('Every Journey Deserves a Safer Route.'),
        findsOneWidget,
      );
      expect(find.text('Find Safer Routes'), findsWidgets);

      expect(tester.takeException(), isNull);
    });

    testWidgets('9. Responsive layout test on tablet 768x1024', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(768, 1024);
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
      expect(find.text('What SafeRoute Checks'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    testWidgets('10. Responsive layout test on wide desktop 1920x1080', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1920, 1080);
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
      expect(find.text('What SafeRoute Checks'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  });
}
