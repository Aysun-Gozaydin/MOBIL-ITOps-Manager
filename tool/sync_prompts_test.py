"""sync_prompts.py testleri: python3 -m unittest tool/sync_prompts_test.py"""

import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))

import sync_prompts as tool  # noqa: E402

BLOCK = f"<!-- ortak: {tool.SYSTEM} -->\n{{}}<!-- /ortak -->\n"


class SyncPromptsTest(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name) / "prompts"
        self.source = self.write(tool.SYSTEM, "# Kaynak\n<!-- icerik -->\nortak\n<!-- /icerik -->\n")

    def write(self, name, text):
        path = self.root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")
        return path

    def test_writes_block_and_keeps_own_text(self):
        prompt = self.write("screens/a.md", "önce\n" + BLOCK.format("eski\n") + "sonra\n")
        self.assertEqual(tool.sync(self.root), [])
        self.assertEqual(prompt.read_text(encoding="utf-8"), "önce\n" + BLOCK.format("ortak\n") + "sonra\n")
        self.assertEqual(tool.sync(self.root, check=True), [])

    def test_check_reports_difference_without_writing(self):
        text = BLOCK.format("eski\n")
        prompt = self.write("screens/a.md", text)
        self.assertEqual(len(tool.sync(self.root, check=True)), 1)
        self.assertEqual(prompt.read_text(encoding="utf-8"), text)

    def test_reports_missing_block_broken_mark_and_missing_source(self):
        self.write("roles/a.md", "ortak bölüm yok\n")
        self.write("roles/b.md", BLOCK.format("") + "<!-- ortak: yok.md -->\n")
        self.write("roles/c.md", BLOCK.format("") + "<!-- ortak: yok.md -->\n<!-- /ortak -->\n")
        self.assertEqual(len(tool.sync(self.root, check=True)), 3)

    def test_rejects_relative_link_in_source(self):
        self.source.write_text("<!-- icerik -->\n[a](b.md)\n<!-- /icerik -->\n", encoding="utf-8")
        self.write("screens/a.md", BLOCK.format(""))
        self.assertIn("göreli bağlantı", tool.sync(self.root)[0])

    def test_section_of_module_document(self):
        self.write("../modules/a.md", "# A\n\n## Ekranlar\n\n### 5. Liste (`/a`)\n\nbir\n\n#### Alt\n\niki\n\n### 6. Detay\n\nüç\n")
        mark = "<!-- ortak: docs/modules/a.md#{} -->\n<!-- /ortak -->\n"
        prompt = self.write("screens/a.md", BLOCK.format("") + mark.format("5. Liste"))
        self.assertEqual(tool.sync(self.root), [])
        text = prompt.read_text(encoding="utf-8")
        self.assertIn("### 5. Liste (`/a`)\n\nbir\n\n#### Alt\n\niki\n<!-- /ortak -->", text)
        self.assertNotIn("üç", text)
        self.write("screens/a.md", BLOCK.format("") + mark.format("Ekranlar"))
        self.assertEqual(tool.sync(self.root), [])
        self.assertIn("### Ekranlar\n\n#### 5. Liste", prompt.read_text(encoding="utf-8"))
        self.write("screens/a.md", BLOCK.format("") + mark.format("Yok"))
        self.assertIn("0 kez", tool.sync(self.root)[0])

    def test_topic_counts_only_in_own_text_and_not_when_empty(self):
        text = BLOCK.format("### Sistem özeti\n\nmetin\n### Veri\n\nmetin\n") + "### API\n\nmetin\n### Kod\n\n## 7\n"
        missing = tool.missing_topics(text)
        self.assertNotIn("Sistem", missing)
        self.assertNotIn("API", missing)
        self.assertIn("Veri", missing)
        self.assertIn("Kod", missing)


if __name__ == "__main__":
    unittest.main()
