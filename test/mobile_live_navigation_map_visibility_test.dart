import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:saferoute_tn/safe_route_journey_mode.dart';
import 'package:saferoute_tn/turn_by_turn_navigation.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SafeRoute TN 2.0 – Mobile Live Navigation Map Visibility Tests', () {
    testWidgets(
        '1. NavigationInstructionCard renders compact layout when isCompact is true',
        (WidgetTester tester) async {
      final step = RouteStep(
        instruction: 'Turn right onto Anna Salai',
        shortInstruction: 'Turn right',
        maneuverType: 'turn',
        maneuverModifier: 'right',
        location: const LatLng(13.0827, 80.2707),
        roadName: 'Anna Salai',
        distanceMeters: 250.0,
        durationSeconds: 20.0,
        icon: Icons.turn_right_rounded,
      );

      final next = RouteStep(
        instruction: 'Continue straight on Mount Road',
        shortInstruction: 'Straight',
        maneuverType: 'continue',
        maneuverModifier: 'straight',
        location: const LatLng(13.0700, 80.2600),
        roadName: 'Mount Road',
        distanceMeters: 500.0,
        durationSeconds: 40.0,
        icon: Icons.straight_rounded,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: NavigationInstructionCard(
                currentStep: step,
                nextStep: next,
                distanceToStepMeters: 250.0,
                isOffRoute: false,
                isDestinationReached: false,
                isVoiceEnabled: true,
                onToggleVoice: () {},
                isDarkMode: true,
                language: NavLanguage.english,
                isCompact: true,
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify instruction text rendered
      expect(find.text('TURN RIGHT'), findsOneWidget);
      expect(find.text('250 m'), findsOneWidget);

      // Verify compact maneuver icon size
      final iconFinder = find.byIcon(Icons.turn_right_rounded);
      expect(iconFinder, findsOneWidget);
      final Icon iconWidget = tester.widget(iconFinder);
      expect(iconWidget.size, 20); // Compact icon is 20, normal is 28
    });

    testWidgets(
        '2. NavigationInstructionCard renders standard layout when isCompact is false',
        (WidgetTester tester) async {
      final step = RouteStep(
        instruction: 'Turn right onto Anna Salai',
        shortInstruction: 'Turn right',
        maneuverType: 'turn',
        maneuverModifier: 'right',
        location: const LatLng(13.0827, 80.2707),
        roadName: 'Anna Salai',
        distanceMeters: 250.0,
        durationSeconds: 20.0,
        icon: Icons.turn_right_rounded,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: NavigationInstructionCard(
                currentStep: step,
                distanceToStepMeters: 250.0,
                isOffRoute: false,
                isDestinationReached: false,
                isVoiceEnabled: true,
                onToggleVoice: () {},
                isDarkMode: true,
                language: NavLanguage.english,
                isCompact: false,
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final iconFinder = find.byIcon(Icons.turn_right_rounded);
      expect(iconFinder, findsOneWidget);
      final Icon iconWidget = tester.widget(iconFinder);
      expect(iconWidget.size, 28); // Standard icon is 28
    });

    testWidgets(
        '3. SafeRouteJourneyModeView renders edge-to-edge full width on mobile (400x642)',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 642);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final testJourney = SafeRouteJourney(
        id: 'journey-mobile-01',
        origin: 'Guindy',
        destination: 'T Nagar',
        routeIndex: 0,
        routeSafetyScore: 88.0,
        distanceKm: 5.5,
        estimatedDurationMinutes: 18.0,
        journeyState: JourneyState.active,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SafeRouteJourneyModeView(
              isDarkMode: true,
              activeJourney: testJourney,
              mapWidget: Container(
                key: const ValueKey('live_map_placeholder'),
                color: Colors.blueGrey,
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify the map widget is rendered
      final mapFinder = find.byKey(const ValueKey('live_map_placeholder'));
      expect(mapFinder, findsOneWidget);

      // Verify full width (400px edge-to-edge without 16px side margins)
      final mapSize = tester.getSize(mapFinder);
      expect(mapSize.width, 400.0);
      expect(mapSize.height, greaterThanOrEqualTo(500.0));
    });

    testWidgets(
        '4. SafeRouteJourneyModeView renders edge-to-edge full width on small mobile (360x640)',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final testJourney = SafeRouteJourney(
        id: 'journey-mobile-02',
        origin: 'Tambaram',
        destination: 'Airport',
        routeIndex: 0,
        routeSafetyScore: 85.0,
        distanceKm: 8.0,
        estimatedDurationMinutes: 22.0,
        journeyState: JourneyState.active,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SafeRouteJourneyModeView(
              isDarkMode: true,
              activeJourney: testJourney,
              mapWidget: Container(
                key: const ValueKey('live_map_placeholder_360'),
                color: Colors.blueGrey,
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final mapFinder = find.byKey(const ValueKey('live_map_placeholder_360'));
      expect(mapFinder, findsOneWidget);

      final mapSize = tester.getSize(mapFinder);
      expect(mapSize.width, 360.0);
      expect(mapSize.height, greaterThanOrEqualTo(500.0));
    });

    testWidgets(
        '5. SafeRouteJourneyModeView preserves desktop margins and rounded border on desktop (1366x768)',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1366, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final testJourney = SafeRouteJourney(
        id: 'journey-desktop-01',
        origin: 'Chennai Central',
        destination: 'Marina Beach',
        routeIndex: 0,
        routeSafetyScore: 92.0,
        distanceKm: 4.0,
        estimatedDurationMinutes: 14.0,
        journeyState: JourneyState.active,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SafeRouteJourneyModeView(
              isDarkMode: true,
              activeJourney: testJourney,
              mapWidget: Container(
                key: const ValueKey('live_map_placeholder_desktop'),
                color: Colors.blueGrey,
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final mapFinder =
          find.byKey(const ValueKey('live_map_placeholder_desktop'));
      expect(mapFinder, findsOneWidget);

      // On desktop (max width constrained to 1200 with 16px horizontal padding):
      // Available width is 1200 - 32 = 1168
      final mapSize = tester.getSize(mapFinder);
      expect(mapSize.width, lessThan(1200.0));
      expect(mapSize.width, greaterThan(1100.0));
    });
  });
}
