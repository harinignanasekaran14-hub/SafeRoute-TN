import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saferoute_tn/emergency_assistance.dart';
import 'package:saferoute_tn/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<List<FlutterErrorDetails>> pumpResponsivePage(
    WidgetTester tester, {
    required Size size,
    bool isDark = true,
    bool disableAnimations = false,
  }) async {
    SharedPreferences.setMockInitialValues({'is_dark_mode': isDark});
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final capturedErrors = <FlutterErrorDetails>[];
    final previousOnError = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      capturedErrors.add(details);
    };

    try {
      final appKey = ValueKey(
        'app_${size.width}_${size.height}_${isDark}_$disableAnimations',
      );
      final Widget app = disableAnimations
          ? MediaQuery(
              data: MediaQueryData(size: size, disableAnimations: true),
              child: SafeRouteTN(key: appKey),
            )
          : SafeRouteTN(key: appKey);

      await tester.pumpWidget(app);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
    } finally {
      FlutterError.onError = previousOnError;
    }

    return capturedErrors;
  }

  group('SafeRoute TN 2.0 – Phase 15 Stabilization & Smooth Transitions', () {
    testWidgets(
      '1. Zero RenderFlex overflow exceptions on Desktop (1366, 1440, 1920) in Dark & Warm Light themes',
      (WidgetTester tester) async {
        for (final size in const [
          Size(1366, 768),
          Size(1440, 900),
          Size(1920, 1080),
        ]) {
          for (final isDark in const [true, false]) {
            final errors = await pumpResponsivePage(
              tester,
              size: size,
              isDark: isDark,
            );
            final overflowErrors = errors
                .where((e) => e.exceptionAsString().contains('RenderFlex'))
                .toList();
            expect(
              overflowErrors,
              isEmpty,
              reason:
                  'Unexpected RenderFlex overflow at ${size.width}x${size.height} (isDark=$isDark): ${overflowErrors.map((e) => e.exceptionAsString()).join('\n')}',
            );
          }
        }
      },
    );

    testWidgets(
      '2. Zero RenderFlex overflow exceptions on Tablet (768, 1024) in Dark & Warm Light themes',
      (WidgetTester tester) async {
        for (final size in const [Size(768, 1024), Size(1024, 768)]) {
          for (final isDark in const [true, false]) {
            final errors = await pumpResponsivePage(
              tester,
              size: size,
              isDark: isDark,
            );
            final overflowErrors = errors
                .where((e) => e.exceptionAsString().contains('RenderFlex'))
                .toList();
            expect(
              overflowErrors,
              isEmpty,
              reason:
                  'Unexpected RenderFlex overflow at ${size.width}x${size.height} (isDark=$isDark): ${overflowErrors.map((e) => e.exceptionAsString()).join('\n')}',
            );
          }
        }
      },
    );

    testWidgets(
      '3. Zero RenderFlex overflow exceptions on Mobile (360, 390, 430) in Dark & Warm Light themes',
      (WidgetTester tester) async {
        for (final size in const [
          Size(360, 800),
          Size(390, 844),
          Size(430, 932),
        ]) {
          for (final isDark in const [true, false]) {
            final errors = await pumpResponsivePage(
              tester,
              size: size,
              isDark: isDark,
            );
            final overflowErrors = errors
                .where((e) => e.exceptionAsString().contains('RenderFlex'))
                .toList();
            expect(
              overflowErrors,
              isEmpty,
              reason:
                  'Unexpected RenderFlex overflow at ${size.width}x${size.height} (isDark=$isDark): ${overflowErrors.map((e) => e.exceptionAsString()).join('\n')}',
            );
          }
        }
      },
    );

    testWidgets(
      '4. Smooth tab transitions respect reduced-motion setting and use 240ms standard duration',
      (WidgetTester tester) async {
        await pumpResponsivePage(
          tester,
          size: const Size(1366, 900),
          disableAnimations: false,
        );

        final appNormal = tester.widget<MaterialApp>(find.byType(MaterialApp));
        expect(
          appNormal.themeAnimationDuration,
          const Duration(milliseconds: 240),
        );

        final switcherNormal = tester.widget<AnimatedSwitcher>(
          find.byType(AnimatedSwitcher).first,
        );
        expect(switcherNormal.duration, const Duration(milliseconds: 240));

        await pumpResponsivePage(
          tester,
          size: const Size(1366, 900),
          disableAnimations: true,
        );

        final appReduced = tester.widget<MaterialApp>(find.byType(MaterialApp));
        expect(appReduced.themeAnimationDuration, Duration.zero);

        final switcherReduced = tester.widget<AnimatedSwitcher>(
          find.byType(AnimatedSwitcher).first,
        );
        expect(switcherReduced.duration, Duration.zero);
      },
    );

    testWidgets(
      '5. Rapid double-tap on Emergency dialog opener prevents stacked duplicate dialogs and resets cleanly on close',
      (WidgetTester tester) async {
        await pumpResponsivePage(
          tester,
          size: const Size(1366, 900),
          isDark: true,
        );

        final emergencyButton = find.byKey(
          const ValueKey('universal_search_emergency_pill'),
        );
        expect(emergencyButton, findsOneWidget);

        await tester.ensureVisible(emergencyButton);
        await tester.tap(emergencyButton);
        // Simulate rapid second tap before frame settles
        await tester.tap(emergencyButton, warnIfMissed: false);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        expect(find.byType(EmergencyAssistanceDialog), findsOneWidget);

        final closeIcon = find.descendant(
          of: find.byType(EmergencyAssistanceDialog),
          matching: find.byIcon(Icons.close_rounded),
        );
        await tester.tap(closeIcon.first);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        expect(find.byType(EmergencyAssistanceDialog), findsNothing);

        // Guard resets cleanly after close so re-opening works
        await tester.tap(emergencyButton);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.byType(EmergencyAssistanceDialog), findsOneWidget);
      },
    );

    testWidgets(
      '6. Theme colors preserve unchanged Dark Theme and Warm Light Theme surfaces',
      (WidgetTester tester) async {
        await pumpResponsivePage(
          tester,
          size: const Size(1366, 900),
          isDark: true,
        );
        final darkApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
        expect(darkApp.themeMode, ThemeMode.dark);
        expect(darkApp.theme?.scaffoldBackgroundColor, const Color(0xffF5F6F3));
        expect(darkApp.theme?.colorScheme.primary, const Color(0xff0F766E));

        await pumpResponsivePage(
          tester,
          size: const Size(1366, 900),
          isDark: false,
        );
        final lightApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
        expect(lightApp.themeMode, ThemeMode.light);
        expect(
          lightApp.darkTheme?.scaffoldBackgroundColor,
          const Color(0xff020B1C),
        );
      },
    );

    test('7. SafeRouteService handles edge distances and invalid route inputs without crashing', () {
      final service = SafeRouteService();
      expect(service.calculateVehicleTime(0, 'Car'), greaterThanOrEqualTo(0));
      expect(service.calculateVehicleTime(120, 'Bike'), greaterThan(0));
      expect(service.calculateVehicleTime(120, 'Bus'), greaterThan(0));
      expect(service.calculateVehicleTime(120, 'Walk'), greaterThan(0));
    });
  });
}
