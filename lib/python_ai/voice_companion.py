"""Deterministic, grounded AI Voice Companion engine for SafeRoute TN 2.0.

Answers active route and navigation-related questions in Tamil (ta-IN) and
English (en-IN) strictly from the validated route context provided by Flutter.
Never invents missing telemetry, never claims a safety score guarantees safety,
and rejects out-of-scope or unsupported-language queries cleanly.
"""

from __future__ import annotations

import math
import re
from typing import Any, Dict, List, Optional, Tuple

SUPPORTED_LANGUAGES = ("ta-IN", "en-IN")
MAX_PAYLOAD_BYTES = 16 * 1024
MAX_QUERY_LENGTH = 400

ALLOWED_ROUTE_CONTEXT_KEYS = frozenset({
    "origin",
    "destination",
    "distanceKm",
    "remainingKm",
    "durationMinutes",
    "etaMinutes",
    "navigationActive",
    "nextTurnText",
    "nextTurnDistanceMeters",
    "safetyScore",
    "accidentSafety",
    "roadSafety",
    "lightingSafety",
    "accessibilitySafety",
    "trafficSafety",
    "activeHazardAhead",
    "activeHazardDistanceMeters",
    "blackspotNearby",
    "blackspotDetails",
    "weatherSummary",
    "weatherCondition",
    "weatherTempC",
    "weatherRainfallMm",
    "weatherWindKmh",
    "alternativeRoutesCount",
    "recommendedRouteReason",
    "nearbyFacilitySummary",
    "nearestHospital",
    "nearestPolice",
    "nearestFuel",
    "hospitalsCount",
    "policeCount",
    "fuelCount",
})


def normalize_language(raw_language: Any) -> Optional[str]:
    """Normalize supported languages (`ta-IN` / `en-IN`); return None otherwise."""
    if not isinstance(raw_language, str):
        return None
    norm = raw_language.strip().replace("_", "-").lower()
    if norm in ("ta", "ta-in", "tamil"):
        return "ta-IN"
    if norm in ("en", "en-in", "en-us", "en-gb", "english"):
        return "en-IN"
    return None


def _clean_text(value: Any, max_len: int = 240) -> Optional[str]:
    if not isinstance(value, str):
        return None
    cleaned = re.sub(r"\s+", " ", value).strip()
    if not cleaned:
        return None
    return cleaned[:max_len]


def _clean_number(
    value: Any,
    min_value: Optional[float] = None,
    max_value: Optional[float] = None,
) -> Optional[float]:
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        return None
    num = float(value)
    if not math.isfinite(num):
        return None
    if min_value is not None and num < min_value:
        return None
    if max_value is not None and num > max_value:
        return None
    return num


def _clean_int(value: Any, min_value: int = 0, max_value: int = 10000) -> Optional[int]:
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        return None
    num = float(value)
    if not math.isfinite(num):
        return None
    val = int(round(num))
    if val < min_value or val > max_value:
        return None
    return val


def _clean_named_detail(value: Any) -> Any:
    if isinstance(value, str):
        return _clean_text(value, 200)
    if isinstance(value, dict):
        result: Dict[str, Any] = {}
        for key in (
            "type",
            "problemType",
            "category",
            "severity",
            "description",
            "landmark",
            "name",
            "address",
            "risk",
            "distanceMeters",
            "distance_meters",
            "distanceKm",
        ):
            if key not in value:
                continue
            item = value[key]
            if isinstance(item, str):
                cleaned = _clean_text(item, 140)
                if cleaned is not None:
                    result[key] = cleaned
            elif isinstance(item, (int, float)) and not isinstance(item, bool):
                num = _clean_number(item, min_value=0.0)
                if num is not None:
                    result[key] = num
        return result or None
    return None


def sanitize_route_context(raw_context: Any) -> Tuple[Dict[str, Any], Optional[str]]:
    """Whitelist and validate routeContext fields without mutating missing values."""
    if raw_context is None:
        return {}, None
    if not isinstance(raw_context, dict):
        return {}, "routeContext must be a JSON object."

    ctx: Dict[str, Any] = {}

    for text_key in (
        "origin",
        "destination",
        "nextTurnText",
        "weatherSummary",
        "weatherCondition",
        "recommendedRouteReason",
        "nearbyFacilitySummary",
    ):
        if text_key in raw_context:
            val = _clean_text(raw_context[text_key], 220)
            if val is not None:
                ctx[text_key] = val

    for non_neg_key in (
        "distanceKm",
        "remainingKm",
        "durationMinutes",
        "etaMinutes",
        "nextTurnDistanceMeters",
        "activeHazardDistanceMeters",
        "weatherRainfallMm",
        "weatherWindKmh",
    ):
        if non_neg_key in raw_context:
            val = _clean_number(raw_context[non_neg_key], min_value=0.0, max_value=100000.0)
            if val is not None:
                ctx[non_neg_key] = val

    if "weatherTempC" in raw_context:
        temp = _clean_number(raw_context["weatherTempC"], min_value=-40.0, max_value=70.0)
        if temp is not None:
            ctx["weatherTempC"] = temp

    for score_key in (
        "safetyScore",
        "accidentSafety",
        "roadSafety",
        "lightingSafety",
        "accessibilitySafety",
        "trafficSafety",
    ):
        if score_key in raw_context:
            val = _clean_number(raw_context[score_key], min_value=0.0, max_value=100.0)
            if val is not None:
                ctx[score_key] = val

    for bool_key in ("navigationActive", "blackspotNearby"):
        if bool_key in raw_context and isinstance(raw_context[bool_key], bool):
            ctx[bool_key] = raw_context[bool_key]

    for count_key in ("alternativeRoutesCount", "hospitalsCount", "policeCount", "fuelCount"):
        if count_key in raw_context:
            val = _clean_int(raw_context[count_key], min_value=0, max_value=500)
            if val is not None:
                ctx[count_key] = val

    for detail_key in (
        "activeHazardAhead",
        "blackspotDetails",
        "nearestHospital",
        "nearestPolice",
        "nearestFuel",
    ):
        if detail_key in raw_context and raw_context[detail_key] is not None:
            cleaned = _clean_named_detail(raw_context[detail_key])
            if cleaned is not None:
                ctx[detail_key] = cleaned

    return ctx, None


def _format_decimal_clean(value: float, decimals: int = 1) -> str:
    formatted = f"{value:.{decimals}f}"
    if "." in formatted:
        formatted = formatted.rstrip("0").rstrip(".")
    return formatted


_DIGIT_WORDS_EN = {
    "0": "zero",
    "1": "one",
    "2": "two",
    "3": "three",
    "4": "four",
    "5": "five",
    "6": "six",
    "7": "seven",
    "8": "eight",
    "9": "nine",
}

_SMALL_NUM_WORDS_EN = {
    0: "zero",
    1: "one",
    2: "two",
    3: "three",
    4: "four",
    5: "five",
    6: "six",
    7: "seven",
    8: "eight",
    9: "nine",
    10: "ten",
    11: "eleven",
    12: "twelve",
    13: "thirteen",
    14: "fourteen",
    15: "fifteen",
    16: "sixteen",
    17: "seventeen",
    18: "eighteen",
    19: "nineteen",
    20: "twenty",
    30: "thirty",
    40: "forty",
    50: "fifty",
    60: "sixty",
    70: "seventy",
    80: "eighty",
    90: "ninety",
}


def _int_to_english_words(n: int) -> str:
    if n < 0 or n >= 1000:
        return str(n)
    if n in _SMALL_NUM_WORDS_EN:
        return _SMALL_NUM_WORDS_EN[n]
    if n < 100:
        tens = (n // 10) * 10
        ones = n % 10
        return f"{_SMALL_NUM_WORDS_EN[tens]} {_SMALL_NUM_WORDS_EN[ones]}"
    hundreds = n // 100
    rem = n % 100
    if rem == 0:
        return f"{_SMALL_NUM_WORDS_EN[hundreds]} hundred"
    return f"{_SMALL_NUM_WORDS_EN[hundreds]} hundred and {_int_to_english_words(rem)}"


def _decimal_to_english_spoken(value: float) -> str:
    text = _format_decimal_clean(value, 1)
    if "." not in text:
        return _int_to_english_words(int(text))
    whole_str, frac_str = text.split(".", 1)
    whole_words = _int_to_english_words(int(whole_str))
    frac_words = " ".join(_DIGIT_WORDS_EN.get(ch, ch) for ch in frac_str)
    return f"{whole_words} point {frac_words}"


_TAMIL_UNITS = {
    0: "பூஜ்ஜியம்",
    1: "ஒன்று",
    2: "இரண்டு",
    3: "மூன்று",
    4: "நான்கு",
    5: "ஐந்து",
    6: "ஆறு",
    7: "ஏழு",
    8: "எட்டு",
    9: "ஒன்பது",
    10: "பத்து",
    11: "பதினொன்று",
    12: "பன்னிரண்டு",
    13: "பதிமூன்று",
    14: "பதினான்கு",
    15: "பதினைந்து",
    16: "பதினாறு",
    17: "பதினேழு",
    18: "பதினெட்டு",
    19: "பத்தொன்பது",
}

_TAMIL_TENS_EXACT = {
    20: "இருபது",
    30: "முப்பது",
    40: "நாற்பது",
    50: "ஐம்பது",
    60: "அறுபது",
    70: "எழுபது",
    80: "எண்பது",
    90: "தொண்ணூறு",
}

_TAMIL_TENS_PREFIX_VOWEL = {
    20: "இருபத்த",
    30: "முப்பத்த",
    40: "நாற்பத்த",
    50: "ஐம்பத்த",
    60: "அறுபத்த",
    70: "எழுபத்த",
    80: "எண்பத்த",
    90: "தொண்ணூற்ற",
}

_TAMIL_TENS_PREFIX_CONSONANT = {
    20: "இருபத்தி",
    30: "முப்பத்தி",
    40: "நாற்பத்தி",
    50: "ஐம்பத்தி",
    60: "அறுபத்தி",
    70: "எழுபத்தி",
    80: "எண்பத்தி",
    90: "தொண்ணூற்றி",
}

_TAMIL_HUNDREDS_EXACT = {
    1: "நூறு",
    2: "இருநூறு",
    3: "முந்நூறு",
    4: "நானூறு",
    5: "ஐந்நூறு",
    6: "அறுநூறு",
    7: "எழுநூறு",
    8: "எண்ணூறு",
    9: "தொள்ளாயிரம்",
}

_TAMIL_HUNDREDS_PREFIX = {
    1: "நூற்று",
    2: "இருநூற்று",
    3: "முந்நூற்று",
    4: "நானூற்று",
    5: "ஐந்நூற்று",
    6: "அறுநூற்று",
    7: "எழுநூற்று",
    8: "எண்ணூற்று",
    9: "தொள்ளாயிரத்து",
}


_TAMIL_VOWEL_UNIT_SUFFIX = {
    1: "\u0bcaன்று",   # ொன்று -> இருபத்தொன்று
    2: "\u0bbfரண்டு",  # ிரண்டு -> எண்பத்திரண்டு
    5: "\u0bc8ந்து",   # ைந்து -> இருபத்தைந்து
    6: "\u0bbeறு",    # ாறு -> இருபத்தாறு
    7: "\u0bc7ழு",    # ேழு -> இருபத்தேழு
    8: "\u0bc6ட்டு",   # ெட்டு -> இருபத்தெட்டு
    9: "\u0bcaன்பது", # ொன்பது -> இருபத்தொன்பது
}


def int_to_tamil_words(n: int) -> str:
    """Convert a non-negative integer (0..99999) into natural spoken Tamil words."""
    if n < 0 or n >= 100000:
        return str(n)
    if n < 20:
        return _TAMIL_UNITS[n]
    if n < 100:
        tens = (n // 10) * 10
        unit = n % 10
        if unit == 0:
            return _TAMIL_TENS_EXACT[tens]
        if unit in (3, 4):
            return f"{_TAMIL_TENS_PREFIX_CONSONANT[tens]} {_TAMIL_UNITS[unit]}"
        return f"{_TAMIL_TENS_PREFIX_VOWEL[tens]}{_TAMIL_VOWEL_UNIT_SUFFIX[unit]}"
    if n < 1000:
        hundreds = n // 100
        rem = n % 100
        if rem == 0:
            return _TAMIL_HUNDREDS_EXACT[hundreds]
        return f"{_TAMIL_HUNDREDS_PREFIX[hundreds]} {int_to_tamil_words(rem)}"
    thousands = n // 1000
    rem = n % 1000
    if thousands == 1:
        if rem == 0:
            return "ஆயிரம்"
        return f"ஆயிரத்து {int_to_tamil_words(rem)}"
    if rem == 0:
        return f"{int_to_tamil_words(thousands)} ஆயிரம்"
    return f"{int_to_tamil_words(thousands)} ஆயிரத்து {int_to_tamil_words(rem)}"


def decimal_to_tamil_spoken(value: float, *, as_modifier: bool = False) -> str:
    """Convert integer or decimal float into natural Tamil spoken words."""
    if value < 0 or not math.isfinite(value):
        return _TAMIL_UNITS[0]
    text = _format_decimal_clean(value, 1)
    if "." not in text:
        num = int(text)
        if as_modifier and num == 1:
            return "ஒரு"
        return int_to_tamil_words(num)
    whole_str, frac_str = text.split(".", 1)
    whole_words = int_to_tamil_words(int(whole_str))
    frac_words = " ".join(int_to_tamil_words(int(ch)) for ch in frac_str)
    return f"{whole_words} புள்ளி {frac_words}"


def _format_km_pair(km: float, lang: str) -> Tuple[str, str]:
    clean = _format_decimal_clean(km, 1)
    if lang == "ta-IN":
        spoken_num = decimal_to_tamil_spoken(km, as_modifier=True)
        return f"{spoken_num} கிலோமீட்டர்", f"{clean} கி.மீ"
    unit = "kilometre" if clean == "1" else "kilometres"
    return f"{_decimal_to_english_spoken(km)} {unit}", f"{clean} km"


def _format_meters_pair(meters: float, lang: str) -> Tuple[str, str]:
    if meters >= 1000:
        return _format_km_pair(meters / 1000.0, lang)
    rounded = max(0, int(round(meters)))
    if lang == "ta-IN":
        spoken_num = "ஒரு" if rounded == 1 else int_to_tamil_words(rounded)
        return f"{spoken_num} மீட்டர்", f"{rounded} மீ"
    unit = "metre" if rounded == 1 else "metres"
    return f"{rounded} {unit}", f"{rounded} m"


def _format_duration_pair(minutes: float, lang: str) -> Tuple[str, str]:
    total = max(0, int(round(minutes)))
    hours, mins = divmod(total, 60)
    if lang == "ta-IN":
        if hours > 0 and mins > 0:
            hr_num = "ஒரு" if hours == 1 else int_to_tamil_words(hours)
            min_num = "ஒரு" if mins == 1 else int_to_tamil_words(mins)
            min_unit = "நிமிடம்" if mins == 1 else "நிமிடங்கள்"
            return f"{hr_num} மணி நேரம் {min_num} {min_unit}", f"{hours}h {mins}m"
        if hours > 0:
            hr_num = "ஒரு" if hours == 1 else int_to_tamil_words(hours)
            return f"{hr_num} மணி நேரம்", f"{hours}h"
        if mins == 1:
            return "ஒரு நிமிடம்", "1 நிமி"
        return f"{int_to_tamil_words(mins)} நிமிடங்கள்", f"{mins} நிமி"
    if hours > 0 and mins > 0:
        hr_word = "hour" if hours == 1 else "hours"
        min_word = "minute" if mins == 1 else "minutes"
        return f"{hours} {hr_word} and {mins} {min_word}", f"{hours}h {mins}m"
    if hours > 0:
        hr_word = "hour" if hours == 1 else "hours"
        return f"{hours} {hr_word}", f"{hours}h"
    min_word = "minute" if mins == 1 else "minutes"
    return f"{mins} {min_word}", f"{mins} min"


def _clean_text_for_tamil_speech(text: str) -> str:
    """Keep proper nouns intact while smoothing awkward abbreviations and suffixes for Tamil TTS."""
    out = re.sub(r"\bSafeRoute(?:\s+TN)?\b", "சேஃப் ரூட்", text, flags=re.IGNORECASE)
    out = re.sub(r"\b(?:Road|Rd\.?)-ல்(?=\s|$|[.,!?])", "ரோட்டில்", out, flags=re.IGNORECASE)
    out = re.sub(r"\b(?:Road|Rd\.?)\b", "ரோடு", out, flags=re.IGNORECASE)
    out = re.sub(r"([A-Za-z0-9])-ல்(?=\s|$|[.,!?])", r"\1 இல்", out)
    out = re.sub(r"([A-Za-z0-9])-இல்(?=\s|$|[.,!?])", r"\1 இல்", out)
    out = re.sub(r"\bSt\.?\b", "தெரு", out)
    out = re.sub(r"\bHwy\b", "நெடுஞ்சாலை", out, flags=re.IGNORECASE)
    out = re.sub(r"\bGH\b", "அரசு மருத்துவமனை", out)
    out = re.sub(r"\bkm\b", "கிலோமீட்டர்", out, flags=re.IGNORECASE)
    return re.sub(r"\s+", " ", out).strip()


def _localize_weather_for_tamil(raw_text: Optional[str]) -> Optional[str]:
    if not raw_text:
        return None
    norm = raw_text.lower()
    if any(k in norm for k in ("heavy rain", "thunderstorm", "heavy shower", "storm")):
        return "கனமழை"
    if any(k in norm for k in ("light rain", "drizzle", "light shower")):
        return "லேசான மழை"
    if "rain" in norm or "shower" in norm:
        return "மழை பெய்யுது"
    if any(k in norm for k in ("fog", "mist", "haze")):
        return "பனிமூட்டம்"
    if any(k in norm for k in ("cloud", "overcast")):
        return "வானம் மேகமூட்டமாக இருக்கு"
    if any(k in norm for k in ("clear", "sunny", "fair")):
        return "வானம் தெளிவாக இருக்கு"
    return _clean_text_for_tamil_speech(raw_text)


def _localize_hazard_for_tamil(raw_text: Optional[str]) -> str:
    if not raw_text:
        return "சாலையில் ஒரு ஆபத்து"
    norm = raw_text.lower()
    if any(k in norm for k in ("waterlog", "flood", "stagnant water")):
        return "தண்ணீர் தேங்கியிருக்கு"
    if "pothole" in norm:
        return "சாலையில் பள்ளம் இருக்கு"
    if any(k in norm for k in ("road closure", "road closed", "closed", "block")):
        return "சாலை மூடப்பட்டிருக்கு"
    if any(k in norm for k in ("accident", "crash", "collision")):
        return "விபத்து"
    if any(k in norm for k in ("construction", "road work", "repair")):
        return "சாலைப் பணி நடக்குது"
    if any(k in norm for k in ("traffic", "congestion", "jam")):
        return "போக்குவரத்து நெரிசல் இருக்கு"
    return _clean_text_for_tamil_speech(raw_text)


def _localize_route_reason_for_tamil(reason: Optional[str]) -> str:
    if not reason:
        return ""
    norm = reason.lower()
    if any(k in norm for k in ("longer", "more time", "extra time", "slower")):
        return "ஆனா அந்த வழியில் கொஞ்சம் கூடுதல் நேரம் ஆகலாம்."
    if any(k in norm for k in ("traffic", "congestion")) and any(k in norm for k in ("light", "illumination")):
        return "சிறந்த வழியில் டிராபிக் கம்மியாகவும், வெளிச்சம் அதிகமாகவும் இருக்கு."
    if any(k in norm for k in ("traffic", "faster", "delay")):
        return "சிறந்த வழியில் டிராபிக் நெரிசல் கம்மியா இருக்கு."
    if any(k in norm for k in ("safe", "safety", "score")):
        return "பாதுகாப்பு மதிப்பீடு அடிப்படையில் சிறந்த வழி தேர்ந்தெடுக்கப்பட்டிருக்கு."
    return _clean_text_for_tamil_speech(reason)


def _has_route_context(ctx: Dict[str, Any]) -> bool:
    return any(
        k in ctx
        for k in (
            "origin",
            "destination",
            "distanceKm",
            "remainingKm",
            "durationMinutes",
            "etaMinutes",
            "safetyScore",
            "nextTurnText",
        )
    )


_ROUTE_DOMAIN_KEYWORDS = (
    # English
    "route", "navigation", "navigate", "turn", "direction", "next", "destination",
    "origin", "start", "trip", "journey", "drive", "driving", "reach", "arrive",
    "arrival", "eta", "time", "far", "distance", "km", "kilometre", "kilometer",
    "metre", "meter", "safe", "safety", "score", "risk", "hazard", "danger",
    "blackspot", "black spot", "accident", "traffic", "road", "light", "lighting",
    "weather", "rain", "wind", "storm", "flood", "waterlogging", "pothole",
    "alternative", "alternate", "other way", "reroute", "hospital", "police",
    "petrol", "fuel", "diesel", "gas", "ev", "charging", "station", "facility",
    "facilities", "nearest", "nearby", "summary", "status", "how long",
    # Tamil
    "வழி", "பாதை", "பயணம்", "இலக்கு", "தூரம்", "கிமீ", "கிலோமீட்டர்", "மீட்டர்",
    "நேரம்", "எப்போ", "எப்போது", "சேருவ", "வருவ", "திருப்ப", "அடுத்த",
    "பாதுகாப்பு", "பாதுகாப்பா", "ஆபத்து", "எச்சரிக்கை", "விபத்து", "பிளாக்ஸ்பாட்",
    "போக்குவரத்து", "டிராபிக்", "வெளிச்சம்", "சாலை", "மழை", "வானிலை", "காற்று",
    "வெள்ளம்", "குழி", "மாற்று", "வேறு", "மருத்துவமனை", "ஆஸ்பத்திரி",
    "காவல்", "போலீஸ்", "பெட்ரோல்", "எரிபொருள்", "அருகில்", "நிலை",
)

_EXPLICIT_OUT_OF_SCOPE_PHRASES = (
    "joke", "jokes", "poem", "story", "python", "javascript", "java ", "c++",
    "code", "program", "homework", "cricket", "football", "movie", "song",
    "music", "recipe", "cook", "president", "prime minister", "capital of",
    "bitcoin", "crypto", "stock market", "who won", "who is the", "translate",
    "நகைச்சுவை", "கதை", "கவிதை", "பாடல்", "சினிமா", "கிரிக்கெட்", "சமையல்",
    "பிரதமர்", "தலைநகர்", "பங்குச்சந்தை",
)


def classify_intent(query: str) -> str:
    """Deterministically classify a route companion query into supported intents."""
    q = query.lower().strip()

    has_domain_cue = any(kw in q for kw in _ROUTE_DOMAIN_KEYWORDS)
    has_off_topic_cue = any(kw in q for kw in _EXPLICIT_OUT_OF_SCOPE_PHRASES)

    if has_off_topic_cue and not has_domain_cue:
        return "out_of_scope"

    if not has_domain_cue:
        return "out_of_scope"

    # Reject city weather/trivia questions about unrelated places if route is not referenced
    if ("weather in " in q or "temperature in " in q) and not any(
        w in q for w in ("route", "trip", "way", "here", "வழி", "பாதை")
    ):
        return "out_of_scope"

    # 1. Nearby hospitals, police stations, and petrol stations
    # Require explicit facility nouns rather than bare proximity words so queries like
    # "Is there any blackspot nearby?" route to blackspot_info cleanly.
    if any(
        kw in q
        for kw in (
            "hospital", "police", "petrol", "fuel", "diesel", "gas", "ev",
            "charging", "clinic", "medical", "facility", "facilities",
            "pharmacy", "மருத்துவமனை", "ஆஸ்பத்திரி", "காவல்", "போலீஸ்",
            "பெட்ரோல்", "எரிபொருள்",
        )
    ):
        return "nearby_facilities"

    # 2. Next navigation instruction / turn
    if any(
        kw in q
        for kw in (
            "next turn", "next instruction", "next step", "next maneuver",
            "which way", "turn next", "where do i turn", "turn",
            "அடுத்த திருப்பம்", "திருப்பம்", "அடுத்த வழி", "எங்கே திரும்ப",
        )
    ):
        return "next_instruction"

    # 3. ETA / arrival time
    if any(
        kw in q
        for kw in (
            "eta", "when will i reach", "when do i reach", "when will i arrive",
            "arrival", "how long", "time left", "remaining time", "minutes left",
            "reach", "arrive",
            "எப்போ", "எப்போது", "எவ்வளவு நேரம்", "சேருவ", "வருகை", "நேரம்",
        )
    ):
        return "eta"

    # 4. Remaining distance
    if any(
        kw in q
        for kw in (
            "remaining distance", "distance left", "how far", "km left",
            "kilometers left", "kilometres left", "distance",
            "எவ்வளவு தூரம்", "மீதமுள்ள தூரம்", "மீதம்", "தூரம்",
        )
    ):
        return "remaining_distance"

    # 5. Blackspot info
    if any(
        kw in q
        for kw in (
            "blackspot", "black spot", "accident zone", "accident prone",
            "பிளாக்ஸ்பாட்", "விபத்து பகுதி", "விபத்து மண்டலம்",
        )
    ):
        return "blackspot_info"

    # 6. Hazards ahead
    if any(
        kw in q
        for kw in (
            "hazard", "hazards", "danger ahead", "any danger", "obstacle",
            "roadblock", "flood", "waterlogging", "pothole", "warning",
            "ahead", "ஆபத்து", "தடை", "வெள்ளம்", "குழி", "எச்சரிக்கை",
        )
    ):
        return "hazards_ahead"

    # 7. Weather along route
    if any(
        kw in q
        for kw in (
            "weather", "rain", "raining", "wind", "storm", "visibility",
            "forecast", "temperature", "வானிலை", "மழை", "காற்று",
        )
    ):
        return "weather_route"

    # 8. Alternative routes
    if (
        any(w in q for w in ("வேறு", "இன்னொரு", "மாற்று"))
        and any(r in q for r in ("வழி", "பாதை"))
    ) or any(
        kw in q
        for kw in (
            "alternative", "alternate", "other route", "another route",
            "better route", "safer route", "switch route", "reroute",
            "compare route", "மாற்று வழி", "வேறு வழி", "மாற்றுப் பாதை",
        )
    ):
        return "alternative_routes"

    # 9. Route safety score and factor explanations
    if any(
        kw in q
        for kw in (
            "safe", "safety", "score", "risk", "traffic", "lighting",
            "road condition", "road safety", "accessibility", "accident",
            "பாதுகாப்பு", "பாதுகாப்பா", "மதிப்பெண்", "போக்குவரத்து",
            "வெளிச்சம்", "சாலை",
        )
    ):
        return "route_safety"

    # 10. Current route and destination
    if any(
        kw in q
        for kw in (
            "route", "destination", "origin", "where am i going", "trip",
            "journey", "summary", "status", "வழி", "பாதை", "இலக்கு", "பயணம்",
        )
    ):
        return "current_route"

    return "out_of_scope"


def _describe_facility(
    entry: Any,
    fallback_label: str,
    language: str,
    *,
    spoken: bool = False,
) -> Optional[str]:
    if isinstance(entry, str):
        return _clean_text_for_tamil_speech(entry) if (language == "ta-IN" and spoken) else entry
    if isinstance(entry, dict):
        name = str(entry.get("name") or entry.get("landmark") or fallback_label)
        spoken_name = _clean_text_for_tamil_speech(name) if language == "ta-IN" else name
        dist_m = entry.get("distanceMeters") or entry.get("distance_meters")
        dist_km = entry.get("distanceKm")
        if isinstance(dist_m, (int, float)):
            sp_d, dp_d = _format_meters_pair(float(dist_m), language)
            dist_label = sp_d if spoken else dp_d
            if language == "ta-IN" and spoken:
                return f"{spoken_name}, சுமார் {dist_label} தூரத்துல இருக்கு"
            return f"{name} ({dist_label})" if not spoken else f"{name}, about {dist_label} away"
        if isinstance(dist_km, (int, float)):
            sp_d, dp_d = _format_km_pair(float(dist_km), language)
            dist_label = sp_d if spoken else dp_d
            if language == "ta-IN" and spoken:
                return f"{spoken_name}, சுமார் {dist_label} தூரத்துல இருக்கு"
            return f"{name} ({dist_label})" if not spoken else f"{name}, about {dist_label} away"
        return spoken_name if (language == "ta-IN" and spoken) else name
    return None


def _build_response(
    *,
    language: str,
    intent: str,
    spoken_text: str,
    display_text: str,
    data_available: bool,
) -> Dict[str, Any]:
    return {
        "success": True,
        "language": language,
        "spokenText": re.sub(r"\s+", " ", spoken_text).strip(),
        "displayText": re.sub(r"\s+", " ", display_text).strip(),
        "intent": intent,
        "dataAvailable": data_available,
    }


def generate_companion_response(
    query: str,
    language: str,
    ctx: Dict[str, Any],
) -> Dict[str, Any]:
    """Generate deterministic grounded Tamil or English response for the intent."""
    intent = classify_intent(query)
    is_tamil = language == "ta-IN"

    if intent == "out_of_scope":
        if is_tamil:
            spoken_msg = (
                "மன்னிக்கவும், நான் சேஃப் ரூட் வழி மற்றும் பயணத் தகவல்களுக்கு மட்டும்தான் உதவ முடியும். "
                "வழி பாதுகாப்பு, மீதமுள்ள தூரம், எப்போ போவீர்கள், அல்லது வழியில ஆபத்து இருக்கான்னு கேளுங்கள்."
            )
            display_msg = (
                "SafeRoute TN பயணம் மற்றும் வழி தொடர்பான கேள்விகளுக்கு மட்டுமே பதிலளிக்க முடியும். "
                "வழி பாதுகாப்பு, மீதமுள்ள தூரம், வருகை நேரம், ஆபத்துகள் அல்லது அருகிலுள்ள மருத்துவமனைகள் பற்றி கேளுங்கள்."
            )
        else:
            spoken_msg = (
                "Sorry, I can only help with your active route and navigation questions. "
                "Try asking about route safety, remaining distance, ETA, hazards ahead, weather, or nearby emergency services."
            )
            display_msg = spoken_msg
        return _build_response(
            language=language,
            intent="out_of_scope",
            spoken_text=spoken_msg,
            display_text=display_msg,
            data_available=False,
        )

    # 1. Current route and destination
    if intent == "current_route":
        origin = ctx.get("origin")
        dest = ctx.get("destination")
        if not dest and not origin:
            if is_tamil:
                spoken_msg = "இப்போ எந்த வழியும் தேர்வு செய்யப்படல. முதல்ல புறப்படுற இடத்தையும், போக வேண்டிய இடத்தையும் தேடுங்கள்."
                display_msg = "செயலில் உள்ள வழி எதுவும் இல்லை. முதலில் புறப்படும் இடம் மற்றும் இலக்கைத் தேர்ந்தெடுக்கவும்."
            else:
                spoken_msg = "No active route is selected right now. Please search for an origin and destination first."
                display_msg = spoken_msg
            return _build_response(
                language=language,
                intent=intent,
                spoken_text=spoken_msg,
                display_text=display_msg,
                data_available=False,
            )

        dist = ctx.get("remainingKm") if ctx.get("navigationActive") and "remainingKm" in ctx else ctx.get("distanceKm")
        if is_tamil:
            sp_origin = _clean_text_for_tamil_speech(origin) if origin else "உங்கள் இடம்"
            sp_dest = _clean_text_for_tamil_speech(dest) if dest else "இலக்கு"
            spoken = f"{sp_origin} இடத்திலிருந்து, {sp_dest} நோக்கி உங்கள் பயணம் போகுது."
            display = f"{origin or 'உங்கள் இடம்'} → {dest or 'இலக்கு'}."
            if dist is not None:
                sp_d, dp_d = _format_km_pair(dist, language)
                if ctx.get("navigationActive") and "remainingKm" in ctx:
                    spoken += f" இன்னும் {sp_d} செல்ல வேண்டும்."
                    display += f" மீதமுள்ள தூரம்: {dp_d}."
                else:
                    spoken += f" மொத்த தூரம் {sp_d}."
                    display += f" மொத்த தூரம்: {dp_d}."
        else:
            route_desc = f"Your active route is from {origin or 'your location'} to {dest or 'your destination'}."
            spoken = route_desc
            display = route_desc
            if dist is not None:
                sp_d, dp_d = _format_km_pair(dist, language)
                label = "remaining" if ctx.get("navigationActive") and "remainingKm" in ctx else "total distance"
                if label == "remaining":
                    spoken += f" You have about {sp_d} remaining."
                    display += f" Remaining distance: {dp_d}."
                else:
                    spoken += f" Total distance is {sp_d}."
                    display += f" Total distance: {dp_d}."
        return _build_response(
            language=language,
            intent=intent,
            spoken_text=spoken,
            display_text=display,
            data_available=True,
        )

    # 2. Remaining distance
    if intent == "remaining_distance":
        rem = ctx.get("remainingKm")
        total = ctx.get("distanceKm")
        if rem is not None:
            sp_d, dp_d = _format_km_pair(rem, language)
            if is_tamil:
                return _build_response(
                    language=language,
                    intent=intent,
                    spoken_text=f"நீங்கள் போய்ச் சேர இன்னும் {sp_d} செல்ல வேண்டும்.",
                    display_text=f"மீதமுள்ள தூரம்: {dp_d}.",
                    data_available=True,
                )
            return _build_response(
                language=language,
                intent=intent,
                spoken_text=f"You have about {sp_d} remaining to your destination.",
                display_text=f"You have about {dp_d} remaining to your destination.",
                data_available=True,
            )
        if total is not None:
            sp_d, dp_d = _format_km_pair(total, language)
            if is_tamil:
                return _build_response(
                    language=language,
                    intent=intent,
                    spoken_text=f"நேரடி பயணம் இன்னும் தொடங்கல. இந்த வழியின் மொத்த தூரம் {sp_d}.",
                    display_text=f"மொத்த வழி தூரம்: {dp_d} (நேரடி GPS பயணம் தொடங்கவில்லை).",
                    data_available=True,
                )
            return _build_response(
                language=language,
                intent=intent,
                spoken_text=f"Live navigation has not started yet. The planned route distance is {sp_d}.",
                display_text=f"Planned route distance is {dp_d} (live navigation not active yet).",
                data_available=True,
            )
        if is_tamil:
            spoken_msg = "இப்போ மீதமுள்ள தூரம் தெரியல. முதல்ல ஒரு வழியைத் தேடுங்கள்."
            display_msg = "தற்போது மீதமுள்ள தூரத் தகவல் கிடைக்கவில்லை. முதலில் ஒரு வழியைத் தேடவும்."
        else:
            spoken_msg = "Remaining distance is currently unavailable. Search for a route or enable GPS tracking first."
            display_msg = spoken_msg
        return _build_response(
            language=language,
            intent=intent,
            spoken_text=spoken_msg,
            display_text=display_msg,
            data_available=False,
        )

    # 3. ETA
    if intent == "eta":
        eta = ctx.get("etaMinutes")
        dur = ctx.get("durationMinutes")
        val = eta if eta is not None else dur
        if val is not None:
            sp_t, dp_t = _format_duration_pair(val, language)
            is_live = eta is not None and ctx.get("navigationActive", False)
            if is_tamil:
                if is_live:
                    spoken_eta = f"நீங்கள் போய்ச் சேர இன்னும் {sp_t} ஆகும்."
                else:
                    spoken_eta = f"இந்த வழியில் போக சுமார் {sp_t} ஆகும்."
                return _build_response(
                    language=language,
                    intent=intent,
                    spoken_text=spoken_eta,
                    display_text=f"{'வருகை நேரம்' if is_live else 'மதிப்பீட்டு நேரம்'}: {dp_t}.",
                    data_available=True,
                )
            if is_live:
                return _build_response(
                    language=language,
                    intent=intent,
                    spoken_text=f"At your current pace, you should reach in about {sp_t}.",
                    display_text=f"Estimated arrival in about {dp_t}.",
                    data_available=True,
                )
            return _build_response(
                language=language,
                intent=intent,
                spoken_text=f"Estimated travel time for this route is about {sp_t}.",
                display_text=f"Estimated route travel time: {dp_t}.",
                data_available=True,
            )
        if is_tamil:
            spoken_msg = "சேரும் நேரம் இப்போ கணிக்க முடியல. முதல்ல வழியைத் தேர்ந்தெடுங்கள்."
            display_msg = "வருகின்ற நேர மதிப்பீடு இப்போது கிடைக்கவில்லை. வழி மற்றும் GPS நிலையைச் சரிபார்க்கவும்."
        else:
            spoken_msg = "ETA data is currently unavailable. Please select a route first."
            display_msg = spoken_msg
        return _build_response(
            language=language,
            intent=intent,
            spoken_text=spoken_msg,
            display_text=display_msg,
            data_available=False,
        )

    # 4. Next navigation instruction
    if intent == "next_instruction":
        turn_text = ctx.get("nextTurnText")
        turn_dist = ctx.get("nextTurnDistanceMeters")
        if turn_text:
            sp_turn = _clean_text_for_tamil_speech(turn_text) if is_tamil else turn_text
            if turn_dist is not None:
                sp_d, dp_d = _format_meters_pair(turn_dist, language)
                if is_tamil:
                    return _build_response(
                        language=language,
                        intent=intent,
                        spoken_text=f"இன்னும் {sp_d} போன பிறகு, {sp_turn}.",
                        display_text=f"{dp_d} தூரத்தில்: {turn_text}",
                        data_available=True,
                    )
                return _build_response(
                    language=language,
                    intent=intent,
                    spoken_text=f"In {sp_d}, {turn_text}.",
                    display_text=f"In {dp_d}: {turn_text}",
                    data_available=True,
                )
            return _build_response(
                language=language,
                intent=intent,
                spoken_text=sp_turn,
                display_text=turn_text,
                data_available=True,
            )
        if is_tamil:
            spoken_msg = "அடுத்த திருப்பம் எதுவும் இப்போ இல்ல. நேரடி பயணத்தைத் தொடங்குங்கள்."
            display_msg = "அடுத்த வழி காட்டும் தகவல் இப்போது கிடைக்கவில்லை. நேரடி பயணத்தைத் தொடங்கவும்."
        else:
            spoken_msg = "No next turn instruction is active right now. Start live navigation on your selected route."
            display_msg = spoken_msg
        return _build_response(
            language=language,
            intent=intent,
            spoken_text=spoken_msg,
            display_text=display_msg,
            data_available=False,
        )

    # 5. Route safety score & factor explanations
    if intent == "route_safety":
        score = ctx.get("safetyScore")
        factors = [
            ("traffic", "டிராபிக் நிலை", ctx.get("trafficSafety")),
            ("road condition", "சாலை நிலை", ctx.get("roadSafety")),
            ("lighting", "தெருவிளக்கு வசதி", ctx.get("lightingSafety")),
            ("accident history", "விபத்து பாதுகாப்பு", ctx.get("accidentSafety")),
            ("accessibility", "பயண வசதி", ctx.get("accessibilitySafety")),
        ]
        present_factors = [(en_l, ta_l, v) for en_l, ta_l, v in factors if v is not None]

        if score is None and not present_factors:
            if is_tamil:
                spoken_msg = "இந்த வழியோட பாதுகாப்பு மதிப்பீடு இன்னும் கிடைக்கல. எப்போதும் கவனமா வண்டி ஓட்டுங்க."
                display_msg = "இந்த வழிக்கு பாதுகாப்பு மதிப்பீடு இன்னும் கிடைக்கவில்லை. எப்போதும் எச்சரிக்கையுடன் செல்லவும்."
            else:
                spoken_msg = "Safety score data for this route is not available right now. Always drive carefully and stay alert."
                display_msg = spoken_msg
            return _build_response(
                language=language,
                intent=intent,
                spoken_text=spoken_msg,
                display_text=display_msg,
                data_available=False,
            )

        if is_tamil:
            sp_parts: List[str] = []
            dp_parts: List[str] = []
            if score is not None:
                rounded_score = int(round(score))
                sp_parts.append(f"இந்த வழியோட பாதுகாப்பு மதிப்பெண் நூற்றுக்கு {int_to_tamil_words(rounded_score)}.")
                dp_parts.append(f"பாதுகாப்பு மதிப்பெண்: {rounded_score}/100.")
            if present_factors:
                sorted_f = sorted(present_factors, key=lambda x: x[2])
                lowest = sorted_f[0]
                highest = sorted_f[-1]
                if lowest[2] < 65:
                    low_val = int(round(lowest[2]))
                    sp_parts.append(f"{lowest[1]} கொஞ்சம் குறைவா, நூற்றுக்கு {int_to_tamil_words(low_val)} இருக்கு, அதனால கவனம் தேவை.")
                    dp_parts.append(f"{lowest[1]} குறைவு ({low_val}/100).")
                elif highest[2] >= 75:
                    high_val = int(round(highest[2]))
                    sp_parts.append(f"{highest[1]} நல்லா, நூற்றுக்கு {int_to_tamil_words(high_val)} இருக்கு.")
                    dp_parts.append(f"{highest[1]} சிறப்பு ({high_val}/100).")
            sp_parts.append("ஆனா, எந்த மதிப்பெண்ணும் முழு பாதுகாப்புக்கு உத்தரவாதம் இல்ல, எப்போதும் கவனமாகச் செல்லுங்கள்.")
            dp_parts.append("இந்த மதிப்பெண் ஒரு வழிகாட்டி மட்டுமே; எப்போதும் கவனமாகச் செல்லவும்.")
            return _build_response(
                language=language,
                intent=intent,
                spoken_text=" ".join(sp_parts),
                display_text=" ".join(dp_parts),
                data_available=True,
            )

        parts = []
        if score is not None:
            parts.append(f"This route currently scores {int(round(score))} out of 100 on our safety index.")
        if present_factors:
            sorted_f = sorted(present_factors, key=lambda x: x[2])
            lowest = sorted_f[0]
            highest = sorted_f[-1]
            if lowest[2] < 65:
                parts.append(f"The weakest factor is {lowest[0]} at {int(round(lowest[2]))}.")
            elif highest[2] >= 75:
                parts.append(f"Its strongest factor is {highest[0]} at {int(round(highest[2]))}.")
        parts.append("Please stay alert, as no score guarantees complete safety on the road.")
        spoken = " ".join(parts)
        return _build_response(
            language=language,
            intent=intent,
            spoken_text=spoken,
            display_text=spoken,
            data_available=True,
        )

    # 6. Hazards ahead
    if intent == "hazards_ahead":
        hazard = ctx.get("activeHazardAhead")
        hazard_dist = ctx.get("activeHazardDistanceMeters")
        blackspot = ctx.get("blackspotNearby", False)

        if hazard is not None:
            if isinstance(hazard, dict):
                raw_type = hazard.get("problemType") or hazard.get("type") or hazard.get("description")
                dist = hazard_dist if hazard_dist is not None else hazard.get("distanceMeters")
            else:
                raw_type = str(hazard)
                dist = hazard_dist

            ta_hazard = _localize_hazard_for_tamil(raw_type)
            en_type = raw_type or "a road hazard"

            if dist is not None:
                sp_d, dp_d = _format_meters_pair(float(dist), language)
                if is_tamil:
                    return _build_response(
                        language=language,
                        intent=intent,
                        spoken_text=f"ஆமாம், முன்னால் {sp_d} தூரத்துல {ta_hazard}. கொஞ்சம் வேகத்தைக் குறைச்சு, கவனமாகச் செல்லுங்கள்.",
                        display_text=f"முன்னால் {dp_d} தூரத்தில் ஆபத்து: {raw_type or ta_hazard}.",
                        data_available=True,
                    )
                return _build_response(
                    language=language,
                    intent=intent,
                    spoken_text=f"Caution: {en_type} was reported about {sp_d} ahead. Slow down and drive carefully.",
                    display_text=f"Hazard ahead (~{dp_d}): {en_type}.",
                    data_available=True,
                )
            if is_tamil:
                return _build_response(
                    language=language,
                    intent=intent,
                    spoken_text=f"ஆமாம், உங்கள் வழியில முன்னால் {ta_hazard}. கொஞ்சம் கவனமாகச் செல்லுங்கள்.",
                    display_text=f"வழியில் ஆபத்து: {raw_type or ta_hazard}.",
                    data_available=True,
                )
            msg = f"Caution: {en_type} was reported along your route ahead. Drive carefully."
            return _build_response(
                language=language,
                intent=intent,
                spoken_text=msg,
                display_text=msg,
                data_available=True,
            )

        if blackspot:
            if is_tamil:
                spoken_msg = "ஆமாம், முன்னால் விபத்து நடந்திருக்கிற பகுதி ஒன்று இருக்கு. கொஞ்சம் கவனமாகச் செல்லுங்கள்."
                display_msg = "அருகில் விபத்து அபாய பகுதி உள்ளது. கவனமாகச் செல்லவும்."
            else:
                spoken_msg = "No active community road hazard is reported right ahead, but you are near an accident blackspot. Stay alert."
                display_msg = spoken_msg
            return _build_response(
                language=language,
                intent=intent,
                spoken_text=spoken_msg,
                display_text=display_msg,
                data_available=True,
            )

        if _has_route_context(ctx):
            if is_tamil:
                spoken_msg = "இப்போதைக்கு உங்கள் வழியில எந்த ஆபத்தும் பதிவாகல. இருந்தாலும், சாலையைக் கவனிச்சு கவனமாகச் செல்லுங்கள்."
                display_msg = "தற்போது வழியில் எந்த சமூக சாலை ஆபத்தும் பதிவாகவில்லை."
            else:
                spoken_msg = "No active road hazards are reported ahead on your route right now. Still keep watching the road ahead."
                display_msg = spoken_msg
            return _build_response(
                language=language,
                intent=intent,
                spoken_text=spoken_msg,
                display_text=display_msg,
                data_available=True,
            )

        if is_tamil:
            spoken_msg = "வழி தேர்வு செய்யப்படாததால, ஆபத்துத் தகவல் இப்போ கிடைக்கல."
            display_msg = "வழி தேர்வு செய்யப்படாததால் ஆபத்துத் தகவல் கிடைக்கவில்லை."
        else:
            spoken_msg = "Hazard status is unavailable because no active route context is loaded."
            display_msg = spoken_msg
        return _build_response(
            language=language,
            intent=intent,
            spoken_text=spoken_msg,
            display_text=display_msg,
            data_available=False,
        )

    # 7. Blackspot information
    if intent == "blackspot_info":
        has_blackspot_field = "blackspotNearby" in ctx or "blackspotDetails" in ctx
        if not has_blackspot_field and not _has_route_context(ctx):
            if is_tamil:
                spoken_msg = "விபத்து அபாய பகுதி தகவல் இப்போ கிடைக்கல."
                display_msg = "விபத்து அபாய பகுதி (பிளாக்ஸ்பாட்) தகவல் இப்போது கிடைக்கவில்லை."
            else:
                spoken_msg = "Blackspot information is currently unavailable without a route or GPS fix."
                display_msg = spoken_msg
            return _build_response(
                language=language,
                intent=intent,
                spoken_text=spoken_msg,
                display_text=display_msg,
                data_available=False,
            )

        is_near = bool(ctx.get("blackspotNearby")) or ("blackspotDetails" in ctx)
        details = ctx.get("blackspotDetails")
        if is_near:
            landmark = None
            dist = None
            if isinstance(details, dict):
                landmark = details.get("landmark") or details.get("name")
                dist = details.get("distance_meters") or details.get("distanceMeters")
            elif isinstance(details, str):
                landmark = details
            if is_tamil:
                sp_loc = f"{_clean_text_for_tamil_speech(landmark)} பகுதியில, " if landmark else "உங்கள் பக்கத்துல, "
                sp_dist = f"{_format_meters_pair(float(dist), language)[0]} தூரத்துல " if isinstance(dist, (int, float)) else ""
                dp_loc = f"{landmark} பகுதியில் " if landmark else "உங்கள் அருகில் "
                dp_dist = f"({_format_meters_pair(float(dist), language)[1]}) " if isinstance(dist, (int, float)) else ""
                return _build_response(
                    language=language,
                    intent=intent,
                    spoken_text=f"கவனம் தேவை, {sp_loc}{sp_dist}அடிக்கடி விபத்து நடக்குற பகுதி ஒன்று இருக்கு. வேகத்தைக் குறைச்சு கவனமாகச் செல்லுங்கள்.",
                    display_text=f"எச்சரிக்கை: {dp_loc}{dp_dist}அங்கீகரிக்கப்பட்ட விபத்து அபாய பகுதி உள்ளது.",
                    data_available=True,
                )
            loc_part = f"near {landmark} " if landmark else "near your position "
            dist_part = f"({_format_meters_pair(float(dist), language)[1]}) " if isinstance(dist, (int, float)) else ""
            spoken = f"Caution: there is a verified accident blackspot {loc_part}{dist_part}. Reduce speed and stay alert."
            return _build_response(
                language=language,
                intent=intent,
                spoken_text=spoken,
                display_text=spoken,
                data_available=True,
            )

        if is_tamil:
            spoken_msg = "இப்போ உங்கள் பக்கத்துல எந்த விபத்து அபாய பகுதியும் இல்ல. பாதுகாப்பாகச் செல்லுங்கள்."
            display_msg = "தற்போதைய இடத்திற்கு அருகில் எந்த விபத்து அபாய பகுதியும் பதிவாகவில்லை."
        else:
            spoken_msg = "No verified accident blackspot is flagged right near your current position. Keep driving safely."
            display_msg = spoken_msg
        return _build_response(
            language=language,
            intent=intent,
            spoken_text=spoken_msg,
            display_text=display_msg,
            data_available=True,
        )

    # 8. Weather along route
    if intent == "weather_route":
        summary = ctx.get("weatherSummary")
        cond = ctx.get("weatherCondition")
        temp = ctx.get("weatherTempC")
        rain = ctx.get("weatherRainfallMm")
        if summary or cond or temp is not None or rain is not None:
            if is_tamil:
                sp_bits: List[str] = []
                dp_bits: List[str] = []
                ta_cond = _localize_weather_for_tamil(cond or summary)
                if ta_cond:
                    sp_bits.append(f"உங்கள் வழியில இப்போ {ta_cond}")
                    dp_bits.append(f"வானிலை: {ta_cond} ({cond or summary})")
                if temp is not None:
                    rounded_t = int(round(temp))
                    sp_bits.append(f"வெப்பநிலை சுமார் {int_to_tamil_words(rounded_t)} டிகிரி")
                    dp_bits.append(f"வெப்பநிலை: {rounded_t}°C")
                if rain is not None and rain > 0:
                    sp_bits.append(f"{decimal_to_tamil_spoken(rain)} மில்லிமீட்டர் மழை பெய்யுது")
                    dp_bits.append(f"மழைப்பொழிவு: {_format_decimal_clean(rain, 1)} mm")
                return _build_response(
                    language=language,
                    intent=intent,
                    spoken_text=", ".join(sp_bits) + ".",
                    display_text=" • ".join(dp_bits) + ".",
                    data_available=True,
                )
            bits = []
            if summary:
                bits.append(summary)
            elif cond:
                bits.append(f"Current route weather is {cond}")
            if temp is not None and f"{int(round(temp))}" not in (summary or ""):
                bits.append(f"temperature {int(round(temp))} degrees Celsius")
            if rain is not None and rain > 0:
                bits.append(f"rainfall {_format_decimal_clean(rain, 1)} mm")
            spoken = ", ".join(bits) + "."
            return _build_response(
                language=language,
                intent=intent,
                spoken_text=spoken,
                display_text=spoken,
                data_available=True,
            )

        if is_tamil:
            spoken_msg = "இந்த வழிக்கான வானிலைத் தகவல் இப்போ கிடைக்கல."
            display_msg = "இந்த வழிக்கான வானிலைத் தகவல் இப்போது கிடைக்கவில்லை."
        else:
            spoken_msg = "Weather information for this route is currently unavailable."
            display_msg = spoken_msg
        return _build_response(
            language=language,
            intent=intent,
            spoken_text=spoken_msg,
            display_text=display_msg,
            data_available=False,
        )

    # 9. Alternative routes
    if intent == "alternative_routes":
        alt_count = ctx.get("alternativeRoutesCount")
        reason = ctx.get("recommendedRouteReason")
        if alt_count is None:
            if is_tamil:
                spoken_msg = "மாற்று வழிகள் பற்றிய தகவல் இப்போ கிடைக்கல. முதல்ல வழியைத் தேடுங்கள்."
                display_msg = "மாற்று வழிகளின் விவரம் இப்போது கிடைக்கவில்லை. முதலில் வழியைத் தேடவும்."
            else:
                spoken_msg = "Alternative route information is currently unavailable. Search for a route first."
                display_msg = spoken_msg
            return _build_response(
                language=language,
                intent=intent,
                spoken_text=spoken_msg,
                display_text=display_msg,
                data_available=False,
            )

        others = max(0, alt_count - 1) if alt_count >= 1 else 0
        if is_tamil:
            if others > 0:
                if others == 1:
                    spoken_msg = "ஆமாம், இன்னொரு மாற்று வழி இருக்கு."
                else:
                    spoken_msg = f"ஆமாம், இன்னும் {int_to_tamil_words(others)} மாற்று வழிகள் இருக்கு."
                display_msg = f"மொத்தம் {alt_count} வழிகள் உள்ளன ({others} மாற்று வழிகள்)."
            else:
                spoken_msg = "இப்போதைக்கு ஒரே ஒரு வழிதான் இருக்கு, வேற மாற்று வழி இல்ல."
                display_msg = "தற்போது 1 வழி மட்டுமே கிடைத்துள்ளது; கூடுதல் மாற்று வழி இல்லை."
            if reason:
                ta_reason = _localize_route_reason_for_tamil(reason)
                if ta_reason:
                    spoken_msg += f" {ta_reason}"
                display_msg += f" {reason}"
            return _build_response(
                language=language,
                intent=intent,
                spoken_text=spoken_msg,
                display_text=display_msg,
                data_available=True,
            )
        else:
            if others > 0:
                route_word = "alternative route" if others == 1 else "alternative routes"
                msg = f"There are {alt_count} routes loaded, giving you {others} {route_word} you can switch to."
            else:
                msg = "Only one route is currently available with no extra alternative routes."
            if reason:
                msg += f" {reason}"
        return _build_response(
            language=language,
            intent=intent,
            spoken_text=msg,
            display_text=msg,
            data_available=True,
        )

    # 10. Nearby hospitals, police stations, and petrol stations
    if intent == "nearby_facilities":
        q = query.lower()
        hosp_disp = _describe_facility(ctx.get("nearestHospital"), "Hospital", language, spoken=False)
        hosp_spoken = _describe_facility(ctx.get("nearestHospital"), "Hospital", language, spoken=True)
        police_disp = _describe_facility(ctx.get("nearestPolice"), "Police Station", language, spoken=False)
        police_spoken = _describe_facility(ctx.get("nearestPolice"), "Police Station", language, spoken=True)
        fuel_disp = _describe_facility(ctx.get("nearestFuel"), "Fuel Station", language, spoken=False)
        fuel_spoken = _describe_facility(ctx.get("nearestFuel"), "Fuel Station", language, spoken=True)
        summary = ctx.get("nearbyFacilitySummary")

        asked_hosp = any(w in q for w in ("hospital", "medical", "clinic", "மருத்துவமனை", "ஆஸ்பத்திரி"))
        asked_police = any(w in q for w in ("police", "காவல்", "போலீஸ்"))
        asked_fuel = any(w in q for w in ("petrol", "fuel", "diesel", "gas", "ev", "charging", "பெட்ரோல்", "எரிபொருள்"))

        if asked_hosp and hosp_disp and hosp_spoken:
            return _build_response(
                language=language,
                intent=intent,
                spoken_text=(
                    f"அருகிலுள்ள மருத்துவமனை {hosp_spoken}."
                    if is_tamil
                    else f"The nearest hospital along your route is {hosp_spoken}."
                ),
                display_text=(
                    f"அருகிலுள்ள மருத்துவமனை: {hosp_disp}."
                    if is_tamil
                    else f"Nearest hospital: {hosp_disp}."
                ),
                data_available=True,
            )

        if asked_police and police_disp and police_spoken:
            return _build_response(
                language=language,
                intent=intent,
                spoken_text=(
                    f"அருகிலுள்ள காவல் நிலையம் {police_spoken}."
                    if is_tamil
                    else f"The nearest police station along your route is {police_spoken}."
                ),
                display_text=(
                    f"அருகிலுள்ள காவல் நிலையம்: {police_disp}."
                    if is_tamil
                    else f"Nearest police station: {police_disp}."
                ),
                data_available=True,
            )

        if asked_fuel and fuel_disp and fuel_spoken:
            return _build_response(
                language=language,
                intent=intent,
                spoken_text=(
                    f"அருகிலுள்ள பெட்ரோல் அல்லது சார்ஜிங் நிலையம் {fuel_spoken}."
                    if is_tamil
                    else f"The nearest petrol or charging station along your route is {fuel_spoken}."
                ),
                display_text=(
                    f"அருகிலுள்ள பெட்ரோல்/சார்ஜிங் நிலையம்: {fuel_disp}."
                    if is_tamil
                    else f"Nearest petrol/EV station: {fuel_disp}."
                ),
                data_available=True,
            )

        found_disp: List[str] = []
        found_spoken: List[str] = []
        if hosp_disp and hosp_spoken:
            found_disp.append(("மருத்துவமனை: " if is_tamil else "Hospital: ") + hosp_disp)
            found_spoken.append(("மருத்துவமனை " if is_tamil else "Hospital ") + hosp_spoken)
        if police_disp and police_spoken:
            found_disp.append(("காவல் நிலையம்: " if is_tamil else "Police: ") + police_disp)
            found_spoken.append(("காவல் நிலையம் " if is_tamil else "Police station ") + police_spoken)
        if fuel_disp and fuel_spoken:
            found_disp.append(("எரிபொருள்: " if is_tamil else "Fuel: ") + fuel_disp)
            found_spoken.append(("பெட்ரோல் நிலையம் " if is_tamil else "Fuel station ") + fuel_spoken)

        if found_disp:
            return _build_response(
                language=language,
                intent=intent,
                spoken_text=(
                    f"வழியில் உள்ள முக்கிய இடங்கள்: {', '.join(found_spoken)}."
                    if is_tamil
                    else f"Nearby route facilities found: {'. '.join(found_spoken)}."
                ),
                display_text=(
                    f"வழியில் உள்ள இடங்கள்: {', '.join(found_disp)}."
                    if is_tamil
                    else f"Nearby route facilities: {', '.join(found_disp)}."
                ),
                data_available=True,
            )

        if summary:
            spoken_summary = _clean_text_for_tamil_speech(summary) if is_tamil else summary
            return _build_response(language=language, intent=intent, spoken_text=spoken_summary, display_text=summary, data_available=True)

        if is_tamil:
            spoken_msg = "இந்த வழியில மருத்துவமனை, போலீஸ் நிலையம், அல்லது பெட்ரோல் பங்க் தகவல் இன்னும் கிடைக்கல."
            display_msg = "தற்போது இந்த வழியில் மருத்துவமனை, காவல் நிலையம் அல்லது பெட்ரோல் நிலையத் தரவு ஏற்றப்படவில்லை."
        else:
            spoken_msg = "Nearby hospital, police, or petrol station data is not loaded for this route yet."
            display_msg = spoken_msg
        return _build_response(
            language=language,
            intent=intent,
            spoken_text=spoken_msg,
            display_text=display_msg,
            data_available=False,
        )

    return _build_response(
        language=language,
        intent="out_of_scope",
        spoken_text="Sorry, I can only help with route and navigation questions.",
        display_text="Sorry, I can only help with route and navigation questions.",
        data_available=False,
    )


def process_voice_companion_payload(
    raw_bytes_length: int,
    payload: Any,
) -> Tuple[Dict[str, Any], int]:
    """Validate payload, dispatch deterministic intent handler, and return (body, status_code)."""
    if raw_bytes_length > MAX_PAYLOAD_BYTES:
        return {
            "success": False,
            "error": "Request payload is too large.",
            "spokenText": "The request is too large to process.",
            "displayText": "Request payload exceeds the maximum allowed size.",
            "intent": "payload_too_large",
            "dataAvailable": False,
        }, 413

    if not isinstance(payload, dict):
        return {
            "success": False,
            "error": "Invalid JSON request body.",
            "spokenText": "Please send a valid route question.",
            "displayText": "Invalid JSON payload.",
            "intent": "invalid_request",
            "dataAvailable": False,
        }, 400

    raw_lang = payload.get("language", "en-IN")
    language = normalize_language(raw_lang)
    if language is None:
        return {
            "success": False,
            "language": raw_lang if isinstance(raw_lang, str) else "unknown",
            "error": "Unsupported language. Only Tamil (ta-IN) and English (en-IN) are supported.",
            "spokenText": "SafeRoute AI voice companion currently supports Tamil and English only.",
            "displayText": "Unsupported language. Please switch to Tamil (ta-IN) or English (en-IN).",
            "intent": "unsupported_language",
            "dataAvailable": False,
        }, 400

    raw_query = payload.get("query")
    if not isinstance(raw_query, str) or not raw_query.strip():
        msg = (
            "தயவுசெய்து வழி தொடர்பான கேள்வியைக் கேளுங்கள்."
            if language == "ta-IN"
            else "Please speak or type a route question."
        )
        return {
            "success": False,
            "language": language,
            "error": "Query must be a non-empty string.",
            "spokenText": msg,
            "displayText": msg,
            "intent": "empty_query",
            "dataAvailable": False,
        }, 400

    query = re.sub(r"\s+", " ", raw_query).strip()
    if len(query) > MAX_QUERY_LENGTH:
        msg = (
            "கேள்வி மிகவும் நீளமாக உள்ளது. சுருக்கமாகக் கேளுங்கள்."
            if language == "ta-IN"
            else "Your question is too long. Please keep it short and focused on your route."
        )
        return {
            "success": False,
            "language": language,
            "error": "Query exceeds maximum allowed length.",
            "spokenText": msg,
            "displayText": msg,
            "intent": "query_too_long",
            "dataAvailable": False,
        }, 400

    ctx, ctx_error = sanitize_route_context(payload.get("routeContext"))
    if ctx_error is not None:
        return {
            "success": False,
            "language": language,
            "error": ctx_error,
            "spokenText": "Unable to read the current route context.",
            "displayText": ctx_error,
            "intent": "invalid_context",
            "dataAvailable": False,
        }, 400

    return generate_companion_response(query, language, ctx), 200
