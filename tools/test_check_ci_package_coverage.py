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
        self.packages = ["common", "domain", "bim", "auth", "ops", "data", "platform", "product"]
        self.write_manifest()
        for name in self.packages:
            (self.root / "packages" / name).mkdir(parents=True)
            (self.root / "packages" / name / "dub.sdl").touch()
        for name in ("common", "domain", "bim"):
            self.write(name, "", f"dub build :{name}\ndub test :{name}\n")
        for flow, packages in (("identities", "auth"), ("operations", "ops"),
                               ("data", "data"), ("platform", "platform"), ("business", "product")):
            self.matrix(flow, packages)

    def write_manifest(self):
        (self.root / "dub.sdl").write_text(
            "\n".join(f'subPackage "packages/{p}"\ndependency ":{p}" path="."'
                      for p in self.packages), encoding="utf-8")

    def write(self, flow, text, commands="dub build\ndub test\n"):
        (self.workflows / f"{flow}.yml").write_text(text + commands, encoding="utf-8")

    def matrix(self, flow, packages):
        self.write(flow, f"package: [{packages}]\n",
                   "dub build :${{ matrix.package }}\ndub test :${{ matrix.package }}\n")

    def test_exact_coverage(self):
        self.assertEqual(check(self.root), ([], 8))

    def test_missing_bim_build(self):
        self.write("bim", "", "dub test :bim\n")
        issues, _ = check(self.root)
        self.assertIn("bim: missing dub build command", issues)

    def test_missing_and_duplicate(self):
        self.matrix("data", "ops")
        issues, _ = check(self.root)
        self.assertIn("Missing standalone CI coverage: data", issues)
        self.assertIn("Duplicate standalone CI coverage: ops (2)", issues)

    def test_missing_test_command(self):
        self.write("common", "", "dub build :common\n# dub test :common\n")
        issues, _ = check(self.root)
        self.assertIn("common: missing dub test command", issues)

    def test_unregistered_package(self):
        self.matrix("data", "data, ghost")
        issues, _ = check(self.root)
        self.assertIn("Unknown standalone CI package: ghost", issues)

    def test_missing_manifest(self):
        (self.root / "packages" / "domain" / "dub.sdl").unlink()
        issues, _ = check(self.root)
        self.assertIn("Missing package manifest: domain/dub.sdl", issues)

    def test_root_dependency_mismatch(self):
        file = self.root / "dub.sdl"
        file.write_text(file.read_text().replace('dependency ":data" path="."', ""))
        issues, _ = check(self.root)
        self.assertIn("Root dependencies and registered subpackages differ", issues)


    def test_subpackage_path_regression(self):
        file = self.root / "dub.sdl"
        file.write_text(file.read_text().replace('dependency ":data" path="."', 'dependency ":data" path="packages/data"'))
        issues, _ = check(self.root)
        self.assertTrue(any("Unexpected package path" in issue for issue in issues))

    def test_sibling_path_must_point_to_base(self):
        file = self.root / "packages" / "common" / "dub.sdl"
        file.write_text('dependency "uim-domains:domain" path="../domain"')
        issues, _ = check(self.root)
        self.assertTrue(any("Unexpected package path" in issue for issue in issues))
        file.write_text('dependency "uim-domains:domain" path="../.."')
        self.assertEqual(check(self.root), ([], 8))


    def test_debug_info_build_option_rejected(self):
        for relative_path, options in (
            ("dub.sdl", 'buildOptions "debugInfo"'),
            ("packages/common/dub.sdl", 'buildOptions "ignoreDeprecations" "debugInfo"'),
        ):
            with self.subTest(path=relative_path):
                file = self.root / relative_path
                original = file.read_text()
                file.write_text(original + "\n" + options + "\n")
                issues, _ = check(self.root)
                self.assertIn(f"Use DUB build type instead of debugInfo: {relative_path}", issues)
                file.write_text(original)
        self.assertEqual(check(self.root), ([], 8))


if __name__ == "__main__":
    unittest.main()
