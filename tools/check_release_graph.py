"""Verify resolved release versions and the technology-neutral BIM boundary."""
import json
import shlex
import sys
from pathlib import Path

FOUNDATION = "0.3.0"
FRAMEWORK = "26.12.4"


def release_pins(manifest):
    """Validate direct UIM release dependencies in line-oriented DUB SDL."""
    releases = {"uim-foundation": FOUNDATION, "uim-framework": FRAMEWORK}
    pins = {}
    for number, line in enumerate(manifest.splitlines(), 1):
        if line.split(maxsplit=1)[:1] != ["dependency"]:
            continue
        tokens = shlex.split(line)
        if len(tokens) < 2:
            raise ValueError(f"Missing dependency name on line {number}")
        name = tokens[1]
        version = releases.get(name.partition(":")[0])
        if version is None:
            continue
        if name in pins:
            raise ValueError(f"Duplicate {name} on line {number}")
        if tokens[2:] != ["version=" + f"=={version}"]:
            raise ValueError(f"Expected exact {name} {version} on line {number}")
        pins[name] = version
    return pins


def check_graph(graph, mode):
    if mode not in ("aggregate", "bim"):
        raise ValueError(f"Unknown graph mode: {mode}")
    packages = graph["packages"]
    for family, version, required in (
        ("uim-foundation", FOUNDATION, {"uim-foundation:core", "uim-foundation:types"}),
        ("uim-framework", FRAMEWORK, {"uim-framework:core", "uim-framework:oop"}),
    ):
        matches = [p for p in packages if p["name"].split(":")[0] == family]
        names = {p["name"] for p in matches}
        if mode == "bim" and family == "uim-framework":
            if matches:
                raise ValueError("BIM must not depend on Framework")
            continue
        if not required <= names or len(names) != len(matches):
            raise ValueError(f"Missing or duplicate {family} packages: {names}")
        if any(p.get("version") != version for p in matches):
            raise ValueError(f"Expected exact {family} {version}")
    if mode == "aggregate":
        versions = [p["version"] for p in packages if p["name"] == "vibe-d"]
        if versions != ["0.10.7"]:
            raise ValueError(f"Unexpected vibe-d graph: {versions}")
    print(f"Verified {mode} UIM release graph")


if __name__ == "__main__":
    check_graph(json.loads(Path(sys.argv[2]).read_text()), sys.argv[1])
