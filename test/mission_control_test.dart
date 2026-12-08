import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:saferoute_tn/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SafeRoute TN 2.0 – Phase 8 Mission Control Tests', () {
    testWidgets('1. Mission Control renders on Home page with heading, badge, and 3 mission cards', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const SafeRouteTN());
      await tester.pump();

      // Switch to Home tab via Sidebar
      await tester.tap(find.text('Home'));
      await tester.pump();

      // Verify Mission Control Header
      expect(find.text('Your Journey Starts Here'), findsOneWidget);
      expect(find.text('AI ROAD SAFETY COMMAND CENTER'), findsOneWidget);
      expect(find.text('Explore Features'), findsWidgets);

      // Verify the 3 Mission Cards
      expect(find.text('Plan a Safer Journey'), findsOneWidget);
      expect(find.text('Understand Your Safety'), findsOneWidget);
      expect(find.text('Experience Live Navigation'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    testWidgets('2. Mission Card 1 navigates to Route Planning feature', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const SafeRouteTN());
      await tester.pump();

      // Switch to Home tab
      await tester.tap(find.text('Home'));
      await tester.pump();
      expect(find.text('Your Journey Starts Here'), findsOneWidget);

      // Tap on Mission Card 1: Plan a Safer Journey
      final card1 = find.text('Plan a Safer Journey');
      await tester.ensureVisible(card1);
      await tester.pump();
      await tester.tap(card1);
      await tester.pump();

      // Verify navigated away from Home to Route Planning tab
      expect(find.text('Your Journey Starts Here'), findsNothing);
      expect(find.text('Plan Your Safe Journey'), findsWidgets);
      tester.takeException();
    });

    testWidgets('3. Mission Card 2 opens Safety Score & Feature Intelligence dialog', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const SafeRouteTN());
      await tester.pump();

      // Switch to Home tab
      await tester.tap(find.text('Home'));
      await tester.pump();

      // Tap on Mission Card 2: Understand Your Safety
      final card2 = find.text('Understand Your Safety');
      await tester.ensureVisible(card2);
      await tester.pump();
      await tester.tap(card2);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Verify explanation dialog opened
      expect(find.text('SafeRoute Feature Intelligence'), findsOneWidget);
      expect(find.text('Safety Score (0–100)'), findsOneWidget);

      // Dismiss dialog
      await tester.tap(find.text('Got It'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(tester.takeException(), isNull);
    });

    testWidgets('4. Mission Card 3 navigates to Live Navigation feature', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const SafeRouteTN());
      await tester.pump();

      // Switch to Home tab
      await tester.tap(find.text('Home'));
      await tester.pump();

      // Tap on Mission Card 3: Experience Live Navigation
      final card3 = find.text('Experience Live Navigation');
      await tester.ensureVisible(card3);
      await tester.pump();
      await tester.tap(card3);
      await tester.pump();

      // Verify navigated away from Home to Live Navigation tab
      expect(find.text('Your Journey Starts Here'), findsNothing);
      expect(find.textContaining('Start Journey'), findsWidgets);
      tester.takeException();
    });

    testWidgets('5. Explore Features button opens interactive feature explorer guide', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const SafeRouteTN());
      await tester.pump();

      // Switch to Home tab
      await tester.tap(find.text('Home'));
      await tester.pump();

      // Tap on Explore Features in the Mission Control header
      await tester.tap(find.text('Explore Features').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Verify Welcome Guide Dialog opens
      expect(find.text('Step 1 of 4'), findsOneWidget);
      expect(find.text('Welcome to SafeRoute TN'), findsOneWidget);
      expect(find.text('Safety Over Pure Speed'), findsOneWidget);

      // Close guide
      await tester.tap(find.text('Skip'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(tester.takeException(), isNull);
    });
  });

  group('SafeRoute TN 2.0 – Phase 8 Contextual Tips Tests', () {
    testWidgets('6. Contextual tip appears on Safety Score and is dismissible', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'saferoute_tip_seen_safety_score': false,
      });
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const SafeRouteTN());
      await tester.pump();

      // Route Planning view is initial tab
      expect(find.text('Safety Score Intelligence'), findsOneWidget);

      // Tap "Got it" to dismiss tip
      await tester.tap(find.text('Got it').first);
      await tester.pump();

      // Tip should be dismissed
      expect(find.text('Safety Score Intelligence'), findsNothing);

      // Verify SharedPreferences flag saved
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('saferoute_tip_seen_safety_score'), isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('7. Contextual tip does not appear when previously dismissed', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'saferoute_tip_seen_safety_score': true,
        'saferoute_tip_seen_facilities': true,
        'saferoute_tip_seen_live_nav': true,
        'saferoute_tip_seen_emergency': true,
      });
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const SafeRouteTN());
      await tester.pump();

      // Safety Score tip should NOT appear
      expect(find.text('Safety Score Intelligence'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('SafeRoute TN 2.0 – Phase 8 Responsive Layout Tests', () {
    testWidgets('8. Home page Mission Control does not overflow on 360x800 (Compact Mobile)', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const SafeRouteTN());
      await tester.pump();

      // On mobile, tap bottom nav Home tab
      await tester.tap(find.text('Home'));
      await tester.pump();

      expect(find.text('Your Journey Starts Here'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('9. Home page Mission Control does not overflow on 390x844 (Standard Mobile)', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const SafeRouteTN());
      await tester.pump();

      await tester.tap(find.text('Home'));
      await tester.pump();

      expect(find.text('Your Journey Starts Here'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('10. Home page Mission Control does not overflow on 768x1024 (Tablet)', (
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

      expect(find.text('Your Journey Starts Here'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('11. Home page Mission Control does not overflow on 1280x800 (Desktop)', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const SafeRouteTN());
      await tester.pump();

      await tester.tap(find.text('Home'));
      await tester.pump();

      expect(find.text('Your Journey Starts Here'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
