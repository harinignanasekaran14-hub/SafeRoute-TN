import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:saferoute_tn/main.dart';
import 'package:saferoute_tn/safe_route_journey_mode.dart';
import 'package:saferoute_tn/turn_by_turn_navigation.dart';
import 'package:saferoute_tn/web_speech.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('SafeRoute TN 2.0 – Phase B Tamil Voice Navigation Tests', () {
    setUp(() {
      WebSpeechHelper.resetMock();
      WebSpeechHelper.mockSupported = true;
      WebSpeechHelper.mockAvailableVoices = {'ta-IN': true, 'en-IN': true};
    });

    tearDown(() {
      WebSpeechHelper.resetMock();
    });

    List<RouteStep> buildSampleSteps() {
      return const [
        RouteStep(
          instruction: 'Depart on Anna Salai',
          shortInstruction: 'Depart',
          maneuverType: 'depart',
          roadName: 'Anna Salai',
          distanceMeters: 600.0,
          durationSeconds: 50.0,
          location: LatLng(13.0827, 80.2707),
          icon: Icons.navigation_rounded,
        ),
        RouteStep(
          instruction: 'Turn left onto OMR',
          shortInstruction: 'Turn left',
          maneuverType: 'turn',
          maneuverModifier: 'left',
          roadName: 'OMR',
          distanceMeters: 500.0,
          durationSeconds: 45.0,
          location: LatLng(13.0700, 80.2600),
          icon: Icons.turn_left_rounded,
        ),
        RouteStep(
          instruction: 'Arrive at destination',
          shortInstruction: 'Arrive',
          maneuverType: 'arrive',
          roadName: '',
          distanceMeters: 0.0,
          durationSeconds: 0.0,
          location: LatLng(13.0600, 80.2500),
          icon: Icons.place_rounded,
        ),
      ];
    }

    test(
      '1. Tamil (ta-IN) turn announcements speak at 500m, 150m, and now',
      () {
        final engine = NavigationInstructionEngine()
          ..setLanguage(NavLanguage.tamil)
          ..initializeRoute(buildSampleSteps(), 1100.0);
        addTearDown(engine.dispose);

        // 500m stage (remaining ~480m from userProgress 120m -> step cumulative 600m)
        final s500 = engine.updateGpsPosition(
          userPosition: const LatLng(13.0800, 80.2680),
          userProgressMeters: 120.0,
        );
        expect(s500.voiceToSpeak, contains('500 மீட்டரில்'));
        expect(WebSpeechHelper.spokenTexts.last, contains('500 மீட்டரில்'));
        expect(WebSpeechHelper.spokenLangs.last, equals('ta-IN'));

        // 150m stage (remaining 150m from progress 450m)
        final s150 = engine.updateGpsPosition(
          userPosition: const LatLng(13.0750, 80.2630),
          userProgressMeters: 450.0,
        );
        expect(s150.voiceToSpeak, contains('முன்னால்'));
        expect(WebSpeechHelper.spokenLangs.last, equals('ta-IN'));

        // Now stage (remaining 20m from progress 580m)
        final sNow = engine.updateGpsPosition(
          userPosition: const LatLng(13.0705, 80.2605),
          userProgressMeters: 580.0,
        );
        expect(sNow.voiceToSpeak, contains('இப்போது'));
        expect(WebSpeechHelper.spokenLangs.last, equals('ta-IN'));
      },
    );

    test('2. English (en-IN) turn announcements speak cleanly', () {
      final engine = NavigationInstructionEngine()
        ..setLanguage(NavLanguage.english)
        ..initializeRoute(buildSampleSteps(), 1100.0);
      addTearDown(engine.dispose);

      final s500 = engine.updateGpsPosition(
        userPosition: const LatLng(13.0800, 80.2680),
        userProgressMeters: 120.0,
      );
      expect(s500.voiceToSpeak, contains('In 500 metres'));
      expect(WebSpeechHelper.spokenLangs.last, equals('en-IN'));
    });

    test('3. Tamil destination approach localization covers 1km, 500m, 100m, and arrival', () {
      final km1 = NavigationLocalizer.getDestinationApproachAnnouncement(
        'km1',
        NavLanguage.tamil,
      );
      final m500 = NavigationLocalizer.getDestinationApproachAnnouncement(
        'm500',
        NavLanguage.tamil,
      );
      final m100 = NavigationLocalizer.getDestinationApproachAnnouncement(
        'm100',
        NavLanguage.tamil,
      );
      final reached = NavigationLocalizer.getDestinationApproachAnnouncement(
        'reached',
        NavLanguage.tamil,
      );

      expect(km1, contains('1 கிலோமீட்டர்'));
      expect(m500, contains('500 மீட்டர்'));
      expect(m100, contains('விரைவில்'));
      expect(reached, equals('நீங்கள் உங்கள் இலக்கை அடைந்துவிட்டீர்கள்.'));
    });

    test('4. Destination triggers exactly one Tamil arrival announcement', () {
      final engine = NavigationInstructionEngine()
        ..setLanguage(NavLanguage.tamil)
        ..initializeRoute(buildSampleSteps(), 1100.0);
      addTearDown(engine.dispose);

      // Advance past turn (600 + 25 = 625) toward final arrival at 1100m
      final arrived = engine.updateGpsPosition(
        userPosition: const LatLng(13.0601, 80.2501),
        userProgressMeters: 1080.0,
      );
      expect(arrived.isDestinationReached, isTrue);
      expect(engine.hasAnnouncedArrival, isTrue);
      expect(
        arrived.voiceToSpeak,
        equals('நீங்கள் உங்கள் இலக்கை அடைந்துவிட்டீர்கள்.'),
      );
      final countAfterArrival = WebSpeechHelper.spokenTexts.length;

      // Second GPS update near destination does NOT announce twice
      final arrivedAgain = engine.updateGpsPosition(
        userPosition: const LatLng(13.0600, 80.2500),
        userProgressMeters: 1095.0,
      );
      expect(arrivedAgain.isDestinationReached, isTrue);
      expect(arrivedAgain.voiceToSpeak, isNull);
      expect(WebSpeechHelper.spokenTexts.length, equals(countAfterArrival));
    });

    test(
      '5. Off-route and rerouting messages localize in Tamil and English',
      () {
        final taOffRoute = NavigationLocalizer.getOffRouteAnnouncement(
          75,
          NavLanguage.tamil,
        );
        final enOffRoute = NavigationLocalizer.getOffRouteAnnouncement(
          75,
          NavLanguage.english,
        );
        final taReroute = NavigationLocalizer.getRerouteAnnouncement(
          isHazardBypass: true,
          lang: NavLanguage.tamil,
        );
        final enReroute = NavigationLocalizer.getRerouteAnnouncement(
          isHazardBypass: false,
          lang: NavLanguage.english,
        );

        expect(taOffRoute, contains('75 மீட்டர்'));
        expect(enOffRoute, contains('75 meters'));
        expect(taReroute, contains('புதிய பாதை'));
        expect(enReroute, contains('Route recalculated'));
      },
    );

    test('6 & 7. Priority system protects critical speech from low alerts while letting critical override routine cooldown', () {
      final engine = NavigationInstructionEngine()
        ..setLanguage(NavLanguage.tamil)
        ..initializeRoute(buildSampleSteps(), 1100.0);
      addTearDown(engine.dispose);

      // Low-priority facility alert speaks while idle
      final facilitySpoke = engine.speakAlert(
        message: NavigationLocalizer.getFacilityAheadAnnouncement(
          'Apollo Hospital',
          '500 மீ',
          NavLanguage.tamil,
        ),
        priority: SpeechPriority.low,
      );
      expect(facilitySpoke, isTrue);
      expect(WebSpeechHelper.spokenTexts.length, equals(1));

      // Critical hazard immediately after (<1s) is NOT dropped by routine cooldown
      WebSpeechHelper.mockIsSpeaking = true;
      final hazardMsg = NavigationLocalizer.getHazardWarningAnnouncement(
        isConfirmed: true,
        problemType: 'Waterlogging',
        distanceText: '200 மீட்டர்கள்',
        lang: NavLanguage.tamil,
      );
      final hazardSpoke = engine.speakAlert(
        message: hazardMsg,
        priority: SpeechPriority.critical,
        recordAsRepeatable: true,
        repeatableBuilder: (_) => hazardMsg,
      );
      expect(hazardSpoke, isTrue);
      expect(WebSpeechHelper.spokenTexts.length, equals(2));
      expect(WebSpeechHelper.spokenTexts.last, equals(hazardMsg));

      // Low-priority facility/confirmation CANNOT interrupt active critical speech
      final blockedLow = engine.speakAlert(
        message: NavigationLocalizer.getFacilityAheadAnnouncement(
          'Fuel Station',
          '300 மீ',
          NavLanguage.tamil,
        ),
        priority: SpeechPriority.low,
      );
      expect(blockedLow, isFalse);
      expect(WebSpeechHelper.spokenTexts.length, equals(2));
    });

    test('8. Duplicate GPS updates do not repeat stage announcements', () {
      final engine = NavigationInstructionEngine()
        ..setLanguage(NavLanguage.tamil)
        ..initializeRoute(buildSampleSteps(), 1100.0);
      addTearDown(engine.dispose);

      final first = engine.updateGpsPosition(
        userPosition: const LatLng(13.0800, 80.2680),
        userProgressMeters: 120.0,
      );
      final second = engine.updateGpsPosition(
        userPosition: const LatLng(13.0800, 80.2680),
        userProgressMeters: 130.0,
      );
      final third = engine.updateGpsPosition(
        userPosition: const LatLng(13.0800, 80.2680),
        userProgressMeters: 140.0,
      );

      expect(first.voiceToSpeak, isNotNull);
      expect(second.voiceToSpeak, isNull);
      expect(third.voiceToSpeak, isNull);
      expect(WebSpeechHelper.spokenTexts.length, equals(1));
    });

    test('9 & 10. Repeat Last Instruction replays in Tamil and adapts on language switch to English', () {
      final engine = NavigationInstructionEngine()
        ..setLanguage(NavLanguage.tamil)
        ..initializeRoute(buildSampleSteps(), 1100.0);
      addTearDown(engine.dispose);

      // Before any instruction, repeat unavailable
      expect(engine.hasRepeatableInstruction, isFalse);
      expect(engine.repeatLastInstruction(), isFalse);

      // Trigger 500m instruction in Tamil
      engine.updateGpsPosition(
        userPosition: const LatLng(13.0800, 80.2680),
        userProgressMeters: 120.0,
      );
      expect(engine.hasRepeatableInstruction, isTrue);

      // Repeat in Tamil
      final repeatedTa = engine.repeatLastInstruction();
      expect(repeatedTa, isTrue);
      expect(WebSpeechHelper.spokenLangs.last, equals('ta-IN'));
      expect(WebSpeechHelper.spokenTexts.last, contains('500 மீட்டரில்'));

      // Switch to English and repeat -> speaks the same last turn instruction in English
      engine.setLanguage(NavLanguage.english);
      final repeatedEn = engine.repeatLastInstruction();
      expect(repeatedEn, isTrue);
      expect(WebSpeechHelper.spokenLangs.last, equals('en-IN'));
      expect(WebSpeechHelper.spokenTexts.last, contains('In 500 metres'));
    });

    test('11. No stale replay after rerouting (initializeRoute resets repeatable instruction)', () {
      final engine = NavigationInstructionEngine()
        ..setLanguage(NavLanguage.tamil)
        ..initializeRoute(buildSampleSteps(), 1100.0);
      addTearDown(engine.dispose);

      engine.updateGpsPosition(
        userPosition: const LatLng(13.0800, 80.2680),
        userProgressMeters: 120.0,
      );
      expect(engine.hasRepeatableInstruction, isTrue);

      // Simulate reroute to a fresh route
      engine.initializeRoute(buildSampleSteps(), 950.0);
      expect(engine.hasRepeatableInstruction, isFalse);
      expect(engine.repeatLastInstruction(), isFalse);
    });

    test('12 & 13. Voice unavailable fallback handles missing Tamil voice & async voice loading', () {
      WebSpeechHelper.mockAvailableVoices = {'en-IN': true};

      var notifyCount = 0;
      final engine = NavigationInstructionEngine()
        ..onVoiceStateChanged = () {
          notifyCount++;
        }
        ..setLanguage(NavLanguage.tamil)
        ..initializeRoute(buildSampleSteps(), 1100.0);
      addTearDown(engine.dispose);

      // Tamil missing: flagged unavailable and never spoken in English voice
      expect(engine.isVoiceUnavailable, isTrue);
      engine.updateGpsPosition(
        userPosition: const LatLng(13.0800, 80.2680),
        userProgressMeters: 120.0,
      );
      expect(WebSpeechHelper.spokenTexts, isEmpty);

      // Simulate async Chrome voiceschanged populating ta-IN
      WebSpeechHelper.mockAvailableVoices!['ta-IN'] = true;
      WebSpeechHelper.triggerVoicesChanged();

      expect(engine.isVoiceUnavailable, isFalse);
      expect(notifyCount, greaterThan(0));
    });

    test(
      '14. Stop navigation and dispose clean up repeatable state & listeners',
      () {
        var notifyCount = 0;
        final engine = NavigationInstructionEngine()
          ..onVoiceStateChanged = () {
            notifyCount++;
          }
          ..setLanguage(NavLanguage.tamil)
          ..initializeRoute(buildSampleSteps(), 1100.0);

        engine.updateGpsPosition(
          userPosition: const LatLng(13.0800, 80.2680),
          userProgressMeters: 120.0,
        );
        expect(engine.hasRepeatableInstruction, isTrue);

        engine.stop();
        expect(engine.hasRepeatableInstruction, isFalse);
        expect(engine.repeatLastInstruction(), isFalse);

        final countBeforeDispose = notifyCount;
        engine.dispose();
        WebSpeechHelper.mockAvailableVoices!.clear();
        WebSpeechHelper.triggerVoicesChanged();
        expect(notifyCount, equals(countBeforeDispose));
      },
    );

    testWidgets(
      '15. NavigationInstructionCard renders Repeat button, Tamil badge & unavailable notice without mobile overflow',
      (WidgetTester tester) async {
        var repeatTapped = false;
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: NavigationInstructionCard(
                currentStep: buildSampleSteps()[1],
                distanceToStepMeters: 450,
                isVoiceEnabled: true,
                onToggleVoice: () {},
                onRepeatInstruction: () {
                  repeatTapped = true;
                },
                hasRepeatableInstruction: true,
                isDarkMode: true,
                language: NavLanguage.tamil,
                isVoiceUnavailable: true,
                isCompact: true,
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.byIcon(Icons.replay_rounded), findsOneWidget);
        expect(find.text('TA'), findsOneWidget);
        expect(
          find.text(
            NavigationLocalizer.getVoiceUnavailableMessage(NavLanguage.tamil),
          ),
          findsOneWidget,
        );

        await tester.tap(find.byIcon(Icons.replay_rounded));
        expect(repeatTapped, isTrue);
      },
    );

    testWidgets(
      '16. SafeRouteJourneyModeView syncs external isTamil and invokes onToggleLanguage cleanly',
      (WidgetTester tester) async {
        var syncedTamil = true;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  return SafeRouteJourneyModeView(
                    isDarkMode: false,
                    isTamil: syncedTamil,
                    onToggleLanguage: (next) {
                      setState(() => syncedTamil = next);
                    },
                    activeJourney: SafeRouteJourney(
                      id: 'j1',
                      origin: 'Chennai',
                      destination: 'Madurai',
                      routeIndex: 0,
                      routeLabel: 'Route 1',
                      routeSafetyScore: 84.0,
                      distanceKm: 460,
                      estimatedDurationMinutes: 420,
                      vehicleMode: 'Car',
                      travelTimeMode: 'Now',
                      startedTimestamp: DateTime(2026, 11, 26, 9),
                      journeyState: JourneyState.active,
                    ),
                  );
                },
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.text('தமிழ்'), findsOneWidget);
        await tester.tap(find.text('தமிழ்'));
        await tester.pump();

        expect(syncedTamil, isFalse);
        expect(find.text('English'), findsOneWidget);
      },
    );

    test('17. Centralized formatSpeechDistance handles 350m, 999m, 1000m, 1563m, 2500m, 127362m in Tamil, English & Hindi', () {
      // Below 1000m -> meters
      expect(
        NavigationLocalizer.formatSpeechDistance(
          350,
          lang: NavLanguage.english,
        ),
        equals('350 meters'),
      );
      expect(
        NavigationLocalizer.formatSpeechDistance(350, lang: NavLanguage.tamil),
        equals('350 மீட்டர்'),
      );
      expect(
        NavigationLocalizer.formatSpeechDistance(350, lang: NavLanguage.hindi),
        equals('350 मीटर'),
      );

      expect(
        NavigationLocalizer.formatSpeechDistance(
          999,
          lang: NavLanguage.english,
        ),
        equals('999 meters'),
      );
      expect(
        NavigationLocalizer.formatSpeechDistance(999, lang: NavLanguage.tamil),
        equals('999 மீட்டர்'),
      );
      expect(
        NavigationLocalizer.formatSpeechDistance(999, lang: NavLanguage.hindi),
        equals('999 मीटर'),
      );

      // At or above 1000m -> kilometers with trailing zero cleanup
      expect(
        NavigationLocalizer.formatSpeechDistance(
          1000,
          lang: NavLanguage.english,
        ),
        equals('1 kilometer'),
      );
      expect(
        NavigationLocalizer.formatSpeechDistance(1000, lang: NavLanguage.tamil),
        equals('1 கிலோமீட்டர்'),
      );
      expect(
        NavigationLocalizer.formatSpeechDistance(1000, lang: NavLanguage.hindi),
        equals('1 किलोमीटर'),
      );

      expect(
        NavigationLocalizer.formatSpeechDistance(
          1563,
          lang: NavLanguage.english,
        ),
        equals('1.56 kilometers'),
      );
      expect(
        NavigationLocalizer.formatSpeechDistance(1563, lang: NavLanguage.tamil),
        equals('1.56 கிலோமீட்டர்'),
      );
      expect(
        NavigationLocalizer.formatSpeechDistance(1563, lang: NavLanguage.hindi),
        equals('1.56 किलोमीटर'),
      );

      expect(
        NavigationLocalizer.formatSpeechDistance(
          2500,
          lang: NavLanguage.english,
        ),
        equals('2.5 kilometers'),
      );
      expect(
        NavigationLocalizer.formatSpeechDistance(2500, lang: NavLanguage.tamil),
        equals('2.5 கிலோமீட்டர்'),
      );
      expect(
        NavigationLocalizer.formatSpeechDistance(2500, lang: NavLanguage.hindi),
        equals('2.5 किलोमीटर'),
      );

      expect(
        NavigationLocalizer.formatSpeechDistance(
          127362,
          lang: NavLanguage.english,
        ),
        equals('127.36 kilometers'),
      );
      expect(
        NavigationLocalizer.formatSpeechDistance(
          127362,
          lang: NavLanguage.tamil,
        ),
        equals('127.36 கிலோமீட்டர்'),
      );
      expect(
        NavigationLocalizer.formatSpeechDistance(
          127362,
          lang: NavLanguage.hindi,
        ),
        equals('127.36 किलोमीटर'),
      );
    });

    test('18. Turn instructions & destination distance speak kilometers for >= 1000m and never raw digits', () {
      final step = buildSampleSteps()[1]; // Turn left onto OMR

      for (final dist in const [1000.0, 1563.0, 2500.0, 127362.0]) {
        final enTurn = NavigationLocalizer.generateVoiceAnnouncement(
          step: step,
          stage: AnnouncementStage.stage500m,
          distanceMeters: dist,
          lang: NavLanguage.english,
        );
        final taTurn = NavigationLocalizer.generateVoiceAnnouncement(
          step: step,
          stage: AnnouncementStage.stage500m,
          distanceMeters: dist,
          lang: NavLanguage.tamil,
        );
        final hiTurn = NavigationLocalizer.generateVoiceAnnouncement(
          step: step,
          stage: AnnouncementStage.stage500m,
          distanceMeters: dist,
          lang: NavLanguage.hindi,
        );

        final rawDigits = dist.round().toString();
        expect(enTurn.toLowerCase(), contains('kilometer'));
        expect(enTurn, isNot(contains(rawDigits)));
        expect(taTurn, contains('கிலோமீட்டர்'));
        expect(taTurn, isNot(contains(rawDigits)));
        expect(hiTurn, contains('किलोमीटर'));
        expect(hiTurn, isNot(contains(rawDigits)));
      }

      // Exact 1563m phrasing check
      expect(
        NavigationLocalizer.getDestinationDistanceAnnouncement(
          1563.0,
          NavLanguage.english,
        ),
        equals('Destination is 1.56 kilometers ahead.'),
      );
      expect(
        NavigationLocalizer.getDestinationDistanceAnnouncement(
          1563.0,
          NavLanguage.tamil,
        ),
        equals('இலக்கு 1.56 கிலோமீட்டர் தொலைவில் உள்ளது.'),
      );
      expect(
        NavigationLocalizer.getDestinationDistanceAnnouncement(
          1563.0,
          NavLanguage.hindi,
        ),
        equals('गंतव्य 1.56 किलोमीटर आगे है।'),
      );
    });

    test('19. Hazard, blackspot, weather, off-route, reroute & facility announcements speak natural km for 1563m', () {
      for (final lang in const [
        NavLanguage.tamil,
        NavLanguage.english,
        NavLanguage.hindi,
      ]) {
        final hazard = NavigationLocalizer.getHazardWarningAnnouncement(
          isConfirmed: true,
          problemType: 'Pothole',
          distanceMeters: 1563.0,
          lang: lang,
        );
        final blackspot = NavigationLocalizer.getBlackspotWarningAnnouncement(
          distanceMeters: 1563.0,
          zoneName: 'Guindy Junction',
          lang: lang,
        );
        final weather = NavigationLocalizer.getWeatherAlertAnnouncement(
          condition: 'Heavy Rain',
          distanceMeters: 2500.0,
          lang: lang,
        );
        final offRoute = NavigationLocalizer.getOffRouteAnnouncement(
          1563.0,
          lang,
        );
        final reroute = NavigationLocalizer.getRerouteAnnouncement(
          isHazardBypass: true,
          lang: lang,
          remainingDistanceMeters: 127362.0,
        );
        final facility = NavigationLocalizer.getFacilityAheadAnnouncement(
          'Hospital',
          'unused',
          lang,
          distanceMeters: 1563.0,
        );

        expect(hazard, contains('1.56'));
        expect(hazard, isNot(contains('1563')));
        expect(blackspot, contains('1.56'));
        expect(blackspot, isNot(contains('1563')));
        expect(weather, contains('2.5'));
        expect(weather, isNot(contains('2500')));
        expect(offRoute, contains('1.56'));
        expect(offRoute, isNot(contains('1563')));
        expect(reroute, contains('127.36'));
        expect(reroute, isNot(contains('127362')));
        expect(facility, contains('1.56'));
        expect(facility, isNot(contains('1563')));
      }
    });

    test('20. Male and Female voice selection uses matching browser voices cleanly', () {
      WebSpeechHelper.mockVoiceList = const [
        BrowserVoiceInfo(
          name: 'Microsoft Valluvar - Tamil (India)',
          lang: 'ta-IN',
          gender: BrowserVoiceGender.male,
        ),
        BrowserVoiceInfo(
          name: 'Microsoft Pallavi - Tamil (India)',
          lang: 'ta-IN',
          gender: BrowserVoiceGender.female,
        ),
      ];

      final engine = NavigationInstructionEngine()
        ..setLanguage(NavLanguage.tamil)
        ..setVoiceGenderPreference(VoiceGenderPreference.male)
        ..initializeRoute(buildSampleSteps(), 1100.0);
      addTearDown(engine.dispose);

      expect(engine.isRequestedGenderUnavailable, isFalse);
      engine.updateGpsPosition(
        userPosition: const LatLng(13.0800, 80.2680),
        userProgressMeters: 120.0,
      );
      expect(
        WebSpeechHelper.spokenVoiceNames.last,
        equals('Microsoft Valluvar - Tamil (India)'),
      );

      // Switch to Female voice during navigation and trigger next stage
      engine.setVoiceGenderPreference(VoiceGenderPreference.female);
      engine.updateGpsPosition(
        userPosition: const LatLng(13.0750, 80.2630),
        userProgressMeters: 450.0,
      );
      expect(
        WebSpeechHelper.spokenVoiceNames.last,
        equals('Microsoft Pallavi - Tamil (India)'),
      );

      // Replay uses currently selected Female voice
      final replayed = engine.repeatLastInstruction();
      expect(replayed, isTrue);
      expect(
        WebSpeechHelper.spokenVoiceNames.last,
        equals('Microsoft Pallavi - Tamil (India)'),
      );
    });

    test(
      '21. Unknown gender voices are classified honestly and never mislabeled',
      () {
        expect(
          VoiceGenderClassifier.classify('Google தமிழ்'),
          equals(BrowserVoiceGender.unknown),
        );
        expect(
          VoiceGenderClassifier.classify('Google हिन्दी'),
          equals(BrowserVoiceGender.unknown),
        );
        expect(
          VoiceGenderClassifier.classify('Microsoft Valluvar - Tamil (India)'),
          equals(BrowserVoiceGender.male),
        );
        expect(
          VoiceGenderClassifier.classify('Microsoft Pallavi - Tamil (India)'),
          equals(BrowserVoiceGender.female),
        );
        expect(
          VoiceGenderClassifier.classify('Tamil Male Voice'),
          equals(BrowserVoiceGender.male),
        );
        expect(
          VoiceGenderClassifier.classify('Tamil Female Voice'),
          equals(BrowserVoiceGender.female),
        );
      },
    );

    test('22. Language-specific filtering isolates Tamil, English, and Hindi voices', () {
      WebSpeechHelper.mockVoiceList = const [
        BrowserVoiceInfo(
          name: 'Microsoft Valluvar - Tamil (India)',
          lang: 'ta-IN',
          gender: BrowserVoiceGender.male,
        ),
        BrowserVoiceInfo(
          name: 'Microsoft Ravi - English (India)',
          lang: 'en-IN',
          gender: BrowserVoiceGender.male,
        ),
        BrowserVoiceInfo(
          name: 'Microsoft Heera - English (India)',
          lang: 'en-IN',
          gender: BrowserVoiceGender.female,
        ),
        BrowserVoiceInfo(
          name: 'Microsoft Swara - Hindi (India)',
          lang: 'hi-IN',
          gender: BrowserVoiceGender.female,
        ),
      ];

      final tamilVoices = WebSpeechHelper.getVoicesForLanguage('ta-IN');
      final tamilFemale = WebSpeechHelper.getVoicesForLanguageAndGender(
        'ta-IN',
        VoiceGenderPreference.female,
      );
      final hindiFemale = WebSpeechHelper.getVoicesForLanguageAndGender(
        'hi-IN',
        VoiceGenderPreference.female,
      );

      expect(tamilVoices.length, equals(1));
      expect(tamilVoices.first.name, contains('Valluvar'));
      expect(tamilFemale, isEmpty);
      expect(hindiFemale.length, equals(1));
      expect(hindiFemale.first.name, contains('Swara'));
    });

    test('23. Missing requested gender triggers unavailable status without switching language silently', () {
      WebSpeechHelper.mockVoiceList = const [
        BrowserVoiceInfo(
          name: 'Google தமிழ்',
          lang: 'ta-IN',
          gender: BrowserVoiceGender.unknown,
        ),
        BrowserVoiceInfo(
          name: 'Microsoft Heera - English (India)',
          lang: 'en-IN',
          gender: BrowserVoiceGender.female,
        ),
      ];

      final engine = NavigationInstructionEngine()
        ..setLanguage(NavLanguage.tamil)
        ..setVoiceGenderPreference(VoiceGenderPreference.female)
        ..initializeRoute(buildSampleSteps(), 1100.0);
      addTearDown(engine.dispose);

      expect(engine.isRequestedGenderUnavailable, isTrue);
      expect(engine.isVoiceUnavailable, isTrue);

      // Must NOT fall back silently to English Female (Heera) or speak wrong gender
      engine.updateGpsPosition(
        userPosition: const LatLng(13.0800, 80.2680),
        userProgressMeters: 120.0,
      );
      expect(WebSpeechHelper.spokenTexts, isEmpty);

      // Switching explicitly to Default Voice allows the unknown Tamil voice cleanly
      engine.setVoiceGenderPreference(VoiceGenderPreference.any);
      expect(engine.isRequestedGenderUnavailable, isFalse);
      expect(engine.isVoiceUnavailable, isFalse);
      engine.updateGpsPosition(
        userPosition: const LatLng(13.0750, 80.2630),
        userProgressMeters: 450.0,
      );
      expect(WebSpeechHelper.spokenLangs.last, equals('ta-IN'));
      expect(WebSpeechHelper.spokenVoiceNames.last, equals('Google தமிழ்'));
    });

    test('24 & 25. Switching specific voice affects replay, and missing saved voice clears safely', () {
      WebSpeechHelper.mockVoiceList = const [
        BrowserVoiceInfo(
          name: 'Tamil Voice One',
          lang: 'ta-IN',
          gender: BrowserVoiceGender.unknown,
        ),
        BrowserVoiceInfo(
          name: 'Tamil Voice Two',
          lang: 'ta-IN',
          gender: BrowserVoiceGender.unknown,
        ),
      ];

      final engine = NavigationInstructionEngine()
        ..setLanguage(NavLanguage.tamil)
        ..setPreferredVoiceName('Removed Old Voice')
        ..initializeRoute(buildSampleSteps(), 1100.0);
      addTearDown(engine.dispose);

      // Missing voice cleared safely
      expect(engine.preferredVoiceName, isNull);

      engine.setPreferredVoiceName('Tamil Voice Two');
      engine.updateGpsPosition(
        userPosition: const LatLng(13.0800, 80.2680),
        userProgressMeters: 120.0,
      );
      expect(WebSpeechHelper.spokenVoiceNames.last, equals('Tamil Voice Two'));

      engine.setPreferredVoiceName('Tamil Voice One');
      final replayed = engine.repeatLastInstruction();
      expect(replayed, isTrue);
      expect(WebSpeechHelper.spokenVoiceNames.last, equals('Tamil Voice One'));
    });

    testWidgets(
      '26. NavigationInstructionCard renders Male/Female selector, unavailable advisory & Default Voice action',
      (WidgetTester tester) async {
        VoiceGenderPreference selected = VoiceGenderPreference.female;
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  return NavigationInstructionCard(
                    currentStep: buildSampleSteps()[1],
                    distanceToStepMeters: 450,
                    isVoiceEnabled: true,
                    onToggleVoice: () {},
                    isDarkMode: true,
                    language: NavLanguage.tamil,
                    voiceGender: selected,
                    onSelectVoiceGender: (next) {
                      setState(() => selected = next);
                    },
                    availableVoices: const [
                      BrowserVoiceInfo(
                        name: 'Microsoft Valluvar',
                        lang: 'ta-IN',
                        gender: BrowserVoiceGender.male,
                      ),
                    ],
                    isVoiceUnavailable:
                        selected == VoiceGenderPreference.female,
                    isRequestedGenderUnavailable:
                        selected == VoiceGenderPreference.female,
                    isCompact: true,
                  );
                },
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.text('F'), findsOneWidget);
        expect(
          find.text(
            NavigationLocalizer.getVoiceGenderUnavailableMessage(
              VoiceGenderPreference.female,
              NavLanguage.tamil,
              hasAnyLanguageVoice: true,
            ),
          ),
          findsOneWidget,
        );

        // Tap one-tap fallback button to switch to Default Voice
        await tester.tap(
          find.text(
            NavigationLocalizer.getVoiceGenderLabel(
              VoiceGenderPreference.any,
              NavLanguage.tamil,
            ),
          ),
        );
        await tester.pump();

        expect(selected, equals(VoiceGenderPreference.any));
        expect(find.text('Auto'), findsOneWidget);
      },
    );

    testWidgets('27. Voice gender preference persists via SharedPreferences', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'is_dark_mode': true,
        'saferoute_voice_guidance_language': 'ta-IN',
        'saferoute_voice_guidance_gender': 'female',
      });

      await tester.pumpWidget(const SafeRouteTN());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      tester.takeException();

      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getString('saferoute_voice_guidance_gender'),
        equals('female'),
      );
      expect(
        prefs.getString('saferoute_voice_guidance_language'),
        equals('ta-IN'),
      );
    });

    test('28. Natural Tamil voice ranking prefers Natural ta-IN and uses Tamil navigation preset (0.96 / 0.99 / 1.0)', () {
      WebSpeechHelper.mockVoiceList = const [
        BrowserVoiceInfo(
          name: 'Microsoft Valluvar - Tamil (India)',
          lang: 'ta-IN',
          localService: true,
          gender: BrowserVoiceGender.male,
        ),
        BrowserVoiceInfo(
          name: 'Microsoft Valluvar Online (Natural) - Tamil (India)',
          lang: 'ta-IN',
          localService: false,
          gender: BrowserVoiceGender.male,
        ),
        BrowserVoiceInfo(
          name: 'Microsoft Ravi - English (India)',
          lang: 'en-IN',
          localService: true,
          gender: BrowserVoiceGender.male,
        ),
      ];

      final navEngine = NavigationInstructionEngine();
      addTearDown(navEngine.dispose);
      navEngine.setVoiceEnabled(true);
      navEngine.setLanguage(NavLanguage.tamil);
      navEngine.setVoiceGenderPreference(VoiceGenderPreference.male);
      navEngine.initializeRoute(const [], 0);

      expect(
        navEngine.speakAlert(
          message: 'இடதுபுறம் திரும்பவும்.',
          priority: SpeechPriority.high,
        ),
        isTrue,
      );
      expect(
        WebSpeechHelper.spokenVoiceNames.last,
        equals('Microsoft Valluvar Online (Natural) - Tamil (India)'),
      );
      expect(WebSpeechHelper.spokenRates.last, closeTo(0.96, 0.001));
      expect(WebSpeechHelper.spokenPitches.last, closeTo(0.99, 0.001));
      expect(WebSpeechHelper.spokenVolumes.last, equals(1.0));

      // English navigation retains standard 1.0 / 1.0 / 1.0 settings
      navEngine.setLanguage(NavLanguage.english);
      navEngine.initializeRoute(const [], 0);
      expect(
        navEngine.speakAlert(
          message: 'Turn left ahead.',
          priority: SpeechPriority.high,
        ),
        isTrue,
      );
      expect(WebSpeechHelper.spokenRates.last, equals(1.0));
      expect(WebSpeechHelper.spokenPitches.last, equals(1.0));
      expect(WebSpeechHelper.spokenVolumes.last, equals(1.0));
    });

    test('29. Tamil navigation speech-only smoothing polishes road suffixes, decimals & pauses without altering UI strings', () {
      // Visual / NavigationLocalizer distance output stays unchanged
      const uiAnnouncement =
          '1.56 கிலோமீட்டர் தொலைவில் GST Road-ல் இடதுபுறம் திரும்பவும்.';
      expect(
        NavigationLocalizer.formatSpeechDistance(1563, lang: NavLanguage.tamil),
        equals('1.56 கிலோமீட்டர்'),
      );

      final smoothed = NavigationInstructionEngine.prepareTextForSpeech(
        uiAnnouncement,
        NavLanguage.tamil,
      );
      expect(smoothed, contains('1 புள்ளி 5 6 கிலோமீட்டர்'));
      expect(smoothed, contains('தொலைவில், '));
      expect(smoothed, contains('GST ரோட்டில்'));
      expect(smoothed, isNot(contains('Road-ல்')));

      // English strings pass through untouched
      expect(
        NavigationInstructionEngine.prepareTextForSpeech(
          'In 1.56 kilometers, turn left onto GST Road.',
          NavLanguage.english,
        ),
        equals('In 1.56 kilometers, turn left onto GST Road.'),
      );
    });
  });
}
