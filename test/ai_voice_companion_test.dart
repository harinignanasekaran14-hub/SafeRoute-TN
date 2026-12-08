import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:saferoute_tn/ai_voice_companion.dart';
import 'package:saferoute_tn/turn_by_turn_navigation.dart';
import 'package:saferoute_tn/web_speech.dart';
import 'package:saferoute_tn/web_speech_recognition.dart';

void main() {
  group('SafeRoute AI Voice Companion Tests', () {
    setUp(() {
      WebSpeechHelper.resetMock();
      WebSpeechRecognitionHelper.resetMock();
      WebSpeechHelper.mockSupported = true;
      WebSpeechHelper.mockAvailableVoices = {'ta-IN': true, 'en-IN': true};
      WebSpeechHelper.mockVoiceList = const [
        BrowserVoiceInfo(
          name: 'Microsoft Valluvar - Tamil (India)',
          lang: 'ta-IN',
          gender: BrowserVoiceGender.male,
        ),
        BrowserVoiceInfo(
          name: 'Google தமிழ்',
          lang: 'ta-IN',
          gender: BrowserVoiceGender.female,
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
      ];
    });

    tearDown(() {
      WebSpeechRecognitionHelper.resetMock();
      WebSpeechHelper.resetMock();
    });

    test('1. Compact route context builder populates available telemetry and omits missing values', () {
      final activeCtx = AiVoiceCompanionService.buildCompactRouteContext(
        hasActiveRoute: true,
        navigationActive: true,
        origin: 'Chennai Central',
        destination: 'Tambaram',
        distanceKm: 27.4,
        remainingKm: 4.2,
        durationMinutes: 48,
        etaMinutes: 12,
        nextTurnText: 'Turn left onto GST Road',
        nextTurnDistanceMeters: 250,
        safetyScore: 82,
        trafficSafety: 75,
        weatherSummary: 'Clear, 31°C',
        nearestHospital: const {'name': 'Chromepet GH', 'distanceMeters': 600},
      );

      expect(activeCtx['origin'], 'Chennai Central');
      expect(activeCtx['destination'], 'Tambaram');
      expect(activeCtx['remainingKm'], 4.2);
      expect(activeCtx['etaMinutes'], 12);
      expect(activeCtx['nextTurnText'], 'Turn left onto GST Road');
      expect(activeCtx['safetyScore'], 82);
      expect(activeCtx['weatherSummary'], 'Clear, 31°C');
      expect(activeCtx['nearestHospital']['name'], 'Chromepet GH');
      expect(activeCtx.containsKey('activeHazardAhead'), isFalse);

      // No active route: must NOT fabricate distance, ETA, safetyScore, or turn info.
      final noRouteCtx = AiVoiceCompanionService.buildCompactRouteContext(
        hasActiveRoute: false,
        navigationActive: false,
        origin: 'Should Be Ignored',
        destination: 'Ignored Dest',
        distanceKm: 20,
        remainingKm: 10,
        etaMinutes: 15,
        safetyScore: 90,
      );

      expect(noRouteCtx['navigationActive'], isFalse);
      expect(noRouteCtx.containsKey('origin'), isFalse);
      expect(noRouteCtx.containsKey('destination'), isFalse);
      expect(noRouteCtx.containsKey('distanceKm'), isFalse);
      expect(noRouteCtx.containsKey('remainingKm'), isFalse);
      expect(noRouteCtx.containsKey('etaMinutes'), isFalse);
      expect(noRouteCtx.containsKey('safetyScore'), isFalse);
    });

    test('2. API service sends Tamil/English payload and handles backend responses & errors', () async {
      late Map<String, dynamic> capturedPayload;
      final mockClient = MockClient((request) async {
        expect(
          request.url.toString(),
          'http://127.0.0.1:5000/ai-voice-assistant',
        );
        capturedPayload = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'success': true,
            'language': 'ta-IN',
            'spokenText':
                'உங்கள் இலக்கை அடைய சுமார் 4.2 கிலோமீட்டர் மீதம் உள்ளது.',
            'displayText': 'மீதமுள்ள தூரம்: 4.2 கி.மீ.',
            'intent': 'remaining_distance',
            'dataAvailable': true,
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final reply = await AiVoiceCompanionService.askAssistant(
        baseUrl: 'http://127.0.0.1:5000',
        query: 'இன்னும் எவ்வளவு தூரம்?',
        language: 'ta-IN',
        routeContext: const {'remainingKm': 4.2},
        client: mockClient,
      );

      expect(capturedPayload['language'], 'ta-IN');
      expect(capturedPayload['routeContext']['remainingKm'], 4.2);
      expect(reply.success, isTrue);
      expect(reply.intent, 'remaining_distance');
      expect(reply.dataAvailable, isTrue);

      // Unsupported language guard
      final badLang = await AiVoiceCompanionService.askAssistant(
        baseUrl: 'http://127.0.0.1:5000',
        query: 'How safe is this route?',
        language: 'hi-IN',
        routeContext: const {},
      );
      expect(badLang.success, isFalse);
      expect(badLang.intent, 'unsupported_language');

      // Empty query guard
      final emptyQuery = await AiVoiceCompanionService.askAssistant(
        baseUrl: 'http://127.0.0.1:5000',
        query: '   ',
        language: 'en-IN',
        routeContext: const {},
      );
      expect(emptyQuery.success, isFalse);
      expect(emptyQuery.intent, 'empty_query');

      // Backend unavailable / exception guard
      final offlineClient = MockClient(
        (_) async => throw Exception('Connection refused'),
      );
      final offlineReply = await AiVoiceCompanionService.askAssistant(
        baseUrl: 'http://127.0.0.1:5000',
        query: 'Any hazards ahead?',
        language: 'en-IN',
        routeContext: const {},
        client: offlineClient,
      );
      expect(offlineReply.success, isFalse);
      expect(offlineReply.intent, 'backend_unavailable');

      // Timeout guard
      final timeoutClient = MockClient((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 80));
        return http.Response('{}', 200);
      });
      final timeoutReply = await AiVoiceCompanionService.askAssistant(
        baseUrl: 'http://127.0.0.1:5000',
        query: 'Any hazards ahead?',
        language: 'en-IN',
        routeContext: const {},
        client: timeoutClient,
        timeout: const Duration(milliseconds: 10),
      );
      expect(timeoutReply.success, isFalse);
      expect(timeoutReply.intent, 'timeout');
    });

    test('3. Speech recognition stub behavior, error codes, and duplicate start prevention', () {
      // Unsupported by default on non-web stub
      expect(WebSpeechRecognitionHelper.isSupported, isFalse);
      SpeechRecognitionError? unsupportedErr;
      final rejected = WebSpeechRecognitionHelper.start(
        lang: 'en-IN',
        onError: (e) => unsupportedErr = e,
      );
      expect(rejected, isFalse);
      expect(unsupportedErr?.code, SpeechRecognitionErrorCode.unsupported);

      // Enable mock support and verify single session + duplicate prevention
      WebSpeechRecognitionHelper.mockSupported = true;
      var startedCalls = 0;
      String? interim;
      String? finalTranscript;
      SpeechRecognitionError? duplicateErr;

      final ok = WebSpeechRecognitionHelper.start(
        lang: 'ta-IN',
        onStart: () => startedCalls++,
        onInterimResult: (t) => interim = t,
        onFinalResult: (t) => finalTranscript = t,
      );
      expect(ok, isTrue);
      expect(startedCalls, 1);
      expect(WebSpeechRecognitionHelper.isListening, isTrue);
      expect(WebSpeechRecognitionHelper.lastLang, 'ta-IN');

      // Duplicate start must fail without incrementing startCount
      final dup = WebSpeechRecognitionHelper.start(
        lang: 'ta-IN',
        onError: (e) => duplicateErr = e,
      );
      expect(dup, isFalse);
      expect(WebSpeechRecognitionHelper.startCount, 1);
      expect(duplicateErr?.code, SpeechRecognitionErrorCode.alreadyActive);

      WebSpeechRecognitionHelper.mockEmitInterim('அடுத்த');
      expect(interim, 'அடுத்த');
      WebSpeechRecognitionHelper.mockEmitFinal('அடுத்த திருப்பம் என்ன?');
      expect(finalTranscript, 'அடுத்த திருப்பம் என்ன?');
      expect(WebSpeechRecognitionHelper.isListening, isFalse);

      // Permission denied & network errors
      SpeechRecognitionError? capturedErr;
      expect(
        WebSpeechRecognitionHelper.start(
          lang: 'en-IN',
          onError: (e) => capturedErr = e,
        ),
        isTrue,
      );
      WebSpeechRecognitionHelper.mockEmitError('not-allowed');
      expect(capturedErr?.code, SpeechRecognitionErrorCode.notAllowed);
      expect(WebSpeechRecognitionHelper.isListening, isFalse);
    });

    test('4. Navigation priority beats companion TTS and Replay Answer does not overwrite nav replay', () {
      final navEngine = NavigationInstructionEngine();
      addTearDown(navEngine.dispose);

      navEngine.setVoiceEnabled(true);
      navEngine.setLanguage(NavLanguage.english);
      navEngine.setVoiceGenderPreference(VoiceGenderPreference.female);
      navEngine.initializeRoute(const [
        RouteStep(
          instruction: 'Turn right onto Anna Salai',
          shortInstruction: 'Turn right',
          maneuverType: 'turn',
          maneuverModifier: 'right',
          roadName: 'Anna Salai',
          distanceMeters: 400,
          durationSeconds: 30,
          location: LatLng(13.08, 80.27),
          icon: Icons.turn_right_rounded,
        ),
      ], 400);

      final coordinator = AiVoiceCompanionVoiceCoordinator(
        navEngine: navEngine,
      );
      navEngine.onSpeechDispatched =
          coordinator.handleNavigationSpeechDispatched;

      // Record a turn instruction into NavigationInstructionEngine replay buffer
      final navSpoke = navEngine.speakAlert(
        message: 'In 150 metres, turn right onto Anna Salai',
        priority: SpeechPriority.high,
        recordAsRepeatable: true,
        repeatableBuilder: (_) => 'In 150 metres, turn right onto Anna Salai',
      );
      expect(navSpoke, isTrue);

      // While high/critical nav speech is active/holding, companion speech must NOT interrupt it
      expect(navEngine.isHighOrCriticalSpeechActive, isTrue);
      final blockedDuringCritical = coordinator.speakAnswer(
        'Your route safety score is 82.',
        languageBcp47: 'en-IN',
        genderPreference: VoiceGenderPreference.female,
      );
      expect(blockedDuringCritical, isFalse);
      // Answer was still saved cleanly to companion's own replay buffer
      expect(coordinator.hasRepeatableAnswer, isTrue);

      // Verify navEngine replay buffer was NOT overwritten by companion answer
      WebSpeechHelper.spokenTexts.clear();
      WebSpeechHelper.spokenLangs.clear();
      WebSpeechHelper.spokenVoiceNames.clear();
      expect(navEngine.repeatLastInstruction(), isTrue);
      expect(
        WebSpeechHelper.spokenTexts.last,
        'In 150 metres, turn right onto Anna Salai',
      );

      // Start fresh session outside active critical hold to test speaking & interruption
      final navEngine2 = NavigationInstructionEngine();
      addTearDown(navEngine2.dispose);
      final coordinator2 = AiVoiceCompanionVoiceCoordinator(
        navEngine: navEngine2,
      );
      navEngine2.onSpeechDispatched =
          coordinator2.handleNavigationSpeechDispatched;
      navEngine2.initializeRoute(const [], 0);

      WebSpeechHelper.spokenTexts.clear();
      WebSpeechHelper.spokenLangs.clear();
      WebSpeechHelper.spokenVoiceNames.clear();
      final companionSpoke = coordinator2.speakAnswer(
        'உங்கள் வழியில் ஆபத்து எதுவும் இல்லை.',
        languageBcp47: 'ta-IN',
        genderPreference: VoiceGenderPreference.male,
      );
      expect(companionSpoke, isTrue);
      expect(coordinator2.isSpeakingCompanion, isTrue);
      expect(WebSpeechHelper.spokenLangs.last, 'ta-IN');
      expect(
        WebSpeechHelper.spokenVoiceNames.last,
        'Microsoft Valluvar - Tamil (India)',
      );

      // Replay Answer uses its own buffer & active gender without touching nav replay
      WebSpeechHelper.spokenTexts.clear();
      expect(
        coordinator2.replayLastAnswer(
          genderPreference: VoiceGenderPreference.male,
        ),
        isTrue,
      );
      expect(
        WebSpeechHelper.spokenTexts.last,
        'உங்கள் வழியில் ஆபத்து எதுவும் இல்லை.',
      );

      // Critical nav warning fires while companion is speaking -> stops companion cleanly
      WebSpeechHelper.mockIsSpeaking = true;
      navEngine2.speakAlert(
        message: 'Caution: Accident blackspot ahead!',
        priority: SpeechPriority.critical,
      );
      expect(coordinator2.isSpeakingCompanion, isFalse);

      // Before opening mic, prepareForMicrophone halts any remaining TTS
      WebSpeechHelper.mockIsSpeaking = true;
      coordinator2.prepareForMicrophone();
      expect(WebSpeechHelper.mockIsSpeaking, isFalse);
      expect(coordinator2.isSpeakingCompanion, isFalse);
    });

    testWidgets(
      '5. Companion UI shows trigger, language chips, unsupported-browser fallback, and answer controls',
      (tester) async {
        final navEngine = NavigationInstructionEngine();
        addTearDown(navEngine.dispose);
        final coordinator = AiVoiceCompanionVoiceCoordinator(
          navEngine: navEngine,
        );
        navEngine.onSpeechDispatched =
            coordinator.handleNavigationSpeechDispatched;

        final mockClient = MockClient((request) async {
          return http.Response(
            jsonEncode({
              'success': true,
              'language': 'en-IN',
              'spokenText':
                  'You have about four point two kilometres remaining.',
              'displayText': 'Remaining distance: 4.2 km.',
              'intent': 'remaining_distance',
              'dataAvailable': true,
            }),
            200,
          );
        });

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    AskSafeRouteAiButton(onPressed: () {}),
                    AiVoiceCompanionPanel(
                      backendBaseUrl: 'http://127.0.0.1:5000',
                      activeNavLanguage: NavLanguage.english,
                      voiceGender: VoiceGenderPreference.female,
                      preferredVoiceName: null,
                      voiceEnabled: true,
                      buildRouteContext: (_) => const {'remainingKm': 4.2},
                      voiceCoordinator: coordinator,
                      onClose: () {},
                      httpClient: mockClient,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        expect(find.text('Ask SafeRoute AI'), findsOneWidget);
        expect(find.text('Female Voice'), findsOneWidget);
        expect(find.text('EN'), findsOneWidget);
        expect(find.text('தமிழ்'), findsOneWidget);
        expect(find.text('How safe is this route?'), findsOneWidget);
        // Unsupported browser warning shown cleanly when stub has isSupported == false
        expect(find.textContaining('Type your question below'), findsOneWidget);

        // Submit via text fallback
        await tester.enterText(find.byType(TextField), 'How far left?');
        await tester.tap(find.byIcon(Icons.send_rounded));
        await tester.pumpAndSettle();

        expect(find.text('Remaining distance: 4.2 km.'), findsOneWidget);
        expect(find.text('Replay Answer'), findsOneWidget);
        expect(find.text('Stop Speaking'), findsOneWidget);
      },
    );

    test('6. Natural voice ranking prefers exact ta-IN & Natural/Google hints while preserving gender and no-English fallback', () {
      WebSpeechHelper.mockVoiceList = const [
        BrowserVoiceInfo(
          name: 'English India Ravi',
          lang: 'en-IN',
          gender: BrowserVoiceGender.male,
        ),
        BrowserVoiceInfo(
          name: 'Generic Tamil Local',
          lang: 'ta',
          localService: true,
          gender: BrowserVoiceGender.unknown,
        ),
        BrowserVoiceInfo(
          name: 'Microsoft Valluvar - Tamil (India)',
          lang: 'ta-IN',
          localService: true,
          gender: BrowserVoiceGender.male,
        ),
        BrowserVoiceInfo(
          name: 'Google தமிழ்',
          lang: 'ta-IN',
          localService: false,
          gender: BrowserVoiceGender.unknown,
        ),
        BrowserVoiceInfo(
          name: 'Microsoft Pallavi Online (Natural) - Tamil (India)',
          lang: 'ta-IN',
          localService: false,
          gender: BrowserVoiceGender.female,
        ),
        BrowserVoiceInfo(
          name: 'Microsoft Valluvar Online (Natural) - Tamil (India)',
          lang: 'ta-IN',
          localService: false,
          gender: BrowserVoiceGender.male,
        ),
      ];

      // Automatic selection ranks Natural Online exact ta-IN ahead of Google and local SAPI
      final autoVoice = WebSpeechHelper.selectVoiceForLanguage('ta-IN');
      expect(
        autoVoice?.name,
        'Microsoft Pallavi Online (Natural) - Tamil (India)',
      );

      // Explicit Male preference ranks Valluvar Online (Natural) ahead of local Valluvar
      final maleVoice = WebSpeechHelper.selectVoiceForLanguage(
        'ta-IN',
        genderPreference: VoiceGenderPreference.male,
      );
      expect(
        maleVoice?.name,
        'Microsoft Valluvar Online (Natural) - Tamil (India)',
      );

      // With no Natural voice present, Google தமிழ் wins over plain local ta-IN and generic ta
      WebSpeechHelper.mockVoiceList = const [
        BrowserVoiceInfo(
          name: 'Generic Tamil',
          lang: 'ta',
          localService: true,
          gender: BrowserVoiceGender.unknown,
        ),
        BrowserVoiceInfo(
          name: 'Google தமிழ்',
          lang: 'ta-IN',
          localService: false,
          gender: BrowserVoiceGender.unknown,
        ),
        BrowserVoiceInfo(
          name: 'Microsoft Kalpana - Tamil (India)',
          lang: 'ta-IN',
          localService: true,
          gender: BrowserVoiceGender.female,
        ),
      ];
      final googleOrLocal = WebSpeechHelper.selectVoiceForLanguage('ta-IN');
      expect(googleOrLocal?.name, 'Google தமிழ்');

      // Exact ta-IN locale beats generic 'ta' for equal hints
      final rankedLocale = VoiceGenderClassifier.rankVoicesForLanguage(const [
        BrowserVoiceInfo(
          name: 'Generic Tamil',
          lang: 'ta',
          gender: BrowserVoiceGender.unknown,
        ),
        BrowserVoiceInfo(
          name: 'Standard Tamil India',
          lang: 'ta-IN',
          gender: BrowserVoiceGender.unknown,
        ),
      ], targetBcp47: 'ta-IN');
      expect(rankedLocale.first.lang, 'ta-IN');

      // Never fall back to English when no Tamil voice exists
      WebSpeechHelper.mockVoiceList = const [
        BrowserVoiceInfo(
          name: 'Microsoft Heera - English (India)',
          lang: 'en-IN',
          gender: BrowserVoiceGender.female,
        ),
      ];
      expect(WebSpeechHelper.selectVoiceForLanguage('ta-IN'), isNull);
      expect(WebSpeechHelper.speak('வணக்கம்', lang: 'ta-IN'), isFalse);
    });

    test('7. Tamil companion applies tuned rate/pitch/volume without altering English, and onEnd/onError reset state', () {
      final navEngine = NavigationInstructionEngine();
      addTearDown(navEngine.dispose);

      var speakingEvents = 0;
      final coordinator = AiVoiceCompanionVoiceCoordinator(
        navEngine: navEngine,
        onSpeakingStateChanged: () => speakingEvents++,
      );
      navEngine.onSpeechDispatched =
          coordinator.handleNavigationSpeechDispatched;

      // Tamil reply gets Tamil companion rate/pitch/volume
      expect(
        coordinator.speakAnswer(
          'இன்னும் நான்கு கிலோமீட்டர் செல்ல வேண்டும்.',
          languageBcp47: 'ta-IN',
        ),
        isTrue,
      );
      expect(coordinator.isSpeakingCompanion, isTrue);
      expect(
        WebSpeechHelper.spokenRates.last,
        closeTo(SpeechSynthesisOptions.tamilCompanion.rate, 0.001),
      );
      expect(
        WebSpeechHelper.spokenPitches.last,
        closeTo(SpeechSynthesisOptions.tamilCompanion.pitch, 0.001),
      );
      expect(WebSpeechHelper.spokenVolumes.last, 1.0);

      // Natural speech end resets speaking state
      WebSpeechHelper.mockCompleteSpeech();
      expect(coordinator.isSpeakingCompanion, isFalse);
      expect(speakingEvents, greaterThanOrEqualTo(2));

      // English reply keeps standard 1.0 rate/pitch/volume unchanged
      expect(
        coordinator.speakAnswer(
          'You have four kilometres remaining.',
          languageBcp47: 'en-IN',
        ),
        isTrue,
      );
      expect(WebSpeechHelper.spokenRates.last, 1.0);
      expect(WebSpeechHelper.spokenPitches.last, 1.0);
      expect(WebSpeechHelper.spokenVolumes.last, 1.0);

      // Utterance error resets speaking state cleanly too
      WebSpeechHelper.mockSpeechError();
      expect(coordinator.isSpeakingCompanion, isFalse);
    });

    testWidgets(
      '8. Companion panel shows distinct Tamil voice unavailable & gender unavailable advisories and updates on voice load',
      (tester) async {
        // Case A: Only English voices installed -> clear "no Tamil voice" advisory
        WebSpeechHelper.mockVoiceList = const [
          BrowserVoiceInfo(
            name: 'Microsoft Heera - English (India)',
            lang: 'en-IN',
            gender: BrowserVoiceGender.female,
          ),
        ];

        final navEngine = NavigationInstructionEngine();
        addTearDown(navEngine.dispose);
        final coordinator = AiVoiceCompanionVoiceCoordinator(
          navEngine: navEngine,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: AiVoiceCompanionPanel(
                  backendBaseUrl: 'http://127.0.0.1:5000',
                  activeNavLanguage: NavLanguage.tamil,
                  voiceGender: VoiceGenderPreference.female,
                  preferredVoiceName: null,
                  voiceEnabled: true,
                  buildRouteContext: (_) => const {},
                  voiceCoordinator: coordinator,
                  onClose: () {},
                ),
              ),
            ),
          ),
        );

        expect(
          find.textContaining('தமிழ் குரல் நிறுவப்படவில்லை'),
          findsOneWidget,
        );

        // Case B: Browser loads Male Tamil voice only while user requested Female -> distinct gender advisory
        WebSpeechHelper.mockVoiceList = const [
          BrowserVoiceInfo(
            name: 'Microsoft Valluvar Online (Natural) - Tamil (India)',
            lang: 'ta-IN',
            gender: BrowserVoiceGender.male,
          ),
        ];
        WebSpeechHelper.triggerVoicesChanged();
        await tester.pump();

        expect(
          find.textContaining('பெண் தமிழ் குரல் இந்த உலாவியில் இல்லை'),
          findsOneWidget,
        );

        // Case C: Browser loads Female Tamil voice -> advisory clears cleanly
        WebSpeechHelper.mockVoiceList = const [
          BrowserVoiceInfo(
            name: 'Microsoft Valluvar Online (Natural) - Tamil (India)',
            lang: 'ta-IN',
            gender: BrowserVoiceGender.male,
          ),
          BrowserVoiceInfo(
            name: 'Microsoft Pallavi Online (Natural) - Tamil (India)',
            lang: 'ta-IN',
            gender: BrowserVoiceGender.female,
          ),
        ];
        WebSpeechHelper.triggerVoicesChanged();
        await tester.pump();

        expect(
          find.textContaining('தமிழ் குரல் நிறுவப்படவில்லை'),
          findsNothing,
        );
        expect(
          find.textContaining('பெண் தமிழ் குரல் இந்த உலாவியில் இல்லை'),
          findsNothing,
        );
      },
    );

    testWidgets(
      '9. Multi-sentence Tamil AI answers chain with 130ms pause and cancel cleanly on stop, mic, replacement, and critical nav alerts',
      (tester) async {
        expect(
          SpeechSynthesisOptions.tamilCompanion.rate,
          closeTo(0.92, 0.001),
        );
        expect(
          SpeechSynthesisOptions.tamilCompanion.pitch,
          closeTo(0.98, 0.001),
        );
        expect(SpeechSynthesisOptions.tamilCompanion.volume, 1.0);

        // Sentence splitter keeps decimals intact and splits real sentence endings cleanly.
        expect(
          AiVoiceCompanionVoiceCoordinator.splitTamilSentencesForSpeech(
            'இன்னும் 4.2 கிலோமீட்டர் செல்ல வேண்டும். கவனமாகச் செல்லுங்கள்!',
          ),
          equals([
            'இன்னும் 4.2 கிலோமீட்டர் செல்ல வேண்டும்.',
            'கவனமாகச் செல்லுங்கள்!',
          ]),
        );

        final navEngine = NavigationInstructionEngine();
        addTearDown(navEngine.dispose);
        navEngine.setVoiceEnabled(true);
        navEngine.setLanguage(NavLanguage.tamil);
        navEngine.initializeRoute(const [], 0);

        final coordinator = AiVoiceCompanionVoiceCoordinator(
          navEngine: navEngine,
        );
        addTearDown(coordinator.dispose);
        navEngine.onSpeechDispatched =
            coordinator.handleNavigationSpeechDispatched;

        // 1. Multi-sentence Tamil reply plays sequentially across a 130ms gap.
        WebSpeechHelper.spokenTexts.clear();
        WebSpeechHelper.spokenRates.clear();
        WebSpeechHelper.spokenPitches.clear();
        expect(
          coordinator.speakAnswer(
            'இன்னும் நான்கு கிலோமீட்டர் செல்ல வேண்டும். கொஞ்சம் கவனமாகச் செல்லுங்கள்.',
            languageBcp47: 'ta-IN',
          ),
          isTrue,
        );
        expect(WebSpeechHelper.spokenTexts, [
          'இன்னும் நான்கு கிலோமீட்டர் செல்ல வேண்டும்.',
        ]);
        expect(WebSpeechHelper.spokenRates.last, closeTo(0.92, 0.001));
        expect(WebSpeechHelper.spokenPitches.last, closeTo(0.98, 0.001));
        expect(coordinator.isSpeakingCompanion, isTrue);

        // End sentence 1: sentence 2 must wait ~130ms (not fire before pause finishes).
        WebSpeechHelper.mockCompleteSpeech();
        await tester.pump(const Duration(milliseconds: 60));
        expect(WebSpeechHelper.spokenTexts.length, 1);

        await tester.pump(const Duration(milliseconds: 80));
        expect(WebSpeechHelper.spokenTexts, [
          'இன்னும் நான்கு கிலோமீட்டர் செல்ல வேண்டும்.',
          'கொஞ்சம் கவனமாகச் செல்லுங்கள்.',
        ]);
        expect(coordinator.isSpeakingCompanion, isTrue);

        WebSpeechHelper.mockCompleteSpeech();
        expect(coordinator.isSpeakingCompanion, isFalse);

        // 2. Single-sentence Tamil answer remains one utterance without extra timer.
        WebSpeechHelper.spokenTexts.clear();
        expect(
          coordinator.speakAnswer(
            'வழியில ஆபத்து எதுவும் இல்லை.',
            languageBcp47: 'ta-IN',
          ),
          isTrue,
        );
        expect(WebSpeechHelper.spokenTexts.length, 1);
        WebSpeechHelper.mockCompleteSpeech();
        expect(coordinator.isSpeakingCompanion, isFalse);

        // 3. Multi-sentence English answer remains unchunked at 1.0 / 1.0 / 1.0.
        WebSpeechHelper.spokenTexts.clear();
        WebSpeechHelper.spokenRates.clear();
        WebSpeechHelper.spokenPitches.clear();
        expect(
          coordinator.speakAnswer(
            'Four kilometres left. Drive safely.',
            languageBcp47: 'en-IN',
          ),
          isTrue,
        );
        expect(WebSpeechHelper.spokenTexts, [
          'Four kilometres left. Drive safely.',
        ]);
        expect(WebSpeechHelper.spokenRates.last, 1.0);
        expect(WebSpeechHelper.spokenPitches.last, 1.0);
        WebSpeechHelper.mockCompleteSpeech();

        // 4. Stop mid-pause cancels pending sentence 2.
        WebSpeechHelper.spokenTexts.clear();
        coordinator.speakAnswer(
          'முதல் வாக்கியம். இரண்டாவது வாக்கியம்.',
          languageBcp47: 'ta-IN',
        );
        WebSpeechHelper.mockCompleteSpeech();
        coordinator.stopSpeaking();
        await tester.pump(const Duration(milliseconds: 200));
        expect(WebSpeechHelper.spokenTexts, ['முதல் வாக்கியம்.']);
        expect(coordinator.isSpeakingCompanion, isFalse);

        // 5. Microphone activation mid-pause cancels pending sentence 2.
        WebSpeechHelper.spokenTexts.clear();
        coordinator.speakAnswer(
          'முதல் வாக்கியம். இரண்டாவது வாக்கியம்.',
          languageBcp47: 'ta-IN',
        );
        WebSpeechHelper.mockCompleteSpeech();
        coordinator.prepareForMicrophone();
        await tester.pump(const Duration(milliseconds: 200));
        expect(WebSpeechHelper.spokenTexts, ['முதல் வாக்கியம்.']);
        expect(coordinator.isSpeakingCompanion, isFalse);

        // 6. Critical navigation speech interrupts companion and cancels pending sentences.
        WebSpeechHelper.spokenTexts.clear();
        coordinator.speakAnswer(
          'முதல் வாக்கியம். இரண்டாவது வாக்கியம்.',
          languageBcp47: 'ta-IN',
        );
        navEngine.speakAlert(
          message: 'முன்னால் விபத்து பகுதி.',
          priority: SpeechPriority.critical,
        );
        expect(coordinator.isSpeakingCompanion, isFalse);
        // Even if a stale browser onEnd fired later, cancelled sentence 2 must never run.
        WebSpeechHelper.mockCompleteSpeech();
        await tester.pump(const Duration(milliseconds: 200));
        expect(
          WebSpeechHelper.spokenTexts.contains('இரண்டாவது வாக்கியம்.'),
          isFalse,
        );

        // 7. New companion answer replaces previous pending answer cleanly.
        WebSpeechHelper.spokenTexts.clear();
        final navEngineFree = NavigationInstructionEngine();
        addTearDown(navEngineFree.dispose);
        final coordinator2 = AiVoiceCompanionVoiceCoordinator(
          navEngine: navEngineFree,
        );
        addTearDown(coordinator2.dispose);
        coordinator2.speakAnswer(
          'பழைய முதல். பழைய இரண்டாவது.',
          languageBcp47: 'ta-IN',
        );
        WebSpeechHelper.mockCompleteSpeech();
        coordinator2.speakAnswer('புதிய பதில்.', languageBcp47: 'ta-IN');
        await tester.pump(const Duration(milliseconds: 200));
        expect(
          WebSpeechHelper.spokenTexts.contains('பழைய இரண்டாவது.'),
          isFalse,
        );
        expect(WebSpeechHelper.spokenTexts.last, 'புதிய பதில்.');
      },
    );
  });
}
