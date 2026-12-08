import os
import sys
import unittest

sys.path.insert(0, os.path.abspath("lib/python_ai"))

import api


FULL_ROUTE_CONTEXT = {
    "origin": "Chennai Central",
    "destination": "Tambaram",
    "distanceKm": 27.4,
    "remainingKm": 4.2,
    "durationMinutes": 48,
    "etaMinutes": 12,
    "navigationActive": True,
    "nextTurnText": "Turn left onto GST Road",
    "nextTurnDistanceMeters": 250,
    "safetyScore": 82,
    "trafficSafety": 75,
    "roadSafety": 80,
    "lightingSafety": 58,
    "accidentSafety": 85,
    "accessibilitySafety": 78,
    "activeHazardAhead": {
        "problemType": "Waterlogging",
        "severity": "high",
        "landmark": "Guindy Underpass",
    },
    "activeHazardDistanceMeters": 450,
    "blackspotNearby": True,
    "blackspotDetails": {
        "landmark": "Chromepet Junction",
        "distanceMeters": 320,
    },
    "weatherSummary": "Light Rain, 29°C",
    "weatherCondition": "Light Rain",
    "weatherTempC": 29,
    "weatherRainfallMm": 2.4,
    "alternativeRoutesCount": 3,
    "recommendedRouteReason": "Lower traffic delay and higher lighting score.",
    "nearestHospital": {"name": "Chromepet GH", "distanceMeters": 600},
    "nearestPolice": {"name": "Pallavaram Police Station", "distanceMeters": 900},
    "nearestFuel": {"name": "IndianOil GST Road", "distanceKm": 1.3},
}


class TestVoiceCompanionAPI(unittest.TestCase):
    def setUp(self):
        api.app.config["TESTING"] = True
        self.client = api.app.test_client()

    def _ask(self, query, language="en-IN", route_context=None):
        payload = {"query": query, "language": language}
        if route_context is not None:
            payload["routeContext"] = route_context
        return self.client.post("/ai-voice-assistant", json=payload)

    def test_01_english_intents_grounded(self):
        cases = [
            ("Where am I going on my current route?", "current_route", "Tambaram"),
            ("How much remaining distance is left?", "remaining_distance", "four point two kilometres"),
            ("When will I reach my destination?", "eta", "12 minutes"),
            ("What is my next turn?", "next_instruction", "Turn left onto GST Road"),
            ("How safe is this route?", "route_safety", "82"),
            ("Are there any hazards ahead?", "hazards_ahead", "Waterlogging"),
            ("Is there any blackspot nearby?", "blackspot_info", "Chromepet Junction"),
            ("How is the weather along my route?", "weather_route", "Light Rain"),
            ("Are alternative routes available?", "alternative_routes", "2 alternative routes"),
            ("Where is the nearest hospital?", "nearby_facilities", "Chromepet GH"),
            ("Where is the nearest police station?", "nearby_facilities", "Pallavaram Police Station"),
            ("Where is the nearest petrol station?", "nearby_facilities", "IndianOil GST Road"),
        ]
        for query, expected_intent, expected_fragment in cases:
            res = self._ask(query, "en-IN", FULL_ROUTE_CONTEXT)
            self.assertEqual(res.status_code, 200, msg=query)
            data = res.get_json()
            self.assertTrue(data["success"], msg=query)
            self.assertEqual(data["language"], "en-IN", msg=query)
            self.assertEqual(data["intent"], expected_intent, msg=query)
            self.assertTrue(data["dataAvailable"], msg=query)
            self.assertIn(expected_fragment, data["spokenText"], msg=query)

        # Ensure safety answer explicitly avoids guaranteeing safety
        safety_res = self._ask("Is my route completely safe?", "en-IN", FULL_ROUTE_CONTEXT).get_json()
        self.assertIn("no score guarantees", safety_res["spokenText"].lower())

    def test_02_tamil_intents_grounded(self):
        cases = [
            ("தற்போதைய வழி எங்கே செல்கிறது?", "current_route", "Tambaram", "Tambaram"),
            ("இன்னும் எவ்வளவு தூரம் இருக்கு?", "remaining_distance", "நான்கு புள்ளி இரண்டு கிலோமீட்டர்", "4.2 கி.மீ"),
            ("நான் போய்ச் சேர எவ்வளவு நேரம் ஆகும்?", "eta", "பன்னிரண்டு நிமிடங்கள்", "12 நிமி"),
            ("அடுத்த திருப்பம் என்ன?", "next_instruction", "GST ரோடு", "GST Road"),
            ("இந்த வழி எவ்வளவு பாதுகாப்பானது?", "route_safety", "நூற்றுக்கு எண்பத்திரண்டு", "82/100"),
            ("வழியில் ஏதாவது ஆபத்து இருக்கா?", "hazards_ahead", "தண்ணீர் தேங்கியிருக்கு", "450 மீ"),
            ("அருகில் பிளாக்ஸ்பாட் உள்ளதா?", "blackspot_info", "முந்நூற்று இருபது மீட்டர்", "320 மீ"),
            ("வழியில் மழை அல்லது வானிலை எப்படி உள்ளது?", "weather_route", "லேசான மழை", "29°C"),
            ("வேறு பாதுகாப்பான வழி இருக்கா?", "alternative_routes", "இரண்டு மாற்று வழிகள்", "3 வழிகள்"),
            ("பக்கத்துல மருத்துவமனை எங்கே இருக்கு?", "nearby_facilities", "அறுநூறு மீட்டர்", "600 மீ"),
        ]
        for query, expected_intent, spoken_fragment, display_fragment in cases:
            res = self._ask(query, "ta-IN", FULL_ROUTE_CONTEXT)
            self.assertEqual(res.status_code, 200, msg=query)
            data = res.get_json()
            self.assertTrue(data["success"], msg=query)
            self.assertEqual(data["language"], "ta-IN", msg=query)
            self.assertEqual(data["intent"], expected_intent, msg=query)
            self.assertTrue(data["dataAvailable"], msg=query)
            self.assertIn(spoken_fragment, data["spokenText"], msg=query)
            self.assertIn(display_fragment, data["displayText"], msg=query)

    def test_03_out_of_scope_questions(self):
        for lang, q in [
            ("en-IN", "Tell me a joke"),
            ("en-IN", "Write a python sorting script"),
            ("en-IN", "What is the weather in Tokyo?"),
            ("ta-IN", "இன்றைய கிரிக்கெட் போட்டி யார் வென்றது?"),
        ]:
            res = self._ask(q, lang, FULL_ROUTE_CONTEXT)
            self.assertEqual(res.status_code, 200)
            data = res.get_json()
            self.assertTrue(data["success"])
            self.assertEqual(data["intent"], "out_of_scope")
            self.assertFalse(data["dataAvailable"])

    def test_04_missing_context_fields_never_invented(self):
        empty_ctx = {}
        for query, expected_intent in [
            ("How much distance left?", "remaining_distance"),
            ("When will I reach?", "eta"),
            ("What is the weather on my route?", "weather_route"),
            ("Any hazards ahead?", "hazards_ahead"),
            ("Any blackspots near me?", "blackspot_info"),
            ("How safe is this route?", "route_safety"),
            ("Where is the nearest hospital?", "nearby_facilities"),
        ]:
            res = self._ask(query, "en-IN", empty_ctx)
            self.assertEqual(res.status_code, 200)
            data = res.get_json()
            self.assertEqual(data["intent"], expected_intent)
            self.assertFalse(data["dataAvailable"], msg=query)
            combined = (data["displayText"] + " " + data["spokenText"]).lower()
            self.assertTrue(
                any(phrase in combined for phrase in ("unavailable", "not available", "not loaded")),
                msg=f"{query} -> {combined}",
            )

        # Ensure missing distance stays unavailable even in Tamil
        ta_res = self._ask("எவ்வளவு தூரம் மீதம் உள்ளது?", "ta-IN", {}).get_json()
        self.assertEqual(ta_res["intent"], "remaining_distance")
        self.assertFalse(ta_res["dataAvailable"])
        self.assertIn("கிடைக்கவில்லை", ta_res["displayText"])

    def test_05_unsupported_language_and_invalid_inputs(self):
        res_lang = self._ask("How safe is this route?", "hi-IN", FULL_ROUTE_CONTEXT)
        self.assertEqual(res_lang.status_code, 400)
        self.assertFalse(res_lang.get_json()["success"])
        self.assertEqual(res_lang.get_json()["intent"], "unsupported_language")

        res_empty = self._ask("   ", "en-IN", FULL_ROUTE_CONTEXT)
        self.assertEqual(res_empty.status_code, 400)
        self.assertEqual(res_empty.get_json()["intent"], "empty_query")

        res_long = self._ask("a" * 450, "en-IN", FULL_ROUTE_CONTEXT)
        self.assertEqual(res_long.status_code, 400)
        self.assertEqual(res_long.get_json()["intent"], "query_too_long")

        res_bad_ctx = self.client.post(
            "/ai-voice-assistant",
            json={"query": "When will I reach?", "language": "en-IN", "routeContext": ["bad"]},
        )
        self.assertEqual(res_bad_ctx.status_code, 400)
        self.assertEqual(res_bad_ctx.get_json()["intent"], "invalid_context")

        res_huge = self.client.post(
            "/ai-voice-assistant",
            data=("{" + '"query":"' + ("x" * 20000) + '"}').encode("utf-8"),
            content_type="application/json",
        )
        self.assertEqual(res_huge.status_code, 413)
        self.assertEqual(res_huge.get_json()["intent"], "payload_too_large")

    def test_06_tamil_spoken_numbers_weather_hazards_and_display_vs_spoken(self):
        import voice_companion as vc

        self.assertEqual(vc.int_to_tamil_words(0), "பூஜ்ஜியம்")
        self.assertEqual(vc.int_to_tamil_words(12), "பன்னிரண்டு")
        self.assertEqual(vc.int_to_tamil_words(82), "எண்பத்திரண்டு")
        self.assertEqual(vc.int_to_tamil_words(250), "இருநூற்று ஐம்பது")
        self.assertEqual(vc.int_to_tamil_words(1250), "ஆயிரத்து இருநூற்று ஐம்பது")

        sp_km, dp_km = vc._format_km_pair(4.2, "ta-IN")
        self.assertEqual(sp_km, "நான்கு புள்ளி இரண்டு கிலோமீட்டர்")
        self.assertEqual(dp_km, "4.2 கி.மீ")

        sp_m, dp_m = vc._format_meters_pair(250, "ta-IN")
        self.assertEqual(sp_m, "இருநூற்று ஐம்பது மீட்டர்")
        self.assertEqual(dp_m, "250 மீ")

        sp_dur, dp_dur = vc._format_duration_pair(75, "ta-IN")
        self.assertEqual(sp_dur, "ஒரு மணி நேரம் பதினைந்து நிமிடங்கள்")
        self.assertEqual(dp_dur, "1h 15m")

        # Weather & hazard localization across key variants
        for raw_w, expected_ta in [
            ("Clear", "வானம் தெளிவாக இருக்கு"),
            ("Cloudy", "வானம் மேகமூட்டமாக இருக்கு"),
            ("Light Rain", "லேசான மழை"),
            ("Heavy Rain", "கனமழை"),
            ("Fog", "பனிமூட்டம்"),
        ]:
            ctx = {**FULL_ROUTE_CONTEXT, "weatherCondition": raw_w, "weatherSummary": raw_w}
            res = self._ask("வழியில் வானிலை எப்படி?", "ta-IN", ctx).get_json()
            self.assertIn(expected_ta, res["spokenText"], msg=raw_w)

        for raw_h, expected_ta in [
            ("Waterlogging", "தண்ணீர் தேங்கியிருக்கு"),
            ("Pothole", "சாலையில் பள்ளம் இருக்கு"),
            ("Accident", "விபத்து"),
            ("Road closure", "சாலை மூடப்பட்டிருக்கு"),
        ]:
            ctx = {**FULL_ROUTE_CONTEXT, "activeHazardAhead": {"problemType": raw_h}}
            res = self._ask("வழியில் ஆபத்து இருக்கா?", "ta-IN", ctx).get_json()
            self.assertIn(expected_ta, res["spokenText"], msg=raw_h)

        # Mixed Tamil-English hyphenated road suffix smoothed in spokenText while UI displayText stays intact
        road_ctx = {
            **FULL_ROUTE_CONTEXT,
            "nextTurnText": "GST Road-ல் இடதுபுறம் திரும்பவும்",
            "nextTurnDistanceMeters": 250,
        }
        road_res = self._ask("அடுத்த திருப்பம் என்ன?", "ta-IN", road_ctx).get_json()
        self.assertIn("GST ரோட்டில்", road_res["spokenText"])
        self.assertNotIn("Road-ல்", road_res["spokenText"])
        self.assertIn("GST Road-ல்", road_res["displayText"])

        # Generic Latin street name hyphenation smoothed cleanly while preserving name
        salai_ctx = {
            **FULL_ROUTE_CONTEXT,
            "nextTurnText": "Anna Salai-ல் நேராகச் செல்லவும்",
            "nextTurnDistanceMeters": 300,
        }
        salai_res = self._ask("அடுத்த திருப்பம் என்ன?", "ta-IN", salai_ctx).get_json()
        self.assertIn("Anna Salai இல்", salai_res["spokenText"])
        self.assertIn("Anna Salai-ல்", salai_res["displayText"])

        # Zero values handled cleanly without crashing or false missing errors
        zero_ctx = {"remainingKm": 0.0, "etaMinutes": 0, "navigationActive": True}
        z_dist = self._ask("இன்னும் எவ்வளவு தூரம்?", "ta-IN", zero_ctx).get_json()
        self.assertTrue(z_dist["dataAvailable"])
        self.assertIn("பூஜ்ஜியம் கிலோமீட்டர்", z_dist["spokenText"])


if __name__ == "__main__":
    unittest.main()
