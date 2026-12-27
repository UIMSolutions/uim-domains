"""Verify resolved release versions and the technology-neutral BIM boundary."""
import json
import sys
from pathlib import Path

FOUNDATION = "0.3.0"
FRAMEWORK = "26.12.4"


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
