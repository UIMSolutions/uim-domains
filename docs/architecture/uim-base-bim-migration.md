# UIM Base BIM migration — phase 1

Source: [uim-base BIM tree at 8ac97beb](https://github.com/UIMSolutions/uim-base/tree/8ac97beb1ffd88886f2afb9b337d7cfd2685ac96/bim).
The existing copyright and Apache-2.0 attribution are retained. The BIM source
was a standalone unregistered package, not part of the Base root build.
This is a new bounded context inside the current Domains repository rather
than a new umbrella or a Foundation dependency on domain concepts.

| Legacy files / responsibility | Current disposition |
| --- | --- |
| geometry/basic.d: box/cylinder, volume, surface, bounds; interfaces.d BoundingBox | Migrated to checked value types `BoxGeometry`, `CylinderGeometry`, `Bounds3`. |
| core/project.d, elements/spatial.d: project/site/building/storey/space relations | Migrated hierarchy to `BimProject` and `SpatialNode` snapshots; spatial data attributes (elevation, floor level, area, occupancy, coordinates) pending. |
| core/element.d: generated GUID, base class, properties, geometry | Identity aliases reuse Foundation StringId. Element records, geometry association and other attributes pending. No automatic UUID generation or UIMObject inheritance. |
| core/property.d and properties/set.d | Pending typed property values, explicit units and property-set semantics. |
| materials/material.d | Pending explicit material/value/unit contracts. Do not copy unverified cost/physical-property presets as authoritative data. |
| elements/beam.d, column.d, door.d, slab.d, wall.d, window.d | Pending domain element models, material-layer invariants and geometry associations. |
| interfaces.d and package declarations | Geometry + hierarchy contracts represented by types and the new package facade, other interfaces pending semantic replacement; no obsolete import facade. |

## Contracts

- Foundation 0.2.0 provides `StringId` and `Quantity!Meter`; no local ID
  generator, unit system or decimal implementation. Project IDs and spatial
  IDs are distinct types. Leading zeros, case and legacy UUID text are
  preserved exactly; unassigned IDs and duplicates within a project are
  rejected where an actual ID is required. IDs are not globally unique.
- Geometry API names explicitly designate meter, square-meter and cubic-meter
  units. Box and cylinder dimensions accept positive finite doubles or the
  released Foundation meter quantity (converted to approximate doubles).
  A newly initialized solid must have positive representable finite volume
  and surface. Default structs are invalid, not silently useful solids;
  degenerate ordered bounds may describe a point or plane. Reject NaN,
  infinity, zero/negative lengths, reversed bounds, unrepresentable
  extents/measure overflow and results rounded to zero. Geometry is
  axis-aligned in local coordinates; no spatial placement, rotation, mesh,
  georeferencing, exact arithmetic or engineering validation is claimed.
- The project aggregate owns one site and a fixed site/building/storey/space
  containment hierarchy. Each new non-root node must reference an existing
  parent of the correct kind. No repeated ID or mutable parent setter:
  cycles, orphan creation and divergent parallel child collections cannot
  be constructed through these APIs. Children are derived in insertion
  order; lookup returns an explicit presence boolean and snapshots by value.
  There is no automatic parent reassignment, deletion, persistence,
  transaction, authorization, tenant scope or cross-project validation.
  Each aggregate instance is caller-owned; the collection is not concurrent.
- No raw JSON, framework objects, hidden imports of Base, HTTP or
  persistence. Keep transport and IFC adapters outside the domain package.

## Tests and remaining retirement gates

Standalone CI and root CI compile the registered package and run its tests.
Coverage includes known box/cylinder geometry, typed lengths, invalid
dimensions and coordinates, representational failures, uninitialized values,
assigned IDs, duplicates, hierarchy type/parent validation, failed mutation,
snapshot isolation and leading-zero keys. The existing CI coverage guard is
extended to require one BIM workflow, preserving the old package checks.

This phase is deliberately not a source-compatible reimplementation of the
legacy class hierarchy. The old project allowed a separate building list
without a consistent site/parent relation; imported data must be reconciled
explicitly. Preserve the remaining legacy code and sources until later BIM
slices, verified DUB releases and consumer checks are complete; do not archive
Base merely because phase 1 is merged.
