# UIM Domains BIM

Portable reusable BIM domain geometry and spatial hierarchy. This is the first
migration slice of the old `uim-base/bim` library, not a full BIM/IFC engine.
The package depends on the released Foundation 0.2.0 core and types, not on
vibe.d, Framework OOP, a database or the previous package.

```d
import uim.domains.bim;

auto project = new BimProject(BimProjectId.fromValue("0001"), "Office");
auto site = BimSpatialId.fromValue("site");
auto building = BimSpatialId.fromValue("building");
auto storey = BimSpatialId.fromValue("ground");
project.addSite(site, "Campus");
project.addBuilding(site, building, "Building");
project.addStorey(building, storey, "Ground floor");
project.addSpace(storey, BimSpatialId.fromValue("00101"), "Office");

auto geometry = BoxGeometry(MeterQuantity.parse("5"),
    MeterQuantity.parse("4"), MeterQuantity.parse("3"));
assert(geometry.volumeCubicMeters == 60);
assert(geometry.surfaceSquareMeters == 94);
assert(project.childrenOf(storey).length == 1);
```

DUB: `uim-domains:bim`, module `uim.domains.bim` (root alias `bimDomain`).
From the repository root, `dub build --root=bim --compiler=ldc2` and
`dub test --root=bim --compiler=ldc2`. CI builds and tests both the root façade
and the BIM standalone project.

See [source disposition and compatibility notes](../docs/architecture/uim-base-bim-migration.md).
