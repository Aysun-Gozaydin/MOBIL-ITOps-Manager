"""make_delivery_zip.py testleri: python3 -m unittest tool/make_delivery_zip_test.py"""

import io
import sys
import unittest
import zipfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))

import make_delivery_zip as tool  # noqa: E402


def archive(extra=(), skip=()):
    memory = io.BytesIO()
    with zipfile.ZipFile(memory, "w") as out:
        for name in tool.REQUIRED:
            if name not in skip:
                out.writestr(name, "içerik")
        for name, text in extra:
            out.writestr(tool.PROJECT + name, text)
    return zipfile.ZipFile(memory)


class DeliveryZipTest(unittest.TestCase):
    def test_clean_archive_and_sample_phone_pass(self):
        files = [("lib/a.dart", "0532 000 00 07"), ("android/app/build.gradle.kts", ""), ("tool/build_app_icon.py", "")]
        self.assertEqual(tool.inspect(archive(files), {"A": b"gizli-deger"}), [])

    def test_reports_missing_and_forbidden_files(self):
        self.assertEqual(len(tool.inspect(archive(skip=[tool.REQUIRED[0]]), {})), 1)
        for name in (".git/config", "build/x", "backend/target/a", ".env", "android/key.properties", "a.jks", ".dart_tool/a"):
            self.assertEqual(len(tool.inspect(archive([(name, "")]), {})), 1, name)

    def test_reports_secret_without_printing_it(self):
        found = tool.inspect(archive([("a.md", "x gizli-deger y")]), {"DEMO_PASSWORD": b"gizli-deger"})
        self.assertEqual(len(found), 1)
        self.assertNotIn("gizli-deger", found[0])

    def test_reports_token_and_real_phone(self):
        token = "eyJ" + "a" * 12 + ".eyJ" + "b" * 12 + "." + "c" * 12
        phone = "0541 " + "234 56 78"
        self.assertEqual(len(tool.inspect(archive([("a.md", token), ("b.md", phone)]), {})), 2)

    def test_note_has_accounts_but_no_password(self):
        text = tool.note("abc1234")
        self.assertEqual(text.count("@itops.local"), 3)
        self.assertIn("ayrıca iletildi", text)


if __name__ == "__main__":
    unittest.main()
