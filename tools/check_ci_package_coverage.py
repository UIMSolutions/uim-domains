#!/usr/bin/env python3
"""Check exact standalone DUB package coverage of the dedicated workflows.

No YAML dependency is needed: the repository intentionally uses inline
package matrices and fixed working directories. Unsupported forms fail
closed rather than silently accepting missing coverage.
"""
from collections import Counter
from pathlib import Path
import re
import sys

MATRIX_WORKFLOWS = ("identities", "operations", "data", "platform")
SINGLE_WORKFLOWS = ("common", "domain", "bim")
PACKAGE = r"[a-z][a-z0-9-]*"


def check(root):
    root = Path(root)
    manifest = (root / "dub.sdl").read_text(encoding="utf-8")
    registered = re.findall(r'^\s*subPackage\s+"(' + PACKAGE + r')"\s*$', manifest, re.M)
    declared = re.findall(
        r'^\s*dependency\s+":(' + PACKAGE + r')"\s+path="(' + PACKAGE + r')"\s*$',
        manifest, re.M,
    )
    errors = []
    if not registered:
        errors.append("No registered DUB subpackages")
    if len(registered) != len(set(registered)):
        errors.append("Duplicate subPackage declarations")
    if Counter(registered) != Counter(name for name, path in declared):
        errors.append("Root dependencies and registered subpackages differ")
    for name, path in declared:
        if name != path:
            errors.append(f"Unexpected package path: {name} -> {path}")
    for name in registered:
        if not (root / name / "dub.sdl").is_file():
            errors.append(f"Missing package manifest: {name}/dub.sdl")

    scheduled = []
    workflow_dir = root / ".github" / "workflows"
    for name in (*MATRIX_WORKFLOWS, *SINGLE_WORKFLOWS):
        text = (workflow_dir / f"{name}.yml").read_text(encoding="utf-8")
        # Require actual run commands (not commented-out examples). The
        # individual workflows remain the owners of compiler/test execution.
        for command in ("build", "test"):
            if not re.search(r"^\s*dub\s+" + command + r"\b", text, re.M):
                errors.append(f"{name}: missing dub {command} command")
        if name in MATRIX_WORKFLOWS:
            matches = re.findall(r"^\s*package:\s*\[([^\]\n]+)\]\s*$", text, re.M)
            if len(matches) != 1:
                errors.append(f"{name}: expected exactly one inline package matrix")
                continue
            packages = [item.strip() for item in matches[0].split(",")]
            if any(not re.fullmatch(PACKAGE, item) for item in packages):
                errors.append(f"{name}: invalid package matrix")
                continue
            if not re.search(r"^\s*working-directory:\s*\$\{\{\s*matrix\.package\s*\}\}\s*$", text, re.M):
                errors.append(f"{name}: matrix package must select the working directory")
            scheduled.extend(packages)
        else:
            if not (re.search(r"^\s*working-directory:\s*" + name + r"\s*$", text, re.M)
                    or re.search(r"^\s*cd\s+\./" + name + r"/?\s*$", text, re.M)):
                errors.append(f"{name}: unexpected working directory")
            scheduled.append(name)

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
