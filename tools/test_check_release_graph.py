import unittest
from check_release_graph import check_graph, FOUNDATION, FRAMEWORK


class ReleaseGraphTests(unittest.TestCase):
    def setUp(self):
        self.bim = [{"name": "uim-foundation:" + n, "version": FOUNDATION}
                    for n in ("core", "types")]
        self.aggregate = self.bim + [
            {"name": "uim-framework:" + n, "version": FRAMEWORK}
            for n in ("core", "oop")
        ] + [{"name": "vibe-d", "version": "0.10.7"}]

    def test_exact(self):
        check_graph({"packages": self.bim}, "bim")
        check_graph({"packages": self.aggregate}, "aggregate")

    def test_reject_stale_duplicate_and_missing(self):
        for packages in (
            self.aggregate[1:],
            self.aggregate + self.aggregate[:1],
            [dict(p, version="0.2.0") if p["name"].startswith("uim-foundation:") else p for p in self.aggregate],
            [dict(p, version="26.12.4-rc.1") if p["name"].startswith("uim-framework:") else p for p in self.aggregate],
            [dict(p, version="0.10.6") if p["name"] == "vibe-d" else p for p in self.aggregate],
        ):
            with self.subTest(packages=packages), self.assertRaises(ValueError):
                check_graph({"packages": packages}, "aggregate")

    def test_bim_rejects_framework(self):
        with self.assertRaises(ValueError):
            check_graph({"packages": self.aggregate}, "bim")
