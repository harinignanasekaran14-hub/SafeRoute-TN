/// Error classifications normalized from browser Web Speech API
/// `SpeechRecognitionErrorEvent` codes and local session guards.
enum SpeechRecognitionErrorCode {
  notAllowed,
  serviceNotAllowed,
  noSpeech,
  network,
  aborted,
  audioCapture,
  languageNotSupported,
  unsupported,
  alreadyActive,
  unknown,
}

/// Structured error emitted during push-to-talk speech recognition.
class SpeechRecognitionError {
  final SpeechRecognitionErrorCode code;
  final String rawCode;
  final String? detail;

  const SpeechRecognitionError({
    required this.code,
    this.rawCode = '',
    this.detail,
  });

  /// Returns a clear, user-friendly explanation in Tamil or English.
  String localizedMessage({required bool isTamil}) {
    switch (code) {
      case SpeechRecognitionErrorCode.notAllowed:
      case SpeechRecognitionErrorCode.serviceNotAllowed:
        return isTamil
            ? 'மைக்ரோஃபோன் அனுமதி மறுக்கப்பட்டது. உலாவி அமைப்பில் மைக் அனுமதியை இயக்கி, கீழே தட்டச்சு செய்து கேளுங்கள்.'
            : 'Microphone permission was blocked or denied. Allow mic access in your browser settings or type your question below.';
      case SpeechRecognitionErrorCode.noSpeech:
        return isTamil
            ? 'குரல் எதுவும் கேட்கவில்லை. மைக் பொத்தானை அழுத்தி தெளிவாகப் பேசவும்.'
            : 'No speech detected. Tap the microphone and speak clearly, or type below.';
      case SpeechRecognitionErrorCode.network:
        return isTamil
            ? 'உலாவி குரல் அங்கீகாரத்திற்கு இணைய இணைப்பு தேவைப்படுகிறது. கீழே உரையாகத் தட்டச்சு செய்யலாம்.'
            : 'Browser speech recognition requires a network connection. Check your connection or type your question below.';
      case SpeechRecognitionErrorCode.aborted:
        return isTamil
            ? 'குரல் பதிவு நிறுத்தப்பட்டது.'
            : 'Voice listening was stopped.';
      case SpeechRecognitionErrorCode.audioCapture:
        return isTamil
            ? 'மைக்ரோஃபோன் சாதனம் கிடைக்கவில்லை. கீழே தட்டச்சு செய்து கேளுங்கள்.'
            : 'No working microphone was found on this device. You can type your question below.';
      case SpeechRecognitionErrorCode.languageNotSupported:
        return isTamil
            ? 'தற்போது தமிழ் (ta-IN) மற்றும் ஆங்கிலம் (en-IN) மட்டுமே ஆதரிக்கப்படுகின்றன.'
            : 'Only Tamil (ta-IN) and English (en-IN) are supported for voice queries.';
      case SpeechRecognitionErrorCode.unsupported:
        return isTamil
            ? 'இந்த உலாவியில் நேரடி குரல் அங்கீகாரம் ஆதரிக்கப்படவில்லை. கீழே தட்டச்சு செய்யவும்.'
            : 'Voice microphone recognition is not supported in this browser. Type your question below.';
      case SpeechRecognitionErrorCode.alreadyActive:
        return isTamil
            ? 'மைக்ரோஃபோன் ஏற்கனவே கேட்டுக்கொண்டிருக்கிறது.'
            : 'Microphone is already listening.';
      case SpeechRecognitionErrorCode.unknown:
        return isTamil
            ? 'குரல் அங்கீகாரத்தில் பிழை ஏற்பட்டது. மீண்டும் முயற்சிக்கவும் அல்லது தட்டச்சு செய்யவும்.'
            : 'Speech recognition encountered an issue. Try again or type your question below.';
    }
  }
}

/// Parses browser `SpeechRecognitionErrorEvent.error` strings into structured codes.
SpeechRecognitionErrorCode parseSpeechRecognitionErrorCode(String? rawCode) {
  final normalized = (rawCode ?? '').trim().toLowerCase();
  switch (normalized) {
    case 'not-allowed':
      return SpeechRecognitionErrorCode.notAllowed;
    case 'service-not-allowed':
      return SpeechRecognitionErrorCode.serviceNotAllowed;
    case 'no-speech':
      return SpeechRecognitionErrorCode.noSpeech;
    case 'network':
      return SpeechRecognitionErrorCode.network;
    case 'aborted':
      return SpeechRecognitionErrorCode.aborted;
    case 'audio-capture':
      return SpeechRecognitionErrorCode.audioCapture;
    case 'language-not-supported':
      return SpeechRecognitionErrorCode.languageNotSupported;
    default:
      return SpeechRecognitionErrorCode.unknown;
  }
}

/// Normalizes a BCP-47 tag into the supported companion recognition language (`ta-IN` or `en-IN`),
/// returning `null` for unsupported languages.
String? normalizeCompanionSpeechLanguage(String? bcp47) {
  final norm = (bcp47 ?? '').trim().toLowerCase().replaceAll('_', '-');
  if (norm == 'ta' || norm.startsWith('ta-')) {
    return 'ta-IN';
  }
  if (norm == 'en' || norm.startsWith('en-')) {
    return 'en-IN';
  }
  return null;
}
