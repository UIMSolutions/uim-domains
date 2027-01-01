# UIM Domains consolidation

Status: proposed; baseline 36ba6f330ecd5b912d6e92e181f39a65cc5ab900 (master).

## Ownership and migration matrix

| Existing component | Target owner | Migration |
|---|---|---|
| IdMixin, newResourceId | Foundation / Domains | Reuse technical identifiers; retain legacy string IDs until compatibility is proven |
| enumToString, parseEnum | Foundation | Verify semantics and retain compatibility wrappers |
| EntityMixin | Domains | Separate identity, tenant scope and audit metadata from JSON adapters |
| IEntityRepository | Domains | Define typed contract with explicit missing-value semantics |
| IRepository and persistence engines | Framework | Adapt to domain contracts without breaking existing clients |
| Common users, tenant and account models | Domains | Preserve bounded contexts and public APIs |
| Authentication, authorization, directory, trust | Domains / Neko Platform | Keep pure rules in Domains; runtime enforcement in Platform; security review required |
| mydomain template | Developer | Evaluate generator reuse |
| [Grundschutz ownership records](grundschutz-migration.md) | Domains identity types and Neko Grundschutz | Reconcile tenant, organization and person references separately from target objects. |
| ERP backlog | Neko ERP | Evaluate ownership before moving anything |

## Proposed dependency direction

Foundation <- Domains <- Framework <- Neko applications. Platform may consume Foundation, Domains and Framework directly. No reverse dependency from Domains to Framework in the target core. Existing legacy modules may retain dependencies temporarily; no cyclic dependencies.

## Findings

- Duplicate enumToString declaration and domain tests referencing downstream identity types.
- Public import uim.oop couples the domain facade to Framework.
- EntityMixin combines identity, audit, tenant and JSON concerns.
- IdMixin assertions are commented out; arbitrary legacy strings must not silently become UUIDs.
- Tracked binaries, OpenSSL 1.1 DLLs and generated test data require inventory before removal.
- Workflows target main, but baseline branch is master. Correct CI triggers before relying on checks.

## Gates

1. Establish LDC build/test baseline for root and all three active subpackages; repair CI triggers.
2. Fix enum duplication and isolate tests; preserve external string representations.
3. Pin a verified Foundation revision; test identifier conversion, invalid values and default states.
4. Add transport-neutral contracts without deleting legacy APIs. Test struct and class consumers and missing values.
5. Migrate adapters and verify Framework and Neko consumers before removing dependencies.
6. Review identity security separately; no production readiness claim without verification.
7. Clean generated artifacts only after fixture and consumer checks. Preserve history.

No runtime code changes in this documentation phase.
