"""Parola değişimi betiğinin veritabanı ve ağ gerektirmeyen kuralları.

  python3 -m unittest tool/change_demo_passwords_test.py
"""

import pathlib
import sys
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).parent))
import change_demo_passwords as change

GOOD = "$2a$10$" + "a" * 53


class SelectTest(unittest.TestCase):
    def test_list_has_61_accounts_by_number(self):
        self.assertEqual(len(set(change.IDS)), 61)
        self.assertEqual((change.IDS[0], change.IDS[-1]), (1, 111))

    def test_missing_account_stops_and_later_accounts_are_left_alone(self):
        rows = [{"user_id": n} for n in (1, 2, 112)]
        self.assertEqual([r["user_id"] for r in change.selected(rows, [1, 2])], [1, 2])
        with self.assertRaises(change.Stop):
            change.selected(rows, [1, 2, 3])


class TransactionTest(unittest.TestCase):
    def test_only_numbers_and_bcrypt_values_reach_sql(self):
        for row in ((1, GOOD, "duz-parola"), ("1", GOOD, GOOD), (1, GOOD + "'; --", GOOD)):
            with self.assertRaises(change.Stop):
                change.transaction([row], "not", False)


class EnvironmentFileTest(unittest.TestCase):
    def test_new_value_replaces_the_old_one(self):
        text = "# not\nexport A='1'\nexport DEMO_PASSWORD='eski'\nexport B='2'\nexport NEW_DEMO_PASSWORD='yeni'\n"
        self.assertEqual(change.finished(text), "# not\nexport A='1'\nexport DEMO_PASSWORD='yeni'\nexport B='2'\n")

    def test_missing_new_value_stops(self):
        with self.assertRaises(change.Stop):
            change.finished("export DEMO_PASSWORD='eski'\n")


if __name__ == "__main__":
    unittest.main()
