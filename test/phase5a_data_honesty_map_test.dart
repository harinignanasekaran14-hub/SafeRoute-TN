import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:saferoute_tn/main.dart';
import 'package:saferoute_tn/turn_by_turn_navigation.dart';
import 'package:shared_preferences/shared_preferences.dart';

RouteEvaluation _buildEval({
  required RouteResult route,
  double? score,
  WeatherData? weather,
  TrafficAssessment? traffic,
  int detectedBlackspots = 0,
  double? accidentScore,
  double? roadScore,
  String? insufficientReason,
}) {
  final safety = PersonalizedSafetyResult(
    score: score,
    factors: [
      SafetyFactor(
        title: 'Accident Risk',
        icon: Icons.warning_rounded,
        score: accidentScore,
        weight: 0.30,
        scoreLabel: accidentScore != null
            ? '${accidentScore.round()}%'
            : 'Unavailable',
        status: accidentScore != null ? 'Verified' : 'Unavailable',
      ),
      SafetyFactor(
        title: 'Road Condition',
        icon: Icons.alt_route_rounded,
        score: roadScore,
        weight: 0.25,
        scoreLabel: roadScore != null ? '${roadScore.round()}%' : 'Unavailable',
        status: roadScore != null ? 'Verified' : 'Unavailable',
      ),
      SafetyFactor(
        title: 'Traffic',
        icon: Icons.traffic_rounded,
        score: traffic != null ? 84.0 : null,
        weight: 0.20,
        scoreLabel: traffic != null ? '84%' : 'Unavailable',
        status: traffic != null ? 'Verified' : 'Unavailable',
      ),
      SafetyFactor(
        title: 'Weather',
        icon: Icons.cloud_rounded,
        score: weather != null ? 92.0 : null,
        weight: 0.10,
        scoreLabel: weather != null ? '92%' : 'Unavailable',
        status: weather != null ? 'Verified' : 'Unavailable',
      ),
    ],
    activeFactors: const [],
    insufficientDataReason: insufficientReason,
  );

  return RouteEvaluation(
    route: route,
    roadSegments: null,
    safety: safety,
    weather: weather,
    blackspots: BlackspotRouteAssessment(
      clearSampleScore: accidentScore,
      detectedBlackspots: detectedBlackspots,
      successfulSamples: accidentScore != null ? 10 : 0,
      segmentsChecked: accidentScore != null ? 10 : 0,
      verifiedRecordCount: detectedBlackspots,
      segmentResults: const [],
      unavailableReason: accidentScore == null
          ? 'Accident history unavailable for corridor'
          : null,
    ),
    traffic: traffic,
  );
}

Future<DashboardTestController> _pumpDashboardApp(
  WidgetTester tester, {
  required Size size,
  bool isDark = true,
}) async {
  SharedPreferences.setMockInitialValues({'is_dark_mode': isDark});
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() => tester.view.resetPhysicalSize());

  await tester.pumpWidget(const SafeRouteTN());
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 450));

  return tester.state<State<MapPage>>(find.byType(MapPage))
      as DashboardTestController;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const samplePointsA = [
    LatLng(13.0827, 80.2707),
    LatLng(12.9500, 79.9500),
    LatLng(12.9165, 79.1325),
  ];
  const samplePointsB = [
    LatLng(13.0827, 80.2707),
    LatLng(12.8800, 79.8800),
    LatLng(12.9165, 79.1325),
  ];

  final routeA = RouteResult(
    routeIndex: 0,
    points: samplePointsA,
    distance: 138.4,
    duration: 8400, // 140 minutes
  );
  final routeB = RouteResult(
    routeIndex: 1,
    points: samplePointsB,
    distance: 152.0,
    duration: 9600, // 160 minutes
  );

  group('Phase 5A — Data Honesty & Dashboard Map Usability', () {
    testWidgets(
      '1. Missing weather data shows Weather Unavailable instead of 24°C / 27.8°C Clear',
      (tester) async {
        final ctrl = await _pumpDashboardApp(
          tester,
          size: const Size(1366, 900),
        );

        ctrl.debugSeedDashboardState(
          currentFrom: 'Chennai',
          currentTo: 'Vellore',
          routePoints: samplePointsA,
          availableRoutes: [routeA],
          routeEvaluations: {
            0: _buildEval(
              route: routeA,
              score: 86.0,
              weather: null,
              accidentScore: 88.0,
              roadScore: 84.0,
            ),
          },
          safetyScore: 86.0,
          accidentSafety: 88.0,
          roadSafety: 84.0,
          clearWeather: true,
          distanceKm: 138.4,
          durationMinutes: 140,
          recommendedRouteIndex: 0,
          rankedRouteIndexes: const [0],
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 450));

        expect(find.text('Weather Unavailable'), findsOneWidget);
        expect(find.text('Unavailable'), findsWidgets);
        expect(find.textContaining('24°C'), findsNothing);
        expect(find.textContaining('27.8°C'), findsNothing);

        ctrl.debugSeedDashboardState(tabName: 'safetyInsights');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('Weather telemetry unavailable'), findsOneWidget);
        expect(find.text('Open-Meteo readings suitable'), findsNothing);
        expect(find.text('90%'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '2. Missing route data renders No route data / -- without 207.5 km / 224.6 km / 4h 37m fallbacks',
      (tester) async {
        final ctrl = await _pumpDashboardApp(
          tester,
          size: const Size(1366, 900),
        );

        ctrl.debugSeedDashboardState(
          currentFrom: '',
          currentTo: '',
          routePoints: const [],
          availableRoutes: const [],
          routeEvaluations: const {},
          safetyScore: null,
          distanceKm: 0,
          durationMinutes: 0,
          clearWeather: true,
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 450));

        expect(find.text('NO DATA'), findsOneWidget);
        expect(
          find.text(
            'No route data available yet — search a corridor to compare routes.',
          ),
          findsOneWidget,
        );
        expect(find.text('--'), findsWidgets);
        expect(find.text('207.5 km'), findsNothing);
        expect(find.text('224.6 km'), findsNothing);
        expect(find.text('4h 37m'), findsNothing);
        expect(find.text('100.8 km'), findsNothing);
        expect(find.text('~2h 45m'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '3. Null safety score shows UNAVAILABLE / UNVERIFIED without 89% / 83% or SAFE VERIFIED claims',
      (tester) async {
        final ctrl = await _pumpDashboardApp(
          tester,
          size: const Size(1366, 900),
        );

        ctrl.debugSeedDashboardState(
          currentFrom: 'Madurai',
          currentTo: 'Dindigul',
          routePoints: samplePointsA,
          availableRoutes: [routeA, routeB],
          routeEvaluations: {
            0: _buildEval(
              route: routeA,
              score: null,
              insufficientReason:
                  'Requires core infrastructure data with >= 2 factors',
            ),
            1: _buildEval(route: routeB, score: null),
          },
          selectedRouteIndex: 0,
          safetyScore: null,
          distanceKm: 138.4,
          durationMinutes: 140,
          recommendedRouteIndex: 0,
          rankedRouteIndexes: const [0, 1],
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 450));

        expect(find.text('UNAVAILABLE'), findsWidgets);
        expect(find.text('UNVERIFIED'), findsWidgets);
        expect(find.text('UNVERIFIED • INSUFFICIENT DATA'), findsOneWidget);
        expect(find.text('-- Score'), findsNWidgets(2));
        expect(find.text('89%'), findsNothing);
        expect(find.text('83%'), findsNothing);
        expect(find.text('SAFE • VERIFIED CORRIDOR'), findsNothing);
        expect(find.text('BEST ROUTE'), findsNothing);

        ctrl.debugSeedDashboardState(tabName: 'safetyInsights');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('-- • Score Unavailable'), findsOneWidget);
        expect(
          find.text('Score unavailable — insufficient data'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '4. Route status badges reflect actual selected route score & rank (BEST SAFE vs ALT CAUTION vs HIGH RISK)',
      (tester) async {
        final ctrl = await _pumpDashboardApp(
          tester,
          size: const Size(1366, 900),
        );

        // Route 1 is BEST + SAFE, Route 2 is ALT + CAUTION
        ctrl.debugSeedDashboardState(
          currentFrom: 'Chennai',
          currentTo: 'Vellore',
          routePoints: samplePointsA,
          availableRoutes: [routeA, routeB],
          routeEvaluations: {
            0: _buildEval(
              route: routeA,
              score: 88.0,
              accidentScore: 92.0,
              roadScore: 86.0,
            ),
            1: _buildEval(
              route: routeB,
              score: 68.0,
              detectedBlackspots: 2,
              accidentScore: 60.0,
              roadScore: 72.0,
            ),
          },
          selectedRouteIndex: 0,
          safetyScore: 88.0,
          distanceKm: 138.4,
          durationMinutes: 140,
          recommendedRouteIndex: 0,
          rankedRouteIndexes: const [0, 1],
          recommendationReason: 'Route 1 has fewer blackspots',
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 450));

        expect(find.text('BEST ROUTE'), findsOneWidget);
        expect(find.text('BEST'), findsWidgets);
        expect(find.text('SAFE • VERIFIED CORRIDOR'), findsOneWidget);

        // Switch to Route 2 (CAUTION alternative) -> must NOT claim BEST ROUTE or SAFE
        ctrl.debugSeedDashboardState(
          routePoints: samplePointsB,
          selectedRouteIndex: 1,
          safetyScore: 68.0,
          distanceKm: 152.0,
          durationMinutes: 160,
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('CAUTION'), findsWidgets);
        expect(find.text('ALT'), findsOneWidget);
        expect(find.text('CAUTION • MODERATE EXPOSURE'), findsOneWidget);
        expect(find.text('BEST ROUTE'), findsNothing);
        expect(find.text('SAFE • VERIFIED CORRIDOR'), findsNothing);

        // High risk selected route -> HIGH RISK banner
        ctrl.debugSeedDashboardState(
          routeEvaluations: {
            0: _buildEval(
              route: routeA,
              score: 88.0,
              accidentScore: 92.0,
              roadScore: 86.0,
            ),
            1: _buildEval(
              route: routeB,
              score: 48.0,
              detectedBlackspots: 5,
              accidentScore: 40.0,
              roadScore: 55.0,
            ),
          },
          selectedRouteIndex: 1,
          safetyScore: 48.0,
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('HIGH RISK'), findsWidgets);
        expect(find.text('HIGH RISK • CORRIDOR ALERT'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '5. Emergency coverage distinguishes Not scanned, 0 found, N found, and Unavailable',
      (tester) async {
        final ctrl = await _pumpDashboardApp(
          tester,
          size: const Size(1366, 900),
        );

        // A. Route loaded, no emergency categories scanned yet -> Not scanned
        ctrl.debugSeedDashboardState(
          currentFrom: 'Chennai',
          currentTo: 'Vellore',
          routePoints: samplePointsA,
          availableRoutes: [routeA],
          facilities: const [],
          selectedFacilityGroupNames: const [],
          failedFacilityCategoryIds: const [],
          facilitiesUnavailable: false,
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('Not scanned'), findsNWidgets(4));
        expect(find.text('✓ Ready'), findsNothing);
        expect(find.text('✓ 24/7 Access'), findsNothing);

        // B. Hospitals & Police scanned with 0 facilities -> 0 found (not Not scanned or Unavailable)
        ctrl.debugSeedDashboardState(
          facilities: const [],
          selectedFacilityGroupNames: const ['hospitals', 'police'],
          failedFacilityCategoryIds: const [],
          facilitiesUnavailable: false,
        );
        await tester.pump();

        expect(find.text('0 found'), findsAtLeastNWidgets(2));
        expect(find.text('Not scanned'), findsNWidgets(2));

        // C. Hospital scan failed -> Unavailable
        ctrl.debugSeedDashboardState(
          facilities: const [],
          selectedFacilityGroupNames: const ['hospitals'],
          failedFacilityCategoryIds: const ['hospital'],
          facilitiesUnavailable: true,
        );
        await tester.pump();

        expect(find.text('Unavailable'), findsWidgets);

        // D. Scanned & found facilities -> exact counts
        ctrl.debugSeedDashboardState(
          facilities: const [
            Facility(
              id: 'h1',
              name: 'Apollo GH',
              categoryId: 'hospital',
              lat: 13.05,
              lon: 80.22,
            ),
            Facility(
              id: 'h2',
              name: 'CMC Vellore',
              categoryId: 'hospital',
              lat: 12.92,
              lon: 79.13,
            ),
            Facility(
              id: 'p1',
              name: 'Vellore PS',
              categoryId: 'police',
              lat: 12.93,
              lon: 79.15,
            ),
          ],
          selectedFacilityGroupNames: const ['hospitals', 'police'],
          failedFacilityCategoryIds: const [],
          facilitiesUnavailable: false,
        );
        await tester.pump();

        expect(find.text('2 found'), findsWidgets);
        expect(find.text('1 found'), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '6. Narrow mobile dashboard map (360x780) has zero overflow/overlap and wired Layers menu',
      (tester) async {
        final ctrl = await _pumpDashboardApp(
          tester,
          size: const Size(360, 780),
          isDark: false,
        );

        ctrl.debugSeedDashboardState(
          currentFrom: 'Coimbatore',
          currentTo: 'Salem',
          routePoints: samplePointsA,
          availableRoutes: [routeA, routeB],
          routeEvaluations: {
            0: _buildEval(
              route: routeA,
              score: 85.0,
              accidentScore: 88.0,
              roadScore: 82.0,
            ),
            1: _buildEval(
              route: routeB,
              score: 79.0,
              accidentScore: 80.0,
              roadScore: 78.0,
            ),
          },
          selectedRouteIndex: 0,
          safetyScore: 85.0,
          distanceKm: 138.4,
          durationMinutes: 140,
          recommendedRouteIndex: 0,
          rankedRouteIndexes: const [0, 1],
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 450));

        expect(tester.takeException(), isNull);
        expect(find.byType(FlutterMap), findsOneWidget);
        expect(find.text('Live Map • Tamil Nadu'), findsOneWidget);
        expect(find.text('Report Hazard'), findsOneWidget);

        // Verify top weather overlay sits cleanly above bottom badges without vertical collision
        final weatherBox = tester.getRect(find.text('Unavailable').first);
        final reportHazardBox = tester.getRect(find.text('Report Hazard'));
        expect(weatherBox.bottom, lessThan(reportHazardBox.top));

        // Verify Layers button opens genuine overlay toggle menu
        expect(ctrl.debugShowCommunityHazards, isTrue);
        final layersBtn = find.byType(PopupMenuButton<String>);
        await tester.ensureVisible(layersBtn);
        await tester.tap(layersBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        expect(find.text('Community Hazards'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(PopupMenuItem<String>),
            matching: find.text('Route Facilities'),
          ),
          findsOneWidget,
        );
        await tester.tap(find.text('Community Hazards'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(ctrl.debugShowCommunityHazards, isFalse);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '7. Desktop map layout (1366x900) remains balanced in Dark & Warm Light themes',
      (tester) async {
        for (final dark in [true, false]) {
          final ctrl = await _pumpDashboardApp(
            tester,
            size: const Size(1366, 900),
            isDark: dark,
          );

          ctrl.debugSeedDashboardState(
            currentFrom: 'Chennai',
            currentTo: 'Madurai',
            routePoints: samplePointsA,
            availableRoutes: [routeA, routeB],
            routeEvaluations: {
              0: _buildEval(
                route: routeA,
                score: 90.0,
                accidentScore: 92.0,
                roadScore: 88.0,
                weather: WeatherData(
                  temperature: 31.2,
                  windSpeed: 12.0,
                  precipitation: 0.0,
                  weatherCode: 0,
                ),
              ),
              1: _buildEval(route: routeB, score: 81.0),
            },
            selectedRouteIndex: 0,
            safetyScore: 90.0,
            distanceKm: 138.4,
            durationMinutes: 140,
            recommendedRouteIndex: 0,
            rankedRouteIndexes: const [0, 1],
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 450));

          expect(find.text('31.2°C'), findsOneWidget);
          expect(find.text('Clear'), findsOneWidget);
          expect(find.text('Live Map • Tamil Nadu'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      '8. Live navigation map mode (journeyMode) remains unchanged with attribution & instruction HUD',
      (tester) async {
        final ctrl = await _pumpDashboardApp(
          tester,
          size: const Size(1280, 820),
          isDark: true,
        );

        // Unmount dashboard FlutterMap cleanly before mounting live nav FlutterMap
        ctrl.debugSeedDashboardState(tabName: 'home');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        ctrl.debugSeedDashboardState(
          currentFrom: 'Chennai',
          currentTo: 'Vellore',
          routePoints: samplePointsA,
          availableRoutes: [routeA],
          routeEvaluations: {
            0: _buildEval(
              route: routeA,
              score: 88.0,
              accidentScore: 90.0,
              roadScore: 85.0,
            ),
          },
          selectedRouteIndex: 0,
          safetyScore: 88.0,
          distanceKm: 138.4,
          durationMinutes: 140,
          recommendedRouteIndex: 0,
          rankedRouteIndexes: const [0],
          tabName: 'journeyMode',
          navigationActive: true,
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 450));

        expect(find.byType(FlutterMap), findsOneWidget);
        expect(find.byType(NavigationInstructionCard), findsOneWidget);
        expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
