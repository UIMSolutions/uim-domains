import json
import shlex
import unittest
from pathlib import Path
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

    def test_release_pins(self):
        root = Path(__file__).resolve().parents[1]
        versions = json.loads((root / "dub.selections.json").read_text())["versions"]
        self.assertEqual(versions["uim-foundation"], FOUNDATION)
        self.assertEqual(versions["uim-framework"], FRAMEWORK)

        shared = {"uim-foundation": FOUNDATION, "uim-framework:oop": FRAMEWORK}
        for path, pins in {
            "dub.sdl": shared,
            "packages/domain/dub.sdl": shared,
            "packages/bim/dub.sdl": {
                "uim-foundation:core": FOUNDATION,
                "uim-foundation:types": FOUNDATION,
            },
            "packages/mydomain/dub.sdl": {"uim-foundation": FOUNDATION},
        }.items():
            with self.subTest(path=path):
                lines = (root / path).read_text(encoding="utf-8").splitlines()
                actual = []
                for line in lines:
                    if line.split(maxsplit=1)[:1] == ["dependency"]:
                        tokens = shlex.split(line)
                        if tokens[1].split(":")[0] in ("uim-foundation", "uim-framework"):
                            actual.append(tokens[1:])
                expected = [[name, "version=" + f"=={version}"] for name, version in pins.items()]
                self.assertCountEqual(actual, expected)
