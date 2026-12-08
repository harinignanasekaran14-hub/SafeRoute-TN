import 'web_speech_models.dart';

class WebSpeechHelper {
  static bool mockSupported = false;
  static bool mockIsSpeaking = false;
  static int unlockCallCount = 0;
  static Map<String, bool>? mockAvailableVoices;
  static List<BrowserVoiceInfo>? mockVoiceList;
  static final List<void Function()> _listeners = [];
  static final List<String> spokenTexts = [];
  static final List<String> spokenLangs = [];
  static final List<String?> spokenVoiceNames = [];
  static final List<double> spokenRates = [];
  static final List<double> spokenPitches = [];
  static final List<double> spokenVolumes = [];
  static void Function()? _activeOnEnd;
  static void Function()? _activeOnError;

  static bool get isSupported => mockSupported;
  static bool get isSpeaking => mockIsSpeaking;

  static void addVoicesChangedListener(void Function() listener) {
    if (!_listeners.contains(listener)) {
      _listeners.add(listener);
    }
  }

  static void removeVoicesChangedListener(void Function() listener) {
    _listeners.remove(listener);
  }

  static void triggerVoicesChanged() {
    for (final l in List.of(_listeners)) {
      l();
    }
  }

  static List<BrowserVoiceInfo> get availableVoices {
    if (mockVoiceList != null) {
      return List.unmodifiable(mockVoiceList!);
    }
    if (mockAvailableVoices != null) {
      return mockAvailableVoices!.entries
          .where((e) => e.value)
          .map(
            (e) => BrowserVoiceInfo(
              name: 'Mock Voice (${e.key})',
              lang: e.key,
              gender: BrowserVoiceGender.unknown,
            ),
          )
          .toList(growable: false);
    }
    return const [];
  }

  static List<String> get availableVoiceLangs =>
      availableVoices.map((v) => v.lang).toSet().toList();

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

  static BrowserVoiceInfo? selectVoiceForLanguage(
    String bcp47, {
    VoiceGenderPreference genderPreference = VoiceGenderPreference.any,
    String? preferredVoiceName,
  }) {
    final langVoices = getVoicesForLanguage(bcp47);
    if (langVoices.isEmpty) return null;

    if (preferredVoiceName != null && preferredVoiceName.trim().isNotEmpty) {
      final targetName = preferredVoiceName.trim().toLowerCase();
      for (final v in langVoices) {
        if (v.name.trim().toLowerCase() == targetName) {
          if (genderPreference == VoiceGenderPreference.any) return v;
          final desired = genderPreference == VoiceGenderPreference.female
              ? BrowserVoiceGender.female
              : BrowserVoiceGender.male;
          if (v.gender == desired) return v;
        }
      }
    }

    if (genderPreference == VoiceGenderPreference.any) {
      final ranked = VoiceGenderClassifier.rankVoicesForLanguage(
        langVoices,
        targetBcp47: bcp47,
      );
      return ranked.first;
    }

    final genderMatches = getVoicesForLanguageAndGender(
      bcp47,
      genderPreference,
    );
    if (genderMatches.isEmpty) {
      return null;
    }
    final rankedGender = VoiceGenderClassifier.rankVoicesForLanguage(
      genderMatches,
      targetBcp47: bcp47,
    );
    return rankedGender.first;
  }

  static bool hasVoiceForLanguage(
    String bcp47, {
    VoiceGenderPreference genderPreference = VoiceGenderPreference.any,
    String? preferredVoiceName,
  }) {
    return selectVoiceForLanguage(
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
    final selected = selectVoiceForLanguage(
      lang,
      genderPreference: genderPreference,
      preferredVoiceName: preferredVoiceName,
    );
    if (selected == null) {
      return false;
    }
    if (interrupt) {
      _activeOnEnd = null;
      _activeOnError = null;
    }
    mockIsSpeaking = true;
    spokenTexts.add(text);
    spokenLangs.add(lang);
    spokenVoiceNames.add(selected.name);
    spokenRates.add(rate);
    spokenPitches.add(pitch);
    spokenVolumes.add(volume);
    _activeOnEnd = onEnd;
    _activeOnError = onError;
    return true;
  }

  static void stop() {
    mockIsSpeaking = false;
    _activeOnEnd = null;
    _activeOnError = null;
  }

  /// Test helper: simulates browser `SpeechSynthesisUtterance.onend`.
  static void mockCompleteSpeech() {
    final cb = _activeOnEnd;
    _activeOnEnd = null;
    _activeOnError = null;
    mockIsSpeaking = false;
    cb?.call();
  }

  /// Test helper: simulates browser `SpeechSynthesisUtterance.onerror`.
  static void mockSpeechError() {
    final cb = _activeOnError;
    _activeOnEnd = null;
    _activeOnError = null;
    mockIsSpeaking = false;
    cb?.call();
  }

  static bool unlock() {
    unlockCallCount++;
    return mockSupported;
  }

  static void resetMock() {
    mockSupported = false;
    mockIsSpeaking = false;
    unlockCallCount = 0;
    mockAvailableVoices = null;
    mockVoiceList = null;
    _listeners.clear();
    spokenTexts.clear();
    spokenLangs.clear();
    spokenVoiceNames.clear();
    spokenRates.clear();
    spokenPitches.clear();
    spokenVolumes.clear();
    _activeOnEnd = null;
    _activeOnError = null;
  }
}
