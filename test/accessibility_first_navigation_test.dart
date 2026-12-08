import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:saferoute_tn/main.dart';
import 'package:saferoute_tn/personal_safety_profile.dart';
import 'package:saferoute_tn/smart_route_comparison.dart';

void main() {
  OsmRoadSegment makeSegment({
    int osmId = 1,
    String highway = 'footway',
    String? surface,
    String? smoothness,
    String? lit,
    String? sidewalk,
    String? access,
    String? bicycle,
    String? foot,
    String? wheelchair,
    String? tactilePaving,
    String? width,
    String? ramp,
    String? rampWheelchair,
    String? kerb,
    String? crossing,
    String? incline,
    String? handrail,
    String? stepCount,
  }) {
    return OsmRoadSegment(
      osmId: osmId,
      name: 'Corridor $osmId',
      highway: highway,
      surface: surface,
      smoothness: smoothness,
      maxspeed: null,
      lit: lit,
      lanes: null,
      sidewalk: sidewalk,
      access: access,
      bridge: null,
      tunnel: null,
      bicycle: bicycle,
      foot: foot,
      motorVehicle: null,
      wheelchair: wheelchair,
      tactilePaving: tactilePaving,
      width: width,
      ramp: ramp,
      rampWheelchair: rampWheelchair,
      kerb: kerb,
      crossing: crossing,
      incline: incline,
      handrail: handrail,
      stepCount: stepCount,
      routeMatchPoint: const LatLng(11.0168, 76.9558),
      geometry: const [LatLng(11.0168, 76.9558), LatLng(11.0185, 76.9570)],
    );
  }

  group('Accessibility-First Navigation Feature Tests', () {
    test('1. PersonalSafetyProfile preserves legacy defaults and serializes granular accessibility options', () {
      final legacy = PersonalSafetyProfile.fromJson({
        'vehicle_mode': 'Walk',
        'safety_priority': 'Safer Route',
        'accessibility_preference': 'Standard',
      });
      expect(legacy.accessibilityModeEnabled, isFalse);
      expect(legacy.wheelchairFriendly, isFalse);
      expect(legacy.avoidMappedStairs, isFalse);
      expect(legacy.preferMappedRamps, isFalse);
      expect(legacy.preferAccessibleCrossings, isFalse);
      expect(legacy.seniorFriendlyWalking, isFalse);
      expect(legacy.isAccessibilityModeActive, isFalse);

      const configured = PersonalSafetyProfile(
        vehicleMode: 'Walk',
        accessibilityPreference: 'Prefer accessible routes',
        accessibilityModeEnabled: true,
        wheelchairFriendly: true,
        avoidMappedStairs: true,
        preferMappedRamps: true,
        preferAccessibleCrossings: true,
        seniorFriendlyWalking: true,
      );
      final decoded = PersonalSafetyProfile.fromJson(
        jsonDecode(jsonEncode(configured.toJson())) as Map<String, dynamic>,
      );
      expect(decoded.accessibilityModeEnabled, isTrue);
      expect(decoded.wheelchairFriendly, isTrue);
      expect(decoded.avoidMappedStairs, isTrue);
      expect(decoded.preferMappedRamps, isTrue);
      expect(decoded.preferAccessibleCrossings, isTrue);
      expect(decoded.seniorFriendlyWalking, isTrue);
      expect(decoded.isAccessibilityModeActive, isTrue);
    });

    test('2. Wheelchair preference enabled favors mapped wheelchair=yes, ramps, flush kerbs, and wide paths over barriers', () {
      final service = SafeRouteService();
      const wheelchairProfile = PersonalSafetyProfile(
        vehicleMode: 'Walk',
        accessibilityPreference: 'Prefer accessible routes',
        accessibilityModeEnabled: true,
        wheelchairFriendly: true,
        preferMappedRamps: true,
        preferAccessibleCrossings: true,
      );

      final accessibleSegments = [
        makeSegment(
          osmId: 10,
          wheelchair: 'yes',
          sidewalk: 'both',
          width: '2.0',
          ramp: 'yes',
          rampWheelchair: 'yes',
          kerb: 'flush',
          crossing: 'traffic_signals',
          tactilePaving: 'yes',
        ),
        makeSegment(
          osmId: 11,
          wheelchair: 'yes',
          sidewalk: 'separate',
          width: '1.8',
          rampWheelchair: 'yes',
          incline: '2%',
        ),
        makeSegment(
          osmId: 12,
          wheelchair: 'yes',
          sidewalk: 'both',
          kerb: 'lowered',
          crossing: 'marked',
        ),
      ];

      final barrierSegments = [
        makeSegment(
          osmId: 20,
          wheelchair: 'no',
          sidewalk: 'no',
          width: '0.7',
          ramp: 'no',
          kerb: 'raised',
          incline: '12%',
        ),
        makeSegment(
          osmId: 21,
          wheelchair: 'limited',
          sidewalk: 'no',
          crossing: 'unmarked',
        ),
        makeSegment(osmId: 22, wheelchair: 'no', kerb: 'raised'),
      ];

      final accessibleScores = service.scoreOsmRoadSegments(
        accessibleSegments,
        includeLighting: false,
        profile: wheelchairProfile,
      );
      final barrierScores = service.scoreOsmRoadSegments(
        barrierSegments,
        includeLighting: false,
        profile: wheelchairProfile,
      );

      expect(accessibleScores.accessibility, isNotNull);
      expect(barrierScores.accessibility, isNotNull);
      expect(
        accessibleScores.accessibility!,
        greaterThan(barrierScores.accessibility! + 50.0),
      );
      expect(
        accessibleScores.accessibilityStatus,
        equals('Verified accessibility information'),
      );
      expect(accessibleScores.rampSegments, equals(2));
      expect(accessibleScores.crossingSegments, equals(2));
    });

    test('3. Avoid mapped stairs preference penalizes highway=steps corridors without fabricating stair data', () {
      final service = SafeRouteService();
      const avoidStairsProfile = PersonalSafetyProfile(
        vehicleMode: 'Walk',
        accessibilityPreference: 'Prefer accessible routes',
        accessibilityModeEnabled: true,
        avoidMappedStairs: true,
      );

      final stepSegments = [
        makeSegment(
          osmId: 30,
          highway: 'steps',
          stepCount: '18',
          handrail: 'no',
          ramp: 'no',
        ),
        makeSegment(osmId: 31, highway: 'steps', stepCount: '12'),
        makeSegment(
          osmId: 32,
          highway: 'footway',
          sidewalk: 'both',
          wheelchair: 'yes',
        ),
      ];

      final stepFreeSegments = [
        makeSegment(
          osmId: 40,
          highway: 'footway',
          sidewalk: 'both',
          wheelchair: 'yes',
          ramp: 'yes',
        ),
        makeSegment(
          osmId: 41,
          highway: 'residential',
          sidewalk: 'both',
          tactilePaving: 'yes',
        ),
        makeSegment(
          osmId: 42,
          highway: 'footway',
          sidewalk: 'separate',
          crossing: 'marked',
        ),
      ];

      final stepScores = service.scoreOsmRoadSegments(
        stepSegments,
        includeLighting: false,
        profile: avoidStairsProfile,
      );
      final clearScores = service.scoreOsmRoadSegments(
        stepFreeSegments,
        includeLighting: false,
        profile: avoidStairsProfile,
      );

      expect(stepScores.stairsSegments, equals(2));
      expect(clearScores.stairsSegments, equals(0));
      expect(clearScores.accessibility, isNotNull);
      expect(stepScores.accessibility, isNotNull);
      expect(
        clearScores.accessibility!,
        greaterThan(stepScores.accessibility! + 35.0),
      );
    });

    test('4. Unmapped OSM corridors return null accessibility and Insufficient data status', () {
      final service = SafeRouteService();
      final unmappedSegments = [
        makeSegment(osmId: 50, highway: 'secondary', surface: 'asphalt'),
        makeSegment(osmId: 51, highway: 'tertiary', smoothness: 'good'),
        makeSegment(osmId: 52, highway: 'residential'),
      ];

      final scores = service.scoreOsmRoadSegments(
        unmappedSegments,
        includeLighting: false,
        profile: const PersonalSafetyProfile(
          accessibilityModeEnabled: true,
          wheelchairFriendly: true,
          avoidMappedStairs: true,
        ),
      );

      expect(scores.accessibility, isNull);
      expect(scores.accessibilitySegments, equals(0));
      expect(scores.accessibilityStatus, equals('Insufficient data'));

      final authResult = calculateAuthoritativeSafetyScore(
        accidentScore: 88.0,
        roadConditionScore: 82.0,
        trafficScore: null,
        weatherScore: 90.0,
        lightingScore: null,
        accessibilityScore: scores.accessibility,
        accessibilitySegments: scores.accessibilitySegments,
        accessibilityTotalSegments: scores.totalSegments,
        profile: const PersonalSafetyProfile(
          accessibilityModeEnabled: true,
          wheelchairFriendly: true,
        ),
      );

      expect(authResult.accessibilityStatusLabel, equals('Insufficient data'));
      final accessFactor = authResult.factors.firstWhere(
        (f) => f.title == 'Accessibility',
      );
      expect(accessFactor.score, isNull);
      expect(accessFactor.status, equals('Unmapped'));
      // Overall safety score still renormalizes available factors cleanly
      expect(authResult.score, isNotNull);
    });

    test('5. Mixed evidence across multiple routes labels partial coverage honestly and weights only available factors', () {
      final service = SafeRouteService();
      const profile = PersonalSafetyProfile(
        vehicleMode: 'Walk',
        accessibilityPreference: 'Prefer accessible routes',
        accessibilityModeEnabled: true,
        wheelchairFriendly: true,
        seniorFriendlyWalking: true,
      );

      // Route A: partial accessibility coverage (1 of 4 segments mapped)
      final partialSegments = [
        makeSegment(
          osmId: 60,
          wheelchair: 'yes',
          sidewalk: 'both',
          surface: 'asphalt',
          smoothness: 'good',
        ),
        makeSegment(osmId: 61, highway: 'residential'),
        makeSegment(osmId: 62, highway: 'residential'),
        makeSegment(osmId: 63, highway: 'residential'),
      ];
      final partialOsm = service.scoreOsmRoadSegments(
        partialSegments,
        includeLighting: false,
        profile: profile,
      );
      expect(partialOsm.accessibilitySegments, equals(1));
      expect(
        partialOsm.accessibilityStatus,
        equals('Some accessibility information unavailable'),
      );

      final partialSafety = calculateAuthoritativeSafetyScore(
        accidentScore: 85.0,
        roadConditionScore: 80.0,
        trafficScore: null,
        weatherScore: null,
        lightingScore: null,
        accessibilityScore: partialOsm.accessibility,
        accessibilitySegments: partialOsm.accessibilitySegments,
        accessibilityTotalSegments: partialOsm.totalSegments,
        profile: profile,
      );
      expect(
        partialSafety.accessibilityStatusLabel,
        equals('Some accessibility information unavailable'),
      );

      // Compare verified accessible Route 1 vs unmapped Route 2
      final route1 = RouteResult(
        points: const [LatLng(11.0, 76.9), LatLng(11.05, 76.95)],
        distance: 5.5,
        duration: 14.0,
        routeIndex: 0,
      );
      final route2 = RouteResult(
        points: const [LatLng(11.0, 76.9), LatLng(11.06, 76.96)],
        distance: 5.0,
        duration: 12.0,
        routeIndex: 1,
      );

      const emptyBlackspots = BlackspotRouteAssessment(
        clearSampleScore: 88.0,
        detectedBlackspots: 0,
        successfulSamples: 3,
        segmentsChecked: 3,
        verifiedRecordCount: 0,
        segmentResults: [],
        unavailableReason: null,
      );

      final eval1 = RouteEvaluation(
        route: route1,
        roadSegments: [
          makeSegment(
            osmId: 70,
            wheelchair: 'yes',
            sidewalk: 'both',
            ramp: 'yes',
          ),
          makeSegment(
            osmId: 71,
            wheelchair: 'yes',
            crossing: 'marked',
            kerb: 'flush',
          ),
          makeSegment(osmId: 72, wheelchair: 'yes', sidewalk: 'both'),
        ],
        safety: calculateAuthoritativeSafetyScore(
          accidentScore: 88.0,
          roadConditionScore: 86.0,
          trafficScore: 84.0,
          weatherScore: 90.0,
          lightingScore: null,
          accessibilityScore: 95.0,
          accessibilitySegments: 3,
          accessibilityTotalSegments: 3,
          profile: profile,
        ),
        weather: null,
        blackspots: emptyBlackspots,
        traffic: null,
      );
      final eval2 = RouteEvaluation(
        route: route2,
        roadSegments: [makeSegment(osmId: 80, highway: 'primary')],
        safety: calculateAuthoritativeSafetyScore(
          accidentScore: 86.0,
          roadConditionScore: 84.0,
          trafficScore: null,
          weatherScore: 90.0,
          lightingScore: null,
          accessibilityScore: null,
          accessibilitySegments: 0,
          accessibilityTotalSegments: 1,
          profile: profile,
        ),
        weather: null,
        blackspots: emptyBlackspots,
        traffic: null,
      );

      final comparisons = SmartRouteComparisonEngine.compareRoutes(
        routes: [route1, route2],
        evaluations: {0: eval1, 1: eval2},
        profile: profile,
        isDay: true,
        recommendedRouteIndex: 0,
      );

      expect(comparisons.length, equals(2));
      expect(
        comparisons[0].accessibilityStatus,
        equals('Verified accessibility information'),
      );
      expect(comparisons[1].accessibilityStatus, equals('Insufficient data'));
      expect(comparisons[0].isRecommended, isTrue);
    });

    test('6. Existing safety score remains unchanged when Accessibility Mode is disabled', () {
      final standardProfile = PersonalSafetyProfile.defaultProfile();
      expect(standardProfile.isAccessibilityModeActive, isFalse);

      final baseline = calculateAuthoritativeSafetyScore(
        accidentScore: 90.0,
        roadConditionScore: 80.0,
        trafficScore: 85.0,
        weatherScore: 95.0,
        lightingScore: null,
        accessibilityScore: 70.0,
        accessibilitySegments: 4,
        accessibilityTotalSegments: 4,
        travelTime: 'Day',
        priority: 'Safety First',
        profile: standardProfile,
        routeDistanceKm: 15.0,
        routeDurationMinutes: 25.0,
      );

      final withoutProfile = calculateAuthoritativeSafetyScore(
        accidentScore: 90.0,
        roadConditionScore: 80.0,
        trafficScore: 85.0,
        weatherScore: 95.0,
        lightingScore: null,
        accessibilityScore: 70.0,
        accessibilitySegments: 4,
        accessibilityTotalSegments: 4,
        travelTime: 'Day',
        priority: 'Safety First',
        profile: PersonalSafetyProfile.unconfiguredProfile(),
        routeDistanceKm: 15.0,
        routeDurationMinutes: 25.0,
      );

      expect(baseline.score, closeTo(withoutProfile.score!, 0.001));
    });

    testWidgets(
      '7. Travel Preferences UI toggles Accessibility Mode and Route Comparison View shows accessibility status + selects routes',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        await tester.binding.setSurfaceSize(const Size(1280, 900));

        await tester.pumpWidget(
          MaterialApp(
            home: PersonalSafetyProfileDialog(
              isDarkMode: true,
              isDay: true,
              onProfileSaved: () async {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Wheelchair-friendly routing'), findsOneWidget);
        expect(find.text('Avoid mapped stairs'), findsOneWidget);
        expect(find.text('Prefer mapped ramps'), findsOneWidget);
        expect(
          find.text('Prefer mapped accessible pedestrian crossings'),
          findsOneWidget,
        );
        expect(
          find.text('Senior-friendly walking considerations'),
          findsOneWidget,
        );

        await tester.ensureVisible(find.text('Wheelchair-friendly routing'));
        await tester.tap(find.text('Wheelchair-friendly routing'));
        await tester.pump();
        await tester.tap(find.text('Avoid mapped stairs'));
        await tester.pump();

        int? selectedIndex;
        final route1 = RouteResult(
          points: const [LatLng(11.0, 76.9), LatLng(11.05, 76.95)],
          distance: 4.2,
          duration: 11.0,
          routeIndex: 0,
        );
        final route2 = RouteResult(
          points: const [LatLng(11.0, 76.9), LatLng(11.04, 76.94)],
          distance: 3.9,
          duration: 10.0,
          routeIndex: 1,
        );

        final profile = const PersonalSafetyProfile(
          accessibilityModeEnabled: true,
          wheelchairFriendly: true,
          avoidMappedStairs: true,
        );
        const emptyBlackspots = BlackspotRouteAssessment(
          clearSampleScore: 88.0,
          detectedBlackspots: 0,
          successfulSamples: 3,
          segmentsChecked: 3,
          verifiedRecordCount: 0,
          segmentResults: [],
          unavailableReason: null,
        );
        final eval1 = RouteEvaluation(
          route: route1,
          roadSegments: null,
          safety: calculateAuthoritativeSafetyScore(
            accidentScore: 88.0,
            roadConditionScore: 85.0,
            trafficScore: 80.0,
            weatherScore: 90.0,
            lightingScore: null,
            accessibilityScore: 92.0,
            accessibilitySegments: 4,
            accessibilityTotalSegments: 4,
            profile: profile,
          ),
          weather: null,
          blackspots: emptyBlackspots,
          traffic: null,
        );
        final eval2 = RouteEvaluation(
          route: route2,
          roadSegments: null,
          safety: calculateAuthoritativeSafetyScore(
            accidentScore: 84.0,
            roadConditionScore: 82.0,
            trafficScore: 80.0,
            weatherScore: 90.0,
            lightingScore: null,
            accessibilityScore: null,
            accessibilitySegments: 0,
            accessibilityTotalSegments: 2,
            profile: profile,
          ),
          weather: null,
          blackspots: emptyBlackspots,
          traffic: null,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: SmartRouteComparisonView(
                  isDarkMode: true,
                  isTamil: false,
                  routes: [route1, route2],
                  evaluations: {0: eval1, 1: eval2},
                  profile: profile,
                  selectedRouteIndex: 0,
                  recommendedRouteIndex: 0,
                  isDay: true,
                  onSelectRoute: (idx) => selectedIndex = idx,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Verified accessibility information'),
          findsAtLeastNWidgets(1),
        );
        expect(find.text('Insufficient data'), findsAtLeastNWidgets(1));

        final chooseBtn = find.text('Choose Route').first;
        await tester.ensureVisible(chooseBtn);
        await tester.pumpAndSettle();
        await tester.tap(chooseBtn);
        await tester.pump();
        expect(selectedIndex, equals(1));
      },
    );
  });
}
