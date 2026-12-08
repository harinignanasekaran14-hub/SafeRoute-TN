/// Gender preference selected by the user for navigation speech.
enum VoiceGenderPreference {
  any,
  male,
  female;

  String get storageKey => name;

  static VoiceGenderPreference fromStorage(String? value) {
    switch (value?.trim().toLowerCase()) {
      case 'male':
        return VoiceGenderPreference.male;
      case 'female':
        return VoiceGenderPreference.female;
      case 'any':
      default:
        return VoiceGenderPreference.any;
    }
  }
}

/// Detected gender classification for a browser [SpeechSynthesisVoice].
///
/// The Web Speech API does not standardize a `gender` property, so voices without
/// explicit metadata or well-known gendered voice names are marked [unknown].
enum BrowserVoiceGender { male, female, unknown }

/// Lightweight, platform-agnostic representation of a browser TTS voice.
class BrowserVoiceInfo {
  final String name;
  final String lang;
  final bool isDefault;
  final bool localService;
  final BrowserVoiceGender gender;

  const BrowserVoiceInfo({
    required this.name,
    required this.lang,
    this.isDefault = false,
    this.localService = false,
    required this.gender,
  });
}

/// Optional speech synthesis parameters for browser Web Speech API playback.
class SpeechSynthesisOptions {
  final double rate;
  final double pitch;
  final double volume;

  const SpeechSynthesisOptions({
    this.rate = 1.0,
    this.pitch = 1.0,
    this.volume = 1.0,
  });

  static const SpeechSynthesisOptions standard = SpeechSynthesisOptions();
  static const SpeechSynthesisOptions tamilCompanion = SpeechSynthesisOptions(
    rate: 0.92,
    pitch: 0.98,
    volume: 1.0,
  );
  static const SpeechSynthesisOptions tamilNavigation = SpeechSynthesisOptions(
    rate: 0.96,
    pitch: 0.99,
    volume: 1.0,
  );
}

/// Conservative classifier inferring voice gender only from explicit tokens or
/// recognized platform TTS voice names; never guesses when uncertain.
class VoiceGenderClassifier {
  static final RegExp _femaleTokenPattern = RegExp(
    r'\b(female|woman|women|girl)\b',
    caseSensitive: false,
  );
  static final RegExp _maleTokenPattern = RegExp(
    r'\b(male|man|men|boy)\b',
    caseSensitive: false,
  );

  static const Set<String> _knownFemaleNames = {
    // Tamil & Indian OS/Cloud voices
    'pallavi',
    'kalpana',
    'heera',
    'neerja',
    'swara',
    'shruti',
    'dhwani',
    'vani',
    'lekha',
    'veena',
    'kanya',
    'sapna',
    'ananya',
    'kavya',
    'meera',
    'divya',
    'priya',
    'sobhana',
    'padma',
    // English & International OS/Cloud voices
    'zira',
    'hazel',
    'susan',
    'samantha',
    'victoria',
    'karen',
    'serena',
    'kate',
    'jenny',
    'aria',
    'sonia',
    'libby',
    'clara',
    'natasha',
    'salli',
    'joanna',
    'kimberly',
    'kendra',
    'amy',
    'emma',
  };

  static const Set<String> _knownMaleNames = {
    // Tamil & Indian OS/Cloud voices
    'valluvar',
    'ravi',
    'hemant',
    'prabhat',
    'madhur',
    'mohan',
    'rishi',
    'neel',
    'arjun',
    'niranjan',
    'karthik',
    'vikram',
    'surya',
    // English & International OS/Cloud voices
    'david',
    'mark',
    'george',
    'daniel',
    'ryan',
    'guy',
    'christopher',
    'eric',
    'liam',
    'william',
    'brian',
    'matthew',
    'joey',
    'justin',
    'oliver',
  };

  /// Returns [BrowserVoiceGender.unknown] unless reliable markers exist.
  static BrowserVoiceGender classify(String voiceName) {
    final normalized = voiceName.trim().toLowerCase();
    if (normalized.isEmpty) return BrowserVoiceGender.unknown;

    // 1. Explicit non-overlapping tokens
    if (_femaleTokenPattern.hasMatch(normalized)) {
      return BrowserVoiceGender.female;
    }
    if (_maleTokenPattern.hasMatch(normalized)) {
      return BrowserVoiceGender.male;
    }

    // 2. Word-bounded check against recognized OS/cloud TTS voice names
    final tokens = normalized
        .split(RegExp(r'[^a-z]+'))
        .where((t) => t.isNotEmpty)
        .toList();

    for (final token in tokens) {
      if (_knownFemaleNames.contains(token)) {
        return BrowserVoiceGender.female;
      }
      if (_knownMaleNames.contains(token)) {
        return BrowserVoiceGender.male;
      }
    }

    return BrowserVoiceGender.unknown;
  }

  /// Checks whether [voiceLang] (or language name inside [voiceName]) matches [targetBcp47].
  static bool matchesLanguage({
    required String targetBcp47,
    required String voiceLang,
    String voiceName = '',
  }) {
    final normTarget = targetBcp47.trim().toLowerCase().replaceAll('_', '-');
    if (normTarget.isEmpty) return false;
    final prefix = normTarget.contains('-')
        ? normTarget.split('-').first
        : (normTarget.length >= 2 ? normTarget.substring(0, 2) : normTarget);

    final normVoiceLang = voiceLang.trim().toLowerCase().replaceAll('_', '-');
    if (normVoiceLang == normTarget) return true;
    if (normVoiceLang.isNotEmpty &&
        (normVoiceLang == prefix ||
            normVoiceLang.startsWith('$prefix-') ||
            normTarget.startsWith('$normVoiceLang-'))) {
      return true;
    }

    final langName = _langCodeToName(prefix);
    if (langName != null && voiceName.toLowerCase().contains(langName)) {
      return true;
    }
    return false;
  }

  /// Scores a browser voice *within* already language- and gender-matched candidates.
  /// Prefers exact locale (e.g. `ta-IN`), Natural/Online/Neural hints, and Google voices.
  /// Higher score means higher preference; never overrides language or gender filtering.
  static int scoreVoiceQuality(
    BrowserVoiceInfo voice, {
    required String targetBcp47,
  }) {
    final normTarget = targetBcp47.trim().toLowerCase().replaceAll('_', '-');
    final normLang = voice.lang.trim().toLowerCase().replaceAll('_', '-');
    final lowerName = voice.name.trim().toLowerCase();

    var score = 0;
    if (normTarget.isNotEmpty && normLang == normTarget) {
      score += 40;
    } else if (normLang.isNotEmpty) {
      score += 10;
    }

    final hasNaturalHint =
        lowerName.contains('natural') ||
        lowerName.contains('neural') ||
        lowerName.contains('online');
    if (hasNaturalHint) {
      score += 30;
    }

    if (lowerName.contains('google')) {
      score += 20;
    }

    if (!voice.localService) {
      score += 5;
    }
    if (voice.isDefault) {
      score += 2;
    }
    return score;
  }

  /// Deterministically sorts matching [candidates] by descending voice quality score
  /// while preserving original browser order on ties.
  static List<BrowserVoiceInfo> rankVoicesForLanguage(
    List<BrowserVoiceInfo> candidates, {
    required String targetBcp47,
  }) {
    if (candidates.length <= 1) return List<BrowserVoiceInfo>.from(candidates);
    final indexed = candidates.asMap().entries.toList(growable: false);
    indexed.sort((a, b) {
      final scoreCmp = scoreVoiceQuality(
        b.value,
        targetBcp47: targetBcp47,
      ).compareTo(scoreVoiceQuality(a.value, targetBcp47: targetBcp47));
      if (scoreCmp != 0) return scoreCmp;
      return a.key.compareTo(b.key);
    });
    return indexed.map((e) => e.value).toList(growable: false);
  }

  static String? _langCodeToName(String prefix) {
    switch (prefix) {
      case 'ta':
        return 'tamil';
      case 'hi':
        return 'hindi';
      case 'te':
        return 'telugu';
      case 'ml':
        return 'malayalam';
      case 'kn':
        return 'kannada';
      case 'en':
        return 'english';
      default:
        return null;
    }
  }
}
