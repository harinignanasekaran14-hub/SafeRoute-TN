import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'turn_by_turn_navigation.dart';
import 'web_speech.dart';
import 'web_speech_recognition.dart';

/// Response model returned by the Flask `POST /ai-voice-assistant` endpoint
/// or client-side validation guards.
class AiVoiceCompanionReply {
  final bool success;
  final String language;
  final String spokenText;
  final String displayText;
  final String intent;
  final bool dataAvailable;
  final String? error;

  const AiVoiceCompanionReply({
    required this.success,
    required this.language,
    required this.spokenText,
    required this.displayText,
    required this.intent,
    required this.dataAvailable,
    this.error,
  });

  factory AiVoiceCompanionReply.fromJson(
    Map<String, dynamic> json, {
    required String fallbackLanguage,
  }) {
    final lang = (json['language'] as String?)?.trim();
    final resolvedLang = (lang == 'ta-IN' || lang == 'en-IN')
        ? lang!
        : fallbackLanguage;
    return AiVoiceCompanionReply(
      success: json['success'] == true,
      language: resolvedLang,
      spokenText: (json['spokenText'] as String? ?? '').trim(),
      displayText: (json['displayText'] as String? ?? '').trim(),
      intent: (json['intent'] as String? ?? 'unknown').trim(),
      dataAvailable: json['dataAvailable'] == true,
      error: (json['error'] as String?)?.trim(),
    );
  }
}

/// HTTP client & compact context builder for SafeRoute AI Voice Companion requests.
class AiVoiceCompanionService {
  /// Builds a sanitized, non-fabricated routeContext map from explicit live state.
  static Map<String, dynamic> buildCompactRouteContext({
    required bool hasActiveRoute,
    required bool navigationActive,
    String? origin,
    String? destination,
    double? distanceKm,
    double? remainingKm,
    double? durationMinutes,
    int? etaMinutes,
    String? nextTurnText,
    double? nextTurnDistanceMeters,
    double? safetyScore,
    double? accidentSafety,
    double? roadSafety,
    double? lightingSafety,
    double? accessibilitySafety,
    double? trafficSafety,
    Map<String, dynamic>? activeHazardAhead,
    double? activeHazardDistanceMeters,
    bool? blackspotNearby,
    Map<String, dynamic>? blackspotDetails,
    String? weatherSummary,
    String? weatherCondition,
    double? weatherTempC,
    double? weatherRainfallMm,
    double? weatherWindKmh,
    int? alternativeRoutesCount,
    String? recommendedRouteReason,
    Map<String, dynamic>? nearestHospital,
    Map<String, dynamic>? nearestPolice,
    Map<String, dynamic>? nearestFuel,
  }) {
    final ctx = <String, dynamic>{'navigationActive': navigationActive};
    if (hasActiveRoute) {
      if (origin != null && origin.trim().isNotEmpty) {
        ctx['origin'] = origin.trim();
      }
      if (destination != null && destination.trim().isNotEmpty) {
        ctx['destination'] = destination.trim();
      }
      if (distanceKm != null && distanceKm > 0) {
        ctx['distanceKm'] = distanceKm;
      }
      if (navigationActive && remainingKm != null && remainingKm >= 0) {
        ctx['remainingKm'] = remainingKm;
      }
      if (durationMinutes != null && durationMinutes > 0) {
        ctx['durationMinutes'] = durationMinutes;
      }
      if (navigationActive && etaMinutes != null && etaMinutes >= 0) {
        ctx['etaMinutes'] = etaMinutes;
      }
      if (navigationActive &&
          nextTurnText != null &&
          nextTurnText.trim().isNotEmpty) {
        ctx['nextTurnText'] = nextTurnText.trim();
        if (nextTurnDistanceMeters != null && nextTurnDistanceMeters >= 0) {
          ctx['nextTurnDistanceMeters'] = nextTurnDistanceMeters;
        }
      }
      if (safetyScore != null) ctx['safetyScore'] = safetyScore;
      if (accidentSafety != null) ctx['accidentSafety'] = accidentSafety;
      if (roadSafety != null) ctx['roadSafety'] = roadSafety;
      if (lightingSafety != null) ctx['lightingSafety'] = lightingSafety;
      if (accessibilitySafety != null) {
        ctx['accessibilitySafety'] = accessibilitySafety;
      }
      if (trafficSafety != null) ctx['trafficSafety'] = trafficSafety;
      if (alternativeRoutesCount != null && alternativeRoutesCount > 0) {
        ctx['alternativeRoutesCount'] = alternativeRoutesCount;
      }
      if (recommendedRouteReason != null &&
          recommendedRouteReason.trim().isNotEmpty) {
        ctx['recommendedRouteReason'] = recommendedRouteReason.trim();
      }
    }

    if (activeHazardAhead != null && activeHazardAhead.isNotEmpty) {
      ctx['activeHazardAhead'] = activeHazardAhead;
      if (activeHazardDistanceMeters != null) {
        ctx['activeHazardDistanceMeters'] = activeHazardDistanceMeters;
      }
    }
    if (blackspotNearby != null) {
      ctx['blackspotNearby'] = blackspotNearby;
    }
    if (blackspotDetails != null && blackspotDetails.isNotEmpty) {
      ctx['blackspotDetails'] = blackspotDetails;
    }
    if (weatherSummary != null && weatherSummary.trim().isNotEmpty) {
      ctx['weatherSummary'] = weatherSummary.trim();
    }
    if (weatherCondition != null && weatherCondition.trim().isNotEmpty) {
      ctx['weatherCondition'] = weatherCondition.trim();
    }
    if (weatherTempC != null) ctx['weatherTempC'] = weatherTempC;
    if (weatherRainfallMm != null) ctx['weatherRainfallMm'] = weatherRainfallMm;
    if (weatherWindKmh != null) ctx['weatherWindKmh'] = weatherWindKmh;
    if (nearestHospital != null) ctx['nearestHospital'] = nearestHospital;
    if (nearestPolice != null) ctx['nearestPolice'] = nearestPolice;
    if (nearestFuel != null) ctx['nearestFuel'] = nearestFuel;
    return ctx;
  }

  static Future<AiVoiceCompanionReply> askAssistant({
    required String baseUrl,
    required String query,
    required String language,
    required Map<String, dynamic> routeContext,
    http.Client? client,
    Duration timeout = const Duration(seconds: 8),
  }) async {
    final normalizedLang = normalizeCompanionSpeechLanguage(language);
    if (normalizedLang == null) {
      return AiVoiceCompanionReply(
        success: false,
        language: language,
        spokenText: 'SafeRoute AI voice companion currently supports Tamil and English only.',
        displayText: 'Unsupported language. Please select Tamil (ta-IN) or English (en-IN).',
        intent: 'unsupported_language',
        dataAvailable: false,
        error: 'Unsupported language: $language',
      );
    }

    final isTamil = normalizedLang == 'ta-IN';
    final trimmedQuery = query.trim();
    if (trimmedQuery.isEmpty) {
      final msg = isTamil
          ? 'தயவுசெய்து வழி தொடர்பான கேள்வியைக் கேளுங்கள்.'
          : 'Please speak or type a route question.';
      return AiVoiceCompanionReply(
        success: false,
        language: normalizedLang,
        spokenText: msg,
        displayText: msg,
        intent: 'empty_query',
        dataAvailable: false,
        error: 'Empty query',
      );
    }

    final ownsClient = client == null;
    final activeClient = client ?? http.Client();

    try {
      final uri = Uri.parse('$baseUrl/ai-voice-assistant');
      final response = await activeClient
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'query': trimmedQuery,
              'language': normalizedLang,
              'routeContext': routeContext,
            }),
          )
          .timeout(timeout);

      dynamic decoded;
      try {
        decoded = jsonDecode(response.body);
      } catch (_) {
        decoded = null;
      }

      if (decoded is! Map<String, dynamic>) {
        final msg = isTamil
            ? 'சேவையகத்திலிருந்து தவறான பதில் கிடைத்தது. மீண்டும் முயற்சிக்கவும்.'
            : 'Received an unexpected response from SafeRoute AI. Please try again.';
        return AiVoiceCompanionReply(
          success: false,
          language: normalizedLang,
          spokenText: msg,
          displayText: msg,
          intent: 'invalid_response',
          dataAvailable: false,
          error: 'HTTP ${response.statusCode}: invalid JSON',
        );
      }

      final parsed = AiVoiceCompanionReply.fromJson(
        decoded,
        fallbackLanguage: normalizedLang,
      );
      if (response.statusCode >= 400 || !parsed.success) {
        final fallbackMsg = parsed.displayText.isNotEmpty
            ? parsed.displayText
            : (parsed.error ??
                  (isTamil
                      ? 'கேள்வியைச் செயல்படுத்த முடியவில்லை.'
                      : 'Could not process that question right now.'));
        return AiVoiceCompanionReply(
          success: false,
          language: parsed.language,
          spokenText: parsed.spokenText.isNotEmpty
              ? parsed.spokenText
              : fallbackMsg,
          displayText: fallbackMsg,
          intent: parsed.intent,
          dataAvailable: false,
          error: parsed.error ?? 'HTTP ${response.statusCode}',
        );
      }

      return parsed;
    } on TimeoutException {
      final msg = isTamil
          ? 'பதில் பெற அதிக நேரம் எடுத்தது. இணைப்பைச் சரிபார்த்து மீண்டும் முயற்சிக்கவும்.'
          : 'SafeRoute AI took too long to respond. Please check your connection and try again.';
      return AiVoiceCompanionReply(
        success: false,
        language: normalizedLang,
        spokenText: msg,
        displayText: msg,
        intent: 'timeout',
        dataAvailable: false,
        error: 'Request timed out',
      );
    } catch (_) {
      final msg = isTamil
          ? 'AI துணைச் சேவையகம் தற்போது கிடைக்கவில்லை. பின்னணி சேவையகம் இயங்குகிறதா எனச் சரிபார்க்கவும்.'
          : 'SafeRoute AI backend is currently unavailable. Please verify the local server is running.';
      return AiVoiceCompanionReply(
        success: false,
        language: normalizedLang,
        spokenText: msg,
        displayText: msg,
        intent: 'backend_unavailable',
        dataAvailable: false,
        error: 'Backend unreachable',
      );
    } finally {
      if (ownsClient) {
        activeClient.close();
      }
    }
  }
}

/// Arbitrates AI companion speech output alongside [NavigationInstructionEngine]
/// so critical navigation warnings always retain strict priority and the
/// turn-by-turn instruction replay buffer is never overwritten.
class AiVoiceCompanionVoiceCoordinator {
  final NavigationInstructionEngine navEngine;
  final SpeechSynthesisOptions tamilSpeechOptions;
  final Duration sentencePauseDuration;

  bool _isSpeakingCompanion = false;
  int _speechToken = 0;
  Timer? _sentencePauseTimer;
  String? _lastAnswerSpokenText;
  String? _lastAnswerLanguage;
  VoidCallback? onSpeakingStateChanged;

  AiVoiceCompanionVoiceCoordinator({
    required this.navEngine,
    this.tamilSpeechOptions = SpeechSynthesisOptions.tamilCompanion,
    this.sentencePauseDuration = const Duration(milliseconds: 130),
    this.onSpeakingStateChanged,
  });

  bool get isSpeakingCompanion => _isSpeakingCompanion;
  String? get lastAnswerSpokenText => _lastAnswerSpokenText;
  String? get lastAnswerLanguage => _lastAnswerLanguage;
  bool get hasRepeatableAnswer =>
      (_lastAnswerSpokenText ?? '').trim().isNotEmpty &&
      _lastAnswerLanguage != null;

  /// Splits multi-sentence Tamil answers on sentence boundaries without breaking
  /// decimal tokens (such as `4.2`) or altering single-sentence answers.
  static List<String> splitTamilSentencesForSpeech(String text) {
    final normalized = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (normalized.isEmpty) return const [];

    final boundaryPattern = RegExp(r'(?<!\d)(?:[.!?])(?=\s|$)');
    final chunks = <String>[];
    var start = 0;
    for (final match in boundaryPattern.allMatches(normalized)) {
      final end = match.end;
      final segment = normalized.substring(start, end).trim();
      if (segment.isNotEmpty) {
        chunks.add(segment);
      }
      start = end;
    }
    if (start < normalized.length) {
      final tail = normalized.substring(start).trim();
      if (tail.isNotEmpty) {
        chunks.add(tail);
      }
    }
    return chunks.isEmpty ? [normalized] : chunks;
  }

  /// Returns false when high/critical navigation speech is actively playing or holding.
  bool canSpeakCompanionSpeech() {
    return !navEngine.isHighOrCriticalSpeechActive;
  }

  void _cancelPendingSpeech({bool notifyIfChanged = true}) {
    _speechToken += 1;
    _sentencePauseTimer?.cancel();
    _sentencePauseTimer = null;
    final changed = _isSpeakingCompanion;
    _isSpeakingCompanion = false;
    WebSpeechHelper.stop();
    if (notifyIfChanged && changed) {
      onSpeakingStateChanged?.call();
    }
  }

  /// Stops active companion or TTS output right before microphone capture begins
  /// so SafeRoute's own voice is never picked up as user speech.
  void prepareForMicrophone() {
    _cancelPendingSpeech();
  }

  /// Stops companion speech immediately when higher-priority navigation speech fires.
  void handleNavigationSpeechDispatched(SpeechPriority priority) {
    if (_isSpeakingCompanion || _sentencePauseTimer != null) {
      _cancelPendingSpeech();
    }
  }

  bool _speakWithOptions(
    String text, {
    required String resolvedLang,
    required VoiceGenderPreference genderPreference,
    required String? preferredVoiceName,
  }) {
    _cancelPendingSpeech(notifyIfChanged: false);

    final token = ++_speechToken;
    final options = resolvedLang == 'ta-IN'
        ? tamilSpeechOptions
        : SpeechSynthesisOptions.standard;

    final List<String> chunks = resolvedLang == 'ta-IN'
        ? splitTamilSentencesForSpeech(text)
        : [text.trim()];
    if (chunks.isEmpty) return false;

    void finishLifecycle({required bool notify}) {
      if (token != _speechToken) return;
      _sentencePauseTimer?.cancel();
      _sentencePauseTimer = null;
      final changed = _isSpeakingCompanion;
      _isSpeakingCompanion = false;
      if (notify && changed) {
        onSpeakingStateChanged?.call();
      }
    }

    bool speakChunkAt(int index) {
      if (token != _speechToken) return false;
      if (index > 0 && !canSpeakCompanionSpeech()) {
        finishLifecycle(notify: true);
        return false;
      }

      void onChunkEnd() {
        if (token != _speechToken) return;
        final nextIndex = index + 1;
        if (nextIndex >= chunks.length) {
          finishLifecycle(notify: true);
          return;
        }
        _sentencePauseTimer?.cancel();
        _sentencePauseTimer = Timer(sentencePauseDuration, () {
          _sentencePauseTimer = null;
          if (token != _speechToken) return;
          speakChunkAt(nextIndex);
        });
      }

      void onChunkError() {
        finishLifecycle(notify: true);
      }

      final spoke = WebSpeechHelper.speak(
        chunks[index],
        lang: resolvedLang,
        interrupt: index == 0,
        genderPreference: genderPreference,
        preferredVoiceName: preferredVoiceName,
        rate: options.rate,
        pitch: options.pitch,
        volume: options.volume,
        onEnd: onChunkEnd,
        onError: onChunkError,
      );
      if (!spoke) {
        finishLifecycle(notify: index > 0);
        return false;
      }
      _isSpeakingCompanion = true;
      return true;
    }

    final started = speakChunkAt(0);
    onSpeakingStateChanged?.call();
    return started;
  }

  /// Speaks the AI companion reply using the active gender/voice preferences.
  /// Always saves the answer in its own replay buffer without modifying [navEngine].
  bool speakAnswer(
    String spokenText, {
    required String languageBcp47,
    VoiceGenderPreference genderPreference = VoiceGenderPreference.any,
    String? preferredVoiceName,
    bool voiceEnabled = true,
  }) {
    final trimmed = spokenText.trim();
    if (trimmed.isEmpty) return false;

    final resolvedLang =
        normalizeCompanionSpeechLanguage(languageBcp47) ?? 'en-IN';
    _lastAnswerSpokenText = trimmed;
    _lastAnswerLanguage = resolvedLang;

    if (!voiceEnabled) return false;
    if (!canSpeakCompanionSpeech()) {
      return false;
    }

    return _speakWithOptions(
      trimmed,
      resolvedLang: resolvedLang,
      genderPreference: genderPreference,
      preferredVoiceName: preferredVoiceName,
    );
  }

  /// Replays the latest AI companion answer only, keeping [navEngine.repeatLastInstruction] intact.
  bool replayLastAnswer({
    VoiceGenderPreference genderPreference = VoiceGenderPreference.any,
    String? preferredVoiceName,
    bool voiceEnabled = true,
  }) {
    final text = _lastAnswerSpokenText;
    final lang = _lastAnswerLanguage;
    if (text == null || lang == null || text.isEmpty || !voiceEnabled) {
      return false;
    }
    if (!canSpeakCompanionSpeech()) {
      return false;
    }
    return _speakWithOptions(
      text,
      resolvedLang: lang,
      genderPreference: genderPreference,
      preferredVoiceName: preferredVoiceName,
    );
  }

  /// Stops active companion TTS playback and pending sentence timers safely.
  void stopSpeaking() {
    _cancelPendingSpeech();
  }

  /// Releases pending timers and speech callbacks on teardown.
  void dispose() {
    _cancelPendingSpeech(notifyIfChanged: false);
    onSpeakingStateChanged = null;
  }
}

/// Compact pill trigger labelled "Ask SafeRoute AI" using SafeRoute's dark navy & cyan style.
class AskSafeRouteAiButton extends StatelessWidget {
  final VoidCallback onPressed;
  final bool isListening;
  final bool isCompact;

  const AskSafeRouteAiButton({
    super.key,
    required this.onPressed,
    this.isListening = false,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(28),
        child: Ink(
          padding: EdgeInsets.symmetric(
            horizontal: isCompact ? 13 : 16,
            vertical: isCompact ? 10 : 11,
          ),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xff0A1931), Color(0xff051024)],
            ),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: isListening
                  ? const Color(0xff22C55E)
                  : const Color(0xff00D9FF),
              width: 1.4,
            ),
            boxShadow: [
              BoxShadow(
                color:
                    (isListening
                            ? const Color(0xff22C55E)
                            : const Color(0xff00D9FF))
                        .withValues(alpha: 0.28),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.45),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: const Color(0xff00D9FF).withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isListening ? Icons.graphic_eq_rounded : Icons.mic_rounded,
                  size: 15,
                  color: isListening
                      ? const Color(0xff4ADE80)
                      : const Color(0xff00D9FF),
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Ask SafeRoute AI',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Application-driven visual states for [AiVoiceVisualizer].
enum AiVoiceVisualizerState { idle, listening, processing, speaking, error }

/// Compact animated state visualizer for the SafeRoute AI Voice Companion.
///
/// Reflects application UI/voice states ([idle], [listening], [processing],
/// [speaking], [error]) rather than hardware microphone amplitude, since Web
/// Speech API wrappers do not expose raw PCM amplitude.
class AiVoiceVisualizer extends StatefulWidget {
  final AiVoiceVisualizerState state;
  final bool isTamil;
  final bool? isDarkMode;
  final bool allowAnimationInTests;

  const AiVoiceVisualizer({
    super.key,
    required this.state,
    this.isTamil = false,
    this.isDarkMode,
    this.allowAnimationInTests = false,
  });

  @override
  State<AiVoiceVisualizer> createState() => _AiVoiceVisualizerState();
}

class _AiVoiceVisualizerState extends State<AiVoiceVisualizer>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  bool _disableAnimations = false;

  bool get _shouldAnimateState => widget.state != AiVoiceVisualizerState.error;

  Duration _durationForState(AiVoiceVisualizerState state) {
    switch (state) {
      case AiVoiceVisualizerState.idle:
        return const Duration(milliseconds: 2400);
      case AiVoiceVisualizerState.listening:
        return const Duration(milliseconds: 1400);
      case AiVoiceVisualizerState.processing:
        return const Duration(milliseconds: 1100);
      case AiVoiceVisualizerState.speaking:
        return const Duration(milliseconds: 850);
      case AiVoiceVisualizerState.error:
        return const Duration(milliseconds: 600);
    }
  }

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: _durationForState(widget.state),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant AiVoiceVisualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextDuration = _durationForState(widget.state);
    if (_ctrl.duration != nextDuration) {
      _ctrl.duration = nextDuration;
    }
    _syncAnimation(restartIfActive: oldWidget.state != widget.state);
  }

  void _syncAnimation({bool restartIfActive = false}) {
    final disableAnimations =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    _disableAnimations = disableAnimations;

    final isTest = WidgetsBinding.instance.runtimeType.toString().contains(
      'TestWidgetsFlutterBinding',
    );
    final canRun =
        _shouldAnimateState &&
        !disableAnimations &&
        (!isTest || widget.allowAnimationInTests);

    if (!canRun) {
      if (_ctrl.isAnimating) {
        _ctrl.stop();
      }
      if (_ctrl.value != 0.0) {
        _ctrl.value = 0.0;
      }
      return;
    }

    final shouldReverse =
        widget.state == AiVoiceVisualizerState.idle ||
        widget.state == AiVoiceVisualizerState.speaking;
    if (restartIfActive || !_ctrl.isAnimating) {
      _ctrl.repeat(reverse: shouldReverse);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Color _accentColor({required bool isDark}) {
    switch (widget.state) {
      case AiVoiceVisualizerState.idle:
        return isDark ? const Color(0xff00D9FF) : const Color(0xff0F766E);
      case AiVoiceVisualizerState.listening:
        return isDark ? const Color(0xff4ADE80) : const Color(0xff15803D);
      case AiVoiceVisualizerState.processing:
        return isDark ? const Color(0xff38BDF8) : const Color(0xff2563EB);
      case AiVoiceVisualizerState.speaking:
        return isDark ? const Color(0xff00D9FF) : const Color(0xff0F766E);
      case AiVoiceVisualizerState.error:
        return isDark ? const Color(0xffF87171) : const Color(0xffDC2626);
    }
  }

  String _titleText() {
    final ta = widget.isTamil;
    switch (widget.state) {
      case AiVoiceVisualizerState.idle:
        return ta ? 'வழி உதவி தயார்' : 'Ready to assist';
      case AiVoiceVisualizerState.listening:
        return ta ? 'கேட்டுக்கொண்டிருக்கிறேன்...' : 'Listening to you...';
      case AiVoiceVisualizerState.processing:
        return ta ? 'பதில் தயாராகிறது...' : 'Analyzing route context...';
      case AiVoiceVisualizerState.speaking:
        return ta ? 'பதில் ஒலிக்கிறது...' : 'Speaking route guidance';
      case AiVoiceVisualizerState.error:
        return ta ? 'குரல்/இணைப்பு பிழை' : 'Voice assistant alert';
    }
  }

  String _subtitleText() {
    final ta = widget.isTamil;
    switch (widget.state) {
      case AiVoiceVisualizerState.idle:
        return ta
            ? 'மைக் அழுத்தவும் அல்லது கேள்வி தட்டச்சு செய்யவும்'
            : 'Tap mic or type a route question';
      case AiVoiceVisualizerState.listening:
        return ta
            ? 'பேசுவதை நிறுத்த மைக்கை மீண்டும் தட்டவும்'
            : 'Push-to-talk active · tap mic to finish';
      case AiVoiceVisualizerState.processing:
        return ta
            ? 'நேரடி பயணத் தரவு சரிபார்க்கப்படுகிறது'
            : 'Checking live telemetry & safety score';
      case AiVoiceVisualizerState.speaking:
        return ta
            ? 'குரல் ஒலிக்கிறது · நிறுத்த Stop தட்டவும்'
            : 'Voice playback active · tap Stop to mute';
      case AiVoiceVisualizerState.error:
        return ta
            ? 'கீழே உள்ள விவரத்தைப் பார்க்கவும்'
            : 'See alert notice below to retry';
    }
  }

  String _badgeText() {
    switch (widget.state) {
      case AiVoiceVisualizerState.idle:
        return 'IDLE';
      case AiVoiceVisualizerState.listening:
        return 'MIC ON';
      case AiVoiceVisualizerState.processing:
        return 'THINKING';
      case AiVoiceVisualizerState.speaking:
        return 'SPEAKING';
      case AiVoiceVisualizerState.error:
        return 'ALERT';
    }
  }

  Widget _buildVisualGlyph({
    required double t,
    required Color accent,
    required bool isDark,
    required bool reducedMotion,
  }) {
    final effectiveT = reducedMotion ? 0.35 : t;
    switch (widget.state) {
      case AiVoiceVisualizerState.idle:
        final breath = reducedMotion
            ? 0.4
            : Curves.easeInOutSine.transform(effectiveT);
        final haloSize = 26.0 + 8.0 * breath;
        return SizedBox(
          width: 36,
          height: 36,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: haloSize,
                height: haloSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(alpha: 0.14 + 0.10 * breath),
                  border: Border.all(
                    color: accent.withValues(alpha: 0.35 + 0.25 * breath),
                    width: 1.2,
                  ),
                ),
              ),
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(alpha: isDark ? 0.22 : 0.15),
                ),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: 12,
                  color: accent,
                ),
              ),
            ],
          ),
        );

      case AiVoiceVisualizerState.listening:
        final ring1 = reducedMotion ? 0.35 : effectiveT;
        final ring2 = reducedMotion ? 0.65 : ((effectiveT + 0.5) % 1.0);
        return SizedBox(
          width: 36,
          height: 36,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 20.0 + 15.0 * ring1,
                height: 20.0 + 15.0 * ring1,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: accent.withValues(
                      alpha: (1.0 - ring1).clamp(0.0, 1.0) * 0.65,
                    ),
                    width: 1.4,
                  ),
                ),
              ),
              Container(
                width: 20.0 + 15.0 * ring2,
                height: 20.0 + 15.0 * ring2,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: accent.withValues(
                      alpha: (1.0 - ring2).clamp(0.0, 1.0) * 0.50,
                    ),
                    width: 1.2,
                  ),
                ),
              ),
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(alpha: isDark ? 0.24 : 0.16),
                ),
                child: Icon(Icons.mic_rounded, size: 14, color: accent),
              ),
            ],
          ),
        );

      case AiVoiceVisualizerState.processing:
        final angle = reducedMotion ? 0.45 : effectiveT * 2 * math.pi;
        return SizedBox(
          width: 36,
          height: 36,
          child: Center(
            child: Transform.rotate(
              angle: angle,
              child: CustomPaint(
                size: const Size(26, 26),
                painter: _AiSpinnerArcPainter(
                  color: accent,
                  trackColor: accent.withValues(alpha: 0.20),
                ),
              ),
            ),
          ),
        );

      case AiVoiceVisualizerState.speaking:
        const barCount = 5;
        const phases = [0.0, 0.22, 0.45, 0.68, 0.9];
        return SizedBox(
          width: 36,
          height: 36,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              for (var i = 0; i < barCount; i++) ...[
                if (i > 0) const SizedBox(width: 2.5),
                Builder(
                  builder: (context) {
                    final wave = reducedMotion
                        ? (i == 2 ? 0.85 : (i == 1 || i == 3 ? 0.60 : 0.38))
                        : 0.25 +
                              0.75 *
                                  (0.5 +
                                      0.5 *
                                          math.sin(
                                            (effectiveT + phases[i]) *
                                                2 *
                                                math.pi,
                                          ));
                    return Container(
                      width: 3.5,
                      height: 7.0 + 15.0 * wave,
                      decoration: BoxDecoration(
                        color: accent,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        );

      case AiVoiceVisualizerState.error:
        return SizedBox(
          width: 36,
          height: 36,
          child: Center(
            child: Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withValues(alpha: isDark ? 0.22 : 0.14),
                border: Border.all(
                  color: accent.withValues(alpha: 0.65),
                  width: 1.2,
                ),
              ),
              child: Icon(Icons.error_outline_rounded, size: 15, color: accent),
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark =
        widget.isDarkMode ?? (Theme.of(context).brightness == Brightness.dark);
    final accent = _accentColor(isDark: isDark);
    final surfaceColor = isDark
        ? const Color(0xff0A1A34)
        : const Color(0xffFFFFFF);
    final titleColor = isDark ? Colors.white : const Color(0xff172B3A);
    final subtitleColor = isDark
        ? const Color(0xff94A3B8)
        : const Color(0xff475569);

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: accent.withValues(alpha: isDark ? 0.40 : 0.45),
              width: 1.1,
            ),
            boxShadow: isDark
                ? null
                : [
                    BoxShadow(
                      color: const Color(0xff172B3A).withValues(alpha: 0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
          ),
          child: Row(
            children: [
              _buildVisualGlyph(
                t: _ctrl.value,
                accent: accent,
                isDark: isDark,
                reducedMotion: _disableAnimations,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _titleText(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: titleColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      _subtitleText(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: subtitleColor,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: isDark ? 0.16 : 0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: accent.withValues(alpha: 0.45),
                    width: 0.8,
                  ),
                ),
                child: Text(
                  _badgeText(),
                  style: TextStyle(
                    color: accent,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AiSpinnerArcPainter extends CustomPainter {
  final Color color;
  final Color trackColor;

  _AiSpinnerArcPainter({required this.color, required this.trackColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - 3) / 2;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 1.15,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _AiSpinnerArcPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.trackColor != trackColor;
  }
}

/// Interactive Push-to-Talk & Text AI Voice Companion panel.
/// Styled consistently with SafeRoute's dark navy & cyan theme.
class AiVoiceCompanionPanel extends StatefulWidget {
  final String backendBaseUrl;
  final NavLanguage activeNavLanguage;
  final VoiceGenderPreference voiceGender;
  final String? preferredVoiceName;
  final bool voiceEnabled;
  final Map<String, dynamic> Function(String language) buildRouteContext;
  final AiVoiceCompanionVoiceCoordinator voiceCoordinator;
  final VoidCallback onClose;
  final http.Client? httpClient;
  final bool allowVisualizerAnimationInTests;

  const AiVoiceCompanionPanel({
    super.key,
    required this.backendBaseUrl,
    required this.activeNavLanguage,
    required this.voiceGender,
    required this.preferredVoiceName,
    required this.voiceEnabled,
    required this.buildRouteContext,
    required this.voiceCoordinator,
    required this.onClose,
    this.httpClient,
    this.allowVisualizerAnimationInTests = false,
  });

  @override
  State<AiVoiceCompanionPanel> createState() => _AiVoiceCompanionPanelState();
}

class _AiVoiceCompanionPanelState extends State<AiVoiceCompanionPanel> {
  final TextEditingController _textController = TextEditingController();

  late String _companionLang; // 'ta-IN' or 'en-IN'
  bool _isListening = false;
  bool _isLoading = false;
  String _interimTranscript = '';
  String _recognizedQuestion = '';
  String _answerDisplayText = '';
  String _answerIntent = '';
  bool? _dataAvailable;
  String? _statusMessage;
  bool _isErrorStatus = false;
  bool _hasAnyTamilVoice = true;
  bool _hasRequestedTamilVoice = true;

  bool get _isTamil => _companionLang == 'ta-IN';

  AiVoiceVisualizerState get _visualizerState {
    if (_isListening) return AiVoiceVisualizerState.listening;
    if (_isLoading) return AiVoiceVisualizerState.processing;
    if (widget.voiceCoordinator.isSpeakingCompanion) {
      return AiVoiceVisualizerState.speaking;
    }
    if (_isErrorStatus) return AiVoiceVisualizerState.error;
    return AiVoiceVisualizerState.idle;
  }

  @override
  void initState() {
    super.initState();
    _companionLang =
        normalizeCompanionSpeechLanguage(widget.activeNavLanguage.bcp47) ??
        'en-IN';
    WebSpeechHelper.addVoicesChangedListener(_onBrowserVoicesChanged);
    widget.voiceCoordinator.onSpeakingStateChanged = _onSpeakingStateChanged;
    _refreshVoiceAvailability();
  }

  @override
  void didUpdateWidget(covariant AiVoiceCompanionPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.voiceCoordinator != widget.voiceCoordinator) {
      oldWidget.voiceCoordinator.onSpeakingStateChanged = null;
      widget.voiceCoordinator.onSpeakingStateChanged = _onSpeakingStateChanged;
    }
    if (oldWidget.voiceGender != widget.voiceGender ||
        oldWidget.preferredVoiceName != widget.preferredVoiceName) {
      _refreshVoiceAvailability();
    }
  }

  @override
  void dispose() {
    WebSpeechHelper.removeVoicesChangedListener(_onBrowserVoicesChanged);
    if (widget.voiceCoordinator.onSpeakingStateChanged ==
        _onSpeakingStateChanged) {
      widget.voiceCoordinator.onSpeakingStateChanged = null;
    }
    WebSpeechRecognitionHelper.dispose();
    _textController.dispose();
    super.dispose();
  }

  void _onSpeakingStateChanged() {
    if (!mounted) return;
    setState(() {});
  }

  void _onBrowserVoicesChanged() {
    if (!mounted) return;
    setState(_refreshVoiceAvailability);
  }

  void _refreshVoiceAvailability() {
    if (!WebSpeechHelper.isSupported) {
      _hasAnyTamilVoice = false;
      _hasRequestedTamilVoice = false;
      return;
    }
    _hasAnyTamilVoice = WebSpeechHelper.hasVoiceForLanguage('ta-IN');
    _hasRequestedTamilVoice = WebSpeechHelper.hasVoiceForLanguage(
      'ta-IN',
      genderPreference: widget.voiceGender,
      preferredVoiceName: widget.preferredVoiceName,
    );
  }

  String? _tamilVoiceAdvisory() {
    if (!_isTamil || !WebSpeechHelper.isSupported || !widget.voiceEnabled) {
      return null;
    }
    if (!_hasAnyTamilVoice) {
      return 'இந்த உலாவியில் தமிழ் குரல் நிறுவப்படவில்லை; பதிலைத் திரையில் படிக்கலாம்.';
    }
    if (widget.voiceGender != VoiceGenderPreference.any &&
        !_hasRequestedTamilVoice) {
      return widget.voiceGender == VoiceGenderPreference.male
          ? 'நீங்கள் தேர்ந்தெடுத்த ஆண் தமிழ் குரல் இந்த உலாவியில் இல்லை. Automatic குரலுக்கு மாற்றலாம்.'
          : 'நீங்கள் தேர்ந்தெடுத்த பெண் தமிழ் குரல் இந்த உலாவியில் இல்லை. Automatic குரலுக்கு மாற்றலாம்.';
    }
    return null;
  }

  String _voicePreferenceLabel() {
    final genderLabel = switch (widget.voiceGender) {
      VoiceGenderPreference.male => _isTamil ? 'ஆண் குரல்' : 'Male Voice',
      VoiceGenderPreference.female => _isTamil ? 'பெண் குரல்' : 'Female Voice',
      VoiceGenderPreference.any => _isTamil ? 'தானியங்கி குரல்' : 'Auto Voice',
    };
    final preferred = widget.preferredVoiceName?.trim();
    if (preferred != null && preferred.isNotEmpty) {
      return '$genderLabel • $preferred';
    }
    return genderLabel;
  }

  List<String> get _suggestedQuestions => _isTamil
      ? const [
          'இந்த வழி எவ்வளவு பாதுகாப்பானது?',
          'வழியில் ஏதாவது ஆபத்து இருக்கா?',
          'நான் எப்போ போய்ச் சேருவேன்?',
          'பக்கத்துல மருத்துவமனை எங்கே இருக்கு?',
        ]
      : const [
          'How safe is this route?',
          'Any hazards ahead?',
          'When will I reach?',
          'Where is the nearest hospital?',
        ];

  void _switchLanguage(String langCode) {
    if (_companionLang == langCode) return;
    if (_isListening) {
      WebSpeechRecognitionHelper.abort();
    }
    widget.voiceCoordinator.stopSpeaking();
    setState(() {
      _companionLang = langCode;
      _isListening = false;
      _interimTranscript = '';
      _statusMessage = null;
      _isErrorStatus = false;
      _refreshVoiceAvailability();
    });
  }

  void _togglePushToTalk() {
    if (_isLoading) return;

    if (_isListening) {
      WebSpeechRecognitionHelper.stop();
      setState(() {
        _isListening = false;
      });
      return;
    }

    if (!WebSpeechRecognitionHelper.isSupported) {
      setState(() {
        _statusMessage = const SpeechRecognitionError(
          code: SpeechRecognitionErrorCode.unsupported,
        ).localizedMessage(isTamil: _isTamil);
        _isErrorStatus = true;
      });
      return;
    }

    // Always halt companion / active SafeRoute speech before opening the microphone.
    widget.voiceCoordinator.prepareForMicrophone();

    final started = WebSpeechRecognitionHelper.start(
      lang: _companionLang,
      onStart: () {
        if (!mounted) return;
        setState(() {
          _isListening = true;
          _interimTranscript = '';
          _statusMessage = _isTamil
              ? 'கேட்டுக்கொண்டிருக்கிறேன்... நிறுத்த மீண்டும் தட்டவும்.'
              : 'Listening... tap the microphone again to stop.';
          _isErrorStatus = false;
        });
      },
      onInterimResult: (transcript) {
        if (!mounted) return;
        setState(() {
          _interimTranscript = transcript;
        });
      },
      onFinalResult: (transcript) {
        if (!mounted) return;
        setState(() {
          _isListening = false;
          _interimTranscript = '';
          _recognizedQuestion = transcript;
        });
        _submitQuestion(transcript);
      },
      onError: (err) {
        if (!mounted) return;
        setState(() {
          _isListening = false;
          _interimTranscript = '';
          _statusMessage = err.localizedMessage(isTamil: _isTamil);
          _isErrorStatus = err.code != SpeechRecognitionErrorCode.aborted;
        });
      },
      onEnd: () {
        if (!mounted) return;
        setState(() {
          _isListening = false;
        });
      },
    );

    if (!started && mounted && _statusMessage == null) {
      setState(() {
        _isListening = false;
      });
    }
  }

  Future<void> _submitQuestion(String rawQuery) async {
    final query = rawQuery.trim();
    if (query.isEmpty) {
      setState(() {
        _statusMessage = _isTamil
            ? 'தயவுசெய்து வழி தொடர்பான கேள்வியைக் கேளுங்கள்.'
            : 'Please speak or type a route question.';
        _isErrorStatus = true;
      });
      return;
    }

    if (_isListening) {
      WebSpeechRecognitionHelper.stop();
    }

    setState(() {
      _recognizedQuestion = query;
      _isListening = false;
      _isLoading = true;
      _statusMessage = null;
      _isErrorStatus = false;
    });

    final reply = await AiVoiceCompanionService.askAssistant(
      baseUrl: widget.backendBaseUrl,
      query: query,
      language: _companionLang,
      routeContext: widget.buildRouteContext(_companionLang),
      client: widget.httpClient,
    );

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _answerDisplayText = reply.displayText;
      _answerIntent = reply.intent;
      _dataAvailable = reply.dataAvailable;
      if (!reply.success) {
        _statusMessage = reply.error ?? reply.displayText;
        _isErrorStatus = true;
      } else {
        _statusMessage = null;
        _isErrorStatus = false;
      }
    });

    if (reply.spokenText.isNotEmpty) {
      final spoke = widget.voiceCoordinator.speakAnswer(
        reply.spokenText,
        languageBcp47: reply.language,
        genderPreference: widget.voiceGender,
        preferredVoiceName: widget.preferredVoiceName,
        voiceEnabled: widget.voiceEnabled,
      );
      if (!spoke && widget.voiceEnabled && mounted) {
        if (!widget.voiceCoordinator.canSpeakCompanionSpeech()) {
          setState(() {
            _statusMessage = _isTamil
                ? 'முக்கிய வழி அறிவிப்பு நடைபெறுவதால் குரல் பதில் இடைநிறுத்தப்பட்டது.'
                : 'Voice playback paused while higher-priority navigation guidance is active.';
            _isErrorStatus = false;
          });
        } else {
          final voiceAdv = _tamilVoiceAdvisory();
          if (voiceAdv != null) {
            setState(() {
              _statusMessage = voiceAdv;
              _isErrorStatus = false;
            });
          }
        }
      }
    }
  }

  void _replayAnswer() {
    final ok = widget.voiceCoordinator.replayLastAnswer(
      genderPreference: widget.voiceGender,
      preferredVoiceName: widget.preferredVoiceName,
      voiceEnabled: widget.voiceEnabled,
    );
    if (!ok && mounted) {
      setState(() {
        _statusMessage = !widget.voiceEnabled
            ? (_isTamil
                  ? 'குரல் வழிகாட்டி முடக்கப்பட்டுள்ளது.'
                  : 'Voice audio is currently muted.')
            : (_isTamil
                  ? (_tamilVoiceAdvisory() ??
                        'மீண்டும் ஒலிக்க பதில் இல்லை அல்லது உலாவி குரல் கிடைக்கவில்லை.')
                  : 'Unable to replay right now because navigation speech is busy or voice is unavailable.');
        _isErrorStatus = false;
      });
    } else if (mounted) {
      setState(() {});
    }
  }

  void _stopSpeaking() {
    widget.voiceCoordinator.stopSpeaking();
    if (mounted) {
      setState(() {
        _statusMessage = _isTamil
            ? 'பேச்சு நிறுத்தப்பட்டது.'
            : 'Speech stopped.';
        _isErrorStatus = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final fallbackNotice =
        widget.activeNavLanguage != NavLanguage.tamil &&
            widget.activeNavLanguage != NavLanguage.english
        ? (_isTamil
              ? 'வழிசெலுத்தல் ${widget.activeNavLanguage.englishName} மொழியில் உள்ளது; AI துணை தமிழ் & ஆங்கிலத்தில் மட்டும் இயங்குகிறது.'
              : 'Turn guidance stays in ${widget.activeNavLanguage.englishName}; AI companion supports Tamil & English.')
        : null;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xF5071529),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xff00D9FF).withValues(alpha: 0.45),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xff00D9FF).withValues(alpha: 0.16),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.55),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 10),
            decoration: BoxDecoration(
              color: const Color(0xff0B1F3B),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(19),
              ),
              border: Border(
                bottom: BorderSide(
                  color: const Color(0xff00D9FF).withValues(alpha: 0.22),
                ),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: const Color(0xff00D9FF).withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: const Color(0xff00D9FF).withValues(alpha: 0.5),
                    ),
                  ),
                  child: const Icon(
                    Icons.assistant_navigation,
                    size: 18,
                    color: Color(0xff00D9FF),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'SafeRoute AI Voice Companion',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        _isTamil
                            ? 'வழி & பயண உதவி மட்டும்'
                            : 'Active route & navigation questions only',
                        style: const TextStyle(
                          color: Color(0xff94A3B8),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Close AI Companion',
                  onPressed: () {
                    WebSpeechRecognitionHelper.abort();
                    widget.onClose();
                  },
                  icon: const Icon(
                    Icons.close_rounded,
                    color: Color(0xffCBD5E1),
                    size: 20,
                  ),
                ),
              ],
            ),
          ),

          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Language switcher & active voice preference indicator
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: const Color(0xff0D213F),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xff1E3A5F)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _LangPill(
                              label: 'EN',
                              selected: _companionLang == 'en-IN',
                              onTap: () => _switchLanguage('en-IN'),
                            ),
                            const SizedBox(width: 4),
                            _LangPill(
                              label: 'தமிழ்',
                              selected: _companionLang == 'ta-IN',
                              onTap: () => _switchLanguage('ta-IN'),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xff0E2242),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xff00D9FF)
                                .withValues(alpha: 0.25),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.record_voice_over_rounded,
                              size: 13,
                              color: Color(0xff00D9FF),
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                _voicePreferenceLabel(),
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xffE2E8F0),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),
                  AiVoiceVisualizer(
                    state: _visualizerState,
                    isTamil: _isTamil,
                    allowAnimationInTests:
                        widget.allowVisualizerAnimationInTests,
                  ),

                  if (fallbackNotice != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xff172554).withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: const Color(0xff38BDF8).withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        fallbackNotice,
                        style: const TextStyle(
                          color: Color(0xffBAE6FD),
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],

                  if (_tamilVoiceAdvisory() != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xff1E293B).withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: const Color(0xffF59E0B)
                              .withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        _tamilVoiceAdvisory()!,
                        style: const TextStyle(
                          color: Color(0xffFDE68A),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],

                  if (!WebSpeechRecognitionHelper.isSupported) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xff332200).withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: const Color(0xffF59E0B)
                              .withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        const SpeechRecognitionError(
                          code: SpeechRecognitionErrorCode.unsupported,
                        ).localizedMessage(isTamil: _isTamil),
                        style: const TextStyle(
                          color: Color(0xffFDE68A),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 10),

                  // Suggested quick prompts
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final chipLabelMaxWidth = math.max(
                        120.0,
                        constraints.maxWidth - 36,
                      );
                      return Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _suggestedQuestions
                            .map(
                              (q) => ActionChip(
                                backgroundColor: const Color(0xff0E2242),
                                side: BorderSide(
                                  color: const Color(0xff00D9FF)
                                      .withValues(alpha: 0.28),
                                ),
                                labelStyle: const TextStyle(
                                  color: Color(0xffE0F2FE),
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                                label: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth: chipLabelMaxWidth,
                                  ),
                                  child: Text(q, softWrap: true),
                                ),
                                onPressed: _isLoading
                                    ? null
                                    : () => _submitQuestion(q),
                              ),
                            )
                            .toList(),
                      );
                    },
                  ),

                  // Live transcript preview while speaking
                  if (_isListening || _interimTranscript.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xff052E16).withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xff22C55E).withValues(alpha: 0.5),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.graphic_eq_rounded,
                            size: 16,
                            color: Color(0xff4ADE80),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _interimTranscript.isNotEmpty
                                  ? _interimTranscript
                                  : (_isTamil
                                        ? 'பேசத் தொடங்குங்கள்...'
                                        : 'Speak your route question...'),
                              style: const TextStyle(
                                color: Color(0xffDCFCE7),
                                fontSize: 12.5,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Recognized question bubble
                  if (_recognizedQuestion.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xff102647),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xff1E3A5F)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isTamil ? 'உங்கள் கேள்வி' : 'Your Question',
                            style: const TextStyle(
                              color: Color(0xff38BDF8),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _recognizedQuestion,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Loading indicator
                  if (_isLoading) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xff00D9FF),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _isTamil
                                ? 'வழித் தகவலைச் சரிபார்க்கிறது...'
                                : 'Checking live route context...',
                            style: const TextStyle(
                              color: Color(0xff94A3B8),
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],

                  // Answer display + Replay / Stop Speaking controls
                  if (_answerDisplayText.isNotEmpty && !_isLoading) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xff0B1930),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _answerIntent == 'out_of_scope'
                              ? const Color(0xffF59E0B).withValues(alpha: 0.45)
                              : const Color(0xff00D9FF).withValues(alpha: 0.4),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.shield_rounded,
                                size: 15,
                                color: Color(0xff00D9FF),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  _isTamil
                                      ? 'SafeRoute AI பதில்'
                                      : 'SafeRoute AI',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Color(0xff00D9FF),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (_dataAvailable != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color:
                                        (_dataAvailable!
                                                ? const Color(0xff22C55E)
                                                : const Color(0xffF59E0B))
                                            .withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    _dataAvailable!
                                        ? (_isTamil
                                              ? 'நேரடித் தரவு'
                                              : 'Grounded')
                                        : (_isTamil ? 'வரம்பு' : 'Limited'),
                                    style: TextStyle(
                                      color: _dataAvailable!
                                          ? const Color(0xff4ADE80)
                                          : const Color(0xffFCD34D),
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _answerDisplayText,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              OutlinedButton.icon(
                                onPressed:
                                    widget.voiceCoordinator.hasRepeatableAnswer
                                    ? _replayAnswer
                                    : null,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xff00D9FF),
                                  side: BorderSide(
                                    color: const Color(0xff00D9FF)
                                        .withValues(alpha: 0.45),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                ),
                                icon: const Icon(
                                  Icons.replay_rounded,
                                  size: 15,
                                ),
                                label: Text(
                                  _isTamil
                                      ? 'பதிலை மீண்டும் கேள்'
                                      : 'Replay Answer',
                                  style: const TextStyle(fontSize: 11.5),
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: _stopSpeaking,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xffF87171),
                                  side: BorderSide(
                                    color: const Color(0xffF87171)
                                        .withValues(alpha: 0.45),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                ),
                                icon: const Icon(Icons.stop_rounded, size: 15),
                                label: Text(
                                  _isTamil
                                      ? 'பேச்சை நிறுத்து'
                                      : 'Stop Speaking',
                                  style: const TextStyle(fontSize: 11.5),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],

                  if (_statusMessage != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color:
                            (_isErrorStatus
                                    ? const Color(0xff7F1D1D)
                                    : const Color(0xff0E2242))
                                .withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _isErrorStatus
                              ? const Color(0xffEF4444).withValues(alpha: 0.55)
                              : const Color(0xff00D9FF).withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        _statusMessage!,
                        style: TextStyle(
                          color: _isErrorStatus
                              ? const Color(0xffFECACA)
                              : const Color(0xffBAE6FD),
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Bottom Push-to-Talk + Text Fallback Dock
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            decoration: BoxDecoration(
              color: const Color(0xff081830),
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(19),
              ),
              border: Border(
                top: BorderSide(
                  color: const Color(0xff00D9FF).withValues(alpha: 0.2),
                ),
              ),
            ),
            child: Row(
              children: [
                // Push-to-Talk Mic Button
                Tooltip(
                  message: _isListening
                      ? (_isTamil
                            ? 'பேச்சை நிறுத்த தட்டவும்'
                            : 'Tap to stop listening')
                      : (_isTamil ? 'பேச அழுத்தவும்' : 'Push to talk'),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _togglePushToTalk,
                      borderRadius: BorderRadius.circular(24),
                      child: Ink(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _isListening
                              ? const Color(0xff16A34A)
                              : (WebSpeechRecognitionHelper.isSupported
                                    ? const Color(0xff00D9FF)
                                    : const Color(0xff334155)),
                          boxShadow: _isListening
                              ? [
                                  BoxShadow(
                                    color: const Color(0xff22C55E)
                                        .withValues(alpha: 0.45),
                                    blurRadius: 12,
                                  ),
                                ]
                              : null,
                        ),
                        child: Icon(
                          _isListening ? Icons.stop_rounded : Icons.mic_rounded,
                          color: _isListening
                              ? Colors.white
                              : const Color(0xff020B1C),
                          size: 22,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _textController,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    textInputAction: TextInputAction.send,
                    onSubmitted: (val) {
                      final q = val.trim();
                      if (q.isEmpty) return;
                      _textController.clear();
                      _submitQuestion(q);
                    },
                    decoration: InputDecoration(
                      hintText: _isTamil
                          ? 'வழி பற்றி தட்டச்சு செய்யுங்கள்...'
                          : 'Type a route question...',
                      hintStyle: const TextStyle(
                        color: Color(0xff64748B),
                        fontSize: 12.5,
                      ),
                      isDense: true,
                      filled: true,
                      fillColor: const Color(0xff0D213F),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: Color(0xff1E3A5F)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: Color(0xff1E3A5F)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: Color(0xff00D9FF),
                          width: 1.2,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton(
                  tooltip: _isTamil ? 'கேள்வியை அனுப்பு' : 'Ask question',
                  onPressed: _isLoading
                      ? null
                      : () {
                          final q = _textController.text.trim();
                          _textController.clear();
                          _submitQuestion(q);
                        },
                  icon: const Icon(
                    Icons.send_rounded,
                    color: Color(0xff00D9FF),
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LangPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _LangPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? const Color(0xff00D9FF) : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? const Color(0xff020B1C) : const Color(0xff94A3B8),
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}
