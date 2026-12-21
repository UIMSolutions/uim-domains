# Review of the identity-domain split

Baseline: `d80b7cb2aebcfcdc1d057746627fd29dfaf3f817` (main). Root build succeeded; domain, common and identities workflows failed. The identity workflow still addressed the removed identities directory. The domain tests referred to commented-out legacy enum parsers. Common identifier tests used direct aggregate literals on an older Foundation TypedIdentifier without a constructor: this populated the backing value without setting assignment state. Entity defaults also used a nil UUID string, which is not an unassigned business text ID.

## Target architecture (proposed)

| Context | Owns | Must not own |
|---|---|---|
| Domain | Aggregate contracts, values, domain events | Account/provider-specific entities |
| Common | Account hierarchy, shared application references, global user references | Credential storage, policy evaluation |
| Authentication | Authentication lifecycle, credential references, sessions, risk | Directory provisioning, permission assignments |
| Authorization | Policies, subject/resource/action assignments, decisions | Login/identity provider protocol handling |
| Directory | Users, groups, schemas, provisioning | Token issuance, access enforcement |
| Trust | Federation relationships, role collections, identity-provider bindings | Protocol adapters and cryptographic secret storage |
| Neko Platform / Framework | Runtime adapters and enforcement, repositories, orchestration | Duplicated domain invariants |

The SAP-inspired split is useful as a capability map, not as a requirement to duplicate SAP APIs. Keep Foundation as the owner of generic typed identifiers, errors and validation. Preserve text keys including leading zeroes, and support numerical and UUID keys as distinct types when their respective business contexts require them.

## Follow-up gates

1. Stabilize all six subpackage builds and tests; verify DMD and LDC and exact dependency revisions. Moving main dependencies currently allow differing Foundation revisions across jobs.
2. Align source paths with declared module names (four identity packages currently use source/<context>/ rather than source/uim/domains/<context>/); test consumer imports independently of building the library itself.
3. Review nominal identity collisions: authentication and directory GroupId use the same Foundation tag; authentication and authorization PolicyId likewise. Decide shared identity versus distinct context keys before changing type identity. Common and authentication user status/lifecycle, directory user status and trust role assignment require explicit mapping. SubaccountId still uses the legacy IdMixin; migrate with compatibility tests.
4. Review account/subaccount/tenant relationships, tenant-aware unique keys and repository contracts. Keep policy evaluation explicitly tenant-scoped and deny by default on invalid or unassigned identifiers. Review absent input/attributes, expiration defaults, credential handling and stale grants before production use.
5. Separate pure domain models from vibe JSON and Framework dependencies through explicit adapters. Preserve existing wire contracts while introducing transport-neutral models; no reverse/cyclic dependency.
6. Review backlog ERP ownership with Neko ERP rather than register incomplete domains. Inventory legacy binaries and test artifacts before cleanup.

This batch does not certify security, rename public module namespaces, or change business identity tags. CI must pass before merge.
