import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:saferoute_tn/main.dart';

void main() {
  group('Phase 2 — Animated Smart Route Map', () {
    testWidgets(
      'PulsingDestinationMarker keeps pin geometry and disables repeating animation under reduced motion',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: true),
              child: Scaffold(body: Center(child: PulsingDestinationMarker())),
            ),
          ),
        );

        // Must settle cleanly with no active infinite ticker in reduced motion.
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.location_on_rounded), findsOneWidget);
        expect(find.byType(CustomPaint), findsWidgets);
        final size = tester.getSize(find.byType(PulsingDestinationMarker));
        expect(size.width, 30.0);
        expect(size.height, 38.0);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'PulsingDestinationMarker animates concentric ambient rings cleanly when motion is enabled',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(body: Center(child: PulsingDestinationMarker())),
          ),
        );

        await tester.pump(const Duration(milliseconds: 250));
        await tester.pump(const Duration(milliseconds: 900));

        expect(find.byIcon(Icons.location_on_rounded), findsOneWidget);
        final size = tester.getSize(find.byType(PulsingDestinationMarker));
        expect(size.width, 30.0);
        expect(size.height, 38.0);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'AnimatedSelectedRouteLayer preserves exact selectedPoints, alternative routes, and disables pulse in reduced motion',
      (tester) async {
        const selectedPts = [
          LatLng(13.0827, 80.2707),
          LatLng(13.0500, 80.2500),
          LatLng(13.0000, 80.2200),
        ];
        const altPts = [
          LatLng(13.0827, 80.2707),
          LatLng(13.0600, 80.2800),
          LatLng(13.0000, 80.2200),
        ];
        final altPolylines = [
          Polyline(
            points: altPts,
            strokeWidth: 6.0,
            color: const Color(0xff0F172A).withValues(alpha: 0.45),
          ),
          Polyline(
            points: altPts,
            strokeWidth: 4.0,
            color: const Color(0xff64748B).withValues(alpha: 0.65),
          ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(disableAnimations: true),
              child: Scaffold(
                body: FlutterMap(
                  options: const MapOptions(
                    initialCenter: LatLng(13.05, 80.25),
                    initialZoom: 12,
                  ),
                  children: [
                    AnimatedSelectedRouteLayer(
                      selectedPoints: selectedPts,
                      prefixPolylines: altPolylines,
                      suffixPolylines: const [],
                      isLiveNavigation: false,
                      isSingleRoute: false,
                      pulseEnabled: true,
                      drawProgress: 1.0,
                      coreColor: const Color(0xff00E5FF),
                      outerGlowColor: const Color(0xff00F2FE),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        final layer = tester.widget<PolylineLayer>(find.byType(PolylineLayer));
        // 2 alt polylines + 2 ambient glow + 1 dark casing + 1 solid core = 6 polylines
        expect(layer.polylines.length, 6);
        expect(identical(layer.polylines[0].points, altPts), isTrue);
        expect(identical(layer.polylines[1].points, altPts), isTrue);
        expect(identical(layer.polylines.last.points, selectedPts), isTrue);
        expect(layer.polylines.last.strokeWidth, 5.0);
        expect(layer.polylines.last.color, const Color(0xff00E5FF));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'AnimatedSelectedRouteLayer keeps dense routes (>1500 points) static to avoid heavy frame work',
      (tester) async {
        final longRoutePts = List<LatLng>.generate(
          1600,
          (i) => LatLng(13.0 + i * 0.0005, 80.2 + i * 0.0005),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: FlutterMap(
                options: const MapOptions(
                  initialCenter: LatLng(13.3, 80.5),
                  initialZoom: 10,
                ),
                children: [
                  AnimatedSelectedRouteLayer(
                    selectedPoints: longRoutePts,
                    prefixPolylines: const [],
                    suffixPolylines: const [],
                    isLiveNavigation: false,
                    isSingleRoute: true,
                    pulseEnabled: true,
                    drawProgress: 1.0,
                    coreColor: const Color(0xff00E5FF),
                    outerGlowColor: const Color(0xff00E5FF),
                  ),
                ],
              ),
            ),
          ),
        );

        // Must settle immediately because long route disables repeating glow ticker.
        await tester.pumpAndSettle();
        final layer = tester.widget<PolylineLayer>(find.byType(PolylineLayer));
        expect(identical(layer.polylines.last.points, longRoutePts), isTrue);
      },
    );

    testWidgets(
      'BreathingVehicleHalo pulses when active GPS is fresh and stops completely when stale or reduced motion',
      (tester) async {
        // 1. Stale GPS must settle cleanly (no infinite pulse)
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: Center(
                child: BreathingVehicleHalo(
                  haloColor: Color(0xffFFAA00),
                  isStale: true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.getSize(find.byType(BreathingVehicleHalo)),
          const Size(48, 48),
        );

        // 2. Reduced motion with fresh GPS must settle cleanly
        await tester.pumpWidget(
          const MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: true),
              child: Scaffold(
                body: Center(
                  child: BreathingVehicleHalo(
                    haloColor: Color(0xff00E5FF),
                    isStale: false,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.getSize(find.byType(BreathingVehicleHalo)),
          const Size(48, 48),
        );

        // 3. Fresh GPS with motion enabled breathes without errors or layout shifts
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: Center(
                child: BreathingVehicleHalo(
                  haloColor: Color(0xff00E5FF),
                  isStale: false,
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 950));
        final pulsingSize = tester.getSize(find.byType(BreathingVehicleHalo));
        expect(pulsingSize.width, greaterThanOrEqualTo(42.0));
        expect(pulsingSize.width, lessThanOrEqualTo(48.0));
        expect(tester.takeException(), isNull);
      },
    );
  });
}
