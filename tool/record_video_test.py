"""record_video.py testleri (emülatörsüz): python3 -m unittest tool/record_video_test.py"""

import json
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))

import record_video as tool  # noqa: E402

PLANS = sorted((Path(__file__).parent / "videos").glob("video*.json"))


def plan_with(**step):
    return {"stages": [{"no": 1, "steps": [{"text": "Kısa cümle", **step}]}]}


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

    def test_rejects_long_text_unknown_action_and_turkish_typing(self):
        self.assertEqual(len(tool.validate(plan_with(text="kelime " * 11))), 1)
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

    def test_style_keeps_the_agreed_pace(self):
        style = tool.STYLE
        self.assertLessEqual(style["intro_seconds"], 3)
        self.assertLessEqual(style["outro_seconds"], 4)
        self.assertLessEqual(style["hold_small_change"], 1)
        self.assertTrue(1 <= style["hold_new_screen"] <= 1.5)

    def test_device_screen_is_used_as_is(self):
        style, source = tool.STYLE, Path(tool.__file__).read_text(encoding="utf-8")
        self.assertEqual((style["width"], style["height"]), (1080, 2400))
        # Betik emülatörün boyutunu yalnızca okur.
        self.assertNotIn("wm size {", source)
        self.assertNotIn("wm size reset", source)
        self.assertNotIn("wm density", source)
        self.assertLessEqual(style["intro_seconds"], 2.5)
        self.assertLessEqual(style["outro_seconds"], 3.5)

    def test_caption_avoids_buttons_and_titles(self):
        style, size = tool.STYLE, (600, 108)
        lowest = style["box_bottom"] - size[1]
        center = (style["width"] - size[0]) // 2
        self.assertEqual(tool.place(size, [], lambda x, y: 0), (center, style["box_top"]))
        title, button = [40, 150, 500, 220], [700, 1930, 1040, 2080]
        self.assertEqual(tool.place(size, [title], lambda x, y: 0), (center, lowest))
        # Ortada boş yer kalmazsa kutu yana yaslanır; klavye ve alan kapanmaz.
        x, y = tool.place(size, [title, button], lambda x, y: 0)
        self.assertTrue(x + size[0] <= button[0] or y + size[1] <= button[1])
        keyboard = [0, tool.KEYBOARD_TOP, style["width"], style["height"]]
        self.assertLessEqual(tool.place(size, [title, keyboard], lambda x, y: 0)[1] + size[1], tool.KEYBOARD_TOP)

    def test_open_is_only_for_buttons_that_open_a_window(self):
        self.assertEqual(tool.validate(plan_with(do=[["open", "İade al"], ["open", "Hesabı kapat"]])), [])
        for button in ("İşleme al", "Onayla", "Kaydet", "Atamayı kaldır", "Yeniden aç"):
            self.assertTrue(tool.is_forbidden(button), button)
            self.assertEqual(len(tool.validate(plan_with(do=[["open", button]]))), 1, button)
        for button in tool.OPENERS:
            self.assertTrue(tool.is_forbidden(button), button)

    def test_open_window_allows_only_cancel(self):
        def screen(*texts):
            return [{"text": t, "kind": "View", "box": [0, 0, 2, 2]} for t in texts]

        confirm = screen("Hesap kapatılsın mı?", "Vazgeç", "Hesabı kapat")
        self.assertIsNone(tool.refusal("Vazgeç", confirm))
        self.assertIsNotNone(tool.refusal("Hesabı kapat", confirm))
        self.assertIsNotNone(tool.refusal("Çık", confirm))
        self.assertIsNone(tool.refusal("Çık", screen("Değişiklikler kaybolacak", "Vazgeç", "Çık")))
        self.assertIsNotNone(tool.refusal("Gizem Güneş | 2 işlemdeki talep", screen("Talebi ata", "Gizem Güneş")))
        self.assertIsNotNone(tool.refusal("Talebiniz güncellendi | #1", screen("Bildirimler")))
        self.assertIsNone(tool.refusal("Diğer | Sekme 5 / 5", screen("Bildirimler")))

    def test_important_keeps_small_buttons_titles_and_expected_text(self):
        def node(text, box, kind="View"):
            return {"text": text, "box": box, "kind": kind}

        screen = [node("Cihazlarım", [40, 160, 400, 230]), node("Talep aç", [700, 1900, 1040, 2050], "Button"),
                  node("Uzun kart", [40, 600, 1040, 1100], "Button"), node("3 talep", [40, 700, 200, 750]), node("Metin", [40, 800, 200, 850])]
        self.assertEqual(tool.important([screen], "3 talep"), [[40, 160, 400, 230], [40, 700, 200, 750], [700, 1900, 1040, 2050]])

    def test_cut_drops_loading_and_dead_time(self):
        def seconds(pieces):
            return sum((b - a) / speed for a, b, speed in pieces)

        # 8 saniyelik yükleme ve 5 saniyelik boş bekleme: tepki, sonuç ve durma süresi kalır.
        style = tool.STYLE
        loading = tool.cut(10, 10.1, 18, 23, "tap", 0.9)
        self.assertAlmostEqual(seconds(loading), style["wait_keep_start"] + style["wait_keep_end"] + style["hold_new_screen"])
        self.assertEqual(loading[-1][1], 23)
        # Küçük değişiklik daha kısa durur; kısa aralık olduğu gibi kalır.
        self.assertAlmostEqual(seconds(tool.cut(0, 0.1, 0.3, 9, "tap", 0.01)), 0.3 + style["hold_small_change"])
        self.assertAlmostEqual(seconds(tool.cut(0, 0.1, 0.3, 0.8, "tap", 0.9)), 0.8)
        # Uzun yazı hızlanır.
        self.assertAlmostEqual(seconds(tool.cut(0, 4, 4, 9, "type", 0.1)), style["max_typing"] + style["tap_lead"])

    def test_without_removes_the_page_transition(self):
        self.assertEqual(tool.without([(0, 4, 1.0, 2)], [(1, 2)]), [(0, 1, 1.0, 2), (2, 4, 1.0, 2)])
        self.assertEqual(tool.without([(1.2, 1.8, 1.0, 0)], [(1, 2)]), [])

    def test_sync_matches_touches_with_screen_reactions(self):
        touches = [2, 5, 9.3]
        self.assertAlmostEqual(tool.sync(touches, [2.07, 3.1, 5.07, 9.37]), 0, delta=0.03)
        self.assertAlmostEqual(tool.sync(touches, [4.07, 5.1, 7.07, 11.37]), 2, delta=0.03)
        self.assertAlmostEqual(tool.sync(touches, [1.77, 4.77, 9.07]), -0.3, delta=0.03)

    def test_settle_time_is_after_the_last_change(self):
        self.assertAlmostEqual(tool.settle_time([0.9, 0.9, 0.5, 0.0, 0.001, 0.0], 10, 0, 0.6), 0.3)
        self.assertAlmostEqual(tool.settle_time([0.0] * 6, 10, 0.2, 0.6), 0.2)


if __name__ == "__main__":
    unittest.main()
