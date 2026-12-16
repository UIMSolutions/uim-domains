# Modernization plan

Status: proposed target architecture; not a completed migration.

## Boundaries

- Foundation owns general-purpose types, collections, errors and validation.
- Framework owns technical application infrastructure and adapters.
- Domains owns reusable domain semantics and invariants; new pure domain code should avoid HTTP, persistence and UI dependencies.
- Neko applications own application-specific aggregates, workflows and policies. Identity models are not a production authentication implementation.

## Ordered migration

1. Restore CI for the actual default branch (`master`); support `main` for a later coordinated rename. Establish root and subpackage build/test results.
2. Inventory imports and public APIs; map overlap with Foundation and Framework before moving types. Keep compatibility adapters for published module names.
3. Audit tracked binaries (including OpenSSL 1.1 DLLs and test executables) and references before removing them; use maintained runtime dependencies instead. Never execute tracked legacy binaries in CI.
4. Split pure domain semantics from technical adapters. Introduce strongly typed identifiers, value objects and explicit aggregate invariants with regression tests; prefer composition and value semantics where appropriate.
5. Validate downstream consumers on exact dependency revisions, then release with migration notes. Do not publish backlog placeholders as supported domains.

## Acceptance criteria

- Root and all three supported subpackages build and run tests on Linux with LDC; retain existing checks and add compiler coverage where useful.
- Negative tests cover invalid states and identity/tenant boundaries; no authentication or authorization security claims without dedicated review.
- No duplicated Foundation primitives or cyclic package dependencies.
- No breaking public API change without documented migration and versioning.
- No merge until CI outcomes are inspected. A default branch rename requires repository settings and downstream reference review.
