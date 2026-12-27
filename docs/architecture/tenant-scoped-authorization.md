# Tenant-scoped authorization evaluation

Baseline: `95355b8aafbbce35fbc538150d44adb6f91dc1bd`.

## Decision

Authorization is an independent bounded context. A request requires the
authenticated tenant, principal, application, resource and action. The existing
Foundation-backed `TenantId` is reused; no new technical identifier is introduced.

The evaluator accepts only policies and assignments belonging to the request's
tenant. An unassigned tenant is not a wildcard. Unassigned application and
policy identifiers cannot grant access. A policy ID may be identical in different
tenants without transferring a grant between them.

## Migration

Set `AccessRequest.tenantId` from trusted runtime context, not a user-provided
tenant parameter. Ensure persisted policies and assignments have an explicit
tenant before evaluation. Calls without this new field now deny access rather
than implicitly relying on the caller's filtering. The field is appended to the
request structure to preserve the ordering of existing fields.

Keep repository-level tenant isolation and authenticated group resolution in
Neko Platform; the domain evaluator is defense in depth, not a substitute.
The existing resource, action, attribute comparison and validity semantics
remain unchanged. Cross-tenant shared policies would need an explicit scope
model, not an implicit unassigned tenant.

## Regression tests

Positive same-tenant grant; cross-tenant policy and assignment (including
identical IDs); mixed-tenant input; unassigned request or stored tenant;
unassigned application or policy identifiers; blank request attributes;
expired assignment; disabled policy. CI must validate the exact candidate.

Further work: tenant-scoped unique keys and repository contracts, audit record
correlation, condition validation and negative-operator semantics, authentication
policy separation, and downstream Neko authorization adapter validation.
This change does not constitute a complete security review.
