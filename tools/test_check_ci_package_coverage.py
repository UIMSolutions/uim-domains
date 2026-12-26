"""Regression tests for the CI coverage guard."""
from pathlib import Path
import tempfile
import unittest
from check_ci_package_coverage import check


class CoverageTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.workflows = self.root / ".github" / "workflows"
        self.workflows.mkdir(parents=True)
        self.packages = ["common", "domain", "bim", "auth", "ops", "data", "platform"]
        self.write_manifest()
        for name in self.packages:
            (self.root / name).mkdir()
            (self.root / name / "dub.sdl").touch()
        for name in ("common", "domain", "bim"):
            self.write(name, f"working-directory: {name}\n")
        for flow, packages in (("identities", "auth"), ("operations", "ops"),
                               ("data", "data"), ("platform", "platform")):
            self.matrix(flow, packages)

    def write_manifest(self):
        (self.root / "dub.sdl").write_text(
            "\n".join(f'subPackage "{p}"\ndependency ":{p}" path="{p}"'
                      for p in self.packages), encoding="utf-8")

    def write(self, flow, text, commands="dub build\ndub test\n"):
        (self.workflows / f"{flow}.yml").write_text(text + commands, encoding="utf-8")

    def matrix(self, flow, packages):
        self.write(flow, f"package: [{packages}]\n" "working-directory: ${{ matrix.package }}\n")

    def test_exact_coverage(self):
        self.assertEqual(check(self.root), ([], 7))

    def test_missing_bim_build(self):
        self.write("bim", "working-directory: bim\n", "dub test\n")
        issues, _ = check(self.root)
        self.assertIn("bim: missing dub build command", issues)

    def test_missing_and_duplicate(self):
        self.matrix("data", "ops")
        issues, _ = check(self.root)
        self.assertIn("Missing standalone CI coverage: data", issues)
        self.assertIn("Duplicate standalone CI coverage: ops (2)", issues)

    def test_missing_test_command(self):
        self.write("common", "working-directory: common\n", "dub build\n# dub test\n")
        issues, _ = check(self.root)
        self.assertIn("common: missing dub test command", issues)

    def test_unregistered_package(self):
        self.matrix("data", "data, ghost")
        issues, _ = check(self.root)
        self.assertIn("Unknown standalone CI package: ghost", issues)

    def test_missing_manifest(self):
        (self.root / "domain" / "dub.sdl").unlink()
        issues, _ = check(self.root)
        self.assertIn("Missing package manifest: domain/dub.sdl", issues)

    def test_root_dependency_mismatch(self):
        file = self.root / "dub.sdl"
        file.write_text(file.read_text().replace('dependency ":data" path="data"', ""))
        issues, _ = check(self.root)
        self.assertIn("Root dependencies and registered subpackages differ", issues)


if __name__ == "__main__":
    unittest.main()
