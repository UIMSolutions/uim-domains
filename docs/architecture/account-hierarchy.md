# Account hierarchy and tenant boundary

Baseline: `649e86fd92be575a109552b8869109089e904d1d`.

The existing management entities form the account hierarchy:
- GlobalAccount: commercial and administrative root.
- AccountDirectory: optional nested organizational grouping within that root.
- Subaccount: deployment and service-consumption scope, directly below the
  global account or one directory.

TenantId remains an independent isolation boundary, not an alias of
GlobalAccountId or SubAccountId. For this first structural contract, all
records in one hierarchy snapshot must belong to one explicitly supplied
tenant and one global account. Cross-tenant administration would need a
separate, explicit access model and is not inferred from account membership.

`validateAccountHierarchy` accepts a complete snapshot and returns Foundation
ValidationResult with stable codes. It rejects missing IDs, duplicate IDs
within each entity kind, foreign account/tenant records, dangling parents
and directory cycles. It does not duplicate entities or identifier types,
change wire formats, enforce quota/lifecycle conditions, authorize access or
persist data. The legacy SubAccountId is intentionally preserved for this
batch. Directory traversal is iterative, with indexed parent lookups.

Before writing a move or creation, the application obtains an authorized
snapshot, applies the proposed change to its candidate state, validates it,
and persists atomically under a suitable concurrency constraint. A partial
or stale snapshot cannot establish repository-wide integrity; use transaction
or revision checks and database constraints. Existing moveTo remains a local
entity operation and is not proof of hierarchy validity.

The model is an independent Neko/UIM proposal inspired by enterprise cloud
account organization; it is not a claim of SAP API compatibility.
