"""screen_texts.py testleri: python3 -m unittest tool/screen_texts_test.py"""

import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))

import screen_texts as tool  # noqa: E402


class ScreenTextsTest(unittest.TestCase):
    def test_nested_quotes_do_not_split_the_text(self):
        # İlk betik, değişkenin içindeki '' tırnağını metnin sonu sanıyordu.
        source = r"""Text('${ticket.assetTag ?? ''} cihazını aç'); Text("Planlanan: ${date(a['x'])} günü");"""
        self.assertEqual(tool.screen_texts(source), ["{…} cihazını aç", "Planlanan: {…} günü"])

    def test_joins_neighbours_splits_lines_and_reads_inner_text(self):
        source = "Text('Aramayı kısaltın '\n  'veya değiştirin.\\nYeni satır $count'); Text('${x ? 'Garanti kapsamında' : ''}');"
        self.assertEqual(
            tool.screen_texts(source),
            ["Aramayı kısaltın veya değiştirin.", "Yeni satır {…}", "Garanti kapsamında"],
        )

    def test_skips_comments_addresses_and_internal_errors(self):
        source = """
import 'package:a/b c.dart';
// 'yorum satırı metni'
/* 'kapalı yorum metni' */
go('/tickets/new?assetId=$id'); throw FormatException('Bilinmeyen rol: $x');
final r = RegExp(r'^ölçü \\d+$'); Text("Talep #$id açıldı");
"""
        self.assertEqual(tool.screen_texts(source), ["Talep #{…} açıldı"])

    def test_broken_finds_code_in_text_but_not_in_code(self):
        for bad in ('"${ticket.assetTag ?? "', '"] as String}-01"', '"} cihazını aç"', '"a b" · "yarım "tırnak"', '"Satır\\nsonu"'):
            self.assertTrue(tool.broken(tool.LABEL + bad), bad)
        for good in ('"Kapalıysa cihaz "Müsait" olur"', '""Tümü" altında durur."', '"{…} talep"'):
            self.assertFalse(tool.broken(tool.LABEL + good), good)
        self.assertFalse(tool.broken("`${a ?? b}`\n```\n${x}\n```\n"))

    def test_line_lists_only_missing_texts_and_check_does_not_write(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            (root / "a.dart").write_text("Text('Yazılı metin'); Text('Eksik metin $x');", encoding="utf-8")
            prompt = root / "p" / "a.md"
            prompt.parent.mkdir()
            head = '| Dosyalar | `a.dart` |\n\nYazılı metin\n\n'
            prompt.write_text(head + tool.LABEL + '"${x ?? "\n\nson\n', encoding="utf-8")
            self.assertEqual(len(tool.run(True, prompt.parent, root)), 2)
            self.assertIn("${x", prompt.read_text(encoding="utf-8"))
            self.assertEqual(tool.run(False, prompt.parent, root), [])
            self.assertEqual(prompt.read_text(encoding="utf-8"), head + tool.LABEL + '"Eksik metin {…}"\n\nson\n')

    def test_repository_prompts_are_clean(self):
        self.assertEqual(tool.run(check=True), [])


if __name__ == "__main__":
    unittest.main()
