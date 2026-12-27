# Domain identifier namespaces

Baseline: `649e86fd92be575a109552b8869109089e904d1d`.

## Decision

Use Foundation's existing `StringId!Tag` rather than implementing new identifier
structures. A tag denotes a nominal business identity, not merely a display name.
An identical tag and representation create the same D type, even if the
aliases are declared in different modules. Qualified imports alone cannot
prevent accidental assignment across contexts.

The scan of 94 aliases in the active identifier modules found four repeated
StringId tags. Their current entities have separate lifecycles: authentication
and directory groups, portal-local groups, login and resource authorization
policies, service-specific refresh tokens, and events, portal and trust roles.
In the absence of an explicit shared model, they must not be implicitly
interchangeable.

| Context | Alias | Old tag | New tag |
|---|---|---|---|
| authentication | `GroupId` | `Group` | `uim.domains.authentication.Group` |
| directory | `GroupId` | `Group` | `uim.domains.directory.Group` |
| portal | `GroupId` | `Group` | `uim.domains.portal.Group` |
| authentication | `PolicyId` | `Policy` | `uim.domains.authentication.Policy` |
| authorization | `PolicyId` | `Policy` | `uim.domains.authorization.Policy` |
| documents | `RefreshTokenId` | `RefreshToken` | `uim.domains.documents.RefreshToken` |
| monitoring | `RefreshTokenId` | `RefreshToken` | `uim.domains.monitoring.RefreshToken` |
| events | `RoleId` | `Role` | `uim.domains.events.Role` |
| portal | `RoleId` | `Role` | `uim.domains.portal.Role` |
| trust | `RoleId` | `Role` | `uim.domains.trust.Role` |

Existing common references such as TenantId and UserId remain shared. Unambiguous
existing tags are intentionally not changed in this batch. New context-local
identifiers should use `uim.domains.<context>.<Entity>`. A shared identity must
be declared in a shared module and imported, not recreated with identical tags.

## Compatibility

Public alias and module names, constructors, helper functions and string
representations remain unchanged. Plain stored text (including leading zeros)
does not need rewriting. This is intentionally a D type-identity change:
consumers using the old explicit Foundation tag, mixing previously identical
types, or persisting type-qualified metadata must update or migrate. Any
conversion between contexts requires a deliberate business mapping; a matching
string is not evidence that two records have the same meaning. The qualified
Foundation compatibility adapter may also produce a different type parameter.

Root package tests verify nominal separation and reject implicit assignments
while preserving round-trip text and unassigned state. Existing subpackage
tests are retained. The candidate must pass all CI workflows.

Follow-up: review common account hierarchy and other duplicated domain models;
do not infer shared identity solely from similar field names.
