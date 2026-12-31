"""Betiğin güvenlik kuralları: kayıtlar adla değil numarayla seçilir. Ağ kullanmaz.

  python3 -m unittest tool/integration_run_test.py
"""

import pathlib
import sys
import tempfile
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).parent))
import integration_run as run


class FakeApi(run.Api):
    def __init__(self, records=None, lists=None):
        self.records, self.lists = records or {}, lists or {}
        self.allowed, self.sent = set(), []

    def _send(self, method, path, body=None):
        if method != "GET":
            self.sent.append((method, path, body))
            return None
        if path not in self.records:
            raise run.Stop("GET " + path + ": 404")
        return self.records[path]

    def pages(self, path):
        return self.lists.get(path, [])


def ticket(number, asset=275, title=run.TITLE, status="OPEN"):
    return {"ticketId": number, "assetId": asset, "title": title, "status": status}


def maintenance(number, for_ticket, status="PLANNED"):
    return {"maintenanceId": number, "ticketId": for_ticket, "status": status}


class PickAssetTest(unittest.TestCase):
    def test_cloud_asset_is_found_by_number_and_label_must_match(self):
        good = FakeApi({"/v1/assets/285": {"assetId": 285, "assetTag": "LT-0136"}})
        self.assertEqual(run.roles_asset(good, "cloud")["assetId"], 285)
        renamed = FakeApi({"/v1/assets/285": {"assetId": 285, "assetTag": "LT-0999"}})
        with self.assertRaises(run.Stop):
            run.roles_asset(renamed, "cloud")

    def test_cloud_never_searches_by_name(self):
        lists = {"/v1/assets?q=LT-0136": [{"assetId": 9, "assetTag": "LT-0136"}]}
        with self.assertRaises(run.Stop):
            run.roles_asset(FakeApi(lists=lists), "cloud")
        self.assertEqual(run.roles_asset(FakeApi(lists=lists), "local")["assetId"], 9)


class OnlyOnceTest(unittest.TestCase):
    def test_cloud_scenario_is_locked_by_the_closed_ticket(self):
        done = FakeApi({"/v1/tickets/311": ticket(311, status="CLOSED")})
        with self.assertRaises(run.Stop):
            run.refuse_second_ac15(done, "cloud", 275)

    def test_cloud_scenario_is_locked_even_if_the_ticket_cannot_be_read(self):
        with self.assertRaises(run.Stop):
            run.refuse_second_ac15(FakeApi(), "cloud", 275)

    def test_local_copy_is_locked_by_the_scenario_ticket_not_by_its_name(self):
        details = {"/v1/tickets/7": {"description": "Örnek verideki talep"}, "/v1/tickets/8": {"description": run.DESCRIPTION}}
        api = FakeApi(details, {"/v1/tickets": [ticket(5, asset=1), ticket(6, title="Başka"), ticket(7)]})
        run.refuse_second_ac15(api, "local", 275)
        api.lists["/v1/tickets"].append(ticket(8))
        with self.assertRaises(run.Stop):
            run.refuse_second_ac15(api, "local", 275)


class OwnRecordsTest(unittest.TestCase):
    STARTED = {"target": "cloud", "assetId": 275, "lastTicketId": 311}

    def test_only_records_opened_after_the_start_belong_to_the_run(self):
        api = FakeApi(
            lists={
                "/v1/tickets": [
                    ticket(20),  # aynı ad, eski kayıt
                    ticket(311, status="CLOSED"),
                    ticket(312),
                    ticket(313, asset=276),  # bu sırada başkasının açtığı
                    ticket(314, title="Başka"),
                ],
                "/v1/maintenance": [maintenance(1, 20), maintenance(2, 312), maintenance(3, None)],
            }
        )
        tickets = run.scenario_tickets(api, self.STARTED)
        self.assertEqual([t["ticketId"] for t in tickets], [312])
        self.assertEqual([m["maintenanceId"] for m in run.scenario_maintenance(api, tickets)], [2])

    def test_recover_writes_only_to_the_numbers_of_the_run(self):
        lists = {"/v1/tickets": [ticket(20), ticket(312)], "/v1/maintenance": [maintenance(1, 20), maintenance(2, 312)]}
        staff = FakeApi()
        self.assertTrue(run.recover_ac15(FakeApi(lists=lists), staff, self.STARTED))
        self.assertEqual([path for _, path, _ in staff.sent], ["/v1/maintenance/2/status", "/v1/tickets/312/status"])

    def test_recover_without_a_started_run_writes_nothing(self):
        staff = FakeApi()
        lists = {"/v1/tickets": [ticket(312)]}
        self.assertFalse(run.recover_ac15(FakeApi(lists=lists), staff, None))
        self.assertEqual(staff.sent, [])

    def test_unlisted_path_is_refused(self):
        staff = FakeApi()
        with self.assertRaises(run.Stop):
            staff.change_status("/v1/tickets/20/status", {"status": "CLOSED"})
        self.assertEqual(staff.sent, [])

    def test_started_run_is_remembered_for_its_own_target(self):
        with tempfile.TemporaryDirectory() as folder:
            run.RUN_FILE = pathlib.Path(folder) / "run.json"
            self.assertIsNone(run.started_run("cloud"))
            run.remember_run(self.STARTED)
            self.assertEqual(run.started_run("cloud"), self.STARTED)
            self.assertIsNone(run.started_run("local"))


if __name__ == "__main__":
    unittest.main()
