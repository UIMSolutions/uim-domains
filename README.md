# UIM Domains

Domain-driven design libraries for D and the UIM ecosystem (Apache-2.0).

## Packages

| DUB package | Module |
| --- | --- |
| `uim-domains:assetmanagement` | `uim.domains.assetmanagement` |
| `uim-domains:auditlog` | `uim.domains.auditlog` |
| `uim-domains:authentication` | `uim.domains.authentication` |
| `uim-domains:authorization` | `uim.domains.authorization` |
| `uim-domains:bim` | `uim.domains.bim` |
| `uim-domains:businesspartner` | `uim.domains.businesspartner` |
| `uim-domains:common` | `uim.domains.common` |
| `uim-domains:connectivity` | `uim.domains.connectivity` |
| `uim-domains:database` | `uim.domains.database` |
| `uim-domains:directory` | `uim.domains.directory` |
| `uim-domains:documents` | `uim.domains.documents` |
| `uim-domains:domain` | `uim.domains.domain` |
| `uim-domains:events` | `uim.domains.events` |
| `uim-domains:finance` | `uim.domains.finance` |
| `uim-domains:inventory` | `uim.domains.inventory` |
| `uim-domains:logging` | `uim.domains.logging` |
| `uim-domains:logistics` | `uim.domains.logistics` |
| `uim-domains:management` | `uim.domains.management` |
| `uim-domains:measurement` | `uim.domains.measurement` |
| `uim-domains:monitoring` | `uim.domains.monitoring` |
| `uim-domains:organization` | `uim.domains.organization` |
| `uim-domains:portal` | `uim.domains.portal` |
| `uim-domains:procurement` | `uim.domains.procurement` |
| `uim-domains:product` | `uim.domains.product` |
| `uim-domains:sales` | `uim.domains.sales` |
| `uim-domains:trust` | `uim.domains.trust` |

The root module exports the aliases listed in [package.d](source/uim/domains/package.d). Import other modules directly and declare their subpackage dependencies explicitly. Direct imports remain supported. Qualified aliases avoid collisions between names in distinct bounded contexts:

```d
import uim.domains : authenticationDomain, authorizationDomain;
alias AuthPolicyId = authenticationDomain.PolicyId;
alias AccessPolicyId = authorizationDomain.PolicyId;
```

The domain infrastructure uses the alias `domainBase`; other aliases follow the pattern `<subpackage>Domain`. Backlog and mydomain are not registered root subpackages. Identity domain models are not production authentication or authorization implementations.

## Build and test

Install DUB and LDC or DMD. From the repository root:

```sh
set -e
dub build --compiler=ldc2
dub test --compiler=ldc2
for package in assetmanagement auditlog authentication authorization bim businesspartner common connectivity database directory documents domain events finance inventory logging logistics management measurement monitoring organization portal procurement product sales trust; do
  dub build ":$package" --compiler=ldc2
  dub test ":$package" --compiler=ldc2
done
```

The root manifest pins UIM Foundation 0.3.0 and UIM Framework 26.12.4 and uses vibe.d 0.10.7-compatible releases. A successful root build does not replace individual subpackage tests. CI must validate the baseline before release.

## Validating received events

Use `validatedEvent` from `uim.domains.domain` to check a received
`DomainEvent` before processing it. For example, inside a consumer:

```d
import uim.domains.domain : validatedEvent;
import uim.foundation.core.errors : ErrorContext;

auto outcome = validatedEvent(event, ErrorContext("receive", requestId));
if (outcome.isErr) {
    auto error = outcome.error();
    // Report error.issues and error.context.correlationId to the caller.
    return;
}
auto accepted = outcome.value();
```

The check covers envelope metadata only. Validate the payload and authorize
the tenant separately. The caller supplies the diagnostic correlation ID.
Use `validateEvent` from `uim.domains.domain.events` for a read-only
`ValidationResult` without copying the event. Local creation through
`createDomainEvent` still throws on invalid metadata.

## Validation outcomes

| Module | API | Success value |
| --- | --- | --- |
| `uim.domains.documents.services.validators` | `validatedDocumentValue` | Checked repository, folder, document, share, permission or user |
| `uim.domains.management.services.service_binding_validation` | `validatedServiceBindingCreation` | Proposed binding ID |
| Same management module | `validatedServiceInstanceDeletion` | Instance ID eligible for deletion |

Pass an optional Foundation `ErrorContext` as the last argument. On failure,
`outcome.error().issues` contains codes, fields and messages. For documents,
`validateDocumentValue` returns the diagnostics alone. The existing
`validationErrors` and `ensureValid` APIs retain their messages and order.
Successful values are domain objects and can include private fields. Map them
to explicit response types before serialization.

Management checks require a complete, authorized snapshot. They do not execute
operations or replace concurrency controls.

## Identity validation

| Package | Structured diagnostics | Successful outcome |
| --- | --- | --- |
| Authentication | `IdentityValidator.userValidation` checks user name and email | `IdentityValidator.validatedUserName` returns the user name only |
| Authentication | `IdentityValidator.passwordValidation` checks the existing password rules | Diagnostics only |
| Authorization | `validationResult()` on applications, APIs, policies and assignments | `validatedManagedApplication`, `validatedApplicationApi`, `validatedAuthorizationPolicy`, `validatedPolicyAssignment` return checked candidates |
| Directory | `displayNameValidation` checks the trimmed view | `validatedDisplayName` preserves the input string |

These checks cover input structure. Continue to authenticate the caller,
resolve the trusted tenant and evaluate access separately. The outcome helpers
accept an optional final `ErrorContext`. Supply only non-sensitive metadata.
Keep the legacy text and exception APIs internal because their messages can
include submitted values. Use the structured issues for field-level feedback.

## Architecture direction

See [modernization plan](docs/modernization.md).
