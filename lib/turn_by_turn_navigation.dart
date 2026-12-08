import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import 'web_speech.dart';

/// Announcement stage for upcoming turn manoeuvres.
enum AnnouncementStage { none, stage500m, stage150m, stageNow, stageArrived }

/// Priority levels for centralized navigation voice announcements.
enum SpeechPriority { low, normal, high, critical }

/// Supported navigation voice and visual languages in SafeRoute TN 2.0.
enum NavLanguage {
  tamil(
    code: 'ta',
    bcp47: 'ta-IN',
    displayName: 'தமிழ்',
    englishName: 'Tamil',
    shortCode: 'TA',
  ),
  english(
    code: 'en',
    bcp47: 'en-IN',
    displayName: 'English',
    englishName: 'English',
    shortCode: 'EN',
  ),
  hindi(
    code: 'hi',
    bcp47: 'hi-IN',
    displayName: 'हिन्दी',
    englishName: 'Hindi',
    shortCode: 'HI',
  ),
  telugu(
    code: 'te',
    bcp47: 'te-IN',
    displayName: 'తెలుగు',
    englishName: 'Telugu',
    shortCode: 'TE',
  ),
  malayalam(
    code: 'ml',
    bcp47: 'ml-IN',
    displayName: 'മലയാളം',
    englishName: 'Malayalam',
    shortCode: 'ML',
  ),
  kannada(
    code: 'kn',
    bcp47: 'kn-IN',
    displayName: 'ಕನ್ನಡ',
    englishName: 'Kannada',
    shortCode: 'KN',
  );

  final String code;
  final String bcp47;
  final String displayName;
  final String englishName;
  final String shortCode;

  const NavLanguage({
    required this.code,
    required this.bcp47,
    required this.displayName,
    required this.englishName,
    required this.shortCode,
  });

  static NavLanguage fromBcp47(String? value) {
    if (value == null || value.trim().isEmpty) return NavLanguage.english;
    final norm = value.toLowerCase().trim().replaceAll('_', '-');
    for (final lang in NavLanguage.values) {
      if (lang.bcp47.toLowerCase() == norm ||
          lang.code.toLowerCase() == norm ||
          norm.startsWith('${lang.code.toLowerCase()}-')) {
        return lang;
      }
    }
    return NavLanguage.english;
  }
}

/// Comprehensive localization engine for navigation visual cards and voice announcements.
class NavigationLocalizer {
  static ({String instruction, String shortInstruction, IconData icon})
  buildInstructionAndIcon({
    required String type,
    required String? modifier,
    required String roadName,
    required int? exitNumber,
    NavLanguage lang = NavLanguage.english,
  }) {
    final hasRoad = roadName.trim().isNotEmpty;
    final cleanModifier = modifier?.replaceAll('_', ' ').trim();
    final cleanRoad = roadName.trim();

    switch (type) {
      case 'depart':
        return (
          instruction: _departInstruction(cleanRoad, hasRoad, lang),
          shortInstruction: _departShort(lang),
          icon: Icons.navigation_rounded,
        );

      case 'arrive':
        return (
          instruction: _arriveInstruction(cleanRoad, hasRoad, lang),
          shortInstruction: _arriveShort(lang),
          icon: Icons.place_rounded,
        );

      case 'roundabout':
      case 'rotary':
        if (exitNumber != null) {
          return (
            instruction: _roundaboutExitInstruction(
              exitNumber,
              cleanRoad,
              hasRoad,
              lang,
            ),
            shortInstruction: _roundaboutExitShort(exitNumber, lang),
            icon: Icons.roundabout_right_rounded,
          );
        }
        return (
          instruction: _roundaboutEnterInstruction(cleanRoad, hasRoad, lang),
          shortInstruction: _roundaboutEnterShort(lang),
          icon: Icons.roundabout_right_rounded,
        );

      case 'roundabout turn':
        return (
          instruction: _roundaboutTurnInstruction(
            cleanModifier,
            cleanRoad,
            hasRoad,
            lang,
          ),
          shortInstruction: _roundaboutTurnShort(cleanModifier, lang),
          icon: Icons.roundabout_right_rounded,
        );

      case 'fork':
        if (cleanModifier == 'left' || cleanModifier == 'slight left') {
          return (
            instruction: _forkLeftInstruction(cleanRoad, hasRoad, lang),
            shortInstruction: _forkLeftShort(lang),
            icon: Icons.fork_left_rounded,
          );
        } else if (cleanModifier == 'right' ||
            cleanModifier == 'slight right') {
          return (
            instruction: _forkRightInstruction(cleanRoad, hasRoad, lang),
            shortInstruction: _forkRightShort(lang),
            icon: Icons.fork_right_rounded,
          );
        }
        return (
          instruction: _forkGenericInstruction(cleanRoad, hasRoad, lang),
          shortInstruction: _forkGenericShort(lang),
          icon: Icons.straight_rounded,
        );

      case 'merge':
        return (
          instruction: _mergeInstruction(cleanRoad, hasRoad, lang),
          shortInstruction: _mergeShort(lang),
          icon: Icons.merge_type_rounded,
        );

      case 'on ramp':
        return (
          instruction: _onRampInstruction(cleanRoad, hasRoad, lang),
          shortInstruction: _onRampShort(lang),
          icon: Icons.ramp_right_rounded,
        );

      case 'off ramp':
        return (
          instruction: _offRampInstruction(cleanRoad, hasRoad, lang),
          shortInstruction: _offRampShort(lang),
          icon: Icons.ramp_right_rounded,
        );

      case 'new name':
        return (
          instruction: _continueInstruction(cleanRoad, hasRoad, lang),
          shortInstruction: _continueShort(lang),
          icon: Icons.straight_rounded,
        );

      case 'continue':
        if (cleanModifier == 'uturn') {
          return (
            instruction: _continueUturnInstruction(cleanRoad, hasRoad, lang),
            shortInstruction: _uturnShort(lang),
            icon: Icons.u_turn_left_rounded,
          );
        }
        return (
          instruction: _continueStraightInstruction(cleanRoad, hasRoad, lang),
          shortInstruction: _continueStraightShort(lang),
          icon: Icons.straight_rounded,
        );

      case 'turn':
      case 'end of road':
      default:
        switch (cleanModifier) {
          case 'left':
            return (
              instruction: _turnLeftInstruction(cleanRoad, hasRoad, lang),
              shortInstruction: _turnLeftShort(lang),
              icon: Icons.turn_left_rounded,
            );
          case 'right':
            return (
              instruction: _turnRightInstruction(cleanRoad, hasRoad, lang),
              shortInstruction: _turnRightShort(lang),
              icon: Icons.turn_right_rounded,
            );
          case 'slight left':
            return (
              instruction: _slightLeftInstruction(cleanRoad, hasRoad, lang),
              shortInstruction: _slightLeftShort(lang),
              icon: Icons.turn_slight_left_rounded,
            );
          case 'slight right':
            return (
              instruction: _slightRightInstruction(cleanRoad, hasRoad, lang),
              shortInstruction: _slightRightShort(lang),
              icon: Icons.turn_slight_right_rounded,
            );
          case 'sharp left':
            return (
              instruction: _sharpLeftInstruction(cleanRoad, hasRoad, lang),
              shortInstruction: _sharpLeftShort(lang),
              icon: Icons.turn_sharp_left_rounded,
            );
          case 'sharp right':
            return (
              instruction: _sharpRightInstruction(cleanRoad, hasRoad, lang),
              shortInstruction: _sharpRightShort(lang),
              icon: Icons.turn_sharp_right_rounded,
            );
          case 'uturn':
            return (
              instruction: _uturnInstruction(cleanRoad, hasRoad, lang),
              shortInstruction: _uturnShort(lang),
              icon: Icons.u_turn_left_rounded,
            );
          case 'straight':
            return (
              instruction: _continueStraightInstruction(
                cleanRoad,
                hasRoad,
                lang,
              ),
              shortInstruction: _continueStraightShort(lang),
              icon: Icons.straight_rounded,
            );
          default:
            return (
              instruction: _defaultInstruction(cleanRoad, hasRoad, lang),
              shortInstruction: _continueShort(lang),
              icon: Icons.straight_rounded,
            );
        }
    }
  }

  // --- Depart ---
  static String _departInstruction(
    String road,
    bool hasRoad,
    NavLanguage lang,
  ) {
    switch (lang) {
      case NavLanguage.tamil:
        return hasRoad
            ? '$road-ல் பயணத்தைத் தொடங்கவும்'
            : 'இலக்கை நோக்கிச் செல்லவும்';
      case NavLanguage.hindi:
        return hasRoad ? '$road पर यात्रा शुरू करें' : 'गंतव्य की ओर बढ़ें';
      case NavLanguage.telugu:
        return hasRoad
            ? '$road లో ప్రయాణాన్ని ప్రారంభించండి'
            : 'గమ్యస్థానం వైపు వెళ్లండి';
      case NavLanguage.malayalam:
        return hasRoad
            ? '$road-ലൂടെ യാത്ര ആരംഭിക്കുക'
            : 'ലക്ഷ്യസ്ഥാനത്തേക്ക് പോവുക';
      case NavLanguage.kannada:
        return hasRoad
            ? '$road ನಲ್ಲಿ ಪ್ರಯಾಣ ಪ್ರಾರಂಭಿಸಿ'
            : 'ಗಮ್ಯಸ್ಥಾನದ ಕಡೆಗೆ ತೆರಳಿ';
      case NavLanguage.english:
        return hasRoad ? 'Start route on $road' : 'Head toward destination';
    }
  }

  static String _departShort(NavLanguage lang) {
    switch (lang) {
      case NavLanguage.tamil:
        return 'பயணத்தைத் தொடங்கவும்';
      case NavLanguage.hindi:
        return 'यात्रा शुरू करें';
      case NavLanguage.telugu:
        return 'ప్రయాణాన్ని ప్రారంభించండి';
      case NavLanguage.malayalam:
        return 'യാത്ര ആരംഭിക്കുക';
      case NavLanguage.kannada:
        return 'ಪ್ರಯಾಣ ಪ್ರಾರಂಭಿಸಿ';
      case NavLanguage.english:
        return 'Start route';
    }
  }

  // --- Arrive ---
  static String _arriveInstruction(
    String road,
    bool hasRoad,
    NavLanguage lang,
  ) {
    switch (lang) {
      case NavLanguage.tamil:
        return hasRoad
            ? '$road-ல் உங்கள் இலக்கை அடைந்துவிட்டீர்கள்'
            : 'இலக்கை அடைந்துவிட்டீர்கள்';
      case NavLanguage.hindi:
        return hasRoad ? '$road पर गंतव्य पर पहुंचें' : 'गंतव्य पर पहुंचें';
      case NavLanguage.telugu:
        return hasRoad
            ? '$road వద్ద గమ్యస్థానానికి చేరుకోండి'
            : 'గమ్యస్థానానికి చేరుకోండి';
      case NavLanguage.malayalam:
        return hasRoad
            ? '$road-ൽ ലക്ഷ്യസ്ഥാനത്ത് എത്തുക'
            : 'ലക്ഷ്യസ്ഥാനത്ത് എത്തുക';
      case NavLanguage.kannada:
        return hasRoad
            ? '$road ನಲ್ಲಿ ಗಮ್ಯಸ್ಥಾನವನ್ನು ತಲುಪಿ'
            : 'ಗಮ್ಯಸ್ಥಾನವನ್ನು ತಲುಪಿ';
      case NavLanguage.english:
        return hasRoad
            ? 'Arrive at destination on $road'
            : 'Arrive at destination';
    }
  }

  static String _arriveShort(NavLanguage lang) {
    switch (lang) {
      case NavLanguage.tamil:
        return 'இலக்கை அடையவும்';
      case NavLanguage.hindi:
        return 'गंतव्य पर पहुंचें';
      case NavLanguage.telugu:
        return 'గమ్యస్థానాన్ని చేరుకోండి';
      case NavLanguage.malayalam:
        return 'ലക്ഷ്യസ്ഥാനത്ത് എത്തുക';
      case NavLanguage.kannada:
        return 'ಗಮ್ಯಸ್ಥಾನ ತಲುಪಿ';
      case NavLanguage.english:
        return 'Arrive at destination';
    }
  }

  // --- Turn Left ---
  static String _turnLeftInstruction(
    String road,
    bool hasRoad,
    NavLanguage lang,
  ) {
    switch (lang) {
      case NavLanguage.tamil:
        return hasRoad
            ? '$road-ல் இடதுபுறம் திரும்பவும்'
            : 'இடதுபுறம் திரும்பவும்';
      case NavLanguage.hindi:
        return hasRoad ? '$road पर बाएं मुड़ें' : 'बाएं मुड़ें';
      case NavLanguage.telugu:
        return hasRoad ? '$road వైపు ఎడమవైపు తిరగండి' : 'ఎడమవైపు తిరగండి';
      case NavLanguage.malayalam:
        return hasRoad
            ? '$road-ലേക്ക് ഇടത്തോട്ട് തിരിയുക'
            : 'ഇടത്തോട്ട് തിരിയുക';
      case NavLanguage.kannada:
        return hasRoad ? '$road ಕಡೆಗೆ ಎಡಕ್ಕೆ ತಿರುಗಿ' : 'ಎಡಕ್ಕೆ ತಿರುಗಿ';
      case NavLanguage.english:
        return hasRoad ? 'Turn left onto $road' : 'Turn left';
    }
  }

  static String _turnLeftShort(NavLanguage lang) {
    switch (lang) {
      case NavLanguage.tamil:
        return 'இடதுபுறம் திரும்பவும்';
      case NavLanguage.hindi:
        return 'बाएं मुड़ें';
      case NavLanguage.telugu:
        return 'ఎడమవైపు తిరగండి';
      case NavLanguage.malayalam:
        return 'ഇടത്തോട്ട് തിരിയുക';
      case NavLanguage.kannada:
        return 'ಎಡಕ್ಕೆ ತಿರುಗಿ';
      case NavLanguage.english:
        return 'Turn left';
    }
  }

  // --- Turn Right ---
  static String _turnRightInstruction(
    String road,
    bool hasRoad,
    NavLanguage lang,
  ) {
    switch (lang) {
      case NavLanguage.tamil:
        return hasRoad
            ? '$road-ல் வலதுபுறம் திரும்பவும்'
            : 'வலதுபுறம் திரும்பவும்';
      case NavLanguage.hindi:
        return hasRoad ? '$road पर दाएं मुड़ें' : 'दाएं मुड़ें';
      case NavLanguage.telugu:
        return hasRoad ? '$road వైపు కుడివైపు తిరగండి' : 'కుడివైపు తిరగండి';
      case NavLanguage.malayalam:
        return hasRoad
            ? '$road-ലേക്ക് വലത്തോട്ട് തിരിയുക'
            : 'വലത്തോട്ട് തിരിയുക';
      case NavLanguage.kannada:
        return hasRoad ? '$road ಕಡೆಗೆ ಬಲಕ್ಕೆ ತಿರುಗಿ' : 'ಬಲಕ್ಕೆ ತಿರುಗಿ';
      case NavLanguage.english:
        return hasRoad ? 'Turn right onto $road' : 'Turn right';
    }
  }

  static String _turnRightShort(NavLanguage lang) {
    switch (lang) {
      case NavLanguage.tamil:
        return 'வலதுபுறம் திரும்பவும்';
      case NavLanguage.hindi:
        return 'दाएं मुड़ें';
      case NavLanguage.telugu:
        return 'కుడివైపు తిరగండి';
      case NavLanguage.malayalam:
        return 'വലത്തോട്ട് തിരിയുക';
      case NavLanguage.kannada:
        return 'ಬಲಕ್ಕೆ ತಿರುಗಿ';
      case NavLanguage.english:
        return 'Turn right';
    }
  }

  // --- Slight Left ---
  static String _slightLeftInstruction(
    String road,
    bool hasRoad,
    NavLanguage lang,
  ) {
    switch (lang) {
      case NavLanguage.tamil:
        return hasRoad
            ? '$road-ல் சற்று இடதுபுறம் செல்லவும்'
            : 'சற்று இடதுபுறம் செல்லவும்';
      case NavLanguage.hindi:
        return hasRoad ? '$road पर हल्का बाएं चलें' : 'हल्का बाएं चलें';
      case NavLanguage.telugu:
        return hasRoad
            ? '$road వైపు స్వల్పంగా ఎడమవైపు వెళ్లండి'
            : 'స్వల్పంగా ఎడమవైపు వెళ్లండి';
      case NavLanguage.malayalam:
        return hasRoad
            ? '$road-ലേക്ക് അല്പം ഇടത്തോട്ട് തിരിയുക'
            : 'അല്പം ഇടത്തോട്ട് തിരിയുക';
      case NavLanguage.kannada:
        return hasRoad
            ? '$road ಕಡೆಗೆ ಸ್ವಲ್ಪ ಎಡಕ್ಕೆ ಚಲಿಸಿ'
            : 'ಸ್ವಲ್ಪ ಎಡಕ್ಕೆ ಚಲಿಸಿ';
      case NavLanguage.english:
        return hasRoad ? 'Slight left onto $road' : 'Slight left';
    }
  }

  static String _slightLeftShort(NavLanguage lang) {
    switch (lang) {
      case NavLanguage.tamil:
        return 'சற்று இடதுபுறம் செல்லவும்';
      case NavLanguage.hindi:
        return 'हल्का बाएं चलें';
      case NavLanguage.telugu:
        return 'స్వల్పంగా ఎడమవైపు వెళ్లండి';
      case NavLanguage.malayalam:
        return 'അല്പം ഇടത്തോട്ട് തിരിയുക';
      case NavLanguage.kannada:
        return 'ಸ್ವಲ್ಪ ಎಡಕ್ಕೆ ಚಲಿಸಿ';
      case NavLanguage.english:
        return 'Slight left';
    }
  }

  // --- Slight Right ---
  static String _slightRightInstruction(
    String road,
    bool hasRoad,
    NavLanguage lang,
  ) {
    switch (lang) {
      case NavLanguage.tamil:
        return hasRoad
            ? '$road-ல் சற்று வலதுபுறம் செல்லவும்'
            : 'சற்று வலதுபுறம் செல்லவும்';
      case NavLanguage.hindi:
        return hasRoad ? '$road पर हल्का दाएं चलें' : 'हल्का दाएं चलें';
      case NavLanguage.telugu:
        return hasRoad
            ? '$road వైపు స్వల్పంగా కుడివైపు వెళ్లండి'
            : 'స్వల్పంగా కుడివైపు వెళ్లండి';
      case NavLanguage.malayalam:
        return hasRoad
            ? '$road-ലേക്ക് അല്പം വലത്തോട്ട് തിരിയുക'
            : 'അല്പം വലത്തോട്ട് തിരിയുക';
      case NavLanguage.kannada:
        return hasRoad
            ? '$road ಕಡೆಗೆ ಸ್ವಲ್ಪ ಬಲಕ್ಕೆ ಚಲಿಸಿ'
            : 'ಸ್ವಲ್ಪ ಬಲಕ್ಕೆ ಚಲಿಸಿ';
      case NavLanguage.english:
        return hasRoad ? 'Slight right onto $road' : 'Slight right';
    }
  }

  static String _slightRightShort(NavLanguage lang) {
    switch (lang) {
      case NavLanguage.tamil:
        return 'சற்று வலதுபுறம் செல்லவும்';
      case NavLanguage.hindi:
        return 'हल्का दाएं चलें';
      case NavLanguage.telugu:
        return 'స్వల్పంగా కుడివైపు వెళ్లండి';
      case NavLanguage.malayalam:
        return 'അല്പം വലത്തോട്ട് തിരിയുക';
      case NavLanguage.kannada:
        return 'ಸ್ವಲ್ಪ ಬಲಕ್ಕೆ ಚಲಿಸಿ';
      case NavLanguage.english:
        return 'Slight right';
    }
  }

  // --- Sharp Left ---
  static String _sharpLeftInstruction(
    String road,
    bool hasRoad,
    NavLanguage lang,
  ) {
    switch (lang) {
      case NavLanguage.tamil:
        return hasRoad
            ? '$road-ல் கூர்மையான இடதுபுறம் திரும்பவும்'
            : 'கூர்மையான இடதுபுறம் திரும்பவும்';
      case NavLanguage.hindi:
        return hasRoad ? '$road पर तेज बाएं मुड़ें' : 'तेज बाएं मुड़ें';
      case NavLanguage.telugu:
        return hasRoad
            ? '$road వైపు తీవ్రంగా ఎడమవైపు తిరగండి'
            : 'తీవ్రంగా ఎడమవైపు తిరగండి';
      case NavLanguage.malayalam:
        return hasRoad
            ? '$road-ലേക്ക് തീവ്രമായി ഇടത്തോട്ട് തിരിയുക'
            : 'തീവ്രമായി ഇടത്തോട്ട് തിരിയുക';
      case NavLanguage.kannada:
        return hasRoad
            ? '$road ಕಡೆಗೆ ತೀಕ್ಷ್ಣವಾಗಿ ಎಡಕ್ಕೆ ತಿರುಗಿ'
            : 'ತೀಕ್ಷ್ಣವಾಗಿ ಎಡಕ್ಕೆ ತಿರುಗಿ';
      case NavLanguage.english:
        return hasRoad ? 'Sharp left onto $road' : 'Sharp left';
    }
  }

  static String _sharpLeftShort(NavLanguage lang) {
    switch (lang) {
      case NavLanguage.tamil:
        return 'கூர்மையான இடதுபுறம்';
      case NavLanguage.hindi:
        return 'तेज बाएं मुड़ें';
      case NavLanguage.telugu:
        return 'తీవ్రంగా ఎడమవైపు తిరగండి';
      case NavLanguage.malayalam:
        return 'തീവ്രമായി ഇടത്തോട്ട് തിരിയുക';
      case NavLanguage.kannada:
        return 'ತೀಕ್ಷ್ಣವಾಗಿ ಎಡಕ್ಕೆ ತಿರುಗಿ';
      case NavLanguage.english:
        return 'Sharp left';
    }
  }

  // --- Sharp Right ---
  static String _sharpRightInstruction(
    String road,
    bool hasRoad,
    NavLanguage lang,
  ) {
    switch (lang) {
      case NavLanguage.tamil:
        return hasRoad
            ? '$road-ல் கூர்மையான வலதுபுறம் திரும்பவும்'
            : 'கூர்மையான வலதுபுறம் திரும்பவும்';
      case NavLanguage.hindi:
        return hasRoad ? '$road पर तेज दाएं मुड़ें' : 'तेज दाएं मुड़ें';
      case NavLanguage.telugu:
        return hasRoad
            ? '$road వైపు తీవ్రంగా కుడివైపు తిరగండి'
            : 'తీవ్రంగా కుడివైపు తిరగండి';
      case NavLanguage.malayalam:
        return hasRoad
            ? '$road-ലേക്ക് തീവ്രമായി വലത്തോട്ട് തിരിയുക'
            : 'തീവ്രമായി വലത്തോട്ട് തിരിയുക';
      case NavLanguage.kannada:
        return hasRoad
            ? '$road ಕಡೆಗೆ ತೀಕ್ಷ್ಣವಾಗಿ ಬಲಕ್ಕೆ ತಿರುಗಿ'
            : 'ತೀಕ್ಷ್ಣವಾಗಿ ಬಲಕ್ಕೆ ತಿರುಗಿ';
      case NavLanguage.english:
        return hasRoad ? 'Sharp right onto $road' : 'Sharp right';
    }
  }

  static String _sharpRightShort(NavLanguage lang) {
    switch (lang) {
      case NavLanguage.tamil:
        return 'கூர்மையான வலதுபுறம்';
      case NavLanguage.hindi:
        return 'तेज दाएं मुड़ें';
      case NavLanguage.telugu:
        return 'తీవ్రంగా కుడివైపు తిరగండి';
      case NavLanguage.malayalam:
        return 'തീവ്രമായി വലത്തോട്ട് തിരിയുക';
      case NavLanguage.kannada:
        return 'ತೀಕ್ಷ್ಣವಾಗಿ ಬಲಕ್ಕೆ ತಿರುಗಿ';
      case NavLanguage.english:
        return 'Sharp right';
    }
  }

  // --- U-Turn ---
  static String _continueUturnInstruction(
    String road,
    bool hasRoad,
    NavLanguage lang,
  ) {
    switch (lang) {
      case NavLanguage.tamil:
        return hasRoad ? '$road-ல் யு-டர்ன் எடுக்கவும்' : 'யு-டர்ன் எடுக்கவும்';
      case NavLanguage.hindi:
        return hasRoad ? '$road पर यू-टर्न लें' : 'यू-टर्न लें';
      case NavLanguage.telugu:
        return hasRoad ? '$road లో యూ-టర్న్ తీసుకోండి' : 'యూ-టర్న్ తీసుకోండి';
      case NavLanguage.malayalam:
        return hasRoad ? '$road-ൽ യു-ടേൺ എടുക്കുക' : 'യു-ടേൺ എടുക്കുക';
      case NavLanguage.kannada:
        return hasRoad
            ? '$road ನಲ್ಲಿ ಯು-ಟರ್ನ್ ತೆಗೆದುಕೊಳ್ಳಿ'
            : 'ಯು-ಟರ್ನ್ ತೆಗೆದುಕೊಳ್ಳಿ';
      case NavLanguage.english:
        return hasRoad ? 'Make a U-turn on $road' : 'Make a U-turn';
    }
  }

  static String _uturnInstruction(String road, bool hasRoad, NavLanguage lang) {
    switch (lang) {
      case NavLanguage.tamil:
        return hasRoad ? '$road-ல் யு-டர்ன் எடுக்கவும்' : 'யு-டர்ன் எடுக்கவும்';
      case NavLanguage.hindi:
        return hasRoad ? '$road पर यू-टर्न लें' : 'यू-टर्न लें';
      case NavLanguage.telugu:
        return hasRoad ? '$road లో యూ-టర్న్ తీసుకోండి' : 'యూ-టర్న్ తీసుకోండి';
      case NavLanguage.malayalam:
        return hasRoad ? '$road-ൽ യു-ടേൺ എടുക്കുക' : 'യു-ടേൺ എടുക്കുക';
      case NavLanguage.kannada:
        return hasRoad
            ? '$road ನಲ್ಲಿ ಯು-ಟರ್ನ್ ತೆಗೆದುಕೊಳ್ಳಿ'
            : 'ಯು-ಟರ್ನ್ ತೆಗೆದುಕೊಳ್ಳಿ';
      case NavLanguage.english:
        return hasRoad ? 'Make a U-turn onto $road' : 'Make a U-turn';
    }
  }

  static String _uturnShort(NavLanguage lang) {
    switch (lang) {
      case NavLanguage.tamil:
        return 'யு-டர்ன் எடுக்கவும்';
      case NavLanguage.hindi:
        return 'यू-टर्न लें';
      case NavLanguage.telugu:
        return 'యూ-టర్న్ తీసుకోండి';
      case NavLanguage.malayalam:
        return 'യു-ടേൺ എടുക്കുക';
      case NavLanguage.kannada:
        return 'ಯು-ಟರ್ನ್ ತೆಗೆದುಕೊಳ್ಳಿ';
      case NavLanguage.english:
        return 'Make a U-turn';
    }
  }

  // --- Continue Straight ---
  static String _continueStraightInstruction(
    String road,
    bool hasRoad,
    NavLanguage lang,
  ) {
    switch (lang) {
      case NavLanguage.tamil:
        return hasRoad ? '$road-ல் நேராக செல்லவும்' : 'நேராக செல்லவும்';
      case NavLanguage.hindi:
        return hasRoad ? '$road पर सीधे चलें' : 'सीधे चलें';
      case NavLanguage.telugu:
        return hasRoad ? '$road లో నేరుగా వెళ్లండి' : 'నేరుగా వెళ్లండి';
      case NavLanguage.malayalam:
        return hasRoad ? '$road-ലൂടെ നേരെ പോവുക' : 'നേരെ പോവുക';
      case NavLanguage.kannada:
        return hasRoad
            ? '$road ನಲ್ಲಿ ನೇರವಾಗಿ ಮುಂದುವರಿಯಿರಿ'
            : 'ನೇರವಾಗಿ ಮುಂದುವರಿಯಿರಿ';
      case NavLanguage.english:
        return hasRoad ? 'Continue straight on $road' : 'Continue straight';
    }
  }

  static String _continueStraightShort(NavLanguage lang) {
    switch (lang) {
      case NavLanguage.tamil:
        return 'நேராக செல்லவும்';
      case NavLanguage.hindi:
        return 'सीधे चलें';
      case NavLanguage.telugu:
        return 'నేరుగా వెళ్లండి';
      case NavLanguage.malayalam:
        return 'നേരെ പോവുക';
      case NavLanguage.kannada:
        return 'ನೇರವಾಗಿ ಮುಂದುವರಿಯಿರಿ';
      case NavLanguage.english:
        return 'Continue straight';
    }
  }

  // --- Roundabout Exit ---
  static String _roundaboutExitInstruction(
    int exitNumber,
    String road,
    bool hasRoad,
    NavLanguage lang,
  ) {
    switch (lang) {
      case NavLanguage.tamil:
        return hasRoad
            ? 'வட்டச்சாலையில் வெளியேறு $exitNumber-ல் $road-ல் செல்லவும்'
            : 'வட்டச்சாலையில் வெளியேறு $exitNumber-ல் செல்லவும்';
      case NavLanguage.hindi:
        return hasRoad
            ? 'गोलचक्कर पर निकास $exitNumber लेकर $road पर जाएं'
            : 'गोलचक्कर पर निकास $exitNumber लें';
      case NavLanguage.telugu:
        return hasRoad
            ? 'రౌండ్‌అబౌట్ వద్ద ఎగ్జిట్ $exitNumber తీసుకొని $road లోకి వెళ్లండి'
            : 'రౌండ్‌అబౌట్ వద్ద ఎగ్జిట్ $exitNumber తీసుకోండి';
      case NavLanguage.malayalam:
        return hasRoad
            ? 'റൗണ്ട് എബൗട്ടിൽ നിന്ന് എക്സിറ്റ് $exitNumber വഴി $road-ലേക്ക് പോവുക'
            : 'റൗണ്ട് എബൗട്ടിൽ നിന്ന് എക്സിറ്റ് $exitNumber എടുക്കുക';
      case NavLanguage.kannada:
        return hasRoad
            ? 'ರೌಂಡ್‌ಅಬೌಟ್‌ನಲ್ಲಿ ಎಕ್ಸಿಟ್ $exitNumber ತೆಗೆದುಕೊಂಡು $road ಗೆ ತೆರಳಿ'
            : 'ರೌಂಡ್‌ಅಬೌಟ್‌ನಲ್ಲಿ ಎಕ್ಸಿಟ್ $exitNumber ತೆಗೆದುಕೊಳ್ಳಿ';
      case NavLanguage.english:
        return hasRoad
            ? 'At the roundabout, take exit $exitNumber onto $road'
            : 'At the roundabout, take exit $exitNumber';
    }
  }

  static String _roundaboutExitShort(int exitNumber, NavLanguage lang) {
    switch (lang) {
      case NavLanguage.tamil:
        return 'வெளியேறு $exitNumber-ல் செல்லவும்';
      case NavLanguage.hindi:
        return 'निकास $exitNumber लें';
      case NavLanguage.telugu:
        return 'ఎగ్జిట్ $exitNumber తీసుకోండి';
      case NavLanguage.malayalam:
        return 'എക്സിറ്റ് $exitNumber എടുക്കുക';
      case NavLanguage.kannada:
        return 'ಎಕ್ಸಿಟ್ $exitNumber ತೆಗೆದುಕೊಳ್ಳಿ';
      case NavLanguage.english:
        return 'Take exit $exitNumber';
    }
  }

  // --- Roundabout Enter ---
  static String _roundaboutEnterInstruction(
    String road,
    bool hasRoad,
    NavLanguage lang,
  ) {
    switch (lang) {
      case NavLanguage.tamil:
        return hasRoad
            ? '$road நோக்கி வட்டச்சாலையில் நுழையவும்'
            : 'வட்டச்சாலையில் நுழையவும்';
      case NavLanguage.hindi:
        return hasRoad
            ? '$road की ओर गोलचक्कर में प्रवेश करें'
            : 'गोलचक्कर में प्रवेश करें';
      case NavLanguage.telugu:
        return hasRoad
            ? '$road వైపు రౌండ్‌అబౌట్ లోకి వెళ్లండి'
            : 'రౌండ్‌అబౌట్ లోకి వెళ్లండి';
      case NavLanguage.malayalam:
        return hasRoad
            ? '$road-ലേക്ക് റൗണ്ട് എബൗട്ടിലൂടെ പ്രവേശിക്കുക'
            : 'റൗണ്ട് എബൗട്ടിലേക്ക് പ്രവേശിക്കുക';
      case NavLanguage.kannada:
        return hasRoad
            ? '$road ಕಡೆಗೆ ರೌಂಡ್‌ಅಬೌಟ್‌ಗೆ ಪ್ರವೇಶಿಸಿ'
            : 'ರೌಂಡ್‌ಅಬೌಟ್‌ಗೆ ಪ್ರವೇಶಿಸಿ';
      case NavLanguage.english:
        return hasRoad
            ? 'Enter the roundabout toward $road'
            : 'Enter the roundabout';
    }
  }

  static String _roundaboutEnterShort(NavLanguage lang) {
    switch (lang) {
      case NavLanguage.tamil:
        return 'வட்டச்சாலையில் நுழையவும்';
      case NavLanguage.hindi:
        return 'गोलचक्कर में प्रवेश करें';
      case NavLanguage.telugu:
        return 'రౌండ్‌అబౌట్ లోకి వెళ్లండి';
      case NavLanguage.malayalam:
        return 'റൗണ്ട് എബൗട്ടിലേക്ക് പ്രവേശിക്കുക';
      case NavLanguage.kannada:
        return 'ರೌಂಡ್‌ಅಬೌಟ್‌ಗೆ ಪ್ರವೇಶಿಸಿ';
      case NavLanguage.english:
        return 'Enter roundabout';
    }
  }

  // --- Roundabout Turn ---
  static String _roundaboutTurnInstruction(
    String? modifier,
    String road,
    bool hasRoad,
    NavLanguage lang,
  ) {
    final modStr = modifier != null ? ' $modifier' : '';
    switch (lang) {
      case NavLanguage.tamil:
        return hasRoad
            ? 'வட்டச்சாலையில்$modStr $road-ல் திரும்பவும்'
            : 'வட்டச்சாலையில் திரும்பவும்';
      case NavLanguage.hindi:
        return hasRoad
            ? 'गोलचक्कर पर$modStr $road पर मुड़ें'
            : 'गोलचक्कर पर मुड़ें';
      case NavLanguage.telugu:
        return hasRoad
            ? 'రౌండ్‌అబౌట్ వద్ద$modStr $road లోకి తిరగండి'
            : 'రౌండ్‌అబౌట్ వద్ద తిరగండి';
      case NavLanguage.malayalam:
        return hasRoad
            ? 'റൗണ്ട് എബൗട്ടിൽ$modStr $road-ലേക്ക് തിരിയുക'
            : 'റൗണ്ട് എബൗട്ടിൽ തിരിയുക';
      case NavLanguage.kannada:
        return hasRoad
            ? 'ರೌಂಡ್‌ಅಬೌಟ್‌ನಲ್ಲಿ$modStr $road ಕಡೆಗೆ ತಿರುಗಿ'
            : 'ರೌಂಡ್‌ಅಬೌಟ್‌ನಲ್ಲಿ ತಿರುಗಿ';
      case NavLanguage.english:
        return hasRoad
            ? 'At the roundabout, turn$modStr onto $road'
            : 'At the roundabout, turn$modStr';
    }
  }

  static String _roundaboutTurnShort(String? modifier, NavLanguage lang) {
    switch (lang) {
      case NavLanguage.tamil:
        return 'வட்டச்சாலையில் திரும்பவும்';
      case NavLanguage.hindi:
        return 'गोलचक्कर पर मुड़ें';
      case NavLanguage.telugu:
        return 'రౌండ్‌అబౌట్ వద్ద తిరగండి';
      case NavLanguage.malayalam:
        return 'റൗണ്ട് എബൗട്ടിൽ തിരിയുക';
      case NavLanguage.kannada:
        return 'ರೌಂಡ್‌ಅಬೌಟ್‌ನಲ್ಲಿ ತಿರುಗಿ';
      case NavLanguage.english:
        return modifier != null ? 'Turn $modifier' : 'Turn at roundabout';
    }
  }

  // --- Fork Left ---
  static String _forkLeftInstruction(
    String road,
    bool hasRoad,
    NavLanguage lang,
  ) {
    switch (lang) {
      case NavLanguage.tamil:
        return hasRoad
            ? 'பிரிவில் இடதுபுறம் $road-ல் செல்லவும்'
            : 'பிரிவில் இடதுபுறம் செல்லவும்';
      case NavLanguage.hindi:
        return hasRoad
            ? 'कांटे पर बाएं रहकर $road पर जाएं'
            : 'कांटे पर बाएं रहें';
      case NavLanguage.telugu:
        return hasRoad
            ? 'కవలకు వద్ద ఎడమవైపు $road లోకి వెళ్లండి'
            : 'ఎడమవైపు కొనసాగండి';
      case NavLanguage.malayalam:
        return hasRoad
            ? 'ഇടതുവശം ചേർന്ന് $road-ലേക്ക് പോവുക'
            : 'ഇടതുവശം ചേർന്ന് പോവുക';
      case NavLanguage.kannada:
        return hasRoad
            ? 'ಕವಲಿನಲ್ಲಿ ಎಡಕ್ಕೆ ಮುಂದುವರಿದು $road ಗೆ ತೆರಳಿ'
            : 'ಎಡಕ್ಕೆ ಮುಂದುವರಿಯಿರಿ';
      case NavLanguage.english:
        return hasRoad
            ? 'Keep left at the fork onto $road'
            : 'Keep left at the fork';
    }
  }

  static String _forkLeftShort(NavLanguage lang) {
    switch (lang) {
      case NavLanguage.tamil:
        return 'இடதுபுறம் செல்லவும்';
      case NavLanguage.hindi:
        return 'बाएं रहें';
      case NavLanguage.telugu:
        return 'ఎడమవైపు కొనసాగండి';
      case NavLanguage.malayalam:
        return 'ഇടതുവശം ചേരുക';
      case NavLanguage.kannada:
        return 'ಎಡಕ್ಕೆ ಮುಂದುವರಿಯಿರಿ';
      case NavLanguage.english:
        return 'Keep left';
    }
  }

  // --- Fork Right ---
  static String _forkRightInstruction(
    String road,
    bool hasRoad,
    NavLanguage lang,
  ) {
    switch (lang) {
      case NavLanguage.tamil:
        return hasRoad
            ? 'பிரிவில் வலதுபுறம் $road-ல் செல்லவும்'
            : 'பிரிவில் வலதுபுறம் செல்லவும்';
      case NavLanguage.hindi:
        return hasRoad
            ? 'कांटे पर दाएं रहकर $road पर जाएं'
            : 'कांटे पर दाएं रहें';
      case NavLanguage.telugu:
        return hasRoad
            ? 'కవలకు వద్ద కుడివైపు $road లోకి వెళ్లండి'
            : 'కుడివైపు కొనసాగండి';
      case NavLanguage.malayalam:
        return hasRoad
            ? 'വലതുവശം ചേർന്ന് $road-ലേക്ക് പോവുക'
            : 'വലതുവശം ചേർന്ന് പോവുക';
      case NavLanguage.kannada:
        return hasRoad
            ? 'ಕವಲಿನಲ್ಲಿ ಬಲಕ್ಕೆ ಮುಂದುವರಿದು $road ಗೆ ತೆರಳಿ'
            : 'ಬಲಕ್ಕೆ ಮುಂದುವರಿಯಿರಿ';
      case NavLanguage.english:
        return hasRoad
            ? 'Keep right at the fork onto $road'
            : 'Keep right at the fork';
    }
  }

  static String _forkRightShort(NavLanguage lang) {
    switch (lang) {
      case NavLanguage.tamil:
        return 'வலதுபுறம் செல்லவும்';
      case NavLanguage.hindi:
        return 'दाएं रहें';
      case NavLanguage.telugu:
        return 'కుడివైపు కొనసాగండి';
      case NavLanguage.malayalam:
        return 'വലതുവശം ചേരുക';
      case NavLanguage.kannada:
        return 'ಬಲಕ್ಕೆ ಮುಂದುವರಿಯಿರಿ';
      case NavLanguage.english:
        return 'Keep right';
    }
  }

  // --- Fork Generic ---
  static String _forkGenericInstruction(
    String road,
    bool hasRoad,
    NavLanguage lang,
  ) {
    switch (lang) {
      case NavLanguage.tamil:
        return hasRoad
            ? 'பிரிவில் $road வழியே செல்லவும்'
            : 'பிரிவில் தொடர்ந்து செல்லவும்';
      case NavLanguage.hindi:
        return hasRoad ? 'कांटे पर $road पर जाएं' : 'कांटे पर आगे बढ़ें';
      case NavLanguage.telugu:
        return hasRoad
            ? 'కవలకు వద్ద $road లోకి వెళ్లండి'
            : 'కవలకు వద్ద కొనసాగండి';
      case NavLanguage.malayalam:
        return hasRoad
            ? 'ഫോർക്കിൽ നിന്ന് $road-ലേക്ക് പോവുക'
            : 'ഫോർക്കിൽ തുടരുക';
      case NavLanguage.kannada:
        return hasRoad
            ? 'ಕವಲಿನಲ್ಲಿ $road ಕಡೆಗೆ ಸಾಗಿ'
            : 'ಕವಲಿನಲ್ಲಿ ಮುಂದುವರಿಯಿರಿ';
      case NavLanguage.english:
        return hasRoad ? 'Follow the fork onto $road' : 'Follow the fork';
    }
  }

  static String _forkGenericShort(NavLanguage lang) {
    switch (lang) {
      case NavLanguage.tamil:
        return 'பிரிவில் செல்லவும்';
      case NavLanguage.hindi:
        return 'कांटे पर जाएं';
      case NavLanguage.telugu:
        return 'కవలకు వద్ద వెళ్లండి';
      case NavLanguage.malayalam:
        return 'ഫോർക്കിൽ പോവുക';
      case NavLanguage.kannada:
        return 'ಕವಲಿನಲ್ಲಿ ಸಾಗಿ';
      case NavLanguage.english:
        return 'Follow fork';
    }
  }

  // --- Merge ---
  static String _mergeInstruction(String road, bool hasRoad, NavLanguage lang) {
    switch (lang) {
      case NavLanguage.tamil:
        return hasRoad ? '$road-ல் இணையவும்' : 'சாலையில் இணையவும்';
      case NavLanguage.hindi:
        return hasRoad ? '$road में मिलें' : 'मार्ग में मिलें';
      case NavLanguage.telugu:
        return hasRoad ? '$road లో విలీనం కావండి' : 'విలీనం కావండి';
      case NavLanguage.malayalam:
        return hasRoad ? '$road-ലേക്ക് ചേരുക' : 'ചേരുക';
      case NavLanguage.kannada:
        return hasRoad ? '$road ಗೆ ವಿಲೀನವಾಗಿ' : 'ವಿಲೀನವಾಗಿ';
      case NavLanguage.english:
        return hasRoad ? 'Merge onto $road' : 'Merge';
    }
  }

  static String _mergeShort(NavLanguage lang) {
    switch (lang) {
      case NavLanguage.tamil:
        return 'இணையவும்';
      case NavLanguage.hindi:
        return 'मिलें';
      case NavLanguage.telugu:
        return 'విలీనం';
      case NavLanguage.malayalam:
        return 'ചേരുക';
      case NavLanguage.kannada:
        return 'ವಿಲೀನವಾಗಿ';
      case NavLanguage.english:
        return 'Merge';
    }
  }

  // --- On Ramp ---
  static String _onRampInstruction(
    String road,
    bool hasRoad,
    NavLanguage lang,
  ) {
    switch (lang) {
      case NavLanguage.tamil:
        return hasRoad
            ? '$road சாய்வுபாதையில் செல்லவும்'
            : 'சாய்வுபாதையில் செல்லவும்';
      case NavLanguage.hindi:
        return hasRoad ? '$road के लिए रैंप लें' : 'रैंप लें';
      case NavLanguage.telugu:
        return hasRoad ? '$road వైపు ర్యాంప్ తీసుకోండి' : 'ర్యాంప్ తీసుకోండి';
      case NavLanguage.malayalam:
        return hasRoad ? '$road-ലേക്ക് റാംപ് എടുക്കുക' : 'റാംപ് എടുക്കുക';
      case NavLanguage.kannada:
        return hasRoad
            ? '$road ಗೆ ರ್ಯಾಂಪ್ ತೆಗೆದುಕೊಳ್ಳಿ'
            : 'ರ್ಯಾಂಪ್ ತೆಗೆದುಕೊಳ್ಳಿ';
      case NavLanguage.english:
        return hasRoad ? 'Take the ramp onto $road' : 'Take the ramp';
    }
  }

  static String _onRampShort(NavLanguage lang) {
    switch (lang) {
      case NavLanguage.tamil:
        return 'சாய்வுபாதை';
      case NavLanguage.hindi:
        return 'रैंप लें';
      case NavLanguage.telugu:
        return 'ర్యాంప్ తీసుకోండి';
      case NavLanguage.malayalam:
        return 'റാംപ് എടുക്കുക';
      case NavLanguage.kannada:
        return 'ರ್ಯಾಂಪ್ ತೆಗೆದುಕೊಳ್ಳಿ';
      case NavLanguage.english:
        return 'Take ramp';
    }
  }

  // --- Off Ramp ---
  static String _offRampInstruction(
    String road,
    bool hasRoad,
    NavLanguage lang,
  ) {
    switch (lang) {
      case NavLanguage.tamil:
        return hasRoad
            ? '$road வெளியேறும் வழியில் செல்லவும்'
            : 'வெளியேறும் வழியில் செல்லவும்';
      case NavLanguage.hindi:
        return hasRoad ? '$road के लिए निकास लें' : 'निकास लें';
      case NavLanguage.telugu:
        return hasRoad ? '$road ఎగ్జిట్ తీసుకోండి' : 'ఎగ్జిట్ తీసుకోండి';
      case NavLanguage.malayalam:
        return hasRoad
            ? '$road-ലേക്കുള്ള എക്സിറ്റ് എടുക്കുക'
            : 'എക്സിറ്റ് എടുക്കുക';
      case NavLanguage.kannada:
        return hasRoad
            ? '$road ಗೆ ನಿರ್ಗಮನ ತೆಗೆದುಕೊಳ್ಳಿ'
            : 'ನಿರ್ಗಮನ ತೆಗೆದುಕೊಳ್ಳಿ';
      case NavLanguage.english:
        return hasRoad ? 'Take the exit onto $road' : 'Take the exit';
    }
  }

  static String _offRampShort(NavLanguage lang) {
    switch (lang) {
      case NavLanguage.tamil:
        return 'வெளியேறும் வழி';
      case NavLanguage.hindi:
        return 'निकास लें';
      case NavLanguage.telugu:
        return 'ఎగ్జిట్ తీసుకోండి';
      case NavLanguage.malayalam:
        return 'എക്സിറ്റ് എടുക്കുക';
      case NavLanguage.kannada:
        return 'ನಿರ್ಗಮನ ತೆಗೆದುಕೊಳ್ಳಿ';
      case NavLanguage.english:
        return 'Take exit';
    }
  }

  // --- Continue / New Name ---
  static String _continueInstruction(
    String road,
    bool hasRoad,
    NavLanguage lang,
  ) {
    switch (lang) {
      case NavLanguage.tamil:
        return hasRoad ? '$road-ல் தொடர்ந்து செல்லவும்' : 'தொடர்ந்து செல்லவும்';
      case NavLanguage.hindi:
        return hasRoad ? '$road पर आगे बढ़ें' : 'आगे बढ़ें';
      case NavLanguage.telugu:
        return hasRoad ? '$road లో కొనసాగించండి' : 'కొనసాగించండి';
      case NavLanguage.malayalam:
        return hasRoad ? '$road-ലൂടെ തുടരുക' : 'തുടരുക';
      case NavLanguage.kannada:
        return hasRoad ? '$road ನಲ್ಲಿ ಮುಂದುವರಿಯಿರಿ' : 'ಮುಂದುವರಿಯಿರಿ';
      case NavLanguage.english:
        return hasRoad ? 'Continue onto $road' : 'Continue on route';
    }
  }

  static String _continueShort(NavLanguage lang) {
    switch (lang) {
      case NavLanguage.tamil:
        return 'தொடர்ந்து செல்லவும்';
      case NavLanguage.hindi:
        return 'आगे बढ़ें';
      case NavLanguage.telugu:
        return 'కొనసాగించండి';
      case NavLanguage.malayalam:
        return 'തുടരുക';
      case NavLanguage.kannada:
        return 'ಮುಂದುವರಿಯಿರಿ';
      case NavLanguage.english:
        return 'Continue';
    }
  }

  // --- Default ---
  static String _defaultInstruction(
    String road,
    bool hasRoad,
    NavLanguage lang,
  ) {
    switch (lang) {
      case NavLanguage.tamil:
        return hasRoad
            ? '$road-ல் தொடர்ந்து செல்லவும்'
            : 'வழியைப் பின்பற்றவும்';
      case NavLanguage.hindi:
        return hasRoad ? '$road पर आगे बढ़ें' : 'हाइलाइट किए गए मार्ग पर चलें';
      case NavLanguage.telugu:
        return hasRoad ? '$road లో కొనసాగించండి' : 'రూట్ ను అనుసరించండి';
      case NavLanguage.malayalam:
        return hasRoad ? '$road-ലൂടെ തുടരുക' : 'റൂട്ട് പിന്തുടരുക';
      case NavLanguage.kannada:
        return hasRoad ? '$road ನಲ್ಲಿ ಮುಂದುವರಿಯಿರಿ' : 'ಮಾರ್ಗವನ್ನು ಅನುಸರಿಸಿ';
      case NavLanguage.english:
        return hasRoad ? 'Continue onto $road' : 'Follow the highlighted route';
    }
  }

  // ==========================================
  // VOICE ANNOUNCEMENT GENERATOR
  // ==========================================
  static String generateVoiceAnnouncement({
    required RouteStep step,
    required AnnouncementStage stage,
    required double distanceMeters,
    required NavLanguage lang,
  }) {
    if (stage == AnnouncementStage.stageArrived) {
      return getDestinationArrivalAnnouncement(lang);
    }

    if (step.maneuverType == 'arrive') {
      final useFixed500Arrive =
          stage == AnnouncementStage.stage500m &&
          distanceMeters >= 450 &&
          distanceMeters <= 550;
      final arriveDist = formatSpeechDistance(distanceMeters, lang: lang);
      switch (stage) {
        case AnnouncementStage.stage500m:
          switch (lang) {
            case NavLanguage.tamil:
              return useFixed500Arrive
                  ? '500 மீட்டரில் உங்கள் இலக்கை அடைவீர்கள்.'
                  : '$arriveDist தொலைவில் உங்கள் இலக்கை அடைவீர்கள்.';
            case NavLanguage.hindi:
              return useFixed500Arrive
                  ? '500 मीटर में आप अपने गंतव्य पर पहुंच जाएंगे।'
                  : '$arriveDist में आप अपने गंतव्य पर पहुंच जाएंगे।';
            case NavLanguage.telugu:
              return useFixed500Arrive
                  ? '500 మీటర్లలో మీరు మీ గమ్యాన్ని చేరుకుంటారు.'
                  : '$arriveDistలో మీరు మీ గమ్యాన్ని చేరుకుంటారు.';
            case NavLanguage.malayalam:
              return useFixed500Arrive
                  ? '500 മീറ്ററിൽ നിങ്ങൾ ലക്ഷ്യസ്ഥാനത്ത് എത്തും.'
                  : '$arriveDist അകലെ നിങ്ങൾ ലക്ഷ്യസ്ഥാനത്ത് എത്തും.';
            case NavLanguage.kannada:
              return useFixed500Arrive
                  ? '500 ಮೀಟರ್‌ಗಳಲ್ಲಿ ನಿಮ್ಮ ಗಮ್ಯಸ್ಥಾನ ತಲುಪುತ್ತೀರಿ.'
                  : '$arriveDist ಮುಂದೆ ನಿಮ್ಮ ಗಮ್ಯಸ್ಥಾನ ತಲುಪುತ್ತೀರಿ.';
            case NavLanguage.english:
              return useFixed500Arrive
                  ? 'In 500 metres, you will arrive at your destination.'
                  : 'In $arriveDist, you will arrive at your destination.';
          }
        case AnnouncementStage.stage150m:
          switch (lang) {
            case NavLanguage.tamil:
              return 'நீங்கள் விரைவில் இலக்கை அடைந்துவிடுவீர்கள்.';
            case NavLanguage.hindi:
              return 'आप अपने गंतव्य के करीब हैं।';
            case NavLanguage.telugu:
              return 'మీరు మీ గమ్యస్థానానికి చేరువలో ఉన్నారు.';
            case NavLanguage.malayalam:
              return 'നിങ്ങൾ ലക്ഷ്യസ്ഥാനത്തിന് അടുത്താണ്.';
            case NavLanguage.kannada:
              return 'ನೀವು ನಿಮ್ಮ ಗಮ್ಯಸ್ಥಾನದ ಸಮೀಪದಲ್ಲಿದ್ದೀರಿ.';
            case NavLanguage.english:
              return 'You are almost at your destination.';
          }
        case AnnouncementStage.stageNow:
        case AnnouncementStage.stageArrived:
          return getDestinationArrivalAnnouncement(lang);
        default:
          if (distanceMeters > 40) {
            return getDestinationDistanceAnnouncement(distanceMeters, lang);
          }
          switch (lang) {
            case NavLanguage.tamil:
              return 'இலக்கை நோக்கித் தொடரவும்.';
            case NavLanguage.hindi:
              return 'गंतव्य की ओर जारी रखें।';
            case NavLanguage.telugu:
              return 'గమ్యస్థానానికి కొనసాగించండి.';
            case NavLanguage.malayalam:
              return 'ലക്ഷ്യസ്ഥാനത്തേക്ക് തുടരുക.';
            case NavLanguage.kannada:
              return 'ಗಮ್ಯಸ್ಥಾನಕ್ಕೆ ಮುಂದುವರಿಯಿರಿ.';
            case NavLanguage.english:
              return 'Continue to destination.';
          }
      }
    }

    // Standard turn / maneuver announcement
    final actionFull = step.localizedInstruction(lang);
    final actionShort = step.localizedShortInstruction(lang);
    final useFixed500Turn =
        stage == AnnouncementStage.stage500m &&
        distanceMeters >= 450 &&
        distanceMeters <= 550;
    final spokenDist = formatSpeechDistance(distanceMeters, lang: lang);

    switch (lang) {
      case NavLanguage.tamil:
        switch (stage) {
          case AnnouncementStage.stage500m:
            return useFixed500Turn
                ? '500 மீட்டரில் $actionFull.'
                : '$spokenDist தொலைவில் $actionFull.';
          case AnnouncementStage.stage150m:
            return 'முன்னால் $actionFull.';
          case AnnouncementStage.stageNow:
            return 'இப்போது $actionFull.';
          default:
            return distanceMeters > 40
                ? '$spokenDist தொலைவில் $actionFull.'
                : '$actionFull.';
        }

      case NavLanguage.hindi:
        switch (stage) {
          case AnnouncementStage.stage500m:
            return useFixed500Turn
                ? '500 मीटर में $actionFull।'
                : '$spokenDist में $actionFull।';
          case AnnouncementStage.stage150m:
            return 'आगे $actionFull।';
          case AnnouncementStage.stageNow:
            return 'अब $actionFull।';
          default:
            return distanceMeters > 40
                ? '$spokenDist में $actionFull।'
                : '$actionFull।';
        }

      case NavLanguage.telugu:
        switch (stage) {
          case AnnouncementStage.stage500m:
            return useFixed500Turn
                ? '500 మీటర్లలో $actionFull.'
                : '$spokenDistలో $actionFull.';
          case AnnouncementStage.stage150m:
            return 'ముందుగా $actionFull.';
          case AnnouncementStage.stageNow:
            return 'ఇప్పుడు $actionFull.';
          default:
            return distanceMeters > 40
                ? '$spokenDistలో $actionFull.'
                : '$actionFull.';
        }

      case NavLanguage.malayalam:
        switch (stage) {
          case AnnouncementStage.stage500m:
            return useFixed500Turn
                ? '500 മീറ്ററിൽ $actionFull.'
                : '$spokenDist അകലെ $actionFull.';
          case AnnouncementStage.stage150m:
            return 'മുന്നോട്ട് $actionFull.';
          case AnnouncementStage.stageNow:
            return 'ഇപ്പോൾ $actionFull.';
          default:
            return distanceMeters > 40
                ? '$spokenDist അകലെ $actionFull.'
                : '$actionFull.';
        }

      case NavLanguage.kannada:
        switch (stage) {
          case AnnouncementStage.stage500m:
            return useFixed500Turn
                ? '500 ಮೀಟರ್‌ಗಳಲ್ಲಿ $actionFull.'
                : '$spokenDist ಮುಂದೆ $actionFull.';
          case AnnouncementStage.stage150m:
            return 'ಮುಂದೆ $actionFull.';
          case AnnouncementStage.stageNow:
            return 'ಈಗ $actionFull.';
          default:
            return distanceMeters > 40
                ? '$spokenDist ಮುಂದೆ $actionFull.'
                : '$actionFull.';
        }

      case NavLanguage.english:
        final hasRoad = step.roadName.isNotEmpty;
        final roadSuffix = hasRoad ? ' onto ${step.roadName}' : '';
        switch (stage) {
          case AnnouncementStage.stage500m:
            return useFixed500Turn
                ? 'In 500 metres, ${actionShort.toLowerCase()}$roadSuffix.'
                : 'In $spokenDist, ${actionShort.toLowerCase()}$roadSuffix.';
          case AnnouncementStage.stage150m:
            return '$actionShort ahead$roadSuffix.';
          case AnnouncementStage.stageNow:
            return '$actionShort now$roadSuffix.';
          default:
            return distanceMeters > 40
                ? 'In $spokenDist, ${actionShort.toLowerCase()}$roadSuffix.'
                : '$actionShort$roadSuffix.';
        }
    }
  }

  static String getDestinationArrivalAnnouncement(NavLanguage lang) {
    switch (lang) {
      case NavLanguage.tamil:
        return 'நீங்கள் உங்கள் இலக்கை அடைந்துவிட்டீர்கள்.';
      case NavLanguage.hindi:
        return 'आप अपने गंतव्य पर पहुंच गए हैं।';
      case NavLanguage.telugu:
        return 'మీరు మీ గమ్యాన్ని చేరుకున్నారు.';
      case NavLanguage.malayalam:
        return 'നിങ്ങൾ ലക്ഷ്യസ്ഥാനത്ത് എത്തിച്ചേർന്നു.';
      case NavLanguage.kannada:
        return 'ನೀವು ನಿಮ್ಮ ಗಮ್ಯಸ್ಥಾನವನ್ನು ತಲುಪಿದ್ದೀರಿ.';
      case NavLanguage.english:
        return 'You have arrived at your destination.';
    }
  }

  // --- Visual Card Helpers ---
  static String getMainInstruction({
    required RouteStep? currentStep,
    required bool isOffRoute,
    required bool isDestinationReached,
    required NavLanguage lang,
  }) {
    if (isOffRoute) {
      switch (lang) {
        case NavLanguage.tamil:
          return 'வழியை விட்டு விலகிவிட்டீர்கள்';
        case NavLanguage.hindi:
          return 'मार्ग से बाहर';
        case NavLanguage.telugu:
          return 'రూట్ నుండి బయటపడ్డారు';
        case NavLanguage.malayalam:
          return 'റൂട്ട് മാറി സഞ്ചരിക്കുന്നു';
        case NavLanguage.kannada:
          return 'ಮಾರ್ಗ ತಪ್ಪಿದ್ದೀರಿ';
        case NavLanguage.english:
          return 'Off Route';
      }
    }

    if (isDestinationReached) {
      switch (lang) {
        case NavLanguage.tamil:
          return 'இலக்கை அடைந்துவிட்டீர்கள்';
        case NavLanguage.hindi:
          return 'गंतव्य पर पहुंचे';
        case NavLanguage.telugu:
          return 'గమ్యస్థానం చేరుకున్నారు';
        case NavLanguage.malayalam:
          return 'ലക്ഷ്യസ്ഥാനത്ത് എത്തിച്ചേർന്നു';
        case NavLanguage.kannada:
          return 'ಗಮ್ಯಸ್ಥಾನ ತಲುಪಿದ್ದೀರಿ';
        case NavLanguage.english:
          return 'Destination Reached';
      }
    }

    return currentStep?.localizedShortInstruction(lang).toUpperCase() ??
        (lang == NavLanguage.tamil ? 'நேராக செல்லவும்' : 'CONTINUE STRAIGHT');
  }

  static String getSubDetails({
    required RouteStep? currentStep,
    required bool isOffRoute,
    required double? offRouteDistanceMeters,
    required bool isDestinationReached,
    required NavLanguage lang,
  }) {
    if (isOffRoute) {
      final dist = offRouteDistanceMeters?.round() ?? 50;
      switch (lang) {
        case NavLanguage.tamil:
          return '$dist மீ தொலைவில் · மீண்டும் இணைய திரும்பவும்';
        case NavLanguage.hindi:
          return '$dist मीटर दूर · वापस जुड़ने के लिए मुड़ें';
        case NavLanguage.telugu:
          return '$dist మీ దూరంలో · తిరిగి చేరడానికి తిరగండి';
        case NavLanguage.malayalam:
          return '$dist മീറ്റർ അകലെ · തിരികെ ചേരാൻ തിരിയുക';
        case NavLanguage.kannada:
          return '$dist ಮೀ ದೂರ · ಮತ್ತೆ ಸೇರಲು ತಿರುಗಿ';
        case NavLanguage.english:
          return '$dist m away · Turn around to rejoin';
      }
    }

    if (isDestinationReached) {
      switch (lang) {
        case NavLanguage.tamil:
          return 'நீங்கள் உங்கள் இலக்கை அடைந்துவிட்டீர்கள்';
        case NavLanguage.hindi:
          return 'आप अपने गंतव्य पर पहुंच गए हैं';
        case NavLanguage.telugu:
          return 'మీరు మీ గమ్యాన్ని చేరుకున్నారు';
        case NavLanguage.malayalam:
          return 'നിങ്ങൾ ലക്ഷ്യസ്ഥാനത്ത് എത്തിച്ചേർന്നു';
        case NavLanguage.kannada:
          return 'ನೀವು ನಿಮ್ಮ ಗಮ್ಯಸ್ಥಾನವನ್ನು ತಲುಪಿದ್ದೀರಿ';
        case NavLanguage.english:
          return 'You have reached your destination';
      }
    }

    if (currentStep != null && currentStep.roadName.isNotEmpty) {
      switch (lang) {
        case NavLanguage.tamil:
          return '${currentStep.roadName}-ல் செல்லவும்';
        case NavLanguage.hindi:
          return '${currentStep.roadName} पर जाएं';
        case NavLanguage.telugu:
          return '${currentStep.roadName} వైపు వెళ్లండి';
        case NavLanguage.malayalam:
          return '${currentStep.roadName}-ലേക്ക് പോവുക';
        case NavLanguage.kannada:
          return '${currentStep.roadName} ಕಡೆಗೆ ತೆರಳಿ';
        case NavLanguage.english:
          return 'onto ${currentStep.roadName}';
      }
    }

    return currentStep?.localizedInstruction(lang) ??
        (lang == NavLanguage.tamil
            ? 'வழியைப் பின்பற்றவும்'
            : 'Follow the highlighted corridor');
  }

  static String getThenPrefix(NavLanguage lang) {
    switch (lang) {
      case NavLanguage.tamil:
        return 'அடுத்து: ';
      case NavLanguage.hindi:
        return 'फिर: ';
      case NavLanguage.telugu:
        return 'తరువాత: ';
      case NavLanguage.malayalam:
        return 'തുടർന്ന്: ';
      case NavLanguage.kannada:
        return 'ನಂತರ: ';
      case NavLanguage.english:
        return 'Then: ';
    }
  }

  static String getVoiceUnavailableMessage(NavLanguage lang) {
    switch (lang) {
      case NavLanguage.tamil:
        return 'தமிழ் குரல் கிடைக்கவில்லை (காட்சி வழி காட்டுதல் தொடரும்)';
      case NavLanguage.hindi:
        return 'हिन्दी आवाज़ उपलब्ध नहीं है (दृश्य मार्गदर्शन सक्रिय)';
      case NavLanguage.telugu:
        return 'తెలుగు వాయిస్ అందుబాటులో లేదు (విజువల్ గైడెన్స్ క్రియాశీలం)';
      case NavLanguage.malayalam:
        return 'മലയാളം വോയ്സ് ലഭ്യമല്ല (വിഷ്വൽ ഗൈഡൻസ് സജീവം)';
      case NavLanguage.kannada:
        return 'ಕನ್ನಡ ಧ್ವನಿ ಲಭ್ಯವಿಲ್ಲ (ದೃಶ್ಯ ಮಾರ್ಗದರ್ಶನ ಸಕ್ರಿಯ)';
      case NavLanguage.english:
        return 'Voice not available in browser (visual guidance active)';
    }
  }

  static String getDestinationDistanceAnnouncement(
    double distanceMeters,
    NavLanguage lang,
  ) {
    final spokenDist = formatSpeechDistance(distanceMeters, lang: lang);
    switch (lang) {
      case NavLanguage.tamil:
        return 'இலக்கு $spokenDist தொலைவில் உள்ளது.';
      case NavLanguage.hindi:
        return 'गंतव्य $spokenDist आगे है।';
      case NavLanguage.telugu:
        return 'గమ్యం $spokenDist ముందు ఉంది.';
      case NavLanguage.malayalam:
        return 'ലക്ഷ്യസ്ഥാനം $spokenDist മുന്നിലാണ്.';
      case NavLanguage.kannada:
        return 'ಗಮ್ಯಸ್ಥಾನ $spokenDist ಮುಂದೆ ಇದೆ.';
      case NavLanguage.english:
        return 'Destination is $spokenDist ahead.';
    }
  }

  static String getDestinationApproachAnnouncement(
    String stageKey,
    NavLanguage lang, {
    double? remainingMeters,
  }) {
    switch (stageKey) {
      case 'reached':
        return getDestinationArrivalAnnouncement(lang);
      case 'm100':
        switch (lang) {
          case NavLanguage.tamil:
            return 'நீங்கள் விரைவில் இலக்கை அடைந்துவிடுவீர்கள்.';
          case NavLanguage.hindi:
            return 'आप अपने गंतव्य के करीब हैं।';
          case NavLanguage.telugu:
            return 'మీరు మీ గమ్యస్థానానికి చేరువలో ఉన్నారు.';
          case NavLanguage.malayalam:
            return 'നിങ്ങൾ ലക്ഷ്യസ്ഥാനത്തിന് അടുത്താണ്.';
          case NavLanguage.kannada:
            return 'ನೀವು ನಿಮ್ಮ ಗಮ್ಯಸ್ಥಾನದ ಸಮೀಪದಲ್ಲಿದ್ದೀರಿ.';
          case NavLanguage.english:
            return 'You are almost at your destination.';
        }
      case 'm500':
        if (remainingMeters != null) {
          return getDestinationDistanceAnnouncement(remainingMeters, lang);
        }
        return getDestinationDistanceAnnouncement(500.0, lang);
      case 'km1':
      default:
        if (remainingMeters != null) {
          return getDestinationDistanceAnnouncement(remainingMeters, lang);
        }
        return getDestinationDistanceAnnouncement(1000.0, lang);
    }
  }

  static String getOffRouteAnnouncement(num distanceMeters, NavLanguage lang) {
    final spokenDist = formatSpeechDistance(
      distanceMeters.toDouble(),
      lang: lang,
    );
    switch (lang) {
      case NavLanguage.tamil:
        return 'நீங்கள் வழியிலிருந்து $spokenDist விலகி உள்ளீர்கள். மீண்டும் வழியில் இணையவும்.';
      case NavLanguage.hindi:
        return 'आप अपने मार्ग से $spokenDist दूर हैं।';
      case NavLanguage.telugu:
        return 'మీరు మీ మార్గం నుండి $spokenDist దూరంలో ఉన్నారు.';
      case NavLanguage.malayalam:
        return 'നിങ്ങൾ വഴിയിൽ നിന്ന് $spokenDist മാറിയാണ്.';
      case NavLanguage.kannada:
        return 'ನೀವು ಮಾರ್ಗದಿಂದ $spokenDist ದೂರದಲ್ಲಿದ್ದೀರಿ.';
      case NavLanguage.english:
        return 'You are $spokenDist away from your route.';
    }
  }

  static String getFacilityAheadAnnouncement(
    String label,
    String distanceText,
    NavLanguage lang, {
    double? distanceMeters,
  }) {
    final spokenDist = distanceMeters != null
        ? formatSpeechDistance(distanceMeters, lang: lang)
        : distanceText;
    switch (lang) {
      case NavLanguage.tamil:
        return 'முன்னால் $spokenDist தொலைவில் $label உள்ளது.';
      case NavLanguage.hindi:
        return 'आगे $spokenDist पर $label है।';
      case NavLanguage.telugu:
        return 'ముందుగా $spokenDist వద్ద $label ఉంది.';
      case NavLanguage.malayalam:
        return 'മുന്നിൽ $spokenDist അകലെ $label ഉണ്ട്.';
      case NavLanguage.kannada:
        return 'ಮುಂದೆ $spokenDist ದೂರದಲ್ಲಿ $label ಇದೆ.';
      case NavLanguage.english:
        return '$label is $spokenDist ahead.';
    }
  }

  static String getHazardWarningAnnouncement({
    required bool isConfirmed,
    required String problemType,
    String? distanceText,
    double? distanceMeters,
    required NavLanguage lang,
  }) {
    final spokenDist = distanceMeters != null
        ? formatSpeechDistance(distanceMeters, lang: lang)
        : (distanceText ?? formatSpeechDistance(0, lang: lang));
    switch (lang) {
      case NavLanguage.tamil:
        final statusLabel = isConfirmed
            ? 'உறுதிப்படுத்தப்பட்ட'
            : 'சமூக அறிக்கை';
        return 'எச்சரிக்கை: $statusLabel $problemType $spokenDist தொலைவில் உள்ளது.';
      case NavLanguage.hindi:
        final statusLabel = isConfirmed ? 'सत्यापित' : 'समुदाय रिपोर्ट';
        return 'सावधान: $spokenDist आगे $statusLabel $problemType।';
      case NavLanguage.telugu:
        final statusLabel = isConfirmed ? 'ధృవీకరించబడిన' : 'సమాజ నివేదిక';
        return 'జాగ్రత్త: $spokenDist ముందు $statusLabel $problemType ఉంది.';
      case NavLanguage.malayalam:
        final statusLabel = isConfirmed
            ? 'സ്ഥിരീകരിച്ച'
            : 'കമ്മ്യൂണിറ്റി റിപ്പോർട്ട്';
        return 'മുന്നറിയിപ്പ്: $spokenDist മുന്നിൽ $statusLabel $problemType.';
      case NavLanguage.kannada:
        final statusLabel = isConfirmed ? 'ದೃಢೀಕರಿಸಿದ' : 'ಸಮುದಾಯ ವರದಿ';
        return 'ಎಚ್ಚರಿಕೆ: $spokenDist ಮುಂದೆ $statusLabel $problemType.';
      case NavLanguage.english:
        final statusLabel = isConfirmed ? 'Verified' : 'Community report';
        return 'Caution: $statusLabel $problemType reported $spokenDist ahead.';
    }
  }

  static String getBlackspotWarningAnnouncement({
    required double distanceMeters,
    required NavLanguage lang,
    String? zoneName,
  }) {
    final spokenDist = formatSpeechDistance(distanceMeters, lang: lang);
    final zone = (zoneName != null && zoneName.trim().isNotEmpty)
        ? ' (${zoneName.trim()})'
        : '';
    switch (lang) {
      case NavLanguage.tamil:
        return 'எச்சரிக்கை: விபத்து அபாயப் பகுதி$zone $spokenDist தொலைவில் உள்ளது. கவனமாக செல்லவும்.';
      case NavLanguage.hindi:
        return 'सावधान: दुर्घटना संभावित क्षेत्र$zone $spokenDist आगे है। धीमे चलें।';
      case NavLanguage.telugu:
        return 'జాగ్రత్త: ప్రమాద ప్రాంతం$zone $spokenDist ముందు ఉంది. నెమ్మదిగా వెళ్ళండి.';
      case NavLanguage.malayalam:
        return 'മുന്നറിയിപ്പ്: അപകട സാധ്യതയുള്ള മേഖല$zone $spokenDist മുന്നിലാണ്. സൂക്ഷിച്ച് പോകുക.';
      case NavLanguage.kannada:
        return 'ಎಚ್ಚರಿಕೆ: ಅಪಘಾತ ವಲಯ$zone $spokenDist ಮುಂದೆ ಇದೆ. ಎಚ್ಚರಿಕೆಯಿಂದ ಚಾಲನೆ ಮಾಡಿ.';
      case NavLanguage.english:
        return 'Caution: Accident blackspot zone$zone is $spokenDist ahead. Drive carefully.';
    }
  }

  static String getWeatherAlertAnnouncement({
    required String condition,
    double? distanceMeters,
    required NavLanguage lang,
  }) {
    final spokenDist = distanceMeters != null
        ? formatSpeechDistance(distanceMeters, lang: lang)
        : null;
    switch (lang) {
      case NavLanguage.tamil:
        return spokenDist != null
            ? 'வானிலை எச்சரிக்கை: $spokenDist தொலைவில் $condition நிலவுகிறது. கவனமாக செல்லவும்.'
            : 'வானிலை எச்சரிக்கை: வழியில் $condition நிலவுகிறது. கவனமாக செல்லவும்.';
      case NavLanguage.hindi:
        return spokenDist != null
            ? 'मौसम चेतावनी: $spokenDist आगे $condition की स्थिति है। सावधानी से चलें।'
            : 'मौसम चेतावनी: मार्ग में $condition की स्थिति है। सावधानी से चलें।';
      case NavLanguage.telugu:
        return spokenDist != null
            ? 'వాతావరణ హెచ్చరిక: $spokenDist ముందు $condition ఉంది. జాగ్రత్తగా వెళ్ళండి.'
            : 'వాతావరణ హెచ్చరిక: మార్గంలో $condition ఉంది. జాగ్రత్తగా వెళ్ళండి.';
      case NavLanguage.malayalam:
        return spokenDist != null
            ? 'കാലാവസ്ഥാ മുന്നറിയിപ്പ്: $spokenDist മുന്നിൽ $condition ഉണ്ട്. സൂക്ഷിച്ച് പോകുക.'
            : 'കാലാവസ്ഥാ മുന്നറിയിപ്പ്: വഴിയിൽ $condition ഉണ്ട്. സൂക്ഷിച്ച് പോകുക.';
      case NavLanguage.kannada:
        return spokenDist != null
            ? 'ಹವಾಮಾನ ಎಚ್ಚರಿಕೆ: $spokenDist ಮುಂದೆ $condition ಇದೆ. ಎಚ್ಚರಿಕೆಯಿಂದ ಚಾಲನೆ ಮಾಡಿ.'
            : 'ಹವಾಮಾನ ಎಚ್ಚರಿಕೆ: ಮಾರ್ಗದಲ್ಲಿ $condition ಇದೆ. ಎಚ್ಚರಿಕೆಯಿಂದ ಚಾಲನೆ ಮಾಡಿ.';
      case NavLanguage.english:
        return spokenDist != null
            ? 'Weather alert: $condition conditions $spokenDist ahead. Drive with caution.'
            : 'Weather alert: $condition conditions along your route. Drive with caution.';
    }
  }

  static String getRerouteAnnouncement({
    required bool isHazardBypass,
    required NavLanguage lang,
    double? remainingDistanceMeters,
  }) {
    final distSuffix = remainingDistanceMeters != null
        ? formatSpeechDistance(remainingDistanceMeters, lang: lang)
        : null;
    if (isHazardBypass) {
      switch (lang) {
        case NavLanguage.tamil:
          return distSuffix != null
              ? 'முன்னே உள்ள ஆபத்தைத் தவிர்க்க புதிய பாதை மாற்றப்பட்டது. மீதமுள்ள தூரம் $distSuffix.'
              : 'முன்னே உள்ள ஆபத்தைத் தவிர்க்க புதிய பாதை மாற்றப்பட்டது. பயணத்தைத் தொடரவும்.';
        case NavLanguage.hindi:
          return distSuffix != null
              ? 'आगे के खतरे से बचने के लिए नया मार्ग सेट किया गया है। शेष दूरी $distSuffix है।'
              : 'आगे के खतरे से बचने के लिए नया मार्ग सेट किया गया है।';
        case NavLanguage.telugu:
          return distSuffix != null
              ? 'ముందున్న ప్రమాదాన్ని తప్పించడానికి కొత్త మార్గం మార్చబడింది. మిగిలిన దూరం $distSuffix.'
              : 'ముందున్న ప్రమాదాన్ని తప్పించడానికి కొత్త మార్గం మార్చబడింది.';
        case NavLanguage.malayalam:
          return distSuffix != null
              ? 'മുന്നിലെ അപകടം ഒഴിവാക്കാൻ പുതിയ വഴി ക്രമീകരിച്ചു. ബാക്കി ദൂരം $distSuffix.'
              : 'മുന്നിലെ അപകടം ഒഴിവാക്കാൻ പുതിയ വഴി ക്രമീകരിച്ചു.';
        case NavLanguage.kannada:
          return distSuffix != null
              ? 'ಮುಂದಿನ ಅಪಾಯ ತಪ್ಪಿಸಲು ಹೊಸ ಮಾರ್ಗ ಬದಲಾಯಿಸಲಾಗಿದೆ. ಉಳಿದ ದೂರ $distSuffix.'
              : 'ಮುಂದಿನ ಅಪಾಯ ತಪ್ಪಿಸಲು ಹೊಸ ಮಾರ್ಗ ಬದಲಾಯಿಸಲಾಗಿದೆ.';
        case NavLanguage.english:
          return distSuffix != null
              ? 'Route updated to bypass hazard ahead. Remaining distance is $distSuffix.'
              : 'Route updated to bypass hazard ahead. Continue on new route.';
      }
    }
    switch (lang) {
      case NavLanguage.tamil:
        return distSuffix != null
            ? 'புதிய பாதை கணக்கிடப்பட்டது. மீதமுள்ள தூரம் $distSuffix.'
            : 'புதிய பாதை கணக்கிடப்பட்டது. பயணத்தைத் தொடரவும்.';
      case NavLanguage.hindi:
        return distSuffix != null
            ? 'नया मार्ग गणना किया गया है। शेष दूरी $distSuffix है।'
            : 'नया मार्ग गणना किया गया है। जारी रखें।';
      case NavLanguage.telugu:
        return distSuffix != null
            ? 'కొత్త మార్గం లెక్కించబడింది. మిగిలిన దూరం $distSuffix.'
            : 'కొత్త మార్గం లెక్కించబడింది. కొనసాగించండి.';
      case NavLanguage.malayalam:
        return distSuffix != null
            ? 'പുതിയ വഴി ക്രമീകരിച്ചു. ബാക്കി ദൂരം $distSuffix.'
            : 'പുതിയ വഴി ക്രമീകരിച്ചു. യാത്ര തുടരുക.';
      case NavLanguage.kannada:
        return distSuffix != null
            ? 'ಹೊಸ ಮಾರ್ಗ ಲೆಕ್ಕಿಸಲಾಗಿದೆ. ಉಳಿದ ದೂರ $distSuffix.'
            : 'ಹೊಸ ಮಾರ್ಗ ಲೆಕ್ಕಿಸಲಾಗಿದೆ. ಮುಂದುವರಿಯಿರಿ.';
      case NavLanguage.english:
        return distSuffix != null
            ? 'Route recalculated. Remaining distance is $distSuffix.'
            : 'Route recalculated. Continue on the updated route.';
    }
  }

  static String getVoiceEnabledAnnouncement(NavLanguage lang) {
    switch (lang) {
      case NavLanguage.tamil:
        return 'குரல் வழிகாட்டுதல் இயக்கப்பட்டது.';
      case NavLanguage.hindi:
        return 'वॉइस मार्गदर्शन सक्रिय है।';
      case NavLanguage.telugu:
        return 'వాయిస్ మార్గదర్శనం ప్రారంభించబడింది.';
      case NavLanguage.malayalam:
        return 'വോയ്‌സ് നിർദ്ദേശം ഓണാക്കി.';
      case NavLanguage.kannada:
        return 'ಧ್ವನಿ ಮಾರ್ಗದರ್ಶನ ಸಕ್ರಿಯಗೊಳಿಸಲಾಗಿದೆ.';
      case NavLanguage.english:
        return 'Voice guidance enabled.';
    }
  }

  static String getNoInstructionToRepeatMessage(NavLanguage lang) {
    switch (lang) {
      case NavLanguage.tamil:
        return 'மீண்டும் ஒலிக்க வழிகாட்டுதல் இல்லை.';
      case NavLanguage.hindi:
        return 'दोहराने के लिए कोई निर्देश उपलब्ध नहीं है।';
      case NavLanguage.telugu:
        return 'పునరావృతం చేయడానికి సూచనలు లేవు.';
      case NavLanguage.malayalam:
        return 'ആവർത്തിക്കാൻ നിർദ്ദേശങ്ങൾ ലഭ്യമല്ല.';
      case NavLanguage.kannada:
        return 'ಪುನರಾವರ್ತಿಸಲು ಯಾವುದೇ ಸೂಚನೆ ಲಭ್ಯವಿಲ್ಲ.';
      case NavLanguage.english:
        return 'No navigation instruction available to repeat yet.';
    }
  }

  static String getRepeatTooltip(NavLanguage lang) {
    switch (lang) {
      case NavLanguage.tamil:
        return 'கடைசி வழிகாட்டுதலை மீண்டும் கேட்க';
      case NavLanguage.english:
      case NavLanguage.hindi:
      case NavLanguage.telugu:
      case NavLanguage.malayalam:
      case NavLanguage.kannada:
        return 'Repeat last instruction';
    }
  }

  static String getVoiceGenderLabel(
    VoiceGenderPreference pref,
    NavLanguage lang,
  ) {
    switch (pref) {
      case VoiceGenderPreference.male:
        switch (lang) {
          case NavLanguage.tamil:
            return 'ஆண் குரல்';
          case NavLanguage.hindi:
            return 'पुरुष आवाज़';
          case NavLanguage.telugu:
            return 'పురుష స్వరం';
          case NavLanguage.malayalam:
            return 'പുരുഷ ശബ്ദം';
          case NavLanguage.kannada:
            return 'ಪುರುಷ ಧ್ವನಿ';
          case NavLanguage.english:
            return 'Male Voice';
        }
      case VoiceGenderPreference.female:
        switch (lang) {
          case NavLanguage.tamil:
            return 'பெண் குரல்';
          case NavLanguage.hindi:
            return 'महिला आवाज़';
          case NavLanguage.telugu:
            return 'స్త్రీ స్వరం';
          case NavLanguage.malayalam:
            return 'സ്ത്രീ ശബ്ദം';
          case NavLanguage.kannada:
            return 'ಮಹಿಳಾ ಧ್ವನಿ';
          case NavLanguage.english:
            return 'Female Voice';
        }
      case VoiceGenderPreference.any:
        switch (lang) {
          case NavLanguage.tamil:
            return 'தானியங்கி குரல்';
          case NavLanguage.hindi:
            return 'डिफ़ॉल्ट आवाज़';
          case NavLanguage.telugu:
            return 'డిఫాల్ట్ స్వరం';
          case NavLanguage.malayalam:
            return 'ഡിഫോൾട്ട് ശബ്ദം';
          case NavLanguage.kannada:
            return 'ಡೀಫಾಲ್ಟ್ ಧ್ವನಿ';
          case NavLanguage.english:
            return 'Default Voice';
        }
    }
  }

  static String getVoiceGenderShortBadge(
    VoiceGenderPreference pref, {
    String? preferredVoiceName,
  }) {
    switch (pref) {
      case VoiceGenderPreference.male:
        return 'M';
      case VoiceGenderPreference.female:
        return 'F';
      case VoiceGenderPreference.any:
        return (preferredVoiceName != null &&
                preferredVoiceName.trim().isNotEmpty)
            ? 'V'
            : 'Auto';
    }
  }

  static String getBrowserGenderTag(
    BrowserVoiceGender gender,
    NavLanguage lang,
  ) {
    switch (gender) {
      case BrowserVoiceGender.male:
        return lang == NavLanguage.tamil ? 'ஆண்' : 'Male';
      case BrowserVoiceGender.female:
        return lang == NavLanguage.tamil ? 'பெண்' : 'Female';
      case BrowserVoiceGender.unknown:
        return lang == NavLanguage.tamil ? 'தெரியாது' : 'Unknown';
    }
  }

  static String getVoiceGenderUnavailableMessage(
    VoiceGenderPreference pref,
    NavLanguage lang, {
    bool hasAnyLanguageVoice = false,
  }) {
    if (!hasAnyLanguageVoice || pref == VoiceGenderPreference.any) {
      return getVoiceUnavailableMessage(lang);
    }
    final isMale = pref == VoiceGenderPreference.male;
    switch (lang) {
      case NavLanguage.tamil:
        return isMale
            ? 'தமிழ் ஆண் குரல் கிடைக்கவில்லை — மாற்றுக் குரலைத் தேர்ந்தெடுக்கவும்'
            : 'தமிழ் பெண் குரல் கிடைக்கவில்லை — மாற்றுக் குரலைத் தேர்ந்தெடுக்கவும்';
      case NavLanguage.hindi:
        return isMale
            ? 'इस भाषा में पुरुष आवाज़ उपलब्ध नहीं है — उपलब्ध विकल्प चुनें'
            : 'इस भाषा में महिला आवाज़ उपलब्ध नहीं है — उपलब्ध विकल्प चुनें';
      case NavLanguage.telugu:
        return isMale
            ? 'పురుష స్వరం అందుబాటులో లేదు — ప్రత్యామ్నాయాన్ని ఎంచుకోండి'
            : 'స్త్రీ స్వరం అందుబాటులో లేదు — ప్రత్యామ్నాయాన్ని ఎంచుకోండి';
      case NavLanguage.malayalam:
        return isMale
            ? 'പുരുഷ ശബ്ദം ലഭ്യമല്ല — ലഭ്യമായ മറ്റ് ശബ്ദം തിരഞ്ഞെടുക്കുക'
            : 'സ്ത്രീ ശബ്ദം ലഭ്യമല്ല — ലഭ്യമായ മറ്റ് ശബ്ദം തിരഞ്ഞെടുക്കുക';
      case NavLanguage.kannada:
        return isMale
            ? 'ಪುರುಷ ಧ್ವನಿ ಲಭ್ಯವಿಲ್ಲ — ಲಭ್ಯವಿರುವ ಆಯ್ಕೆ ಬಳಸಿ'
            : 'ಮಹಿಳಾ ಧ್ವನಿ ಲಭ್ಯವಿಲ್ಲ — ಲಭ್ಯವಿರುವ ಆಯ್ಕೆ ಬಳಸಿ';
      case NavLanguage.english:
        return isMale
            ? 'Male voice unavailable for ${lang.englishName} — choose an available alternative'
            : 'Female voice unavailable for ${lang.englishName} — choose an available alternative';
    }
  }

  /// Formats a numeric meter value cleanly into decimal kilometers without trailing zeros.
  static String formatKmNumberForSpeech(double meters) {
    final km = meters / 1000.0;
    var fixed = km.toStringAsFixed(2);
    if (fixed.contains('.')) {
      fixed = fixed
          .replaceAll(RegExp(r'0+$'), '')
          .replaceAll(RegExp(r'\.$'), '');
    }
    return fixed;
  }

  /// Centralized multilingual spoken distance formatter:
  /// - Below 1000 m: speaks whole meters (e.g., 350 -> "350 meters", 999 -> "999 meters")
  /// - At or above 1000 m: converts to kilometers up to 2 decimal places without trailing zeros
  ///   (e.g., 1000 -> "1 kilometer", 1563 -> "1.56 kilometers", 2500 -> "2.5 kilometers",
  ///    127362 -> "127.36 kilometers")
  static String formatSpeechDistance(
    double? meters, {
    NavLanguage lang = NavLanguage.english,
  }) {
    if (meters == null || !meters.isFinite || meters <= 0) {
      return _formatSpeechMetersUnit(0, lang);
    }
    if (meters < 1000.0) {
      final roundedMeters = meters.round();
      if (roundedMeters < 1000) {
        return _formatSpeechMetersUnit(roundedMeters, lang);
      }
    }
    final kmStr = formatKmNumberForSpeech(meters);
    switch (lang) {
      case NavLanguage.tamil:
        return '$kmStr கிலோமீட்டர்';
      case NavLanguage.hindi:
        return '$kmStr किलोमीटर';
      case NavLanguage.telugu:
        return '$kmStr కిలోమీటర్లు';
      case NavLanguage.malayalam:
        return '$kmStr കിലോമീറ്റർ';
      case NavLanguage.kannada:
        return '$kmStr ಕಿಲೋಮೀಟರ್';
      case NavLanguage.english:
        return kmStr == '1' ? '1 kilometer' : '$kmStr kilometers';
    }
  }

  static String _formatSpeechMetersUnit(int m, NavLanguage lang) {
    switch (lang) {
      case NavLanguage.tamil:
        return '$m மீட்டர்';
      case NavLanguage.hindi:
        return '$m मीटर';
      case NavLanguage.telugu:
        return '$m మీటర్లు';
      case NavLanguage.malayalam:
        return '$m മീറ്റർ';
      case NavLanguage.kannada:
        return '$m ಮೀಟರ್';
      case NavLanguage.english:
        return m == 1 ? '1 meter' : '$m meters';
    }
  }

  static String formatDistance(
    double? meters, {
    NavLanguage lang = NavLanguage.english,
  }) {
    if (meters == null || meters <= 0) {
      switch (lang) {
        case NavLanguage.tamil:
        case NavLanguage.telugu:
        case NavLanguage.malayalam:
        case NavLanguage.kannada:
          return '0 மீ';
        case NavLanguage.hindi:
          return '0 मी';
        case NavLanguage.english:
          return '0 m';
      }
    }
    if (meters >= 1000) {
      final val = (meters / 1000).toStringAsFixed(1);
      switch (lang) {
        case NavLanguage.tamil:
        case NavLanguage.telugu:
        case NavLanguage.malayalam:
        case NavLanguage.kannada:
          return '$val கி.மீ';
        case NavLanguage.hindi:
          return '$val किमी';
        case NavLanguage.english:
          return '$val km';
      }
    }
    final val = meters.round().toString();
    switch (lang) {
      case NavLanguage.tamil:
      case NavLanguage.telugu:
      case NavLanguage.malayalam:
      case NavLanguage.kannada:
        return '$val மீ';
      case NavLanguage.hindi:
        return '$val मी';
      case NavLanguage.english:
        return '$val m';
    }
  }

  static String getCockpitInstruction({
    required RouteStep? step,
    required String fallbackInstruction,
    required bool isOffRoute,
    required bool isDestinationReached,
    required NavLanguage lang,
  }) {
    if (isOffRoute) {
      switch (lang) {
        case NavLanguage.tamil:
          return 'வழியை விட்டு விலகிவிட்டீர்கள் — மீண்டும் இணைய திரும்பவும்';
        case NavLanguage.hindi:
          return 'मार्ग से बाहर — वापस जुड़ने के लिए मुड़ें';
        case NavLanguage.telugu:
          return 'రూట్ నుండి బయటపడ్డారు — తిరిగి చేరడానికి తిరగండి';
        case NavLanguage.malayalam:
          return 'റൂട്ട് മാറി സഞ്ചരിക്കുന്നു — തിരികെ ചേരാൻ തിരിയുക';
        case NavLanguage.kannada:
          return 'ಮಾರ್ಗ ತಪ್ಪಿದ್ದೀರಿ — ಮತ್ತೆ ಸೇರಲು ತಿರುಗಿ';
        case NavLanguage.english:
          return 'Off Route — Turn around to rejoin';
      }
    }

    if (isDestinationReached) {
      switch (lang) {
        case NavLanguage.tamil:
          return 'இலக்கை அடைந்துவிட்டீர்கள்!';
        case NavLanguage.hindi:
          return 'गंतव्य पर पहुंचे!';
        case NavLanguage.telugu:
          return 'గమ్యస్థానం చేరుకున్నారు!';
        case NavLanguage.malayalam:
          return 'ലക്ഷ്യസ്ഥാനത്ത് എത്തിച്ചേർന്നു!';
        case NavLanguage.kannada:
          return 'ಗಮ್ಯಸ್ಥಾನ ತಲುಪಿದ್ದೀರಿ!';
        case NavLanguage.english:
          return 'Destination reached!';
      }
    }

    if (step == null) {
      if (fallbackInstruction.trim().isNotEmpty) {
        return fallbackInstruction;
      }
      switch (lang) {
        case NavLanguage.tamil:
          return 'வழியில் தொடர்ந்து செல்லவும்';
        case NavLanguage.hindi:
          return 'मार्ग पर आगे बढ़ें';
        case NavLanguage.telugu:
          return 'మార్గంలో కొనసాగించండి';
        case NavLanguage.malayalam:
          return 'റൂട്ടിൽ തുടരുക';
        case NavLanguage.kannada:
          return 'ಮಾರ್ಗದಲ್ಲಿ ಮುಂದುವರಿಯಿರಿ';
        case NavLanguage.english:
          return 'Continue on route';
      }
    }

    final shortText = step.localizedShortInstruction(lang);
    final dist = step.distanceMeters;

    if (dist > 40) {
      final formattedDist = formatDistance(dist, lang: lang);
      switch (lang) {
        case NavLanguage.tamil:
          return '$formattedDist-ல் $shortText';
        case NavLanguage.hindi:
          return '$formattedDist में $shortText';
        case NavLanguage.telugu:
          return '$formattedDist లో $shortText';
        case NavLanguage.malayalam:
          return '$formattedDist-ൽ $shortText';
        case NavLanguage.kannada:
          return '$formattedDist ನಲ್ಲಿ $shortText';
        case NavLanguage.english:
          return '$shortText in $formattedDist';
      }
    } else {
      switch (lang) {
        case NavLanguage.tamil:
          return 'முன்னால் $shortText';
        case NavLanguage.hindi:
          return 'आगे $shortText';
        case NavLanguage.telugu:
          return 'ముందుగా $shortText';
        case NavLanguage.malayalam:
          return 'മുന്നോട്ട് $shortText';
        case NavLanguage.kannada:
          return 'ಮುಂದೆ $shortText';
        case NavLanguage.english:
          return '$shortText ahead';
      }
    }
  }

  static String getCockpitRoadDirectionContext({
    required String? roadName,
    required String destinationName,
    required bool isOffRoute,
    required double? offRouteDistanceMeters,
    required NavLanguage lang,
  }) {
    if (isOffRoute) {
      final dist = offRouteDistanceMeters?.round() ?? 50;
      switch (lang) {
        case NavLanguage.tamil:
          return 'பரிந்துரைக்கப்பட்ட பாதையிலிருந்து $dist மீ தொலைவில்';
        case NavLanguage.hindi:
          return 'अनुशंसित मार्ग से $dist मीटर दूर';
        case NavLanguage.telugu:
          return 'సిఫార్సు చేసిన మార్గం నుండి $dist మీ దూరంలో';
        case NavLanguage.malayalam:
          return 'ശുപാർശ ചെയ്ത റൂട്ടിൽ നിന്ന് $dist മീറ്റർ അകലെ';
        case NavLanguage.kannada:
          return 'ಶಿಫಾರಸು ಮಾಡಿದ ಮಾರ್ಗದಿಂದ $dist ಮೀ ದೂರ';
        case NavLanguage.english:
          return '$dist m away from recommended route';
      }
    }

    final destPlaceholder = destinationName.trim().isNotEmpty
        ? destinationName.trim()
        : getDestinationPlaceholder(lang);

    final cleanRoad = roadName?.trim();
    final hasRoad = cleanRoad != null && cleanRoad.isNotEmpty;

    if (hasRoad) {
      switch (lang) {
        case NavLanguage.tamil:
          return '$cleanRoad-ல் • $destPlaceholder நோக்கி';
        case NavLanguage.hindi:
          return '$cleanRoad पर • $destPlaceholder की ओर';
        case NavLanguage.telugu:
          return '$cleanRoad లో • $destPlaceholder వైపు';
        case NavLanguage.malayalam:
          return '$cleanRoad-ൽ • $destPlaceholder ലക്ഷ്യമാക്കി';
        case NavLanguage.kannada:
          return '$cleanRoad ನಲ್ಲಿ • $destPlaceholder ಕಡೆಗೆ';
        case NavLanguage.english:
          return 'On $cleanRoad • Toward $destPlaceholder';
      }
    } else {
      switch (lang) {
        case NavLanguage.tamil:
          return '$destPlaceholder நோக்கி';
        case NavLanguage.hindi:
          return '$destPlaceholder की ओर';
        case NavLanguage.telugu:
          return '$destPlaceholder వైపు';
        case NavLanguage.malayalam:
          return '$destPlaceholder ലക്ഷ്യമാക്കി';
        case NavLanguage.kannada:
          return '$destPlaceholder ಕಡೆಗೆ';
        case NavLanguage.english:
          return 'Toward $destPlaceholder';
      }
    }
  }

  static String getDestinationPlaceholder(NavLanguage lang) {
    switch (lang) {
      case NavLanguage.tamil:
        return 'இலக்கு';
      case NavLanguage.hindi:
        return 'गंतव्य';
      case NavLanguage.telugu:
        return 'గమ్యస్థానం';
      case NavLanguage.malayalam:
        return 'ലക്ഷ്യസ്ഥാനം';
      case NavLanguage.kannada:
        return 'ಗಮ್ಯಸ್ಥಾನ';
      case NavLanguage.english:
        return 'Destination';
    }
  }

  static String getOriginPlaceholder(NavLanguage lang) {
    switch (lang) {
      case NavLanguage.tamil:
        return 'தொடக்க இடம்';
      case NavLanguage.hindi:
        return 'प्रारंभिक बिंदु';
      case NavLanguage.telugu:
        return 'ప్రారంభ స్థానం';
      case NavLanguage.malayalam:
        return 'ആരംഭ സ്ഥലം';
      case NavLanguage.kannada:
        return 'ಪ್ರಾರಂಭಿಕ ಸ್ಥಳ';
      case NavLanguage.english:
        return 'Origin';
    }
  }

  static String getGpsWaitingMessage(NavLanguage lang) {
    switch (lang) {
      case NavLanguage.tamil:
        return 'சாதனத்தின் ஜிபிஎஸ் சிக்னலுக்காக காத்திருக்கிறது...';
      case NavLanguage.hindi:
        return 'डिवाइस जीपीएस सिग्नल की प्रतीक्षा कर रहा है...';
      case NavLanguage.telugu:
        return 'పరికర జీపీఎస్ సిగ్నల్ కోసం వేచి చూస్తోంది...';
      case NavLanguage.malayalam:
        return 'ഉപകരണ ജിപിഎസ് സിഗ്നലിനായി കാത്തിരിക്കുന്നു...';
      case NavLanguage.kannada:
        return 'ಸಾಧನದ ಜಿಪಿಎಸ್ ಸಿಗ್ನಲ್‌ಗಾಗಿ ಕಾಯಲಾಗುತ್ತಿದೆ...';
      case NavLanguage.english:
        return 'Waiting for device GPS signal...';
    }
  }

  static String getCockpitActionLabel(
    String actionKey, {
    required bool state,
    required NavLanguage lang,
    required String fallback,
  }) {
    if (lang == NavLanguage.english) {
      return fallback;
    }

    switch (actionKey) {
      case 'following':
        if (state) {
          switch (lang) {
            case NavLanguage.tamil:
              return 'பின்தொடர்கிறது';
            case NavLanguage.hindi:
              return 'फॉलो जारी';
            case NavLanguage.telugu:
              return 'ఫాలో అవుతున్నారు';
            case NavLanguage.malayalam:
              return 'പിന്തുടരുന്നു';
            case NavLanguage.kannada:
              return 'ಅನುಸರಿಸಲಾಗುತ್ತಿದೆ';
            case NavLanguage.english:
              return 'Following';
          }
        } else {
          switch (lang) {
            case NavLanguage.tamil:
              return 'மறுசீரமை';
            case NavLanguage.hindi:
              return 'रीसेंटर';
            case NavLanguage.telugu:
              return 'రీసెంటర్';
            case NavLanguage.malayalam:
              return 'റീസെന്റർ';
            case NavLanguage.kannada:
              return 'ಮರುಹೊಂದಿಸಿ';
            case NavLanguage.english:
              return 'Recenter';
          }
        }

      case 'voice':
        if (state) {
          switch (lang) {
            case NavLanguage.tamil:
              return 'குரல் ஆன்';
            case NavLanguage.hindi:
              return 'आवाज़ चालू';
            case NavLanguage.telugu:
              return 'వాయిస్ ఆన్';
            case NavLanguage.malayalam:
              return 'വോയ്സ് ഓൺ';
            case NavLanguage.kannada:
              return 'ಧ್ವನಿ ಆನ್';
            case NavLanguage.english:
              return 'Voice On';
          }
        } else {
          switch (lang) {
            case NavLanguage.tamil:
              return 'மௌனம்';
            case NavLanguage.hindi:
              return 'म्यूट';
            case NavLanguage.telugu:
              return 'మ్యూట్';
            case NavLanguage.malayalam:
              return 'മ്യൂട്ട്';
            case NavLanguage.kannada:
              return 'ಮ್ಯೂಟ್';
            case NavLanguage.english:
              return 'Muted';
          }
        }

      case 'report':
        switch (lang) {
          case NavLanguage.tamil:
            return 'சிக்கல் புகாரளி';
          case NavLanguage.hindi:
            return 'समस्या रिपोर्ट करें';
          case NavLanguage.telugu:
            return 'సమస్యను నివేదించండి';
          case NavLanguage.malayalam:
            return 'റിപ്പോർട്ട് ചെയ്യുക';
          case NavLanguage.kannada:
            return 'ವರದಿ ಮಾಡಿ';
          case NavLanguage.english:
            return 'Report Issue';
        }

      case 'share':
        if (state) {
          switch (lang) {
            case NavLanguage.tamil:
              return 'நேரலை பகிர்வு';
            case NavLanguage.hindi:
              return 'लाइव साझा';
            case NavLanguage.telugu:
              return 'లైవ్ షేరింగ్';
            case NavLanguage.malayalam:
              return 'ലൈവ് ഷെയറിംഗ്';
            case NavLanguage.kannada:
              return 'ಲೈವ್ ಹಂಚಿಕೆ';
            case NavLanguage.english:
              return 'Live Sharing';
          }
        } else {
          switch (lang) {
            case NavLanguage.tamil:
              return 'பயணம் பகிர்';
            case NavLanguage.hindi:
              return 'यात्रा साझा करें';
            case NavLanguage.telugu:
              return 'ట్రిప్ షేర్';
            case NavLanguage.malayalam:
              return 'യാത്ര പങ്കിടുക';
            case NavLanguage.kannada:
              return 'ಟ್ರಿಪ್ ಹಂಚಿಕೊಳ್ಳಿ';
            case NavLanguage.english:
              return 'Share Trip';
          }
        }

      case 'pause':
        if (state) {
          switch (lang) {
            case NavLanguage.tamil:
              return 'தொடரவும்';
            case NavLanguage.hindi:
              return 'पुनरारंभ';
            case NavLanguage.telugu:
              return 'పునఃప్రారంభించు';
            case NavLanguage.malayalam:
              return 'തുടരുക';
            case NavLanguage.kannada:
              return 'ಪುನರಾರಂಭಿಸಿ';
            case NavLanguage.english:
              return 'Resume';
          }
        } else {
          switch (lang) {
            case NavLanguage.tamil:
              return 'இடைநிறுத்து';
            case NavLanguage.hindi:
              return 'रोकें';
            case NavLanguage.telugu:
              return 'పాజ్';
            case NavLanguage.malayalam:
              return 'പോസ്';
            case NavLanguage.kannada:
              return 'ವಿರಾಮಗೊಳಿಸಿ';
            case NavLanguage.english:
              return 'Pause';
          }
        }

      case 'stop':
        switch (lang) {
          case NavLanguage.tamil:
            return 'நிறுத்து';
          case NavLanguage.hindi:
            return 'रोकें';
          case NavLanguage.telugu:
            return 'ఆపండి';
          case NavLanguage.malayalam:
            return 'നിർത്തുക';
          case NavLanguage.kannada:
            return 'ನಿಲ್ಲಿಸಿ';
          case NavLanguage.english:
            return 'Stop';
        }

      default:
        return fallback;
    }
  }

  static String getFromPrefix(String fromName, NavLanguage lang) {
    switch (lang) {
      case NavLanguage.tamil:
        return 'தொடக்கம்: $fromName';
      case NavLanguage.hindi:
        return 'प्रस्थान: $fromName';
      case NavLanguage.telugu:
        return 'నుండి: $fromName';
      case NavLanguage.malayalam:
        return 'ആരംഭം: $fromName';
      case NavLanguage.kannada:
        return 'ಇಂದ: $fromName';
      case NavLanguage.english:
        return 'From: $fromName';
    }
  }

  static String getRouteNumberBadge(int routeNumber, NavLanguage lang) {
    switch (lang) {
      case NavLanguage.tamil:
        return 'வழிப்பாதை $routeNumber';
      case NavLanguage.hindi:
        return 'मार्ग $routeNumber';
      case NavLanguage.telugu:
        return 'మార్గం $routeNumber';
      case NavLanguage.malayalam:
        return 'റൂട്ട് $routeNumber';
      case NavLanguage.kannada:
        return 'ಮಾರ್ಗ $routeNumber';
      case NavLanguage.english:
        return 'Route $routeNumber';
    }
  }

  static String getVehicleName(String vehicle, NavLanguage lang) {
    if (lang == NavLanguage.english) return vehicle;
    final vLower = vehicle.toLowerCase().trim();
    if (vLower.contains('car')) {
      switch (lang) {
        case NavLanguage.tamil:
          return 'கார்';
        case NavLanguage.hindi:
          return 'कार';
        case NavLanguage.telugu:
          return 'కారు';
        case NavLanguage.malayalam:
          return 'കാർ';
        case NavLanguage.kannada:
          return 'ಕಾರು';
        case NavLanguage.english:
          return 'Car';
      }
    }
    if (vLower.contains('motor') ||
        vLower.contains('bike') ||
        vLower.contains('two')) {
      switch (lang) {
        case NavLanguage.tamil:
          return 'இருசக்கர வாகனம்';
        case NavLanguage.hindi:
          return 'बाइक';
        case NavLanguage.telugu:
          return 'బైక్';
        case NavLanguage.malayalam:
          return 'ബൈക്ക്';
        case NavLanguage.kannada:
          return 'ಬೈಕ್';
        case NavLanguage.english:
          return 'Bike';
      }
    }
    if (vLower.contains('bi') || vLower.contains('cycle')) {
      switch (lang) {
        case NavLanguage.tamil:
          return 'சைக்கிள்';
        case NavLanguage.hindi:
          return 'साइकिल';
        case NavLanguage.telugu:
          return 'సైకిల్';
        case NavLanguage.malayalam:
          return 'സൈക്കിൾ';
        case NavLanguage.kannada:
          return 'ಸೈಕಲ್';
        case NavLanguage.english:
          return 'Bicycle';
      }
    }
    if (vLower.contains('walk') || vLower.contains('pedestrian')) {
      switch (lang) {
        case NavLanguage.tamil:
          return 'நடப்பது';
        case NavLanguage.hindi:
          return 'पैदल';
        case NavLanguage.telugu:
          return 'నడక';
        case NavLanguage.malayalam:
          return 'നടത്തം';
        case NavLanguage.kannada:
          return 'ನಡಿಗೆ';
        case NavLanguage.english:
          return 'Walking';
      }
    }
    return vehicle;
  }

  static String getEtaLabel(
    String clockEtaStr,
    int remainingMinutes,
    NavLanguage lang,
  ) {
    switch (lang) {
      case NavLanguage.tamil:
        return 'வருகை $clockEtaStr (~$remainingMinutes நிமிடம்)';
      case NavLanguage.hindi:
        return 'आगमन $clockEtaStr (~$remainingMinutes मिनट)';
      case NavLanguage.telugu:
        return 'చేరుకునే సమయం $clockEtaStr (~$remainingMinutes నిమి)';
      case NavLanguage.malayalam:
        return 'എത്തുന്ന സമയം $clockEtaStr (~$remainingMinutes മിനിറ്റ്)';
      case NavLanguage.kannada:
        return 'ಆಗಮನ $clockEtaStr (~$remainingMinutes ನಿಮಿಷ)';
      case NavLanguage.english:
        return 'ETA $clockEtaStr (~$remainingMinutes min)';
    }
  }

  static String getRemainingDistanceLabel(
    double remainingKm,
    double totalKm,
    NavLanguage lang,
  ) {
    final remStr = remainingKm.toStringAsFixed(1);
    final totStr = totalKm.toStringAsFixed(1);
    switch (lang) {
      case NavLanguage.tamil:
        return '$remStr கி.மீ மீதம் ($totStr கி.மீ)';
      case NavLanguage.hindi:
        return '$remStr किमी शेष ($totStr किमी)';
      case NavLanguage.telugu:
        return '$remStr కి.మీ మిగిలి ఉంది ($totStr కి.మీ)';
      case NavLanguage.malayalam:
        return '$remStr കി.മീ ബാക്കി ($totStr കി.മീ)';
      case NavLanguage.kannada:
        return '$remStr ಕಿ.ಮೀ ಬಾಕಿ ($totStr ಕಿ.ಮೀ)';
      case NavLanguage.english:
        return '$remStr km left ($totStr km)';
    }
  }

  static String getGpsStatusLabel(
    String key, {
    double? offRouteMeters,
    required NavLanguage lang,
  }) {
    switch (key) {
      case 'off_route':
        if (offRouteMeters != null) {
          final m = offRouteMeters.round();
          switch (lang) {
            case NavLanguage.tamil:
              return 'வழியை விட்டது ($mமீ)';
            case NavLanguage.hindi:
              return 'मार्ग से बाहर ($mमी)';
            case NavLanguage.telugu:
              return 'రూట్ నుండి బయట ($mమీ)';
            case NavLanguage.malayalam:
              return 'റൂട്ട് മാറി ($mമീ)';
            case NavLanguage.kannada:
              return 'ಮಾರ್ಗ ತಪ್ಪಿದೆ ($mಮೀ)';
            case NavLanguage.english:
              return 'OFF ROUTE (${m}m)';
          }
        }
        switch (lang) {
          case NavLanguage.tamil:
            return 'வழியை விட்டது';
          case NavLanguage.hindi:
            return 'मार्ग से बाहर';
          case NavLanguage.telugu:
            return 'రూట్ నుండి బయట';
          case NavLanguage.malayalam:
            return 'റൂട്ട് മാറി';
          case NavLanguage.kannada:
            return 'ಮಾರ್ಗ ತಪ್ಪಿದೆ';
          case NavLanguage.english:
            return 'OFF ROUTE';
        }

      case 'on_route':
        switch (lang) {
          case NavLanguage.tamil:
            return 'சரியான பாதையில் • ஜிபிஎஸ்';
          case NavLanguage.hindi:
            return 'मार्ग पर • जीपीएस';
          case NavLanguage.telugu:
            return 'సరైన మార్గంలో • జీపీఎస్';
          case NavLanguage.malayalam:
            return 'ശരിയായ റൂട്ടിൽ • ജിപിഎസ്';
          case NavLanguage.kannada:
            return 'ಸರಿಯಾದ ಮಾರ್ಗದಲ್ಲಿ • ಜಿಪಿಎಸ್';
          case NavLanguage.english:
            return 'ON ROUTE • GPS';
        }

      case 'stale':
        switch (lang) {
          case NavLanguage.tamil:
            return 'பழைய ஜிபிஎஸ்';
          case NavLanguage.hindi:
            return 'पुराना जीपीएस';
          case NavLanguage.telugu:
            return 'పాత జీపీఎస్';
          case NavLanguage.malayalam:
            return 'പഴയ ജിപിഎസ്';
          case NavLanguage.kannada:
            return 'ಹಳೆಯ ಜಿಪಿಎಸ್';
          case NavLanguage.english:
            return 'STALE GPS';
        }

      case 'acquiring':
        switch (lang) {
          case NavLanguage.tamil:
            return 'ஜிபிஎஸ் பெறுகிறது';
          case NavLanguage.hindi:
            return 'जीपीएस प्राप्त कर रहा है';
          case NavLanguage.telugu:
            return 'జీపీఎస్ పొందుతోంది';
          case NavLanguage.malayalam:
            return 'ജിപിഎസ് സ്വീകരിക്കുന്നു';
          case NavLanguage.kannada:
            return 'ಜಿಪಿಎಸ್ ಪಡೆಯಲಾಗುತ್ತಿದೆ';
          case NavLanguage.english:
            return 'ACQUIRING GPS';
        }

      case 'unavailable':
      default:
        switch (lang) {
          case NavLanguage.tamil:
            return 'ஜிபிஎஸ் கிடைக்கவில்லை';
          case NavLanguage.hindi:
            return 'जीपीएस अनुपलब्ध';
          case NavLanguage.telugu:
            return 'జీపీఎస్ అందుబాటులో లేదు';
          case NavLanguage.malayalam:
            return 'ജിപിഎസ് ലഭ്യമല്ല';
          case NavLanguage.kannada:
            return 'ಜಿಪಿಎಸ್ ಲಭ್ಯವಿಲ್ಲ';
          case NavLanguage.english:
            return 'GPS UNAVAILABLE';
        }
    }
  }

  static String getSharingBadge(NavLanguage lang) {
    switch (lang) {
      case NavLanguage.tamil:
        return 'பகிர்வு';
      case NavLanguage.hindi:
        return 'साझा';
      case NavLanguage.telugu:
        return 'షేరింగ్';
      case NavLanguage.malayalam:
        return 'പങ്കിടൽ';
      case NavLanguage.kannada:
        return 'ಹಂಚಿಕೆ';
      case NavLanguage.english:
        return 'SHARING';
    }
  }
}

/// A parsed step in an OSRM route.
class RouteStep {
  final String instruction;
  final String shortInstruction;
  final String maneuverType;
  final String? maneuverModifier;
  final LatLng location;
  final String roadName;
  final double distanceMeters;
  final double durationSeconds;
  final int? exitNumber;
  final IconData icon;

  const RouteStep({
    required this.instruction,
    required this.shortInstruction,
    required this.maneuverType,
    this.maneuverModifier,
    required this.location,
    required this.roadName,
    required this.distanceMeters,
    required this.durationSeconds,
    this.exitNumber,
    required this.icon,
  });

  /// Localized instruction for this step in the given [NavLanguage].
  String localizedInstruction([NavLanguage lang = NavLanguage.english]) {
    if (lang == NavLanguage.english) return instruction;
    return NavigationLocalizer.buildInstructionAndIcon(
      type: maneuverType,
      modifier: maneuverModifier,
      roadName: roadName,
      exitNumber: exitNumber,
      lang: lang,
    ).instruction;
  }

  /// Localized short instruction for this step in the given [NavLanguage].
  String localizedShortInstruction([NavLanguage lang = NavLanguage.english]) {
    if (lang == NavLanguage.english) return shortInstruction;
    return NavigationLocalizer.buildInstructionAndIcon(
      type: maneuverType,
      modifier: maneuverModifier,
      roadName: roadName,
      exitNumber: exitNumber,
      lang: lang,
    ).shortInstruction;
  }

  factory RouteStep.fromOsrm(Map<String, dynamic> stepMap) {
    final maneuver = (stepMap['maneuver'] as Map<String, dynamic>?) ?? const {};
    final type = (maneuver['type'] as String?)?.toLowerCase().trim() ?? 'turn';
    final modifier = (maneuver['modifier'] as String?)?.toLowerCase().trim();
    final rawLoc = maneuver['location'] as List<dynamic>?;
    final location = (rawLoc != null && rawLoc.length >= 2)
        ? LatLng((rawLoc[1] as num).toDouble(), (rawLoc[0] as num).toDouble())
        : const LatLng(0, 0);

    final rawName = (stepMap['name'] as String?)?.trim() ?? '';
    final rawRef = (stepMap['ref'] as String?)?.trim() ?? '';
    final roadName = rawName.isNotEmpty
        ? rawName
        : (rawRef.isNotEmpty ? rawRef : '');

    final distanceMeters = (stepMap['distance'] as num?)?.toDouble() ?? 0.0;
    final durationSeconds = (stepMap['duration'] as num?)?.toDouble() ?? 0.0;
    final exitNumber = maneuver['exit'] as int?;

    final parsed = buildInstructionAndIcon(
      type: type,
      modifier: modifier,
      roadName: roadName,
      exitNumber: exitNumber,
    );

    return RouteStep(
      instruction: parsed.instruction,
      shortInstruction: parsed.shortInstruction,
      maneuverType: type,
      maneuverModifier: modifier,
      location: location,
      roadName: roadName,
      distanceMeters: distanceMeters,
      durationSeconds: durationSeconds,
      exitNumber: exitNumber,
      icon: parsed.icon,
    );
  }

  static ({String instruction, String shortInstruction, IconData icon})
  buildInstructionAndIcon({
    required String type,
    required String? modifier,
    required String roadName,
    required int? exitNumber,
    NavLanguage lang = NavLanguage.english,
  }) {
    return NavigationLocalizer.buildInstructionAndIcon(
      type: type,
      modifier: modifier,
      roadName: roadName,
      exitNumber: exitNumber,
      lang: lang,
    );
  }

  Map<String, dynamic> toJson() => {
    'instruction': instruction,
    'shortInstruction': shortInstruction,
    'maneuverType': maneuverType,
    'maneuverModifier': maneuverModifier,
    'lat': location.latitude,
    'lng': location.longitude,
    'roadName': roadName,
    'distanceMeters': distanceMeters,
    'durationSeconds': durationSeconds,
    'exitNumber': exitNumber,
  };

  factory RouteStep.fromJson(Map<String, dynamic> json) {
    final parsed = buildInstructionAndIcon(
      type: json['maneuverType'] as String? ?? 'turn',
      modifier: json['maneuverModifier'] as String?,
      roadName: json['roadName'] as String? ?? '',
      exitNumber: json['exitNumber'] as int?,
    );
    return RouteStep(
      instruction: json['instruction'] as String? ?? parsed.instruction,
      shortInstruction:
          json['shortInstruction'] as String? ?? parsed.shortInstruction,
      maneuverType: json['maneuverType'] as String? ?? 'turn',
      maneuverModifier: json['maneuverModifier'] as String?,
      location: LatLng(
        (json['lat'] as num?)?.toDouble() ?? 0.0,
        (json['lng'] as num?)?.toDouble() ?? 0.0,
      ),
      roadName: json['roadName'] as String? ?? '',
      distanceMeters: (json['distanceMeters'] as num?)?.toDouble() ?? 0.0,
      durationSeconds: (json['durationSeconds'] as num?)?.toDouble() ?? 0.0,
      exitNumber: json['exitNumber'] as int?,
      icon: parsed.icon,
    );
  }
}

/// Holds state for live navigation visual instruction card and voice engine.
class NavigationInstructionState {
  final RouteStep? currentStep;
  final RouteStep? nextStep;
  final double? distanceToStepMeters;
  final bool isOffRoute;
  final double? offRouteDistanceMeters;
  final bool isDestinationReached;
  final String? voiceToSpeak;
  final int activeStepIndex;
  final int totalSteps;
  final NavLanguage language;
  final bool isVoiceUnavailable;

  const NavigationInstructionState({
    required this.currentStep,
    this.nextStep,
    required this.distanceToStepMeters,
    this.isOffRoute = false,
    this.offRouteDistanceMeters,
    this.isDestinationReached = false,
    this.voiceToSpeak,
    required this.activeStepIndex,
    required this.totalSteps,
    this.language = NavLanguage.english,
    this.isVoiceUnavailable = false,
  });

  static const empty = NavigationInstructionState(
    currentStep: null,
    nextStep: null,
    distanceToStepMeters: null,
    activeStepIndex: 0,
    totalSteps: 0,
    language: NavLanguage.english,
    isVoiceUnavailable: false,
  );
}

/// Core engine managing real-time GPS step tracking, announcement stages, and speech.
class NavigationInstructionEngine {
  List<RouteStep> _steps = const [];
  List<double> _stepCumulativeMeters = const [];
  double _totalRouteMeters = 0.0;

  int _currentStepIndex = 0;
  final Map<int, Set<AnnouncementStage>> _announcedStages = {};
  bool _voiceEnabled = true;
  NavLanguage _language = NavLanguage.english;
  VoiceGenderPreference _voiceGender = VoiceGenderPreference.any;
  String? _preferredVoiceName;
  bool _isVoiceUnavailable = false;
  bool _isRequestedGenderUnavailable = false;
  int _lastKnownLanguageVoiceCount = 0;
  bool _isSessionActive = false;
  String? _lastSpokenText;
  DateTime? _lastSpokenTime;
  SpeechPriority? _activePriority;
  String Function(NavLanguage)? _lastRepeatableBuilder;

  /// Optional callback invoked when voice availability or repeatable instruction changes.
  VoidCallback? onVoiceStateChanged;

  NavigationInstructionEngine() {
    WebSpeechHelper.addVoicesChangedListener(_onVoicesChanged);
    _checkVoiceAvailability();
  }

  void _onVoicesChanged() {
    final prevUnavailable = _isVoiceUnavailable;
    final prevGenderUnavailable = _isRequestedGenderUnavailable;
    final prevCount = _lastKnownLanguageVoiceCount;
    _checkVoiceAvailability();
    if (prevUnavailable != _isVoiceUnavailable ||
        prevGenderUnavailable != _isRequestedGenderUnavailable ||
        prevCount != _lastKnownLanguageVoiceCount) {
      onVoiceStateChanged?.call();
    }
  }

  void _checkVoiceAvailability() {
    final langVoices = WebSpeechHelper.getVoicesForLanguage(_language.bcp47);
    _lastKnownLanguageVoiceCount = langVoices.length;

    // Clear missing specific voice name cleanly if browser voices no longer contain it.
    if (_preferredVoiceName != null && langVoices.isNotEmpty) {
      if (!WebSpeechHelper.hasVoiceByNameForLanguage(
        _language.bcp47,
        _preferredVoiceName!,
      )) {
        _preferredVoiceName = null;
      }
    }

    if (WebSpeechHelper.isSupported) {
      final hasAnyLangVoice = WebSpeechHelper.hasVoiceForLanguage(
        _language.bcp47,
      );
      final hasMatchingVoice = WebSpeechHelper.hasVoiceForLanguage(
        _language.bcp47,
        genderPreference: _voiceGender,
        preferredVoiceName: _preferredVoiceName,
      );
      _isVoiceUnavailable = !hasMatchingVoice;
      _isRequestedGenderUnavailable =
          _voiceGender != VoiceGenderPreference.any &&
          hasAnyLangVoice &&
          !hasMatchingVoice;
    } else {
      _isVoiceUnavailable = false;
      _isRequestedGenderUnavailable = false;
    }
  }

  void dispose() {
    WebSpeechHelper.removeVoicesChangedListener(_onVoicesChanged);
    onVoiceStateChanged = null;
    onSpeechDispatched = null;
  }

  /// Optional callback invoked right before navigation dispatches TTS speech.
  void Function(SpeechPriority priority)? onSpeechDispatched;

  /// Returns true when high or critical navigation speech is currently active or holding.
  bool get isHighOrCriticalSpeechActive {
    if (_activePriority == null) return false;
    if (_activePriority != SpeechPriority.high &&
        _activePriority != SpeechPriority.critical) {
      return false;
    }
    if (WebSpeechHelper.isSpeaking) return true;
    final spokenAt = _lastSpokenTime;
    if (spokenAt == null) return false;
    return DateTime.now().difference(spokenAt).inSeconds <
        _priorityHoldSeconds(_activePriority!);
  }

  bool get voiceEnabled => _voiceEnabled;
  NavLanguage get language => _language;
  VoiceGenderPreference get voiceGender => _voiceGender;
  String? get preferredVoiceName => _preferredVoiceName;
  bool get isVoiceUnavailable => _isVoiceUnavailable;
  bool get isRequestedGenderUnavailable => _isRequestedGenderUnavailable;
  List<BrowserVoiceInfo> get availableVoicesForCurrentLanguage =>
      WebSpeechHelper.getVoicesForLanguage(_language.bcp47);
  List<BrowserVoiceInfo> get availableMaleVoicesForCurrentLanguage =>
      WebSpeechHelper.getVoicesForLanguageAndGender(
        _language.bcp47,
        VoiceGenderPreference.male,
      );
  List<BrowserVoiceInfo> get availableFemaleVoicesForCurrentLanguage =>
      WebSpeechHelper.getVoicesForLanguageAndGender(
        _language.bcp47,
        VoiceGenderPreference.female,
      );
  int get currentStepIndex => _currentStepIndex;
  List<RouteStep> get steps => List.unmodifiable(_steps);
  bool get hasRepeatableInstruction =>
      _isSessionActive && _lastRepeatableBuilder != null;
  String? get lastRepeatableInstruction =>
      hasRepeatableInstruction ? _lastRepeatableBuilder!(_language) : null;
  bool get hasAnnouncedArrival => _announcedStages.values.any(
    (stages) => stages.contains(AnnouncementStage.stageArrived),
  );

  void setVoiceEnabled(bool enabled) {
    _voiceEnabled = enabled;
    if (!enabled) {
      _activePriority = null;
      WebSpeechHelper.stop();
    }
    onVoiceStateChanged?.call();
  }

  void setLanguage(NavLanguage lang) {
    _language = lang;
    _preferredVoiceName = null;
    _checkVoiceAvailability();
    onVoiceStateChanged?.call();
  }

  void setVoiceGenderPreference(VoiceGenderPreference gender) {
    _voiceGender = gender;
    // Clear incompatible specific voice if switching gender explicitly
    if (_preferredVoiceName != null &&
        !WebSpeechHelper.hasVoiceForLanguage(
          _language.bcp47,
          genderPreference: _voiceGender,
          preferredVoiceName: _preferredVoiceName,
        )) {
      _preferredVoiceName = null;
    }
    _checkVoiceAvailability();
    onVoiceStateChanged?.call();
  }

  void setPreferredVoiceName(String? voiceName) {
    final cleaned = voiceName?.trim();
    if (cleaned == null || cleaned.isEmpty) {
      _preferredVoiceName = null;
    } else {
      _preferredVoiceName = cleaned;
      // Align gender preference when user explicitly chooses a specific voice
      final matching = WebSpeechHelper.getVoicesForLanguage(_language.bcp47)
          .where((v) => v.name.trim().toLowerCase() == cleaned.toLowerCase())
          .toList();
      if (matching.isNotEmpty) {
        switch (matching.first.gender) {
          case BrowserVoiceGender.male:
            _voiceGender = VoiceGenderPreference.male;
            break;
          case BrowserVoiceGender.female:
            _voiceGender = VoiceGenderPreference.female;
            break;
          case BrowserVoiceGender.unknown:
            _voiceGender = VoiceGenderPreference.any;
            break;
        }
      }
    }
    _checkVoiceAvailability();
    onVoiceStateChanged?.call();
  }

  /// Reset and initialize engine with a selected route and its parsed steps.
  void initializeRoute(List<RouteStep> routeSteps, double totalMeters) {
    _steps = List.from(routeSteps);
    _totalRouteMeters = totalMeters > 0 ? totalMeters : 0.0;
    _currentStepIndex = 0;
    _announcedStages.clear();
    _isSessionActive = true;
    _lastSpokenText = null;
    _lastSpokenTime = null;
    _activePriority = null;
    _lastRepeatableBuilder = null;
    _checkVoiceAvailability();
    onVoiceStateChanged?.call();

    if (_steps.isEmpty) {
      _stepCumulativeMeters = const [];
      return;
    }

    // Precalculate cumulative distance to each step maneuver
    final cumulative = <double>[0.0];
    var acc = 0.0;
    for (var i = 0; i < _steps.length - 1; i++) {
      acc += _steps[i].distanceMeters;
      cumulative.add(acc);
    }
    _stepCumulativeMeters = cumulative;
  }

  /// Process new GPS fix and update step progression + voice announcement.
  NavigationInstructionState updateGpsPosition({
    required LatLng userPosition,
    required double userProgressMeters,
    double? gpsAccuracyMeters,
    bool isStaleGps = false,
    bool isOffRoute = false,
    double? offRouteMeters,
    bool isNavigationActive = true,
  }) {
    if (!isNavigationActive) {
      stop();
      return NavigationInstructionState.empty;
    }
    _isSessionActive = true;

    // Fallback when no OSRM steps are available
    if (_steps.isEmpty) {
      final remaining = math.max(0.0, _totalRouteMeters - userProgressMeters);
      final reached = remaining <= 35.0 && _totalRouteMeters > 0;
      return NavigationInstructionState(
        currentStep: RouteStep(
          instruction: reached
              ? 'Arrive at destination'
              : 'Follow the highlighted route',
          shortInstruction: reached ? 'Arrive' : 'Continue',
          maneuverType: reached ? 'arrive' : 'continue',
          location: userPosition,
          roadName: '',
          distanceMeters: remaining,
          durationSeconds: remaining / 12.0,
          icon: reached ? Icons.place_rounded : Icons.navigation_rounded,
        ),
        nextStep: null,
        distanceToStepMeters: remaining,
        isOffRoute: isOffRoute,
        offRouteDistanceMeters: offRouteMeters,
        isDestinationReached: reached,
        voiceToSpeak: null,
        activeStepIndex: 0,
        totalSteps: 0,
        language: _language,
        isVoiceUnavailable: _isVoiceUnavailable,
      );
    }

    // 1. Advance step index if user has progressed past the upcoming manoeuvre location
    while (_currentStepIndex < _steps.length - 1) {
      final nextStepProgress =
          (_currentStepIndex + 1 < _stepCumulativeMeters.length)
          ? _stepCumulativeMeters[_currentStepIndex + 1]
          : _totalRouteMeters;

      // 25m buffer past maneuver point before advancing to next step
      if (userProgressMeters > nextStepProgress + 25.0) {
        _currentStepIndex++;
      } else {
        break;
      }
    }

    final int targetManeuverIndex = (_currentStepIndex + 1 < _steps.length)
        ? _currentStepIndex + 1
        : _currentStepIndex;

    final targetStep = _steps[targetManeuverIndex];
    final nextUpcomingStep = (targetManeuverIndex + 1 < _steps.length)
        ? _steps[targetManeuverIndex + 1]
        : null;

    final targetProgressMeters =
        (targetManeuverIndex < _stepCumulativeMeters.length)
        ? _stepCumulativeMeters[targetManeuverIndex]
        : _totalRouteMeters;

    final distanceToManeuver = math.max(
      0.0,
      targetProgressManeuverDistance(targetProgressMeters, userProgressMeters),
    );

    final isArrival =
        targetStep.maneuverType == 'arrive' ||
        (_currentStepIndex == _steps.length - 1);
    final isReached = isArrival && distanceToManeuver <= 35.0;

    // 2. Check announcement trigger stage
    String? announcementToSpeak;
    final canAnnounce =
        !isOffRoute &&
        !isStaleGps &&
        (gpsAccuracyMeters == null || gpsAccuracyMeters <= 65.0);

    if (canAnnounce && !isReached) {
      final stage = evaluateAnnouncementStage(
        distanceToManeuverMeters: distanceToManeuver,
        stepTotalDistanceMeters: targetStep.distanceMeters,
        isArrival: isArrival,
      );

      if (stage != AnnouncementStage.none) {
        final stepAnnounced = _announcedStages.putIfAbsent(
          targetManeuverIndex,
          () => <AnnouncementStage>{},
        );

        if (!stepAnnounced.contains(stage)) {
          stepAnnounced.add(stage);
          final text = generateVoiceAnnouncement(
            targetStep,
            stage,
            distanceToManeuver,
          );
          final stepSnapshot = targetStep;
          final stageSnapshot = stage;
          final distSnapshot = distanceToManeuver;
          final priority = stage == AnnouncementStage.stageNow
              ? SpeechPriority.high
              : SpeechPriority.normal;
          final dispatched = speakAlert(
            message: text,
            priority: priority,
            recordAsRepeatable: true,
            repeatableBuilder: (lang) =>
                NavigationLocalizer.generateVoiceAnnouncement(
                  step: stepSnapshot,
                  stage: stageSnapshot,
                  distanceMeters: distSnapshot,
                  lang: lang,
                ),
            sameMessageCooldown: const Duration(seconds: 10),
            minGapBetweenUtterances: Duration.zero,
          );
          if (_voiceEnabled && dispatched) {
            announcementToSpeak = text;
          } else if (_voiceEnabled &&
              !dispatched &&
              WebSpeechHelper.isSupported == false) {
            announcementToSpeak = text;
          }
        }
      }
    } else if (isReached) {
      final stepAnnounced = _announcedStages.putIfAbsent(
        targetManeuverIndex,
        () => <AnnouncementStage>{},
      );
      if (!stepAnnounced.contains(AnnouncementStage.stageArrived)) {
        stepAnnounced.add(AnnouncementStage.stageArrived);
        final text = NavigationLocalizer.getDestinationArrivalAnnouncement(
          _language,
        );
        speakAlert(
          message: text,
          priority: SpeechPriority.critical,
          recordAsRepeatable: true,
          repeatableBuilder: (lang) =>
              NavigationLocalizer.getDestinationArrivalAnnouncement(lang),
          sameMessageCooldown: const Duration(seconds: 10),
          minGapBetweenUtterances: Duration.zero,
        );
        if (_voiceEnabled) {
          announcementToSpeak = text;
        }
      }
    }

    return NavigationInstructionState(
      currentStep: targetStep,
      nextStep: nextUpcomingStep,
      distanceToStepMeters: distanceToManeuver,
      isOffRoute: isOffRoute,
      offRouteDistanceMeters: offRouteMeters,
      isDestinationReached: isReached,
      voiceToSpeak: announcementToSpeak,
      activeStepIndex: targetManeuverIndex,
      totalSteps: _steps.length,
      language: _language,
      isVoiceUnavailable: _isVoiceUnavailable,
    );
  }

  /// Calculates route progress distance to manoeuvre.
  double targetProgressManeuverDistance(
    double targetMeters,
    double userMeters,
  ) {
    return targetMeters - userMeters;
  }

  /// Determine which announcement stage is applicable based on distance and step length.
  AnnouncementStage evaluateAnnouncementStage({
    required double distanceToManeuverMeters,
    required double stepTotalDistanceMeters,
    required bool isArrival,
  }) {
    if (distanceToManeuverMeters <= 35.0) {
      return AnnouncementStage.stageNow;
    }

    // 150m stage (100m to 180m): valid if step is at least 110m long
    if (distanceToManeuverMeters <= 180.0 && distanceToManeuverMeters >= 45.0) {
      if (stepTotalDistanceMeters >= 110.0 || isArrival) {
        return AnnouncementStage.stage150m;
      }
    }

    // 500m stage (400m to 550m): valid if step is at least 320m long
    if (distanceToManeuverMeters <= 550.0 &&
        distanceToManeuverMeters >= 220.0) {
      if (stepTotalDistanceMeters >= 320.0 || isArrival) {
        return AnnouncementStage.stage500m;
      }
    }

    return AnnouncementStage.none;
  }

  /// Formulate user-friendly speech text from the step and stage in the active language.
  String generateVoiceAnnouncement(
    RouteStep step,
    AnnouncementStage stage,
    double distanceMeters,
  ) {
    return NavigationLocalizer.generateVoiceAnnouncement(
      step: step,
      stage: stage,
      distanceMeters: distanceMeters,
      lang: _language,
    );
  }

  int _priorityHoldSeconds(SpeechPriority priority) {
    switch (priority) {
      case SpeechPriority.critical:
        return 5;
      case SpeechPriority.high:
        return 4;
      case SpeechPriority.normal:
        return 2;
      case SpeechPriority.low:
        return 1;
    }
  }

  /// Applies speech-only Tamil pronunciation and pause smoothing immediately
  /// before TTS dispatch without altering UI strings or [NavigationLocalizer] outputs.
  static String prepareTextForSpeech(String text, NavLanguage lang) {
    final trimmed = text.trim();
    if (trimmed.isEmpty || lang != NavLanguage.tamil) return trimmed;

    var out = trimmed;
    out = out.replaceAllMapped(
      RegExp(r'\b(?:Road|Rd\.?)-ல்(?=\s|$|[.,!?])', caseSensitive: false),
      (_) => 'ரோட்டில்',
    );
    out = out.replaceAllMapped(
      RegExp(r'\b(?:Road|Rd\.?)\b', caseSensitive: false),
      (_) => 'ரோடு',
    );
    out = out.replaceAllMapped(RegExp(r'\bSt\.?(?=\s|-ல்|$)'), (_) => 'தெரு');
    out = out.replaceAllMapped(
      RegExp(r'([A-Za-z0-9])-ல்(?=\s|$|[.,!?])'),
      (m) => '${m.group(1)} இல்',
    );
    out = out.replaceAllMapped(RegExp(r'(\d+)\.(\d+)(?=\s*கிலோமீட்டர்)'), (m) {
      final whole = m.group(1)!;
      final fracDigits = m.group(2)!.split('').join(' ');
      return '$whole புள்ளி $fracDigits';
    });
    out = out.replaceAllMapped(
      RegExp(r'(மீட்டரில்|தொலைவில்)\s+(?!உள்ள)(?=[^\s,.!?])'),
      (m) => '${m.group(1)}, ',
    );
    return out.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// Centralized, priority-aware voice dispatch preventing low-priority chatter from
  /// interrupting critical warnings while protecting critical alerts from routine cooldowns.
  bool speakAlert({
    required String message,
    SpeechPriority priority = SpeechPriority.normal,
    bool recordAsRepeatable = false,
    String Function(NavLanguage)? repeatableBuilder,
    bool allowOutsideSession = false,
    Duration sameMessageCooldown = const Duration(seconds: 15),
    Duration minGapBetweenUtterances = const Duration(seconds: 3),
  }) {
    final trimmed = message.trim();
    if (trimmed.isEmpty) return false;

    final canRecord =
        recordAsRepeatable &&
        (_isSessionActive || allowOutsideSession) &&
        repeatableBuilder != null;
    if (canRecord) {
      final wasNull = _lastRepeatableBuilder == null;
      _lastRepeatableBuilder = repeatableBuilder;
      if (wasNull) {
        onVoiceStateChanged?.call();
      }
    }

    if (!_voiceEnabled) return false;
    if (!_isSessionActive && !allowOutsideSession) return false;

    final now = DateTime.now();
    if (_lastSpokenText == trimmed &&
        _lastSpokenTime != null &&
        now.difference(_lastSpokenTime!) < sameMessageCooldown) {
      return false;
    }

    final bool activeSpeechBusy =
        _activePriority != null &&
        (WebSpeechHelper.isSpeaking ||
            (_lastSpokenTime != null &&
                now.difference(_lastSpokenTime!).inSeconds <
                    _priorityHoldSeconds(_activePriority!)));

    if (activeSpeechBusy && priority.index < _activePriority!.index) {
      // Lower-priority announcement cannot interrupt active higher-priority speech.
      return false;
    }

    if (priority != SpeechPriority.critical &&
        _activePriority != null &&
        priority.index <= _activePriority!.index &&
        _lastSpokenTime != null &&
        now.difference(_lastSpokenTime!) < minGapBetweenUtterances) {
      return false;
    }

    final bool holdExpired =
        _activePriority == null ||
        _lastSpokenTime == null ||
        now.difference(_lastSpokenTime!).inSeconds >=
            _priorityHoldSeconds(_activePriority!);

    final bool shouldInterrupt =
        WebSpeechHelper.isSpeaking &&
        (holdExpired || priority.index > _activePriority!.index);

    _lastSpokenText = trimmed;
    _lastSpokenTime = now;
    _activePriority = priority;
    onSpeechDispatched?.call(priority);

    final navOptions = _language == NavLanguage.tamil
        ? SpeechSynthesisOptions.tamilNavigation
        : SpeechSynthesisOptions.standard;
    final speechText = prepareTextForSpeech(trimmed, _language);

    final spoke = WebSpeechHelper.speak(
      speechText,
      lang: _language.bcp47,
      interrupt: shouldInterrupt,
      genderPreference: _voiceGender,
      preferredVoiceName: _preferredVoiceName,
      rate: navOptions.rate,
      pitch: navOptions.pitch,
      volume: navOptions.volume,
    );
    if (!spoke && WebSpeechHelper.isSupported) {
      if (!_isVoiceUnavailable) {
        _isVoiceUnavailable = true;
        onVoiceStateChanged?.call();
      }
      return false;
    }
    if (spoke && _isVoiceUnavailable) {
      _isVoiceUnavailable = false;
      onVoiceStateChanged?.call();
    }
    return spoke || !WebSpeechHelper.isSupported;
  }

  /// Repeats the latest meaningful instruction in the currently selected language.
  bool repeatLastInstruction({NavLanguage? overrideLang}) {
    if (!_isSessionActive || _lastRepeatableBuilder == null) {
      return false;
    }
    final lang = overrideLang ?? _language;
    final text = _lastRepeatableBuilder!(lang).trim();
    if (text.isEmpty || !_voiceEnabled) {
      return false;
    }

    _lastSpokenText = text;
    _lastSpokenTime = DateTime.now();
    _activePriority = SpeechPriority.high;
    onSpeechDispatched?.call(SpeechPriority.high);

    final navOptions = lang == NavLanguage.tamil
        ? SpeechSynthesisOptions.tamilNavigation
        : SpeechSynthesisOptions.standard;
    final speechText = prepareTextForSpeech(text, lang);

    final spoke = WebSpeechHelper.speak(
      speechText,
      lang: lang.bcp47,
      interrupt: true,
      genderPreference: _voiceGender,
      preferredVoiceName: _preferredVoiceName,
      rate: navOptions.rate,
      pitch: navOptions.pitch,
      volume: navOptions.volume,
    );
    if (!spoke && WebSpeechHelper.isSupported) {
      if (!_isVoiceUnavailable) {
        _isVoiceUnavailable = true;
        onVoiceStateChanged?.call();
      }
      return false;
    }
    if (spoke && _isVoiceUnavailable) {
      _isVoiceUnavailable = false;
      onVoiceStateChanged?.call();
    }
    return spoke || !WebSpeechHelper.isSupported;
  }

  void stop() {
    _isSessionActive = false;
    _activePriority = null;
    _lastSpokenText = null;
    _lastSpokenTime = null;
    _lastRepeatableBuilder = null;
    WebSpeechHelper.stop();
    onVoiceStateChanged?.call();
  }

  /// Format distance for UI display (e.g., '250 m', '1.4 km').
  static String formatDistance(double? meters) {
    if (meters == null || meters <= 0) return '0 m';
    if (meters >= 1000) {
      return '${(meters / 1000).toStringAsFixed(1)} km';
    }
    return '${meters.round()} m';
  }
}

/// A Google Maps-style prominent turn-by-turn navigation card with multilingual support.
class NavigationInstructionCard extends StatelessWidget {
  final RouteStep? currentStep;
  final RouteStep? nextStep;
  final double? distanceToStepMeters;
  final bool isOffRoute;
  final double? offRouteDistanceMeters;
  final bool isDestinationReached;
  final bool isVoiceEnabled;
  final VoidCallback onToggleVoice;
  final bool isDarkMode;
  final NavLanguage language;
  final ValueChanged<NavLanguage>? onSelectLanguage;
  final bool isVoiceUnavailable;
  final bool isCompact;
  final VoidCallback? onRepeatInstruction;
  final bool hasRepeatableInstruction;
  final VoiceGenderPreference voiceGender;
  final ValueChanged<VoiceGenderPreference>? onSelectVoiceGender;
  final String? preferredVoiceName;
  final ValueChanged<String?>? onSelectPreferredVoice;
  final List<BrowserVoiceInfo> availableVoices;
  final bool isRequestedGenderUnavailable;

  const NavigationInstructionCard({
    super.key,
    required this.currentStep,
    this.nextStep,
    required this.distanceToStepMeters,
    this.isOffRoute = false,
    this.offRouteDistanceMeters,
    this.isDestinationReached = false,
    required this.isVoiceEnabled,
    required this.onToggleVoice,
    required this.isDarkMode,
    this.language = NavLanguage.english,
    this.onSelectLanguage,
    this.isVoiceUnavailable = false,
    this.isCompact = false,
    this.onRepeatInstruction,
    this.hasRepeatableInstruction = false,
    this.voiceGender = VoiceGenderPreference.any,
    this.onSelectVoiceGender,
    this.preferredVoiceName,
    this.onSelectPreferredVoice,
    this.availableVoices = const [],
    this.isRequestedGenderUnavailable = false,
  });

  @override
  Widget build(BuildContext context) {
    final distStr = NavigationInstructionEngine.formatDistance(
      distanceToStepMeters,
    );

    final Color statusColor = isOffRoute
        ? const Color(0xffEF4444)
        : (isDestinationReached
              ? const Color(0xff10B981)
              : const Color(0xff00D9FF));

    final IconData mainIcon = isOffRoute
        ? Icons.warning_rounded
        : (isDestinationReached
              ? Icons.check_circle_rounded
              : (currentStep?.icon ?? Icons.straight_rounded));

    final String mainInstruction = NavigationLocalizer.getMainInstruction(
      currentStep: currentStep,
      isOffRoute: isOffRoute,
      isDestinationReached: isDestinationReached,
      lang: language,
    );

    final String subDetails = NavigationLocalizer.getSubDetails(
      currentStep: currentStep,
      isOffRoute: isOffRoute,
      offRouteDistanceMeters: offRouteDistanceMeters,
      isDestinationReached: isDestinationReached,
      lang: language,
    );

    final disableAnimations =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return AnimatedSwitcher(
      duration: disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 240),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: Container(
        key: ValueKey(
          '${currentStep?.instruction}_${isOffRoute}_${isDestinationReached}_${language.code}',
        ),
        constraints: BoxConstraints(maxWidth: isCompact ? 390 : 440),
        decoration: BoxDecoration(
          color: isDarkMode
              ? const Color(0xf0061224)
              : Colors.white.withValues(alpha: 0.97),
          borderRadius: BorderRadius.circular(isCompact ? 14 : 18),
          border: Border.all(
            color: isDarkMode
                ? statusColor.withValues(alpha: 0.5)
                : statusColor.withValues(alpha: 0.8),
            width: isCompact ? 1.2 : 1.4,
          ),
          boxShadow: [
            BoxShadow(
              color: statusColor.withValues(alpha: isDarkMode ? 0.22 : 0.15),
              blurRadius: isCompact ? 10 : 16,
              offset: const Offset(0, 3),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: isDarkMode ? 0.45 : 0.08),
              blurRadius: isCompact ? 5 : 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Primary Instruction Area
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isCompact ? 10 : 14,
                vertical: isCompact ? 8 : 12,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Maneuver Icon Disc
                  Container(
                    width: isCompact ? 36 : 48,
                    height: isCompact ? 36 : 48,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isOffRoute
                            ? const [Color(0xffEF4444), Color(0xff991B1B)]
                            : (isDestinationReached
                                  ? const [Color(0xff10B981), Color(0xff065F46)]
                                  : const [
                                      Color(0xff00D9FF),
                                      Color(0xff2563EB),
                                    ]),
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: statusColor.withValues(alpha: 0.40),
                          blurRadius: isCompact ? 6 : 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Icon(
                        mainIcon,
                        color: Colors.white,
                        size: isCompact ? 20 : 28,
                      ),
                    ),
                  ),
                  SizedBox(width: isCompact ? 8 : 12),
                  // Middle: Distance & Instruction Text
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            if (!isOffRoute && !isDestinationReached) ...[
                              Text(
                                distStr,
                                style: TextStyle(
                                  fontSize: isCompact ? 17 : 22,
                                  fontWeight: FontWeight.w900,
                                  color: isDarkMode
                                      ? const Color(0xff00D9FF)
                                      : const Color(0xff1D4ED8),
                                  letterSpacing: -0.5,
                                ),
                              ),
                              SizedBox(width: isCompact ? 6 : 8),
                            ],
                            Expanded(
                              child: Text(
                                mainInstruction,
                                style: TextStyle(
                                  fontSize: isCompact ? 13 : 14,
                                  fontWeight: FontWeight.w900,
                                  color: isOffRoute
                                      ? const Color(0xffEF4444)
                                      : (isDestinationReached
                                            ? const Color(0xff10B981)
                                            : (isDarkMode
                                                  ? Colors.white
                                                  : const Color(0xff0F172A))),
                                  letterSpacing: 0.3,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subDetails,
                          style: TextStyle(
                            fontSize: isCompact ? 10.5 : 11.5,
                            fontWeight: FontWeight.w600,
                            color: isOffRoute
                                ? const Color(0xffEF4444)
                                : (isDarkMode
                                      ? Colors.white70
                                      : const Color(0xff475569)),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  // Language Selector Pill
                  PopupMenuButton<NavLanguage>(
                    tooltip: 'Navigation Language (${language.displayName})',
                    initialValue: language,
                    onSelected: (NavLanguage selected) {
                      onSelectLanguage?.call(selected);
                    },
                    offset: const Offset(0, 38),
                    color: isDarkMode ? const Color(0xff081B35) : Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: isDarkMode
                            ? const Color(0xff00D9FF).withValues(alpha: 0.35)
                            : const Color(0xffCBD5E1),
                        width: 1.2,
                      ),
                    ),
                    itemBuilder: (context) => NavLanguage.values.map((lang) {
                      final isSelected = lang == language;
                      return PopupMenuItem<NavLanguage>(
                        value: lang,
                        height: 38,
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xff00D9FF)
                                          .withValues(alpha: 0.22)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(
                                  color: isSelected
                                      ? const Color(0xff00D9FF)
                                      : Colors.grey.withValues(alpha: 0.35),
                                  width: 1,
                                ),
                              ),
                              child: Text(
                                lang.shortCode,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: isSelected
                                      ? const Color(0xff00D9FF)
                                      : (isDarkMode
                                            ? Colors.white70
                                            : Colors.black87),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${lang.displayName} (${lang.englishName})',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? const Color(0xff00D9FF)
                                      : (isDarkMode
                                            ? Colors.white
                                            : Colors.black87),
                                ),
                              ),
                            ),
                            if (isSelected)
                              const Icon(
                                Icons.check_rounded,
                                size: 16,
                                color: Color(0xff00D9FF),
                              ),
                          ],
                        ),
                      );
                    }).toList(),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: isCompact ? 5 : 7,
                        vertical: isCompact ? 3.5 : 5,
                      ),
                      decoration: BoxDecoration(
                        color: isDarkMode
                            ? Colors.white.withValues(alpha: 0.08)
                            : Colors.black.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(isCompact ? 7 : 9),
                        border: Border.all(
                          color: isVoiceUnavailable && isVoiceEnabled
                              ? const Color(0xffF59E0B)
                              : (isDarkMode ? Colors.white24 : Colors.black12),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            language.shortCode,
                            style: TextStyle(
                              fontSize: isCompact ? 10.5 : 11.5,
                              fontWeight: FontWeight.w800,
                              color: isVoiceUnavailable && isVoiceEnabled
                                  ? const Color(0xffF59E0B)
                                  : (isDarkMode
                                        ? const Color(0xff00D9FF)
                                        : const Color(0xff1D4ED8)),
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.arrow_drop_down_rounded,
                            size: isCompact ? 13 : 15,
                            color: isVoiceUnavailable && isVoiceEnabled
                                ? const Color(0xffF59E0B)
                                : (isDarkMode
                                      ? Colors.white70
                                      : Colors.black54),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(width: isCompact ? 4 : 6),
                  if (onSelectVoiceGender != null) ...[
                    PopupMenuButton<String>(
                      tooltip:
                          '${NavigationLocalizer.getVoiceGenderLabel(voiceGender, language)} (${language.englishName})',
                      onSelected: (value) {
                        if (value == 'gender:any') {
                          onSelectVoiceGender?.call(VoiceGenderPreference.any);
                        } else if (value == 'gender:male') {
                          onSelectVoiceGender?.call(VoiceGenderPreference.male);
                        } else if (value == 'gender:female') {
                          onSelectVoiceGender?.call(
                            VoiceGenderPreference.female,
                          );
                        } else if (value.startsWith('voice:')) {
                          onSelectPreferredVoice?.call(value.substring(6));
                        }
                      },
                      offset: const Offset(0, 38),
                      color: isDarkMode
                          ? const Color(0xff081B35)
                          : Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: isDarkMode
                              ? const Color(0xff00D9FF).withValues(alpha: 0.35)
                              : const Color(0xffCBD5E1),
                          width: 1.2,
                        ),
                      ),
                      itemBuilder: (context) {
                        final hasMale = availableVoices.any(
                          (v) => v.gender == BrowserVoiceGender.male,
                        );
                        final hasFemale = availableVoices.any(
                          (v) => v.gender == BrowserVoiceGender.female,
                        );
                        return <PopupMenuEntry<String>>[
                          PopupMenuItem<String>(
                            value: 'gender:any',
                            height: 36,
                            child: Row(
                              children: [
                                Icon(
                                  Icons.record_voice_over_rounded,
                                  size: 14,
                                  color:
                                      voiceGender == VoiceGenderPreference.any
                                      ? const Color(0xff00D9FF)
                                      : (isDarkMode
                                            ? Colors.white70
                                            : Colors.black54),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    NavigationLocalizer.getVoiceGenderLabel(
                                      VoiceGenderPreference.any,
                                      language,
                                    ),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight:
                                          voiceGender ==
                                              VoiceGenderPreference.any
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: isDarkMode
                                          ? Colors.white
                                          : Colors.black87,
                                    ),
                                  ),
                                ),
                                if (voiceGender == VoiceGenderPreference.any &&
                                    preferredVoiceName == null)
                                  const Icon(
                                    Icons.check_rounded,
                                    size: 15,
                                    color: Color(0xff00D9FF),
                                  ),
                              ],
                            ),
                          ),
                          PopupMenuItem<String>(
                            value: 'gender:male',
                            height: 36,
                            child: Row(
                              children: [
                                Icon(
                                  Icons.man_rounded,
                                  size: 15,
                                  color: hasMale
                                      ? const Color(0xff38BDF8)
                                      : Colors.grey,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '${NavigationLocalizer.getVoiceGenderLabel(VoiceGenderPreference.male, language)}${hasMale ? '' : ' (N/A)'}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight:
                                          voiceGender ==
                                              VoiceGenderPreference.male
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: hasMale
                                          ? (isDarkMode
                                                ? Colors.white
                                                : Colors.black87)
                                          : Colors.grey,
                                    ),
                                  ),
                                ),
                                if (voiceGender == VoiceGenderPreference.male)
                                  const Icon(
                                    Icons.check_rounded,
                                    size: 15,
                                    color: Color(0xff00D9FF),
                                  ),
                              ],
                            ),
                          ),
                          PopupMenuItem<String>(
                            value: 'gender:female',
                            height: 36,
                            child: Row(
                              children: [
                                Icon(
                                  Icons.woman_rounded,
                                  size: 15,
                                  color: hasFemale
                                      ? const Color(0xffF472B6)
                                      : Colors.grey,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '${NavigationLocalizer.getVoiceGenderLabel(VoiceGenderPreference.female, language)}${hasFemale ? '' : ' (N/A)'}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight:
                                          voiceGender ==
                                              VoiceGenderPreference.female
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: hasFemale
                                          ? (isDarkMode
                                                ? Colors.white
                                                : Colors.black87)
                                          : Colors.grey,
                                    ),
                                  ),
                                ),
                                if (voiceGender == VoiceGenderPreference.female)
                                  const Icon(
                                    Icons.check_rounded,
                                    size: 15,
                                    color: Color(0xff00D9FF),
                                  ),
                              ],
                            ),
                          ),
                          if (availableVoices.length > 1) ...[
                            const PopupMenuDivider(height: 8),
                            ...availableVoices.map((v) {
                              final isSelectedVoice =
                                  preferredVoiceName != null &&
                                  preferredVoiceName!.toLowerCase() ==
                                      v.name.toLowerCase();
                              return PopupMenuItem<String>(
                                value: 'voice:${v.name}',
                                height: 34,
                                child: Row(
                                  children: [
                                    Text(
                                      NavigationLocalizer.getBrowserGenderTag(
                                        v.gender,
                                        language,
                                      ),
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w700,
                                        color:
                                            v.gender == BrowserVoiceGender.male
                                            ? const Color(0xff38BDF8)
                                            : (v.gender ==
                                                      BrowserVoiceGender.female
                                                  ? const Color(0xffF472B6)
                                                  : Colors.grey),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        v.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: isSelectedVoice
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          color: isDarkMode
                                              ? Colors.white
                                              : Colors.black87,
                                        ),
                                      ),
                                    ),
                                    if (isSelectedVoice)
                                      const Icon(
                                        Icons.check_rounded,
                                        size: 14,
                                        color: Color(0xff00D9FF),
                                      ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ];
                      },
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: isCompact ? 5 : 6,
                          vertical: isCompact ? 3.5 : 5,
                        ),
                        decoration: BoxDecoration(
                          color: isDarkMode
                              ? Colors.white.withValues(alpha: 0.08)
                              : Colors.black.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(
                            isCompact ? 7 : 9,
                          ),
                          border: Border.all(
                            color:
                                isRequestedGenderUnavailable && isVoiceEnabled
                                ? const Color(0xffF59E0B)
                                : (isDarkMode
                                      ? Colors.white24
                                      : Colors.black12),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              voiceGender == VoiceGenderPreference.female
                                  ? Icons.woman_rounded
                                  : (voiceGender == VoiceGenderPreference.male
                                        ? Icons.man_rounded
                                        : Icons.record_voice_over_rounded),
                              size: isCompact ? 12 : 14,
                              color:
                                  isRequestedGenderUnavailable && isVoiceEnabled
                                  ? const Color(0xffF59E0B)
                                  : (isDarkMode
                                        ? const Color(0xff00D9FF)
                                        : const Color(0xff1D4ED8)),
                            ),
                            const SizedBox(width: 2),
                            Text(
                              NavigationLocalizer.getVoiceGenderShortBadge(
                                voiceGender,
                                preferredVoiceName: preferredVoiceName,
                              ),
                              style: TextStyle(
                                fontSize: isCompact ? 9.5 : 10.5,
                                fontWeight: FontWeight.w800,
                                color:
                                    isRequestedGenderUnavailable &&
                                        isVoiceEnabled
                                    ? const Color(0xffF59E0B)
                                    : (isDarkMode
                                          ? const Color(0xff00D9FF)
                                          : const Color(0xff1D4ED8)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(width: isCompact ? 4 : 6),
                  ],
                  if (onRepeatInstruction != null) ...[
                    Tooltip(
                      message: hasRepeatableInstruction
                          ? NavigationLocalizer.getRepeatTooltip(language)
                          : NavigationLocalizer.getNoInstructionToRepeatMessage(
                              language,
                            ),
                      child: InkWell(
                        onTap: onRepeatInstruction,
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          width: isCompact ? 28 : 34,
                          height: isCompact ? 28 : 34,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: hasRepeatableInstruction
                                ? const Color(0xff00D9FF)
                                      .withValues(alpha: 0.12)
                                : (isDarkMode
                                      ? Colors.white10
                                      : Colors.black.withValues(alpha: 0.04)),
                            border: Border.all(
                              color: hasRepeatableInstruction
                                  ? const Color(0xff00D9FF)
                                        .withValues(alpha: 0.45)
                                  : (isDarkMode
                                        ? Colors.white24
                                        : Colors.black12),
                              width: 1,
                            ),
                          ),
                          child: Icon(
                            Icons.replay_rounded,
                            size: isCompact ? 15 : 17,
                            color: hasRepeatableInstruction
                                ? const Color(0xff00D9FF)
                                : (isDarkMode
                                      ? Colors.white38
                                      : Colors.black38),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: isCompact ? 4 : 6),
                  ],
                  // Voice Guidance Quick Toggle Button
                  Tooltip(
                    message: isVoiceEnabled
                        ? 'Voice guidance ON (Click to mute)'
                        : 'Voice guidance MUTED (Click to unmute)',
                    child: InkWell(
                      onTap: onToggleVoice,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: isCompact ? 28 : 36,
                        height: isCompact ? 28 : 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isVoiceEnabled
                              ? const Color(0xff00D9FF).withValues(alpha: 0.16)
                              : (isDarkMode
                                    ? Colors.white10
                                    : Colors.black.withValues(alpha: 0.05)),
                          border: Border.all(
                            color: isVoiceEnabled
                                ? const Color(0xff00D9FF).withValues(alpha: 0.5)
                                : (isDarkMode
                                      ? Colors.white24
                                      : Colors.black12),
                            width: 1,
                          ),
                        ),
                        child: Icon(
                          isVoiceEnabled
                              ? Icons.volume_up_rounded
                              : Icons.volume_off_rounded,
                          size: isCompact ? 15 : 18,
                          color: isVoiceEnabled
                              ? const Color(0xff00D9FF)
                              : (isDarkMode ? Colors.white38 : Colors.black38),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Voice unavailable advisory pill (if requested language voice is missing from browser)
            if (isVoiceUnavailable && isVoiceEnabled) ...[
              Container(
                margin: EdgeInsets.only(
                  left: isCompact ? 10 : 14,
                  right: isCompact ? 10 : 14,
                  bottom: isCompact ? 5 : 8,
                ),
                padding: EdgeInsets.symmetric(
                  horizontal: isCompact ? 8 : 10,
                  vertical: isCompact ? 3.5 : 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xffF59E0B).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: const Color(0xffF59E0B).withValues(alpha: 0.40),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: isCompact ? 12 : 14,
                      color: const Color(0xffF59E0B),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        NavigationLocalizer.getVoiceGenderUnavailableMessage(
                          voiceGender,
                          language,
                          hasAnyLanguageVoice: availableVoices.isNotEmpty,
                        ),
                        style: TextStyle(
                          fontSize: isCompact ? 9.5 : 10.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xffF59E0B),
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isRequestedGenderUnavailable &&
                        availableVoices.isNotEmpty &&
                        onSelectVoiceGender != null) ...[
                      const SizedBox(width: 6),
                      InkWell(
                        onTap: () => onSelectVoiceGender?.call(
                          VoiceGenderPreference.any,
                        ),
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xffF59E0B)
                                .withValues(alpha: 0.20),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: const Color(0xffF59E0B)
                                  .withValues(alpha: 0.60),
                              width: 0.8,
                            ),
                          ),
                          child: Text(
                            NavigationLocalizer.getVoiceGenderLabel(
                              VoiceGenderPreference.any,
                              language,
                            ),
                            style: const TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xffF59E0B),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            // Upcoming Next Manoeuvre Sub-strip
            if (nextStep != null && !isOffRoute && !isDestinationReached) ...[
              Container(
                height: 1,
                color: isDarkMode
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.black.withValues(alpha: 0.06),
              ),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: isCompact ? 10 : 14,
                  vertical: isCompact ? 4.5 : 7,
                ),
                decoration: BoxDecoration(
                  color: isDarkMode
                      ? const Color(0xff081B35).withValues(alpha: 0.65)
                      : const Color(0xffF8FAFC),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(isCompact ? 12 : 16),
                    bottomRight: Radius.circular(isCompact ? 12 : 16),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      nextStep!.icon,
                      size: isCompact ? 13 : 15,
                      color: isDarkMode
                          ? const Color(0xff00D9FF)
                          : const Color(0xff2563EB),
                    ),
                    SizedBox(width: isCompact ? 6 : 8),
                    Expanded(
                      child: Text(
                        '${NavigationLocalizer.getThenPrefix(language)}${nextStep!.localizedShortInstruction(language)}${nextStep!.roadName.isNotEmpty ? ' onto ${nextStep!.roadName}' : ''}',
                        style: TextStyle(
                          fontSize: isCompact ? 10 : 11,
                          fontWeight: FontWeight.w600,
                          color: isDarkMode
                              ? Colors.white70
                              : const Color(0xff475569),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (nextStep!.distanceMeters > 0)
                      Text(
                        NavigationInstructionEngine.formatDistance(
                          nextStep!.distanceMeters,
                        ),
                        style: TextStyle(
                          fontSize: isCompact ? 9.5 : 10.5,
                          fontWeight: FontWeight.w700,
                          color: isDarkMode
                              ? const Color(0xff00D9FF).withValues(alpha: 0.8)
                              : const Color(0xff2563EB),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
