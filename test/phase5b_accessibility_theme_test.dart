import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:saferoute_tn/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

RouteEvaluation _buildEval({
  required RouteResult route,
  double? score = 86,
  WeatherData? weather,
}) {
  final safety = PersonalizedSafetyResult(
    score: score,
    factors: [
      SafetyFactor(
        title: 'Accident Risk',
        icon: Icons.warning_rounded,
        score: 88,
        weight: 0.30,
        scoreLabel: '88%',
        status: 'Verified',
      ),
      SafetyFactor(
        title: 'Road Condition',
        icon: Icons.alt_route_rounded,
        score: 84,
        weight: 0.25,
        scoreLabel: '84%',
        status: 'Verified',
      ),
      SafetyFactor(
        title: 'Traffic',
        icon: Icons.traffic_rounded,
        score: 82,
        weight: 0.20,
        scoreLabel: '82%',
        status: 'Verified',
      ),
      SafetyFactor(
        title: 'Lighting & Visibility',
        icon: Icons.light_mode_rounded,
        score: 80,
        weight: 0.15,
        scoreLabel: '80%',
        status: 'Verified',
      ),
      SafetyFactor(
        title: 'Senior Accessibility',
        icon: Icons.accessible_forward_rounded,
        score: 85,
        weight: 0.10,
        scoreLabel: '85%',
        status: 'Verified',
      ),
    ],
    activeFactors: const [],
  );
  return RouteEvaluation(
    route: route,
    roadSegments: null,
    weather: weather,
    safety: safety,
    blackspots: const BlackspotRouteAssessment(
      clearSampleScore: 95,
      detectedBlackspots: 0,
      successfulSamples: 10,
      segmentsChecked: 10,
      verifiedRecordCount: 0,
      segmentResults: [],
      unavailableReason: null,
    ),
    traffic: null,
  );
}

Future<DashboardTestController> _pumpApp(
  WidgetTester tester, {
  required Size size,
  bool isDark = false,
  bool disableAnimations = false,
}) async {
  SharedPreferences.setMockInitialValues({'is_dark_mode': isDark});
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() => tester.view.resetPhysicalSize());

  if (disableAnimations) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(
      () => tester.platformDispatcher.clearAccessibilityFeaturesTestValue(),
    );
  }

  await tester.pumpWidget(const SafeRouteTN());
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 450));

  return tester.state<State<MapPage>>(find.byType(MapPage))
      as DashboardTestController;
}

void _seedRoute(
  DashboardTestController ctrl, {
  bool isSmartNightModeActive = false,
  String? tabName,
  bool? loading,
  String? errorMessage,
}) {
  const samplePoints = [
    LatLng(13.0827, 80.2707),
    LatLng(12.9500, 79.9500),
    LatLng(12.9165, 79.1325),
  ];
  final route = RouteResult(
    routeIndex: 0,
    points: samplePoints,
    distance: 138.4,
    duration: 8400,
  );
  final eval = _buildEval(route: route);
  ctrl.debugSeedDashboardState(
    currentFrom: 'Chennai',
    currentTo: 'Vellore',
    routePoints: samplePoints,
    availableRoutes: [route],
    routeEvaluations: {0: eval},
    selectedRouteIndex: 0,
    safetyScore: 86,
    accidentSafety: 88,
    roadSafety: 84,
    trafficSafety: 82,
    lightingSafety: 80,
    accessibilitySafety: 85,
    distanceKm: 138.4,
    durationMinutes: 140,
    recommendedRouteIndex: 0,
    rankedRouteIndexes: [0],
    isSmartNightModeActive: isSmartNightModeActive,
    tabName: tabName,
    loading: loading,
    errorMessage: errorMessage,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('1. Warm Light Theme avoids low-contrast cyan/amber accents', (
    tester,
  ) async {
    final ctrl = await _pumpApp(
      tester,
      size: const Size(1366, 900),
      isDark: false,
    );
    _seedRoute(ctrl, isSmartNightModeActive: true);
    await tester.pump(const Duration(milliseconds: 300));

    // Redundant uppercase duplicate header removed
    expect(find.text('SMART ROUTE INSIGHTS'), findsNothing);
    expect(find.text('Smart Route Insights'), findsOneWidget);

    // Smart Night Mode badge uses readable dark amber/gold in Warm Light mode
    final nightText = tester.widget<Text>(find.text('SMART NIGHT MODE'));
    expect(nightText.style?.color, isNotNull);
    expect(nightText.style!.color!.computeLuminance(), lessThan(0.35));

    // Audited card labels should not use raw bright neon cyan on white cards
    for (final label in [
      'AI Safety Brief',
      'Why this route?',
      'View Full Comparison',
    ]) {
      final matches = tester.widgetList<Text>(find.text(label)).toList();
      expect(matches, isNotEmpty, reason: label);
      for (final widget in matches) {
        expect(widget.style?.color, isNot(const Color(0xff00D9FF)));
        expect(widget.style?.color, isNot(const Color(0xff00F0FF)));
        expect(widget.style?.color, isNot(const Color(0xff00E59B)));
        expect(widget.style!.color!.computeLuminance(), lessThan(0.35));
      }
    }

    // Bumped subtitle typography (>= 10.0 logical px)
    final briefSub = tester.widget<Text>(
      find.text('Why SafeRoute recommends this route?'),
    );
    expect(briefSub.style?.fontSize, greaterThanOrEqualTo(10.0));

    // Check Safety Insights tab primary actions in Warm Light theme
    ctrl.debugSeedDashboardState(tabName: 'safetyInsights');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Start Live Navigation'), findsOneWidget);
    expect(find.text('Open Risk Forecast'), findsOneWidget);

    final openForecast = tester.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, 'Open Risk Forecast'),
    );
    final fg = openForecast.style?.foregroundColor?.resolve({});
    expect(fg, isNotNull);
    expect(fg, isNot(const Color(0xff00F0FF)));
    expect(fg!.computeLuminance(), lessThan(0.35));
    expect(tester.takeException(), isNull);
  });

  testWidgets('2. Dark Navy/Cyan theme renders cleanly without regressions', (
    tester,
  ) async {
    final ctrl = await _pumpApp(
      tester,
      size: const Size(1366, 900),
      isDark: true,
    );
    _seedRoute(ctrl, isSmartNightModeActive: true);
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('SMART NIGHT MODE'), findsOneWidget);
    expect(find.text('View Full Comparison'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    '3. Interactive targets meet 44x44 minimum on desktop and mobile',
    (tester) async {
      // Desktop / map controls
      final ctrl = await _pumpApp(
        tester,
        size: const Size(1366, 900),
        isDark: false,
      );
      _seedRoute(ctrl);
      await tester.pump(const Duration(milliseconds: 300));

      for (final tip in [
        'Zoom in',
        'Zoom out',
        'Center & refresh current location',
      ]) {
        final sz = tester.getSize(find.byTooltip(tip));
        expect(sz.width, greaterThanOrEqualTo(44.0), reason: tip);
        expect(sz.height, greaterThanOrEqualTo(44.0), reason: tip);
      }

      final followSz = tester.getSize(find.byTooltip('Follow Me: OFF'));
      expect(followSz.width, greaterThanOrEqualTo(44.0));
      expect(followSz.height, greaterThanOrEqualTo(44.0));

      final layersSz = tester.getSize(
        find.byTooltip('Map Overlay Layers').first,
      );
      expect(layersSz.width, greaterThanOrEqualTo(44.0));
      expect(layersSz.height, greaterThanOrEqualTo(44.0));

      final hazardsSz = tester.getSize(
        find.byTooltip('Community Road Hazards (Visible)').first,
      );
      expect(hazardsSz.width, greaterThanOrEqualTo(44.0));
      expect(hazardsSz.height, greaterThanOrEqualTo(44.0));

      for (final actionLabel in ['View Full Comparison', 'Why this route?']) {
        final sz = tester.getSize(
          find
              .ancestor(
                of: find.text(actionLabel),
                matching: find.byType(InkWell),
              )
              .first,
        );
        expect(sz.width, greaterThanOrEqualTo(44.0), reason: actionLabel);
        expect(sz.height, greaterThanOrEqualTo(44.0), reason: actionLabel);
      }

      // Mobile navbar & controls (390x844)
      final mobileCtrl = await _pumpApp(
        tester,
        size: const Size(390, 844),
        isDark: false,
      );
      _seedRoute(mobileCtrl);
      await tester.pump(const Duration(milliseconds: 300));

      for (final mobileTip in [
        'Risk Forecast',
        'Emergency Assistance',
        'Switch to Dark Theme',
      ]) {
        final sz = tester.getSize(find.byTooltip(mobileTip));
        expect(sz.width, greaterThanOrEqualTo(44.0), reason: mobileTip);
        expect(sz.height, greaterThanOrEqualTo(44.0), reason: mobileTip);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    '4. Reduced motion sets zero-duration transitions & safe loading/error states',
    (tester) async {
      final ctrl = await _pumpApp(
        tester,
        size: const Size(1366, 900),
        isDark: false,
        disableAnimations: true,
      );
      _seedRoute(ctrl, tabName: 'planRoute', loading: true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // Loading card shows theme-adaptive CircularProgressIndicator cleanly
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      final indicator = tester.widget<CircularProgressIndicator>(
        find.byType(CircularProgressIndicator),
      );
      expect(indicator.color, isNotNull);

      // AnimatedSwitcher in main tab host respects disableAnimations
      final switchers = tester.widgetList<AnimatedSwitcher>(
        find.byType(AnimatedSwitcher),
      );
      expect(
        switchers.any((s) => s.duration == Duration.zero),
        isTrue,
        reason: 'Main tab AnimatedSwitcher should use Duration.zero',
      );

      // Error state renders standardized SafeRoutePrimaryButton / SecondaryButton
      ctrl.debugSeedDashboardState(
        tabName: 'planRoute',
        loading: false,
        errorMessage: 'Route calculation timed out — please retry.',
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(SafeRoutePrimaryButton), findsOneWidget);
      expect(find.byType(SafeRouteSecondaryButton), findsOneWidget);
      expect(find.text('Try Again'), findsOneWidget);
      expect(find.text('Edit Journey'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('5. Tablet 768x1024 renders cleanly without overflow', (
    tester,
  ) async {
    final ctrl = await _pumpApp(
      tester,
      size: const Size(768, 1024),
      isDark: false,
    );
    _seedRoute(ctrl, isSmartNightModeActive: true);
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Plan Your Safe Journey'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    '6. Hero action buttons align in one compact horizontal row below subtitle & wrap cleanly on mobile',
    (tester) async {
      await _pumpApp(tester, size: const Size(1366, 900), isDark: true);
      await tester.pump(const Duration(milliseconds: 300));

      final subtitleRect = tester.getRect(
        find.text(
          'AI-powered context-aware navigation for safer and more accessible travel across Tamil Nadu.',
        ),
      );
      const labels = [
        'SMART NIGHT MODE',
        'REPORT ROAD HAZARD',
        'SHARED LOCATION',
        'TRAVEL PREFERENCES',
      ];
      final buttonRects = <Rect>[
        for (final label in labels)
          tester.getRect(
            find
                .ancestor(of: find.text(label), matching: find.byType(InkWell))
                .first,
          ),
      ];

      // Positioned neatly below hero title & subtitle
      for (final rect in buttonRects) {
        expect(rect.top, greaterThan(subtitleRect.bottom));
      }

      // Single horizontal row: identical vertical center & consistent compact height
      final firstCenterY = buttonRects.first.center.dy;
      final firstHeight = buttonRects.first.height;
      for (var i = 1; i < buttonRects.length; i++) {
        expect(buttonRects[i].center.dy, closeTo(firstCenterY, 0.5));
        expect(buttonRects[i].height, closeTo(firstHeight, 0.5));
        expect(
          buttonRects[i].left,
          greaterThan(buttonRects[i - 1].right - 0.5),
        );
      }

      // Mobile narrow layout wraps cleanly without overflow
      await _pumpApp(tester, size: const Size(390, 844), isDark: false);
      await tester.pump(const Duration(milliseconds: 300));
      for (final label in labels) {
        expect(find.text(label), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    },
  );
}
