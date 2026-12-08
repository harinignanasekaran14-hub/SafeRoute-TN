import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:saferoute_tn/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _osrmRoutePayload({
  required List<List<double>> coordinates,
  required double distanceMeters,
  required double durationSeconds,
  List<Map<String, dynamic>>? legs,
}) {
  return {
    'distance': distanceMeters,
    'duration': durationSeconds,
    'geometry': {'type': 'LineString', 'coordinates': coordinates},
    'legs': legs ?? const [],
  };
}

Map<String, dynamic> _twoLegSteps({
  required List<List<double>> leg0Coords,
  required List<List<double>> leg1Coords,
}) {
  return {
    'legs': [
      {
        'steps': [
          {
            'distance': 55000.0,
            'duration': 3200.0,
            'name': 'NH Corridor A',
            'geometry': {'type': 'LineString', 'coordinates': leg0Coords},
            'maneuver': {
              'type': 'depart',
              'modifier': 'straight',
              'location': leg0Coords.first,
            },
          },
        ],
      },
      {
        'steps': [
          {
            'distance': 67000.0,
            'duration': 3500.0,
            'name': 'SH-15 Sathyamangalam Rd',
            'geometry': {'type': 'LineString', 'coordinates': leg1Coords},
            'maneuver': {
              'type': 'turn',
              'modifier': 'left',
              'location': leg1Coords.first,
            },
          },
        ],
      },
    ],
  };
}

RouteEvaluation _buildRouteEval({
  required RouteResult route,
  double? score,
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
        score: score != null ? 84.0 : null,
        weight: 0.20,
        scoreLabel: score != null ? '84%' : 'Unavailable',
        status: score != null ? 'Verified' : 'Unavailable',
      ),
      SafetyFactor(
        title: 'Weather',
        icon: Icons.cloud_rounded,
        score: score != null ? 92.0 : null,
        weight: 0.15,
        scoreLabel: score != null ? '92%' : 'Unavailable',
        status: score != null ? 'Verified' : 'Unavailable',
      ),
    ],
    activeFactors: const [],
    insufficientDataReason: insufficientReason,
  );
  return RouteEvaluation(
    route: route,
    roadSegments: null,
    weather: null,
    safety: safety,
    blackspots: BlackspotRouteAssessment(
      clearSampleScore: accidentScore,
      detectedBlackspots: accidentScore != null && accidentScore < 75 ? 2 : 0,
      successfulSamples: accidentScore != null ? 10 : 0,
      segmentsChecked: accidentScore != null ? 10 : 0,
      verifiedRecordCount: accidentScore != null && accidentScore < 75 ? 2 : 0,
      segmentResults: const [],
      unavailableReason: accidentScore == null
          ? 'Accident history unavailable for corridor'
          : null,
    ),
    traffic: null,
  );
}

Future<DashboardTestController> _pumpDashboard(
  WidgetTester tester, {
  Size size = const Size(1366, 900),
}) async {
  SharedPreferences.setMockInitialValues({'is_dark_mode': true});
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

  // Komarapalayam (11.4425, 77.6940) -> Coimbatore (11.0018, 76.9628)
  const kLat = 11.4425;
  const kLon = 77.6940;
  const cLat = 11.0018;
  const cLon = 76.9628;

  group('OSRM Alternative Route Discovery & Filtering', () {
    test(
      '1a. Multiple routes returned directly by OSRM are all preserved',
      () async {
        final client = MockClient((request) async {
          expect(request.url.queryParameters['alternatives'], 'true');
          return http.Response(
            jsonEncode({
              'code': 'Ok',
              'routes': [
                _osrmRoutePayload(
                  coordinates: [
                    [kLon, kLat],
                    [77.35, 11.24],
                    [77.19, 11.18],
                    [cLon, cLat],
                  ],
                  distanceMeters: 109900,
                  durationSeconds: 5298,
                ),
                _osrmRoutePayload(
                  coordinates: [
                    [kLon, kLat],
                    [77.44, 11.45],
                    [77.17, 11.37],
                    [cLon, cLat],
                  ],
                  distanceMeters: 122500,
                  durationSeconds: 6792,
                ),
                _osrmRoutePayload(
                  coordinates: [
                    [kLon, kLat],
                    [77.56, 11.01],
                    [77.28, 11.00],
                    [cLon, cLat],
                  ],
                  distanceMeters: 147200,
                  durationSeconds: 7752,
                ),
              ],
            }),
            200,
          );
        });

        final service = SafeRouteService(httpClient: client);
        final routes = await service.getRoutesByCoords(
          startLat: kLat,
          startLon: kLon,
          endLat: cLat,
          endLon: cLon,
        );

        expect(routes, isNotNull);
        expect(routes!.length, 3);
        expect(routes[0].distance, closeTo(109.9, 0.1));
        expect(routes[1].distance, closeTo(122.5, 0.1));
        expect(routes[2].distance, closeTo(147.2, 0.1));
        expect(routes.map((r) => r.routeIndex).toList(), [0, 1, 2]);
      },
    );

    test('1b. When direct OSRM query returns 1 corridor, valid non-backtracking OSRM corridor probes are included while U-turn spurs and excessive detours are rejected', () async {
      final client = MockClient((request) async {
        final pathCoords = request.url.pathSegments.last.split(';');
        // Direct 2-point request returns 1 plateau route (as OSRM does for Komarapalayam -> Coimbatore)
        if (pathCoords.length == 2) {
          return http.Response(
            jsonEncode({
              'code': 'Ok',
              'routes': [
                _osrmRoutePayload(
                  coordinates: [
                    [kLon, kLat],
                    [77.52, 11.30],
                    [77.33, 11.20],
                    [77.18, 11.16],
                    [cLon, cLat],
                  ],
                  distanceMeters: 109900,
                  durationSeconds: 5298,
                ),
              ],
            }),
            200,
          );
        }

        // Corridor probes: inspect offset latitude (north probe vs south probe)
        final viaParts = pathCoords[1].split(',');
        final viaLat = double.parse(viaParts[1]);
        if (viaLat > 11.25) {
          // Valid SH-15 northern corridor (clean non-overlapping legs)
          final leg0 = [
            [kLon, kLat],
            [77.55, 11.44],
            [77.44, 11.45],
            [77.22, 11.42],
          ];
          final leg1 = [
            [77.22, 11.42],
            [77.14, 11.33],
            [77.08, 11.20],
            [cLon, cLat],
          ];
          return http.Response(
            jsonEncode({
              'code': 'Ok',
              'routes': [
                _osrmRoutePayload(
                  coordinates: [...leg0, ...leg1.skip(1)],
                  distanceMeters: 122500,
                  durationSeconds: 6792,
                  legs:
                      (_twoLegSteps(leg0Coords: leg0, leg1Coords: leg1)['legs']
                              as List)
                          .cast<Map<String, dynamic>>(),
                ),
              ],
            }),
            200,
          );
        }

        // Southern probe simulates a spur U-turn backtracking along same corridor -> must be rejected
        final spurLeg0 = [
          [kLon, kLat],
          [77.50, 11.28],
          [77.42, 11.16],
          [77.43, 11.12],
          [77.44, 11.09],
        ];
        final spurLeg1 = [
          [77.44, 11.09],
          [77.43, 11.12],
          [77.42, 11.16],
          [77.33, 11.20],
          [cLon, cLat],
        ];
        return http.Response(
          jsonEncode({
            'code': 'Ok',
            'routes': [
              _osrmRoutePayload(
                coordinates: [...spurLeg0, ...spurLeg1.skip(1)],
                distanceMeters: 132000,
                durationSeconds: 7000,
                legs:
                    (_twoLegSteps(
                              leg0Coords: spurLeg0,
                              leg1Coords: spurLeg1,
                            )['legs']
                            as List)
                        .cast<Map<String, dynamic>>(),
              ),
            ],
          }),
          200,
        );
      });

      final service = SafeRouteService(httpClient: client);
      final routes = await service.getRoutesByCoords(
        startLat: kLat,
        startLon: kLon,
        endLat: cLat,
        endLon: cLon,
      );

      expect(routes, isNotNull);
      expect(routes!.length, 2);
      expect(routes[0].distance, closeTo(109.9, 0.1));
      expect(routes[1].distance, closeTo(122.5, 0.1));
    });

    test('2. Only one route returned by OSRM preserves 1 genuine route without fabrication', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'code': 'Ok',
            'routes': [
              _osrmRoutePayload(
                coordinates: [
                  [kLon, kLat],
                  [77.52, 11.30],
                  [77.33, 11.20],
                  [cLon, cLat],
                ],
                distanceMeters: 109900,
                durationSeconds: 5298,
              ),
            ],
          }),
          200,
        );
      });

      final service = SafeRouteService(httpClient: client);
      final routes = await service.getRoutesByCoords(
        startLat: kLat,
        startLon: kLon,
        endLat: cLat,
        endLon: cLon,
      );

      expect(routes, isNotNull);
      expect(routes!.length, 1);
      expect(routes.first.distance, closeTo(109.9, 0.1));
    });

    test('3. Empty or invalid OSRM responses return null cleanly and partial malformed entries are skipped', () async {
      final emptyService = SafeRouteService(
        httpClient: MockClient(
          (_) async => http.Response(jsonEncode({'routes': []}), 200),
        ),
      );
      expect(
        await emptyService.getRoutesByCoords(
          startLat: kLat,
          startLon: kLon,
          endLat: cLat,
          endLon: cLon,
        ),
        isNull,
      );

      final badStatusService = SafeRouteService(
        httpClient: MockClient((_) async => http.Response('Server Error', 503)),
      );
      expect(
        await badStatusService.getRoutesByCoords(
          startLat: kLat,
          startLon: kLon,
          endLat: cLat,
          endLon: cLon,
        ),
        isNull,
      );

      final malformedJsonService = SafeRouteService(
        httpClient: MockClient((_) async => http.Response('{not-json', 200)),
      );
      expect(
        await malformedJsonService.getRoutesByCoords(
          startLat: kLat,
          startLon: kLon,
          endLat: cLat,
          endLon: cLon,
        ),
        isNull,
      );

      // Partial malformed entry should not wipe out valid alternatives
      final partialService = SafeRouteService(
        httpClient: MockClient((_) async {
          return http.Response(
            jsonEncode({
              'code': 'Ok',
              'routes': [
                {'distance': 50000}, // missing geometry
                _osrmRoutePayload(
                  coordinates: [
                    [kLon, kLat],
                    [77.33, 11.20],
                    [cLon, cLat],
                  ],
                  distanceMeters: 109900,
                  durationSeconds: 5298,
                ),
                _osrmRoutePayload(
                  coordinates: [
                    [kLon, kLat],
                    [77.22, 11.42],
                    [cLon, cLat],
                  ],
                  distanceMeters: 122500,
                  durationSeconds: 6792,
                ),
              ],
            }),
            200,
          );
        }),
      );
      final partialRoutes = await partialService.getRoutesByCoords(
        startLat: kLat,
        startLon: kLon,
        endLat: cLat,
        endLon: cLon,
      );
      expect(partialRoutes, isNotNull);
      expect(partialRoutes!.length, 2);
    });
  });

  group('Route Comparison UI, Map Selection & Safety Scoring', () {
    final r1 = RouteResult(
      routeIndex: 0,
      points: const [
        LatLng(kLat, kLon),
        LatLng(11.24, 77.35),
        LatLng(cLat, cLon),
      ],
      distance: 109.9,
      duration: 88.3,
    );
    final r2 = RouteResult(
      routeIndex: 1,
      points: const [
        LatLng(kLat, kLon),
        LatLng(11.37, 77.17),
        LatLng(cLat, cLon),
      ],
      distance: 122.5,
      duration: 113.2,
    );
    final r3 = RouteResult(
      routeIndex: 2,
      points: const [
        LatLng(kLat, kLon),
        LatLng(11.06, 77.42),
        LatLng(cLat, cLon),
      ],
      distance: 147.2,
      duration: 129.2,
    );

    testWidgets(
      '4 & 5 & 6. Displays all 3 routes, recommends safer non-shortest route, keeps per-route scores, and switches map highlight on tap',
      (tester) async {
        final ctrl = await _pumpDashboard(tester);
        // Route 1 is shortest (109.9 km) with lower safety (68%)
        // Route 2 is longer (122.5 km) with highest safety (91%) -> recommended
        // Route 3 is 74% with null traffic/missing evidence handled honestly
        ctrl.debugSeedDashboardState(
          currentFrom: 'Komarapalayam',
          currentTo: 'Coimbatore',
          routePoints: r2.points,
          availableRoutes: [r1, r2, r3],
          routeEvaluations: {
            0: _buildRouteEval(
              route: r1,
              score: 68.0,
              accidentScore: 62.0,
              roadScore: 70.0,
            ),
            1: _buildRouteEval(
              route: r2,
              score: 91.0,
              accidentScore: 94.0,
              roadScore: 90.0,
            ),
            2: _buildRouteEval(
              route: r3,
              score: null,
              insufficientReason: 'Road condition data unavailable',
            ),
          },
          selectedRouteIndex: 1,
          safetyScore: 91.0,
          distanceKm: r2.distance,
          durationMinutes: 113.2,
          recommendedRouteIndex: 1,
          rankedRouteIndexes: const [1, 0, 2],
          recommendationReason:
              'Route 2 has fewer verified accident exposures (91%).',
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        // All 3 routes appear as selectable comparison cards
        expect(find.text('Route 1'), findsWidgets);
        expect(find.text('Route 2'), findsWidgets);
        expect(find.text('Route 3'), findsWidgets);

        // Metrics, AI recommendation badge, and honest null score (-- Score, never 0%)
        expect(find.text('109.9 km'), findsWidgets);
        expect(find.text('122.5 km'), findsWidgets);
        expect(find.text('147.2 km'), findsWidgets);
        expect(find.text('68% Safety'), findsOneWidget);
        expect(find.text('91% Safety'), findsOneWidget);
        expect(find.text('-- Score'), findsOneWidget);
        expect(find.text('0% Safety'), findsNothing);
        expect(find.text('BEST ROUTE'), findsOneWidget);
        expect(
          find.text('Recommended based on available data'),
          findsOneWidget,
        );

        // Verify map draws both unselected alternative polylines and selected route
        final mapLayerFinder = find.byType(PolylineLayer);
        expect(mapLayerFinder, findsOneWidget);
        final initialPolylines = tester
            .widget<PolylineLayer>(mapLayerFinder)
            .polylines;
        expect(
          initialPolylines.any(
            (p) => p.points.contains(const LatLng(11.37, 77.17)),
          ),
          isTrue,
        );
        expect(
          initialPolylines.any(
            (p) => p.points.contains(const LatLng(11.24, 77.35)),
          ),
          isTrue,
        );

        // Tap Route 1 card to switch route selection
        final route1Card = find.text('68% Safety');
        await tester.ensureVisible(route1Card);
        await tester.tap(route1Card);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 900));

        // Route Summary header updates from BEST ROUTE / 91% to Route 1's CAUTION / 68%
        expect(find.text('BEST ROUTE'), findsNothing);
        expect(
          find.text('Moderate risk segments detected — use caution'),
          findsOneWidget,
        );
        expect(find.textContaining('68%'), findsWidgets);

        // Safety scores remain bound to their respective routes
        expect(find.text('91% Safety'), findsOneWidget);
        expect(find.text('68% Safety'), findsOneWidget);
        expect(find.text('-- Score'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    test('6b. Authoritative safety scoring excludes unavailable factors and renormalizes weights', () {
      final result = calculateAuthoritativeSafetyScore(
        accidentScore: 90.0,
        roadConditionScore: 80.0,
        trafficScore: null, // unavailable -> excluded
        weatherScore: null, // unavailable -> excluded
        lightingScore: null,
        accessibilityScore: null,
        accidentSegmentsWithMatches: 0,
        accidentVerifiedRecordCount: 0,
        accidentUnavailableReason: null,
        roadConditionSegments: 5,
        lightingSegments: 0,
        accessibilitySegments: 0,
        priority: 'Safety First',
      );

      expect(result.score, isNotNull);
      expect(result.score!, greaterThan(80.0));
      expect(result.score!, lessThan(90.0));
      final unavailableTraffic = result.factors.firstWhere(
        (f) => f.title == 'Traffic',
      );
      expect(unavailableTraffic.score, isNull);
    });

    test('7. Valid longer alternative passes while backward/looping detour and disconnected geometries are rejected', () async {
      // Dense real-like polyline helper from Komarapalayam (11.4425, 77.6940) -> Coimbatore (11.0018, 76.9628)
      List<List<double>> interpolateLine(
        List<List<double>> anchors,
        int stepsPerSeg,
      ) {
        final out = <List<double>>[];
        for (var s = 0; s < anchors.length - 1; s++) {
          final a = anchors[s];
          final b = anchors[s + 1];
          for (var k = 0; k < stepsPerSeg; k++) {
            final t = k / stepsPerSeg;
            out.add([a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t]);
          }
        }
        out.add(anchors.last);
        return out;
      }

      final primaryCoords = interpolateLine([
        [kLon, kLat],
        [77.45, 11.28],
        [77.20, 11.16],
        [cLon, cLat],
      ], 6);

      // Valid longer alternative (~124 km) along SH-15 progressing steadily toward Coimbatore
      final validLongerCoords = interpolateLine([
        [kLon, kLat],
        [77.44, 11.45],
        [77.17, 11.37],
        [77.05, 11.18],
        [cLon, cLat],
      ], 6);

      // Backtracking loop: goes 5 km EAST away from Coimbatore behind start, then loops back
      final backwardLoopCoords = interpolateLine([
        [kLon, kLat],
        [77.75, 11.45], // ~6 km East (away from Coimbatore)
        [77.69, 11.36],
        [77.42, 11.06],
        [cLon, cLat],
      ], 6);

      // Disconnected geometry: 25 km jump inside dense >12-point polyline
      final disconnectedCoords = [
        ...interpolateLine([
          [kLon, kLat],
          [77.58, 11.35],
        ], 8),
        ...interpolateLine([
          [77.25, 11.15], // ~40 km disconnected teleport from (77.58, 11.35)
          [cLon, cLat],
        ], 8),
      ];

      final client = MockClient((request) async {
        final pathCoords = request.url.pathSegments.last.split(';');
        if (pathCoords.length == 2) {
          return http.Response(
            jsonEncode({
              'code': 'Ok',
              'routes': [
                _osrmRoutePayload(
                  coordinates: primaryCoords,
                  distanceMeters: 109900,
                  durationSeconds: 5298,
                ),
                _osrmRoutePayload(
                  coordinates: disconnectedCoords,
                  distanceMeters: 115000,
                  durationSeconds: 6000,
                ),
              ],
            }),
            200,
          );
        }

        final viaLat = double.parse(pathCoords[1].split(',')[1]);
        if (viaLat > 11.25) {
          return http.Response(
            jsonEncode({
              'code': 'Ok',
              'routes': [
                _osrmRoutePayload(
                  coordinates: validLongerCoords,
                  distanceMeters: 124000,
                  durationSeconds: 6780,
                ),
              ],
            }),
            200,
          );
        }

        return http.Response(
          jsonEncode({
            'code': 'Ok',
            'routes': [
              _osrmRoutePayload(
                coordinates: backwardLoopCoords,
                distanceMeters: 146000,
                durationSeconds: 7740,
              ),
            ],
          }),
          200,
        );
      });

      final service = SafeRouteService(httpClient: client);
      final routes = await service.getRoutesByCoords(
        startLat: kLat,
        startLon: kLon,
        endLat: cLat,
        endLon: cLon,
      );

      expect(routes, isNotNull);
      // Primary + valid longer SH-15 accepted; disconnected & backwardLoop rejected
      expect(routes!.length, 2);
      expect(routes[0].distance, closeTo(109.9, 0.1));
      expect(routes[1].distance, closeTo(124.0, 0.1));
    });

    testWidgets(
      '8. Selecting Route 2 or Route 3 highlights exact selected geometry and leaves zero stale polylines',
      (tester) async {
        final ctrl = await _pumpDashboard(tester);
        const r1Pt = LatLng(11.24, 77.35);
        const r2Pt = LatLng(11.37, 77.17);
        const r3Pt = LatLng(11.12, 77.28);

        final route1 = RouteResult(
          routeIndex: 0,
          points: const [LatLng(kLat, kLon), r1Pt, LatLng(cLat, cLon)],
          distance: 109.9,
          duration: 88.3,
        );
        final route2 = RouteResult(
          routeIndex: 1,
          points: const [LatLng(kLat, kLon), r2Pt, LatLng(cLat, cLon)],
          distance: 122.5,
          duration: 113.2,
        );
        final route3 = RouteResult(
          routeIndex: 2,
          points: const [LatLng(kLat, kLon), r3Pt, LatLng(cLat, cLon)],
          distance: 128.0,
          duration: 118.0,
        );

        ctrl.debugSeedDashboardState(
          currentFrom: 'Komarapalayam',
          currentTo: 'Coimbatore',
          availableRoutes: [route1, route2, route3],
          routeEvaluations: {
            0: _buildRouteEval(
              route: route1,
              score: 78,
              accidentScore: 76,
              roadScore: 80,
            ),
            1: _buildRouteEval(
              route: route2,
              score: 91,
              accidentScore: 93,
              roadScore: 89,
            ),
            2: _buildRouteEval(
              route: route3,
              score: 84,
              accidentScore: 85,
              roadScore: 83,
            ),
          },
          selectedRouteIndex: 0,
          safetyScore: 78,
          distanceKm: route1.distance,
          durationMinutes: route1.duration,
          recommendedRouteIndex: 1,
          rankedRouteIndexes: const [1, 2, 0],
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        // Select Route 2
        final route2Card = find.text('91% Safety');
        await tester.ensureVisible(route2Card);
        await tester.tap(route2Card);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 900));

        final layerAfterR2 = tester.widget<PolylineLayer>(
          find.byType(PolylineLayer),
        );
        // Selected risk-section polylines (strokeWidth 5.5) must contain ONLY Route 2 points
        final selectedRiskLinesR2 = layerAfterR2.polylines
            .where((p) => p.strokeWidth == 5.5)
            .toList();
        expect(selectedRiskLinesR2, isNotEmpty);
        expect(selectedRiskLinesR2.any((p) => p.points.contains(r2Pt)), isTrue);
        expect(
          selectedRiskLinesR2.any((p) => p.points.contains(r1Pt)),
          isFalse,
        );
        expect(
          selectedRiskLinesR2.any((p) => p.points.contains(r3Pt)),
          isFalse,
        );

        // Select Route 3
        final route3Card = find.text('84% Safety');
        await tester.ensureVisible(route3Card);
        await tester.tap(route3Card);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 900));

        final layerAfterR3 = tester.widget<PolylineLayer>(
          find.byType(PolylineLayer),
        );
        final selectedRiskLinesR3 = layerAfterR3.polylines
            .where((p) => p.strokeWidth == 5.5)
            .toList();
        expect(selectedRiskLinesR3, isNotEmpty);
        expect(selectedRiskLinesR3.any((p) => p.points.contains(r3Pt)), isTrue);
        expect(
          selectedRiskLinesR3.any((p) => p.points.contains(r2Pt)),
          isFalse,
        );
        expect(
          selectedRiskLinesR3.any((p) => p.points.contains(r1Pt)),
          isFalse,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
