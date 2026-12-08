import 'web_speech_recognition_models.dart';

/// Non-web stub and deterministic test double for browser push-to-talk
/// speech recognition (`SpeechRecognition` / `webkitSpeechRecognition`).
class WebSpeechRecognitionHelper {
  static bool mockSupported = false;
  static bool _isListening = false;
  static int startCount = 0;
  static int stopCount = 0;
  static int abortCount = 0;
  static String? lastLang;

  static void Function(String transcript)? _onInterimResult;
  static void Function(String transcript)? _onFinalResult;
  static void Function(SpeechRecognitionError error)? _onError;
  static void Function()? _onEnd;

  static const List<String> supportedLanguages = ['ta-IN', 'en-IN'];

  static bool get isSupported => mockSupported;

  static bool get isListening => _isListening;

  static void resetMock() {
    mockSupported = false;
    _isListening = false;
    startCount = 0;
    stopCount = 0;
    abortCount = 0;
    lastLang = null;
    _clearCallbacks();
  }

  static void _clearCallbacks() {
    _onInterimResult = null;
    _onFinalResult = null;
    _onError = null;
    _onEnd = null;
  }

  /// Starts a single push-to-talk listening session when supported.
  static bool start({
    String lang = 'en-IN',
    void Function()? onStart,
    void Function(String transcript)? onInterimResult,
    void Function(String transcript)? onFinalResult,
    void Function(SpeechRecognitionError error)? onError,
    void Function()? onEnd,
  }) {
    if (!mockSupported) {
      onError?.call(
        const SpeechRecognitionError(
          code: SpeechRecognitionErrorCode.unsupported,
          rawCode: 'unsupported',
        ),
      );
      return false;
    }

    if (_isListening) {
      onError?.call(
        const SpeechRecognitionError(
          code: SpeechRecognitionErrorCode.alreadyActive,
          rawCode: 'already-active',
        ),
      );
      return false;
    }

    final normalizedLang = normalizeCompanionSpeechLanguage(lang);
    if (normalizedLang == null) {
      onError?.call(
        SpeechRecognitionError(
          code: SpeechRecognitionErrorCode.languageNotSupported,
          rawCode: 'language-not-supported',
          detail: lang,
        ),
      );
      return false;
    }

    _isListening = true;
    startCount += 1;
    lastLang = normalizedLang;
    _onInterimResult = onInterimResult;
    _onFinalResult = onFinalResult;
    _onError = onError;
    _onEnd = onEnd;
    onStart?.call();
    return true;
  }

  /// Gracefully ends the active push-to-talk listening session.
  static void stop() {
    if (!_isListening) return;
    stopCount += 1;
    _isListening = false;
    final endCb = _onEnd;
    _clearCallbacks();
    endCb?.call();
  }

  /// Immediately aborts the active push-to-talk session without waiting for audio tail.
  static void abort() {
    if (!_isListening) return;
    abortCount += 1;
    _isListening = false;
    final endCb = _onEnd;
    _clearCallbacks();
    endCb?.call();
  }

  /// Disposes any active recognition session when leaving or closing UI.
  static void dispose() {
    abort();
    _clearCallbacks();
  }

  /// Test helper: emits an interim transcript during a mocked active session.
  static void mockEmitInterim(String transcript) {
    if (!_isListening) return;
    _onInterimResult?.call(transcript);
  }

  /// Test helper: emits a final transcript and closes the mocked session.
  static void mockEmitFinal(String transcript) {
    if (!_isListening) return;
    final finalCb = _onFinalResult;
    final endCb = _onEnd;
    _isListening = false;
    _clearCallbacks();
    finalCb?.call(transcript);
    endCb?.call();
  }

  /// Test helper: simulates a browser error event on the active session.
  static void mockEmitError(String rawErrorCode, {String? detail}) {
    final errCb = _onError;
    final endCb = _onEnd;
    _isListening = false;
    _clearCallbacks();
    errCb?.call(
      SpeechRecognitionError(
        code: parseSpeechRecognitionErrorCode(rawErrorCode),
        rawCode: rawErrorCode,
        detail: detail,
      ),
    );
    endCb?.call();
  }

  /// Test helper: ends an active mocked session normally.
  static void mockEmitEnd() {
    final endCb = _onEnd;
    _isListening = false;
    _clearCallbacks();
    endCb?.call();
  }
}
