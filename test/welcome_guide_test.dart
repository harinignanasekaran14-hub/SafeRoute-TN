import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:saferoute_tn/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SafeRoute TN 2.0 – Phase 7B First-Time Welcome Guide Tests', () {
    testWidgets('1. Welcome Guide renders Step 1 with Next and Skip buttons', (
      WidgetTester tester,
    ) async {
      var completed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SafeRouteWelcomeGuideDialog(
              isDarkMode: true,
              onComplete: () {
                completed = true;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Check Step 1 content
      expect(find.text('Step 1 of 4'), findsOneWidget);
      expect(find.text('Welcome to SafeRoute TN'), findsOneWidget);
      expect(find.text('Safety Over Pure Speed'), findsOneWidget);
      expect(find.text('Skip'), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);

      // Back button should NOT be present on step 1
      expect(find.text('Back'), findsNothing);
      expect(completed, isFalse);
    });

    testWidgets(
      '2. Welcome Guide advances through all 4 steps and completes on Get Started',
      (WidgetTester tester) async {
        var completed = false;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SafeRouteWelcomeGuideDialog(
                isDarkMode: true,
                onComplete: () {
                  completed = true;
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Tap Next to advance to Step 2
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();

        expect(find.text('Step 2 of 4'), findsOneWidget);
        expect(find.text('Plan Your Safe Route'), findsOneWidget);
        expect(find.text('Back'), findsOneWidget);
        expect(find.text('Next'), findsOneWidget);

        // Tap Next to advance to Step 3
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();

        expect(find.text('Step 3 of 4'), findsOneWidget);
        expect(find.text('Safer Route Information'), findsOneWidget);

        // Tap Back to return to Step 2
        await tester.tap(find.text('Back'));
        await tester.pumpAndSettle();
        expect(find.text('Step 2 of 4'), findsOneWidget);

        // Advance to Step 4
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();

        expect(find.text('Step 4 of 4'), findsOneWidget);
        expect(find.text('Live Navigation & Emergency'), findsOneWidget);
        expect(find.text('Get Started'), findsOneWidget);

        // Tap Get Started
        await tester.tap(find.text('Get Started'));
        await tester.pumpAndSettle();

        expect(completed, isTrue);
      },
    );

    testWidgets(
      '3. Welcome Guide triggers onComplete when Skip is tapped on Step 1',
      (WidgetTester tester) async {
        var completed = false;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SafeRouteWelcomeGuideDialog(
                isDarkMode: false,
                onComplete: () {
                  completed = true;
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Skip'), findsOneWidget);
        await tester.tap(find.text('Skip'));
        await tester.pumpAndSettle();

        expect(completed, isTrue);
      },
    );

    testWidgets(
      '4. SharedPreferences stores saferoute_welcome_guide_seen_v2 flag',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();

        expect(prefs.getBool('saferoute_welcome_guide_seen_v2'), isNull);

        await prefs.setBool('saferoute_welcome_guide_seen_v2', true);
        expect(prefs.getBool('saferoute_welcome_guide_seen_v2'), isTrue);
      },
    );
  });

  group('SafeRoute TN 2.0 – Phase 7B Feature Explanations Dialog Tests', () {
    testWidgets(
      '5. Feature Explanations Dialog renders Safety Score initial tab',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: SafeRouteFeatureExplanationDialog(
                initialType: SafeRouteFeatureExplanationType.safetyScore,
                isDarkMode: true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('SafeRoute Feature Intelligence'), findsOneWidget);
        expect(find.text('Safety Score (0–100)'), findsOneWidget);
        expect(
          find.text(
            'Zero Fabrication Policy: If telemetry for any factor is unavailable (for example, road surface tags unmapped on local roads, or traffic unavailable offline), that factor is dynamically excluded from the denominator. SafeRoute TN never invents fake scores.',
          ),
          findsOneWidget,
        );
        expect(find.text('Got It'), findsOneWidget);
      },
    );

    testWidgets(
      '6. Feature Explanations Dialog switches between tabs correctly',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: SafeRouteFeatureExplanationDialog(
                initialType: SafeRouteFeatureExplanationType.safetyScore,
                isDarkMode: false,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Switch to Risk Level tab
        await tester.tap(find.text('Risk Level'));
        await tester.pumpAndSettle();

        expect(find.text('Route Risk Levels'), findsOneWidget);
        expect(find.text('SAFE (Score 80–100)'), findsOneWidget);
        expect(find.text('CAUTION (Score 60–79)'), findsOneWidget);
        expect(find.text('HIGH RISK (Score Below 60)'), findsOneWidget);

        // Switch to Weather tab
        await tester.tap(find.text('Weather'));
        await tester.pumpAndSettle();

        expect(find.text('Weather Along Route'), findsOneWidget);
        expect(find.text('Weather Factors Evaluated'), findsOneWidget);

        // Switch to Blackspots tab
        await tester.ensureVisible(find.text('Blackspots'));
        await tester.tap(find.text('Blackspots'));
        await tester.pumpAndSettle();

        expect(find.text('Accident Blackspots'), findsOneWidget);
        expect(find.text('Official Data & Detection Details'), findsOneWidget);
      },
    );
  });
}
