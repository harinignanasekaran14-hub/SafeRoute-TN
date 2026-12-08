import 'dart:js_interop';

import 'web_speech_models.dart';

@JS('speechSynthesis')
external _SpeechSynthesis? get _speechSynthesis;

extension type _SpeechSynthesis._(JSObject _) implements JSObject {
  external void speak(JSObject utterance);
  external void cancel();
  external bool get speaking;
  external JSArray<_SpeechSynthesisVoice> getVoices();
  external set onvoiceschanged(JSFunction? callback);
}

extension type _SpeechSynthesisVoice._(JSObject _) implements JSObject {
  external String get name;
  external String get lang;
  external bool get default_;
  external bool get localService;
}

@JS('SpeechSynthesisUtterance')
extension type _SpeechSynthesisUtterance._(JSObject _) implements JSObject {
  external _SpeechSynthesisUtterance(String text);
  external set rate(num value);
  external set pitch(num value);
  external set volume(num value);
  external set lang(String value);
  external set voice(_SpeechSynthesisVoice? voice);
  external set onend(JSFunction? callback);
  external set onerror(JSFunction? callback);
}

class WebSpeechHelper {
  static bool _initialized = false;
  static final List<void Function()> _voicesChangedListeners = [];
  static _SpeechSynthesisUtterance? _activeUtterance;
  static int _utteranceToken = 0;

  static bool get isSupported {
    try {
      return _speechSynthesis != null;
    } catch (_) {
      return false;
    }
  }

  static bool get isSpeaking {
    try {
      return _speechSynthesis?.speaking ?? false;
    } catch (_) {
      return false;
    }
  }

  static void _ensureInitialized() {
    if (_initialized) return;
    _initialized = true;
    try {
      final synth = _speechSynthesis;
      if (synth == null) return;
      synth.onvoiceschanged = (() {
        for (final listener in List.of(_voicesChangedListeners)) {
          try {
            listener();
          } catch (_) {}
        }
      }).toJS;
    } catch (_) {}
  }

  static void addVoicesChangedListener(void Function() listener) {
    _ensureInitialized();
    if (!_voicesChangedListeners.contains(listener)) {
      _voicesChangedListeners.add(listener);
    }
  }

  static void removeVoicesChangedListener(void Function() listener) {
    _voicesChangedListeners.remove(listener);
  }

  static List<_SpeechSynthesisVoice> _getRawVoices() {
    _ensureInitialized();
    try {
      final synth = _speechSynthesis;
      if (synth == null) return const [];
      return synth.getVoices().toDart;
    } catch (_) {
      return const [];
    }
  }

  static List<BrowserVoiceInfo> get availableVoices {
    return _getRawVoices()
        .map(
          (v) => BrowserVoiceInfo(
            name: v.name,
            lang: v.lang,
            isDefault: v.default_,
            localService: v.localService,
            gender: VoiceGenderClassifier.classify(v.name),
          ),
        )
        .toList(growable: false);
  }

  static List<String> get availableVoiceLangs {
    return availableVoices.map((v) => v.lang).toSet().toList();
  }

  static List<BrowserVoiceInfo> getVoicesForLanguage(String bcp47) {
    return availableVoices
        .where(
          (v) => VoiceGenderClassifier.matchesLanguage(
            targetBcp47: bcp47,
            voiceLang: v.lang,
            voiceName: v.name,
          ),
        )
        .toList(growable: false);
  }

  static List<BrowserVoiceInfo> getVoicesForLanguageAndGender(
    String bcp47,
    VoiceGenderPreference preference,
  ) {
    final langVoices = getVoicesForLanguage(bcp47);
    if (preference == VoiceGenderPreference.any) return langVoices;
    final desired = preference == VoiceGenderPreference.female
        ? BrowserVoiceGender.female
        : BrowserVoiceGender.male;
    return langVoices.where((v) => v.gender == desired).toList(growable: false);
  }

  static _SpeechSynthesisVoice? _findVoiceForLanguage(
    String bcp47, {
    VoiceGenderPreference genderPreference = VoiceGenderPreference.any,
    String? preferredVoiceName,
  }) {
    try {
      final rawVoices = _getRawVoices();
      if (rawVoices.isEmpty) return null;

      final langMatched = rawVoices
          .where(
            (v) => VoiceGenderClassifier.matchesLanguage(
              targetBcp47: bcp47,
              voiceLang: v.lang,
              voiceName: v.name,
            ),
          )
          .toList(growable: false);
      if (langMatched.isEmpty) return null;

      final desiredGender = genderPreference == VoiceGenderPreference.female
          ? BrowserVoiceGender.female
          : (genderPreference == VoiceGenderPreference.male
                ? BrowserVoiceGender.male
                : null);

      // 1. Explicit user-selected voice name within this language
      if (preferredVoiceName != null && preferredVoiceName.trim().isNotEmpty) {
        final targetName = preferredVoiceName.trim().toLowerCase();
        for (final v in langMatched) {
          if (v.name.trim().toLowerCase() == targetName) {
            if (desiredGender == null ||
                VoiceGenderClassifier.classify(v.name) == desiredGender) {
              return v;
            }
          }
        }
      }

      // 2. Filter strictly by requested gender if Male/Female was chosen
      final candidates = desiredGender == null
          ? langMatched
          : langMatched
                .where(
                  (v) =>
                      VoiceGenderClassifier.classify(v.name) == desiredGender,
                )
                .toList(growable: false);

      if (candidates.isEmpty) {
        // Honest behavior: return null rather than falling back to wrong gender/language.
        return null;
      }

      if (candidates.length == 1) {
        return candidates.first;
      }

      // Rank candidates inside this filtered list by exact locale and natural/Google voice hints.
      var bestVoice = candidates.first;
      var bestScore = VoiceGenderClassifier.scoreVoiceQuality(
        BrowserVoiceInfo(
          name: bestVoice.name,
          lang: bestVoice.lang,
          isDefault: bestVoice.default_,
          localService: bestVoice.localService,
          gender: VoiceGenderClassifier.classify(bestVoice.name),
        ),
        targetBcp47: bcp47,
      );
      for (var i = 1; i < candidates.length; i++) {
        final v = candidates[i];
        final score = VoiceGenderClassifier.scoreVoiceQuality(
          BrowserVoiceInfo(
            name: v.name,
            lang: v.lang,
            isDefault: v.default_,
            localService: v.localService,
            gender: VoiceGenderClassifier.classify(v.name),
          ),
          targetBcp47: bcp47,
        );
        if (score > bestScore) {
          bestScore = score;
          bestVoice = v;
        }
      }
      return bestVoice;
    } catch (_) {
      return null;
    }
  }

  static bool hasVoiceForLanguage(
    String bcp47, {
    VoiceGenderPreference genderPreference = VoiceGenderPreference.any,
    String? preferredVoiceName,
  }) {
    return _findVoiceForLanguage(
          bcp47,
          genderPreference: genderPreference,
          preferredVoiceName: preferredVoiceName,
        ) !=
        null;
  }

  static bool hasVoiceByNameForLanguage(String bcp47, String voiceName) {
    final target = voiceName.trim().toLowerCase();
    if (target.isEmpty) return false;
    return getVoicesForLanguage(bcp47)
        .any((v) => v.name.trim().toLowerCase() == target);
  }

  static bool unlock() {
    try {
      final synth = _speechSynthesis;
      if (synth == null) return false;
      final utterance = _SpeechSynthesisUtterance(' ');
      utterance.volume = 0;
      synth.speak(utterance);
      return true;
    } catch (_) {
      return false;
    }
  }

  static void _detachActiveUtterance() {
    _utteranceToken += 1;
    final prev = _activeUtterance;
    _activeUtterance = null;
    if (prev != null) {
      try {
        prev.onend = null;
        prev.onerror = null;
      } catch (_) {}
    }
  }

  /// Speaks [text] in [lang] (BCP-47 code) using the requested voice preference.
  /// Returns `false` cleanly if no matching voice exists for the selected language
  /// and gender (never silently speaks in a wrong language or unrequested gender).
  static bool speak(
    String text, {
    String lang = 'en-IN',
    bool interrupt = true,
    VoiceGenderPreference genderPreference = VoiceGenderPreference.any,
    String? preferredVoiceName,
    double rate = 1.0,
    double pitch = 1.0,
    double volume = 1.0,
    void Function()? onEnd,
    void Function()? onError,
  }) {
    try {
      final synth = _speechSynthesis;
      if (synth == null) return false;

      final voice = _findVoiceForLanguage(
        lang,
        genderPreference: genderPreference,
        preferredVoiceName: preferredVoiceName,
      );
      if (voice == null) {
        return false;
      }

      if (interrupt) {
        _detachActiveUtterance();
        if (synth.speaking) {
          synth.cancel();
        }
      }

      final token = ++_utteranceToken;
      final utterance = _SpeechSynthesisUtterance(text);
      utterance.voice = voice;
      utterance.lang = voice.lang;
      utterance.rate = rate.clamp(0.5, 2.0);
      utterance.pitch = pitch.clamp(0.5, 2.0);
      utterance.volume = volume.clamp(0.0, 1.0);
      _activeUtterance = utterance;

      var settled = false;

      void finish({required bool isError}) {
        if (settled || token != _utteranceToken) return;
        settled = true;
        if (_activeUtterance == utterance) {
          _activeUtterance = null;
        }
        try {
          utterance.onend = null;
          utterance.onerror = null;
        } catch (_) {}
        if (isError) {
          onError?.call();
        } else {
          onEnd?.call();
        }
      }

      utterance.onend = ((JSAny? _) {
        finish(isError: false);
      }).toJS;
      utterance.onerror = ((JSAny? _) {
        finish(isError: true);
      }).toJS;

      synth.speak(utterance);
      return true;
    } catch (_) {
      _detachActiveUtterance();
      return false;
    }
  }

  static void stop() {
    _detachActiveUtterance();
    try {
      final synth = _speechSynthesis;
      if (synth != null && synth.speaking) {
        synth.cancel();
      }
    } catch (_) {}
  }
}
