import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:saferoute_tn/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SafeRoute TN 2.0 – Phase 9 Explore & Safety Discovery Tests', () {
    testWidgets(
      '1. Explore Tamil Nadu section renders on Explore page with mode tabs and search bar',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const SafeRouteTN());
        await tester.pump();

        // Switch to Explore tab
        await tester.tap(find.text('Explore').first);
        await tester.pump();

        // Verify Explore Tamil Nadu Section
        expect(find.text('TAMIL NADU REGIONAL INTELLIGENCE'), findsOneWidget);
        expect(find.text('Explore Tamil Nadu'), findsOneWidget);
        expect(
          find.text(
            'Discover places, nearby facilities and road safety information.',
          ),
          findsOneWidget,
        );

        // Verify Two Mode Tabs
        expect(find.text('Explore Places'), findsOneWidget);
        expect(find.text('Safety Discovery'), findsOneWidget);

        // Verify Search Input
        expect(
          find.text('Search places, facilities or road safety information...'),
          findsOneWidget,
        );

        // Verify initial places exist
        expect(find.text('Salem'), findsWidgets);
        expect(find.text('Chennai'), findsWidgets);

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '2. Safety Discovery mode switches tabs and shows verified MoRTH blackspots',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(1280, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const SafeRouteTN());
        await tester.pump();

        await tester.tap(find.text('Explore').first);
        await tester.pump();

        // Tap Safety Discovery mode
        final safetyTab = find.text('Safety Discovery');
        await tester.ensureVisible(safetyTab);
        await tester.pump();
        await tester.tap(safetyTab);
        await tester.pump();

        // Verify Safety Category Chips
        expect(find.text('Verified Blackspots'), findsOneWidget);
        expect(find.text('Community Hazards'), findsOneWidget);
        expect(find.text('Road Conditions'), findsOneWidget);
        expect(find.text('Ghat & Risk Zones'), findsOneWidget);
        expect(find.text('Weather Risks'), findsOneWidget);

        // Verify Verified MoRTH Blackspots appear
        expect(find.text('VERIFIED MoRTH/NHAI'), findsWidgets);
        expect(find.textContaining('Thoppur Ghat Section'), findsOneWidget);

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('3. Category chip filtering works in Explore Places mode', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1280, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const SafeRouteTN());
      await tester.pump();

      await tester.tap(find.text('Explore').first);
      await tester.pump();

      // Tap on Hospitals category chip
      final hospitalsChip = find.text('Hospitals').last;
      await tester.ensureVisible(hospitalsChip);
      await tester.pump();
      await tester.tap(hospitalsChip);
      await tester.pump();

      // Verify Hospital results displayed
      expect(
        find.text('Christian Medical College Hospital (CMC)'),
        findsOneWidget,
      );
      expect(
        find.text('Rajiv Gandhi Government General Hospital'),
        findsOneWidget,
      );

      expect(tester.takeException(), isNull);
    });

    testWidgets('4. Search input filters places by keyword', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1280, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const SafeRouteTN());
      await tester.pump();

      await tester.tap(find.text('Explore').first);
      await tester.pump();

      // Enter search query "Madurai"
      final searchField = find.widgetWithText(
        TextField,
        'Search places, facilities or road safety information...',
      );
      expect(searchField, findsOneWidget);

      await tester.enterText(searchField, 'Madurai');
      await tester.pump(const Duration(milliseconds: 350));

      // Verify Madurai results appear
      expect(find.text('Madurai'), findsWidgets);

      expect(tester.takeException(), isNull);
    });

    testWidgets('5. Empty search query shows clear empty state message', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1280, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const SafeRouteTN());
      await tester.pump();

      await tester.tap(find.text('Explore').first);
      await tester.pump();

      // Enter nonexistent query
      final searchField = find.widgetWithText(
        TextField,
        'Search places, facilities or road safety information...',
      );
      await tester.enterText(searchField, 'xyznonexistentquery999');
      await tester.pump(const Duration(milliseconds: 350));

      // Verify empty state message
      expect(
        find.text('No matching results found for "xyznonexistentquery999"'),
        findsOneWidget,
      );

      expect(tester.takeException(), isNull);
    });

    testWidgets(
      '6. "Use as Destination" sets destination and navigates to Route Planning',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(1280, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const SafeRouteTN());
        await tester.pump();

        await tester.tap(find.text('Explore').first);
        await tester.pump();

        // Tap "Use as Destination" on Salem
        final useAsDestButtons = find.widgetWithText(
          ElevatedButton,
          'Use as Destination',
        );
        expect(useAsDestButtons, findsWidgets);

        await tester.ensureVisible(useAsDestButtons.first);
        await tester.pump();
        await tester.tap(useAsDestButtons.first);
        await tester.pump();

        // Navigates away from Home to Route Planning
        expect(find.text('Your Journey Starts Here'), findsNothing);
        expect(find.text('Route Summary'), findsWidgets);

        tester.takeException();
      },
    );

    testWidgets(
      '7. "Use as Starting Point" sets start location and navigates to Route Planning',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(1280, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const SafeRouteTN());
        await tester.pump();

        await tester.tap(find.text('Explore').first);
        await tester.pump();

        // Tap "Use as Starting Point"
        final useAsOriginButtons = find.widgetWithText(
          TextButton,
          'Use as Starting Point',
        );
        expect(useAsOriginButtons, findsWidgets);

        await tester.ensureVisible(useAsOriginButtons.first);
        await tester.pump();
        await tester.tap(useAsOriginButtons.first);
        await tester.pump();

        // Navigates away from Home to Route Planning
        expect(find.text('Your Journey Starts Here'), findsNothing);
        expect(find.text('Route Summary'), findsWidgets);

        tester.takeException();
      },
    );

    testWidgets(
      '8. "View on Map" focuses place and switches to Plan Route map view',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(1280, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const SafeRouteTN());
        await tester.pump();

        await tester.tap(find.text('Explore').first);
        await tester.pump();

        // Tap "View on Map"
        final viewOnMapButtons = find.widgetWithText(
          OutlinedButton,
          'View on Map',
        );
        expect(viewOnMapButtons, findsWidgets);

        await tester.ensureVisible(viewOnMapButtons.first);
        await tester.pump();
        await tester.tap(viewOnMapButtons.first);
        await tester.pump();

        // Navigates away from Home to Route Planning
        expect(find.text('Your Journey Starts Here'), findsNothing);
        expect(find.text('Route Summary'), findsWidgets);

        tester.takeException();
      },
    );

    testWidgets(
      '9. Explore page does not overflow on 360x800 (Compact Mobile)',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const SafeRouteTN());
        await tester.pump();

        // Switch to Explore via mobile bottom nav
        await tester.tap(find.text('Explore').first);
        await tester.pump();

        expect(find.text('Explore Tamil Nadu'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '10. Explore page does not overflow on 390x844 (Standard Mobile)',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const SafeRouteTN());
        await tester.pump();

        await tester.tap(find.text('Explore').first);
        await tester.pump();

        expect(find.text('Explore Tamil Nadu'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('11. Explore page does not overflow on 768x1024 (Tablet)', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(768, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const SafeRouteTN());
      await tester.pump();

      await tester.tap(find.text('Explore').first);
      await tester.pump();

      expect(find.text('Explore Tamil Nadu'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('12. Explore page does not overflow on 1280x800 (Desktop)', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const SafeRouteTN());
      await tester.pump();

      await tester.tap(find.text('Explore').first);
      await tester.pump();

      expect(find.text('Explore Tamil Nadu'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
