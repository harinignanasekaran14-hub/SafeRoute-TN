import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saferoute_tn/main.dart';
import 'package:saferoute_tn/safe_route_journey_mode.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpMapPage(
    WidgetTester tester, {
    Key? key,
    Size size = const Size(1366, 900),
    bool isDark = true,
  }) async {
    SharedPreferences.setMockInitialValues({'is_dark_mode': isDark});
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(SafeRouteTN(key: key));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    tester.takeException();
    await tester.pump();
  }

  Finder searchInputFinder() =>
      find.byKey(const ValueKey('universal_feature_search_input'));

  group('SafeRoute TN 2.0 – Phase 14 Universal Feature Search Tests', () {
    testWidgets(
      '1 & 9. Search field appears on route map page and empty focus displays quick-access suggestions',
      (WidgetTester tester) async {
        await pumpMapPage(tester);

        expect(searchInputFinder(), findsOneWidget);
        expect(
          find.text('Search features, emergency help, nearby places...'),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('universal_search_emergency_pill')),
          findsOneWidget,
        );

        await tester.ensureVisible(searchInputFinder());
        await tester.tap(searchInputFinder());
        await tester.pump();

        expect(find.text('Quick Access Suggestions'), findsOneWidget);
        expect(find.text('Emergency Assistance'), findsWidgets);
        expect(find.text('Nearby Hospitals'), findsWidgets);
        expect(find.text('Route Safety'), findsWidgets);
        expect(find.text('Weather'), findsWidgets);
        expect(find.text('Accident Blackspots'), findsWidgets);
        expect(find.text('Live Navigation'), findsWidgets);
        expect(find.text('Community Reports'), findsWidgets);
        expect(find.text('My Trips'), findsWidgets);
      },
    );

    testWidgets(
      '2 & 8. Search finds Emergency/SOS and selecting opens Emergency Assistance dialog while preserving map/route state',
      (WidgetTester tester) async {
        await pumpMapPage(tester);

        await tester.enterText(searchInputFinder(), 'SOS');
        await tester.pump();

        final sosResult = find.byKey(
          const ValueKey('universal_feature_result_emergency_assistance'),
        );
        expect(sosResult, findsOneWidget);

        await tester.ensureVisible(sosResult);
        await tester.tap(sosResult);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        // Real EmergencyAssistanceDialog opened
        expect(find.text('Emergency Assistance'), findsWidgets);
        expect(find.text('108'), findsWidgets);

        // Close dialog and verify search field cleared & map search input still present
        await tester.tap(find.byIcon(Icons.close_rounded).first);
        await tester.pump();
        expect(searchInputFinder(), findsOneWidget);
        final tf = tester.widget<TextField>(searchInputFinder());
        expect(tf.controller?.text, isEmpty);
      },
    );

    testWidgets(
      '3 & 14. Search finds Nearby Hospitals & Police Stations and activates facility filters cleanly',
      (WidgetTester tester) async {
        await pumpMapPage(tester);

        await tester.enterText(searchInputFinder(), 'hospital');
        await tester.pump();
        final hospResult = find.byKey(
          const ValueKey('universal_feature_result_facility_hospital'),
        );
        expect(hospResult, findsOneWidget);

        await tester.enterText(searchInputFinder(), 'police');
        await tester.pump();
        final policeResult = find.byKey(
          const ValueKey('universal_feature_result_facility_police'),
        );
        expect(policeResult, findsOneWidget);

        await tester.ensureVisible(policeResult);
        await tester.tap(policeResult);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        // Facility activation feedback without leaving map/route view
        expect(searchInputFinder(), findsOneWidget);
        expect(
          find.textContaining('Police stations along your route'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      '4 & 5. Search finds Route Safety factors, Weather, and Accident Blackspots by synonyms',
      (WidgetTester tester) async {
        await pumpMapPage(tester);

        await tester.enterText(searchInputFinder(), 'accident');
        await tester.pump();
        expect(
          find.byKey(
            const ValueKey('universal_feature_result_accident_blackspots'),
          ),
          findsOneWidget,
        );

        await tester.enterText(searchInputFinder(), 'weather');
        await tester.pump();
        final weatherResult = find.byKey(
          const ValueKey('universal_feature_result_weather_along_route'),
        );
        expect(weatherResult, findsOneWidget);

        await tester.ensureVisible(weatherResult);
        await tester.tap(weatherResult);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        // Real Weather feature explanation dialog opens
        expect(find.text('Weather Along Route'), findsOneWidget);
        expect(find.text('Got It'), findsOneWidget);
        await tester.tap(find.text('Got It'));
        await tester.pump();
      },
    );

    testWidgets(
      '6 & 8. Search finds Live Navigation and My Trips and navigates to real tabs',
      (WidgetTester tester) async {
        await pumpMapPage(tester);

        await tester.enterText(searchInputFinder(), 'trip');
        await tester.pump();
        expect(
          find.byKey(const ValueKey('universal_feature_result_trip_sharing')),
          findsOneWidget,
        );
        final myTripsResult = find.byKey(
          const ValueKey('universal_feature_result_my_trips'),
        );
        expect(myTripsResult, findsOneWidget);

        await tester.ensureVisible(myTripsResult);
        await tester.tap(myTripsResult);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // Real My Trips screen opened
        expect(find.text('No saved trips yet'), findsOneWidget);

        // Pump a fresh map page to test Live Navigation feature search
        await pumpMapPage(tester, key: const ValueKey('nav_map_page'));
        await tester.ensureVisible(searchInputFinder());
        await tester.enterText(searchInputFinder(), 'live navigation');
        await tester.pump();
        final liveNavResult = find.byKey(
          const ValueKey('universal_feature_result_live_navigation'),
        );
        expect(liveNavResult, findsOneWidget);
        await tester.ensureVisible(liveNavResult);
        await tester.tap(liveNavResult);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(SafeRouteJourneyModeView), findsOneWidget);
      },
    );

    testWidgets(
      '7. Search finds Community Hazard Reporting via "road problem" synonym',
      (WidgetTester tester) async {
        await pumpMapPage(tester);

        await tester.enterText(searchInputFinder(), 'road problem');
        await tester.pump();

        expect(
          find.byKey(
            const ValueKey('universal_feature_result_report_road_hazard'),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      '10 & 11. No-result state is user-friendly and Clear button resets query',
      (WidgetTester tester) async {
        await pumpMapPage(tester);

        await tester.enterText(searchInputFinder(), 'xyznonexistent123');
        await tester.pump();

        expect(
          find.byKey(const ValueKey('universal_feature_search_empty')),
          findsOneWidget,
        );
        expect(
          find.text('No matching features for "xyznonexistent123"'),
          findsOneWidget,
        );

        final clearBtn = find.byKey(
          const ValueKey('universal_feature_search_clear'),
        );
        expect(clearBtn, findsOneWidget);
        await tester.tap(clearBtn);
        await tester.pump();

        expect(find.text('Quick Access Suggestions'), findsOneWidget);
      },
    );

    testWidgets(
      '12 & 13. Responsive Mobile, Tablet, Desktop & Dark + Warm Light Themes render without new search overflow',
      (WidgetTester tester) async {
        for (final isDark in [true, false]) {
          for (final viewport in [
            const Size(390, 844),
            const Size(768, 1024),
            const Size(1366, 900),
          ]) {
            await pumpMapPage(
              tester,
              key: ValueKey('resp_${isDark}_${viewport.width.toInt()}'),
              size: viewport,
              isDark: isDark,
            );
            expect(searchInputFinder(), findsOneWidget);

            await tester.ensureVisible(searchInputFinder());
            await tester.tap(searchInputFinder());
            await tester.pump();
            expect(
              find.byKey(
                const ValueKey('universal_feature_search_results_panel'),
              ),
              findsOneWidget,
            );
            expect(tester.takeException(), isNull);
          }
        }
      },
    );
  });
}
