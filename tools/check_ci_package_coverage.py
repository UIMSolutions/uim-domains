#!/usr/bin/env python3
"""Check exact standalone DUB package coverage of the dedicated workflows.

No YAML dependency is needed: the repository intentionally uses inline
package matrices and explicit root-relative DUB targets. Unsupported forms fail
closed rather than silently accepting missing coverage.
"""
from collections import Counter
from pathlib import Path
import re
import sys

MATRIX_WORKFLOWS = ("identities", "operations", "data", "platform", "business")
SINGLE_WORKFLOWS = ("common", "domain", "bim")
PACKAGE = r"[a-z][a-z0-9-]*"
# Registered but intentionally not included in the aggregate library.
OPTIONAL_ROOT_PACKAGES = {"assetmanagement", "inventory", "logistics", "measurement", "procurement", "sales"}


def check(root):
    root = Path(root)
    manifest = (root / "dub.sdl").read_text(encoding="utf-8")
    registered = re.findall(r'^\s*subPackage\s+"packages/(' + PACKAGE + r')"\s*$', manifest, re.M)
    declared = re.findall(
        r'^\s*dependency\s+":(' + PACKAGE + r')"\s+path="([^"]+)"\s*$',
        manifest, re.M,
    )
    errors = []
    if not registered:
        errors.append("No registered DUB subpackages")
    if len(registered) != len(set(registered)):
        errors.append("Duplicate subPackage declarations")
    expected = Counter(name for name in registered if name not in OPTIONAL_ROOT_PACKAGES)
    if expected != Counter(name for name, path in declared):
        errors.append("Root dependencies and registered subpackages differ")
    for name in registered:
        if not (root / "packages" / name / "dub.sdl").is_file():
            errors.append(f"Missing package manifest: {name}/dub.sdl")

    # All local path dependencies on a subpackage must resolve to the base
    # package directory, not the subpackage's own manifest directory.
    for file in sorted(root.rglob("dub.sdl")):
        content = file.read_text(encoding="utf-8")
        # DUB controls debug information via the active build type.
        for options in re.findall(r'^[ \t]*buildOptions[ \t]+([^\n]*)', content, re.M):
            if '"debugInfo"' in options.split("//", 1)[0]:
                errors.append(f"Use DUB build type instead of debugInfo: {file.relative_to(root)}")
        for name, path in re.findall(
            r'^\s*dependency\s+"((?:uim-domains)?:' + PACKAGE + r')"[^\n]*?\bpath="([^"]+)"',
            content, re.M,
        ):
            if (file.parent / path).resolve() != root.resolve():
                errors.append(f"Unexpected package path: {name.lstrip(':')} -> {path} ({file.relative_to(root)})")

    scheduled = []
    workflow_dir = root / ".github" / "workflows"
    for name in (*MATRIX_WORKFLOWS, *SINGLE_WORKFLOWS):
        text = (workflow_dir / f"{name}.yml").read_text(encoding="utf-8")
        if name in MATRIX_WORKFLOWS:
            matches = re.findall(r"^\s*package:\s*\[([^\]\n]+)\]\s*$", text, re.M)
            if len(matches) != 1:
                errors.append(f"{name}: expected exactly one inline package matrix")
                continue
            packages = [item.strip() for item in matches[0].split(",")]
            if any(not re.fullmatch(PACKAGE, item) for item in packages):
                errors.append(f"{name}: invalid package matrix")
                continue
            target = r":\$\{\{\s*matrix\.package\s*\}\}"
        else:
            packages = [name]
            target = ":" + name
        for command in ("build", "test"):
            if not re.search(r"^\s*dub\s+" + command + r"\s+" + target + r"(?:\s|$)", text, re.M):
                errors.append(f"{name}: missing dub {command} command")
        if re.search(r"^\s*(?:working-directory:|cd\s)", text, re.M):
            errors.append(f"{name}: expected commands from base package directory")
        scheduled.extend(packages)

    counts = Counter(scheduled)
    for name in sorted(set(registered) - set(scheduled)):
        errors.append(f"Missing standalone CI coverage: {name}")
    for name in sorted(set(scheduled) - set(registered)):
        errors.append(f"Unknown standalone CI package: {name}")
    for name, count in sorted(counts.items()):
        if count != 1:
            errors.append(f"Duplicate standalone CI coverage: {name} ({count})")
    return errors, len(registered)


if __name__ == "__main__":
    try:
        problems, count = check(Path(__file__).resolve().parents[1])
    except OSError as exc:
        print(exc, file=sys.stderr)
        sys.exit(1)
    if problems:
        print("\n".join(problems), file=sys.stderr)
        sys.exit(1)
    print(f"Standalone DUB build/test coverage: {count} packages, exactly once")
