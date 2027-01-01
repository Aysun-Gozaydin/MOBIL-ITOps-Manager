"""record_video.py testleri (emülatörsüz): python3 -m unittest tool/record_video_test.py"""

import json
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))

import record_video as tool  # noqa: E402

PLANS = sorted((Path(__file__).parent / "videos").glob("*.json"))


def plan_with(**step):
    return {"stages": [{"no": 1, "steps": [{"band": "Kısa cümle.", **step}]}]}


class RecordVideoTest(unittest.TestCase):
    def test_plans_are_valid_and_hold_no_secret(self):
        self.assertTrue(PLANS)
        for path in PLANS:
            plan = json.loads(path.read_text(encoding="utf-8"))
            self.assertEqual(tool.validate(plan), [], path.name)
            typed = [a[1] for s in plan["stages"] for step in s["steps"] for a in step.get("do", []) if a[0] == "type"]
            self.assertFalse([t for t in typed if "parola" in t.lower()])

    def test_rejects_writing_buttons(self):
        for button in ("Teslim aldım", "Sil", "Talebi gönder", "Yorumu gönder", "Tümünü okundu yap",
                       "Parolayı göster", "Okunmamış | Talebiniz güncellendi: #1"):
            self.assertTrue(tool.is_forbidden(button), button)
            self.assertEqual(len(tool.validate(plan_with(do=[["tap", button]]))), 1, button)

    def test_allows_reading_buttons_with_similar_names(self):
        for button in ("Okunmamış", "Zimmetlerim", "Silinenler", "Durum: Onay bekleyen", "Vazgeç", "2 okunmamış bildirim | Bildirimler"):
            self.assertFalse(tool.is_forbidden(button), button)

    def test_rejects_long_band_short_hold_unknown_action_and_turkish_typing(self):
        self.assertEqual(len(tool.validate(plan_with(band="a" * 200))), 1)
        self.assertEqual(len(tool.validate(plan_with(hold=1))), 1)
        self.assertEqual(len(tool.validate(plan_with(do=[["delete", "x"]]))), 1)
        self.assertEqual(len(tool.validate(plan_with(do=[["type", "ışık"]]))), 1)

    def test_find_prefers_exact_then_start_and_buttons(self):
        def node(text, kind="View"):
            return {"text": text, "kind": kind, "box": [0, 0, 2, 2]}

        screen = [node("Durum geçmişi"), node("Cihazlarım"), node("Cihazlarım | Sekme 2 / 5", "Button"), node("Durum", "Button")]
        self.assertEqual(tool.find("Durum", screen)["text"], "Durum")
        self.assertEqual(tool.find("Cihazlarım", screen)["kind"], "View")
        self.assertEqual(tool.find("Cihazlarım | Sekme", screen, buttons=True)["kind"], "Button")
        self.assertIsNone(tool.find("Raporlar", screen))


if __name__ == "__main__":
    unittest.main()
