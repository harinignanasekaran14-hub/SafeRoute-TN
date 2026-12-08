import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'web_speech_recognition_models.dart';

@JS('SpeechRecognition')
external JSFunction? get _speechRecognitionCtor;

@JS('webkitSpeechRecognition')
external JSFunction? get _webkitSpeechRecognitionCtor;

extension type _SpeechRecognition._(JSObject _) implements JSObject {
  external set lang(String value);
  external set continuous(bool value);
  external set interimResults(bool value);
  external set maxAlternatives(int value);
  external set onstart(JSFunction? callback);
  external set onresult(JSFunction? callback);
  external set onerror(JSFunction? callback);
  external set onend(JSFunction? callback);
  external void start();
  external void stop();
  external void abort();
}

extension type _SpeechRecognitionEvent._(JSObject _) implements JSObject {
  external int get resultIndex;
  external _SpeechRecognitionResultList get results;
}

extension type _SpeechRecognitionResultList._(JSObject _) implements JSObject {
  external int get length;
  external _SpeechRecognitionResult item(int index);
}

extension type _SpeechRecognitionResult._(JSObject _) implements JSObject {
  external bool get isFinal;
  external int get length;
  external _SpeechRecognitionAlternative item(int index);
}

extension type _SpeechRecognitionAlternative._(JSObject _) implements JSObject {
  external String get transcript;
}

extension type _SpeechRecognitionErrorEvent._(JSObject _) implements JSObject {
  external String get error;
  external String? get message;
}

/// Conditional Web Speech Recognition wrapper supporting push-to-talk only
/// (`ta-IN` and `en-IN`) using modern `dart:js_interop`.
class WebSpeechRecognitionHelper {
  static _SpeechRecognition? _activeRecognition;
  static bool _isListening = false;
  static int _sessionToken = 0;

  static const List<String> supportedLanguages = ['ta-IN', 'en-IN'];

  static JSFunction? _resolveConstructor() {
    try {
      return _speechRecognitionCtor ?? _webkitSpeechRecognitionCtor;
    } catch (_) {
      return null;
    }
  }

  /// Whether browser SpeechRecognition (`SpeechRecognition` or `webkitSpeechRecognition`) is available.
  static bool get isSupported {
    return _resolveConstructor() != null;
  }

  static bool get isListening => _isListening;

  static void _cleanupRecognition(
    _SpeechRecognition? recognition, {
    int? expectedToken,
  }) {
    if (expectedToken != null && expectedToken != _sessionToken) {
      return;
    }
    try {
      if (recognition != null) {
        recognition.onstart = null;
        recognition.onresult = null;
        recognition.onerror = null;
        recognition.onend = null;
      }
    } catch (_) {}
    if (_activeRecognition == recognition || expectedToken == null) {
      _activeRecognition = null;
      _isListening = false;
    }
  }

  /// Starts a single push-to-talk listening session. Never enables continuous background listening.
  static bool start({
    String lang = 'en-IN',
    void Function()? onStart,
    void Function(String transcript)? onInterimResult,
    void Function(String transcript)? onFinalResult,
    void Function(SpeechRecognitionError error)? onError,
    void Function()? onEnd,
  }) {
    final ctor = _resolveConstructor();
    if (ctor == null) {
      onError?.call(
        const SpeechRecognitionError(
          code: SpeechRecognitionErrorCode.unsupported,
          rawCode: 'unsupported',
        ),
      );
      return false;
    }

    if (_isListening || _activeRecognition != null) {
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

    try {
      final recognition = ctor.callAsConstructor<_SpeechRecognition>();
      final token = ++_sessionToken;
      _activeRecognition = recognition;
      _isListening = true;

      // Strict push-to-talk configuration: single utterance per tap.
      recognition.lang = normalizedLang;
      recognition.continuous = false;
      recognition.interimResults = true;
      recognition.maxAlternatives = 1;

      var deliveredFinal = false;

      recognition.onstart = ((JSAny? _) {
        if (token != _sessionToken) return;
        onStart?.call();
      }).toJS;

      recognition.onresult = ((_SpeechRecognitionEvent event) {
        if (token != _sessionToken) return;
        try {
          final results = event.results;
          final total = results.length;
          final finalBuffer = StringBuffer();
          final interimBuffer = StringBuffer();

          for (var i = 0; i < total; i++) {
            final res = results.item(i);
            if (res.length <= 0) continue;
            final alt = res.item(0);
            final piece = alt.transcript;
            if (res.isFinal) {
              if (finalBuffer.isNotEmpty) finalBuffer.write(' ');
              finalBuffer.write(piece.trim());
            } else {
              if (interimBuffer.isNotEmpty) interimBuffer.write(' ');
              interimBuffer.write(piece.trim());
            }
          }

          final combinedInterim =
              '${finalBuffer.toString()} ${interimBuffer.toString()}'.trim();
          if (combinedInterim.isNotEmpty) {
            onInterimResult?.call(combinedInterim);
          }

          final finalText = finalBuffer.toString().trim();
          if (finalText.isNotEmpty && !deliveredFinal) {
            deliveredFinal = true;
            onFinalResult?.call(finalText);
          }
        } catch (_) {}
      }).toJS;

      recognition.onerror = ((_SpeechRecognitionErrorEvent event) {
        if (token != _sessionToken) return;
        final rawCode = event.error;
        final code = parseSpeechRecognitionErrorCode(rawCode);
        String? detail;
        try {
          detail = event.message;
        } catch (_) {}
        _cleanupRecognition(recognition, expectedToken: token);
        onError?.call(
          SpeechRecognitionError(code: code, rawCode: rawCode, detail: detail),
        );
      }).toJS;

      recognition.onend = ((JSAny? _) {
        if (token != _sessionToken) return;
        _cleanupRecognition(recognition, expectedToken: token);
        onEnd?.call();
      }).toJS;

      recognition.start();
      return true;
    } catch (e) {
      _cleanupRecognition(_activeRecognition);
      onError?.call(
        SpeechRecognitionError(
          code: SpeechRecognitionErrorCode.unknown,
          rawCode: 'start-failed',
          detail: e.toString(),
        ),
      );
      return false;
    }
  }

  /// Gracefully stops the active speech recognition session, allowing a final result if ready.
  static void stop() {
    final recognition = _activeRecognition;
    if (recognition == null) {
      _isListening = false;
      return;
    }
    try {
      recognition.stop();
    } catch (_) {
      _cleanupRecognition(recognition);
    }
  }

  /// Immediately aborts the active recognition session without firing late transcripts.
  static void abort() {
    final recognition = _activeRecognition;
    _sessionToken += 1;
    _isListening = false;
    _activeRecognition = null;
    if (recognition == null) return;
    try {
      recognition.onstart = null;
      recognition.onresult = null;
      recognition.onerror = null;
      recognition.onend = null;
      recognition.abort();
    } catch (_) {}
  }

  /// Safely tears down any active browser recognition session.
  static void dispose() {
    abort();
  }
}
