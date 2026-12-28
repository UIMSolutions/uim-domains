import json
import unittest
from pathlib import Path

from check_release_graph import check_graph, FOUNDATION, FRAMEWORK, release_pins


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
        required = {
            "dub.sdl": shared,
            "packages/domain/dub.sdl": shared,
            "packages/bim/dub.sdl": {
                "uim-foundation:core": FOUNDATION,
                "uim-foundation:types": FOUNDATION,
            },
            "packages/mydomain/dub.sdl": {"uim-foundation": FOUNDATION},
        }
        manifests = set(required)
        manifests.update(path.relative_to(root).as_posix()
                         for path in root.glob("packages/*/dub.sdl"))
        for path in sorted(manifests):
            with self.subTest(path=path):
                actual = release_pins((root / path).read_text(encoding="utf-8"))
                if path in required:
                    self.assertEqual(actual, required[path])

    def test_optional_package_release_constraints(self):
        manifest = 'dependency "uim-domains:common" version="*"\n'
        self.assertEqual(release_pins(manifest), {})
        for dependency in (
            'dependency "uim-foundation" version="~main"',
            'dependency "uim-framework:oop" version="*"',
            'dependency "uim-framework" version="==26.12.3"',
            'dependency "uim-foundation:core" path="../local"',
            f'dependency "uim-foundation" repository="git+https://example.org/repo" version="=={FOUNDATION}"',
        ):
            with self.subTest(dependency=dependency), self.assertRaises(ValueError):
                release_pins(manifest + dependency)

    def test_duplicate_release_dependency(self):
        line = f'dependency "uim-foundation:core" version="=={FOUNDATION}"\n'
        with self.assertRaisesRegex(ValueError, "Duplicate"):
            release_pins(line * 2)
