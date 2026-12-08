import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:saferoute_tn/ai_voice_companion.dart';
import 'package:saferoute_tn/turn_by_turn_navigation.dart';
import 'package:saferoute_tn/web_speech.dart';
import 'package:saferoute_tn/web_speech_recognition.dart';

void main() {
  group('Phase 4 — AI Voice Companion Visualizer Tests', () {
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
          name: 'Microsoft Heera - English (India)',
          lang: 'en-IN',
          gender: BrowserVoiceGender.female,
        ),
      ];
      WebSpeechRecognitionHelper.mockSupported = true;
    });

    tearDown(() {
      WebSpeechRecognitionHelper.resetMock();
      WebSpeechHelper.resetMock();
    });

    testWidgets(
      '1. AiVoiceVisualizer renders all 5 states (Idle, Listening, Processing, Speaking, Error) in EN & Tamil',
      (tester) async {
        Future<void> pumpState(
          AiVoiceVisualizerState state, {
          bool isTamil = false,
          bool allowAnimationInTests = true,
        }) async {
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData.dark(),
              home: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: 340,
                    child: AiVoiceVisualizer(
                      state: state,
                      isTamil: isTamil,
                      allowAnimationInTests: allowAnimationInTests,
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 220));
        }

        // Idle
        await pumpState(AiVoiceVisualizerState.idle);
        expect(find.text('IDLE'), findsOneWidget);
        expect(find.text('Ready to assist'), findsOneWidget);
        expect(find.byIcon(Icons.auto_awesome_rounded), findsOneWidget);

        // Listening
        await pumpState(AiVoiceVisualizerState.listening);
        expect(find.text('MIC ON'), findsOneWidget);
        expect(find.text('Listening to you...'), findsOneWidget);
        expect(find.byIcon(Icons.mic_rounded), findsOneWidget);

        // Processing
        await pumpState(AiVoiceVisualizerState.processing);
        expect(find.text('THINKING'), findsOneWidget);
        expect(find.text('Analyzing route context...'), findsOneWidget);
        expect(find.byType(Transform), findsWidgets);

        // Speaking
        await pumpState(AiVoiceVisualizerState.speaking);
        expect(find.text('SPEAKING'), findsOneWidget);
        expect(find.text('Speaking route guidance'), findsOneWidget);

        // Error (Tamil)
        await pumpState(AiVoiceVisualizerState.error, isTamil: true);
        expect(find.text('ALERT'), findsOneWidget);
        expect(find.text('குரல்/இணைப்பு பிழை'), findsOneWidget);
        expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '2. AiVoiceVisualizer supports Dark Navy/Cyan and Warm Light Theme contrast',
      (tester) async {
        for (final isDark in [true, false]) {
          await tester.pumpWidget(
            MaterialApp(
              theme: isDark ? ThemeData.dark() : ThemeData.light(),
              home: Scaffold(
                body: AiVoiceVisualizer(
                  state: AiVoiceVisualizerState.idle,
                  isDarkMode: isDark,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final titleWidget = tester.widget<Text>(find.text('Ready to assist'));
          expect(
            titleWidget.style?.color,
            isDark ? Colors.white : const Color(0xff172B3A),
          );

          final badgeWidget = tester.widget<Text>(find.text('IDLE'));
          expect(
            badgeWidget.style?.color,
            isDark ? const Color(0xff00D9FF) : const Color(0xff0F766E),
          );
        }
      },
    );

    testWidgets(
      '3. AiVoiceVisualizer respects MediaQuery.disableAnimations across all animated states',
      (tester) async {
        for (final state in [
          AiVoiceVisualizerState.idle,
          AiVoiceVisualizerState.listening,
          AiVoiceVisualizerState.processing,
          AiVoiceVisualizerState.speaking,
          AiVoiceVisualizerState.error,
        ]) {
          await tester.pumpWidget(
            MaterialApp(
              home: MediaQuery(
                data: const MediaQueryData(disableAnimations: true),
                child: Scaffold(
                  body: AiVoiceVisualizer(
                    state: state,
                    allowAnimationInTests: true,
                  ),
                ),
              ),
            ),
          );

          // Must settle immediately without hanging under reduced motion.
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      '4. Controller disposes cleanly on panel close and clears speaking listener',
      (tester) async {
        final navEngine = NavigationInstructionEngine();
        addTearDown(navEngine.dispose);
        final coordinator = AiVoiceCompanionVoiceCoordinator(
          navEngine: navEngine,
        );
        addTearDown(coordinator.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AiVoiceCompanionPanel(
                backendBaseUrl: 'http://127.0.0.1:5000',
                activeNavLanguage: NavLanguage.english,
                voiceGender: VoiceGenderPreference.female,
                preferredVoiceName: null,
                voiceEnabled: true,
                buildRouteContext: (_) => const {},
                voiceCoordinator: coordinator,
                onClose: () {},
                allowVisualizerAnimationInTests: true,
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));
        expect(coordinator.onSpeakingStateChanged, isNotNull);

        // Unmount / close panel while animated controller is active
        await tester.pumpWidget(const MaterialApp(home: Scaffold()));
        await tester.pumpAndSettle();

        expect(coordinator.onSpeakingStateChanged, isNull);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '5. AiVoiceCompanionPanel drives Idle -> Listening -> Processing -> Speaking -> Idle and Error via existing state',
      (tester) async {
        final navEngine = NavigationInstructionEngine();
        addTearDown(navEngine.dispose);
        navEngine.initializeRoute(const [], 0);
        final coordinator = AiVoiceCompanionVoiceCoordinator(
          navEngine: navEngine,
        );
        addTearDown(coordinator.dispose);

        final completer = Completer<http.Response>();
        final mockClient = MockClient((_) => completer.future);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 320,
                child: AiVoiceCompanionPanel(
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
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Initial state: IDLE
        expect(find.byType(AiVoiceVisualizer), findsOneWidget);
        expect(find.text('IDLE'), findsOneWidget);

        // Push-to-talk pressed -> LISTENING (MIC ON)
        await tester.tap(find.byIcon(Icons.mic_rounded));
        await tester.pump();
        expect(find.text('MIC ON'), findsOneWidget);

        // Simulated final transcript -> PROCESSING (THINKING) while awaiting backend
        WebSpeechRecognitionHelper.mockEmitFinal('How safe is this route?');
        await tester.pump();
        expect(find.text('THINKING'), findsOneWidget);

        // Backend resolves & TTS begins -> SPEAKING via single onSpeakingStateChanged callback
        completer.complete(
          http.Response(
            jsonEncode({
              'success': true,
              'language': 'en-IN',
              'spokenText': 'Safety score is 84 percent.',
              'displayText': 'Safety score is 84%.',
              'intent': 'safety_score',
              'dataAvailable': true,
            }),
            200,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('SPEAKING'), findsOneWidget);

        // Utterance completes -> back to IDLE
        WebSpeechHelper.mockCompleteSpeech();
        await tester.pumpAndSettle();
        expect(find.text('IDLE'), findsOneWidget);

        // Error during recognition -> ALERT
        await tester.tap(find.byIcon(Icons.mic_rounded));
        await tester.pump();
        WebSpeechRecognitionHelper.mockEmitError('not-allowed');
        await tester.pumpAndSettle();
        expect(find.text('ALERT'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
