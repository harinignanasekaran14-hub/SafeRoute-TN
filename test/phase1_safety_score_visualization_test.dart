import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saferoute_tn/main.dart';
import 'package:saferoute_tn/safe_route_journey_mode.dart';

void main() {
  group('Phase 1 — AI Safety Score Visualization', () {
    testWidgets(
      'AnimatedSafetyScoreGauge renders null score as -- and DATA PENDING without 0%',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: Center(
                child: AnimatedSafetyScoreGauge(
                  targetScore: null,
                  isDark: true,
                  activeColor: Colors.grey,
                ),
              ),
            ),
          ),
        );

        expect(find.text('--'), findsOneWidget);
        expect(find.text('DATA PENDING'), findsOneWidget);
        expect(find.text('0%'), findsNothing);
        expect(find.text('0'), findsNothing);
      },
    );

    testWidgets(
      'AnimatedSafetyScoreGauge renders compact, standard, and large sizes in dark & light themes without overflow',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Column(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  AnimatedSafetyScoreGauge(
                    targetScore: 86.5,
                    isDark: true,
                    activeColor: Color(0xff00E59B),
                    size: 60,
                    showPercentSign: false,
                    subtitleLabel: null,
                    unavailableSubtitle: null,
                  ),
                  AnimatedSafetyScoreGauge(
                    targetScore: 78.2,
                    isDark: false,
                    activeColor: Color(0xff10B981),
                    size: 76,
                    subtitleLabel: 'SAFETY SCORE',
                  ),
                  AnimatedSafetyScoreGauge(
                    targetScore: 64.0,
                    isDark: true,
                    activeColor: Color(0xffFBBF24),
                    size: 104,
                    subtitleLabel: 'PROVISIONAL',
                  ),
                ],
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('87'), findsOneWidget);
        expect(find.text('78%'), findsOneWidget);
        expect(find.text('SAFETY SCORE'), findsOneWidget);
        expect(find.text('64%'), findsOneWidget);
        expect(find.text('PROVISIONAL'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'AnimatedSafetyScoreGauge respects MediaQuery.disableAnimations on initial frame',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: true),
              child: Scaffold(
                body: Center(
                  child: AnimatedSafetyScoreGauge(
                    targetScore: 88.0,
                    isDark: false,
                    activeColor: Color(0xff2563EB),
                    size: 104,
                    subtitleLabel: 'SAFETY',
                  ),
                ),
              ),
            ),
          ),
        );

        // Immediately at target value without pumping animation frames.
        expect(find.text('88%'), findsOneWidget);
        expect(find.text('SAFETY'), findsOneWidget);
      },
    );

    testWidgets(
      'SafeRouteJourneyModeView renders AnimatedSafetyScoreGauge for numeric and null safety scores in dark and light themes',
      (tester) async {
        final numericJourney = SafeRouteJourney(
          id: 'phase1-gauge-numeric',
          origin: 'Chennai',
          destination: 'Vellore',
          routeIndex: 0,
          routeSafetyScore: 84.4,
          distanceKm: 138.0,
          estimatedDurationMinutes: 150.0,
          startedTimestamp: DateTime.now(),
          journeyState: JourneyState.active,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SafeRouteJourneyModeView(
                isDarkMode: false,
                activeJourney: numericJourney,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(AnimatedSafetyScoreGauge), findsOneWidget);
        expect(find.text('84'), findsOneWidget);

        final nullScoreJourney = SafeRouteJourney(
          id: 'phase1-gauge-null',
          origin: 'Madurai',
          destination: 'Trichy',
          routeIndex: 0,
          routeSafetyScore: null,
          distanceKm: 135.0,
          estimatedDurationMinutes: 145.0,
          startedTimestamp: DateTime.now(),
          journeyState: JourneyState.active,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SafeRouteJourneyModeView(
                isDarkMode: true,
                activeJourney: nullScoreJourney,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(AnimatedSafetyScoreGauge), findsOneWidget);
        expect(find.text('--'), findsWidgets);
        expect(find.text('0'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    test('NeonScoreRingPainter shouldRepaint compares visual inputs', () {
      final base = NeonScoreRingPainter(
        scorePercent: 75,
        isDark: true,
        activeColor: Colors.cyan,
      );
      final same = NeonScoreRingPainter(
        scorePercent: 75,
        isDark: true,
        activeColor: Colors.cyan,
      );
      final diffScore = NeonScoreRingPainter(
        scorePercent: 80,
        isDark: true,
        activeColor: Colors.cyan,
      );
      final diffTheme = NeonScoreRingPainter(
        scorePercent: 75,
        isDark: false,
        activeColor: Colors.cyan,
      );

      expect(base.shouldRepaint(same), isFalse);
      expect(base.shouldRepaint(diffScore), isTrue);
      expect(base.shouldRepaint(diffTheme), isTrue);
    });
  });
}
