![Pipeline Status](https://gitlab.example.com/UIMSolutions/uim-domains/-/badges/release.svg])
# UIM Domains

Domain-driven design libraries for D and the UIM ecosystem (Apache-2.0).

## Packages

| DUB package | Module |
| --- | --- |
| `uim-domains:auditlog` | `uim.domains.auditlog` |
| `uim-domains:authentication` | `uim.domains.authentication` |
| `uim-domains:authorization` | `uim.domains.authorization` |
| `uim-domains:common` | `uim.domains.common` |
| `uim-domains:connectivity` | `uim.domains.connectivity` |
| `uim-domains:database` | `uim.domains.database` |
| `uim-domains:directory` | `uim.domains.directory` |
| `uim-domains:documents` | `uim.domains.documents` |
| `uim-domains:domain` | `uim.domain` |
| `uim-domains:events` | `uim.domains.events` |
| `uim-domains:logging` | `uim.domains.logging` |
| `uim-domains:management` | `uim.domains.management` |
| `uim-domains:monitoring` | `uim.domains.monitoring` |
| `uim-domains:portal` | `uim.domains.portal` |
| `uim-domains:trust` | `uim.domains.trust` |

The root package is a façade over the registered subpackages. Direct imports remain supported. Qualified aliases avoid collisions between names in distinct bounded contexts:

```d
import uim.domains : authenticationDomain, authorizationDomain;
alias AuthPolicyId = authenticationDomain.PolicyId;
alias AccessPolicyId = authorizationDomain.PolicyId;
```

The domain infrastructure uses the alias `domainBase`; other aliases follow the pattern `<subpackage>Domain`. Backlog and mydomain are not registered root subpackages. Identity domain models are not production authentication or authorization implementations.

## Build and test

Install DUB and LDC or DMD. From the repository root:

```sh
dub build --compiler=ldc2
dub test --compiler=ldc2
for package in auditlog authentication authorization common connectivity database directory documents domain events logging management monitoring portal trust; do
  dub build --root="$package" --compiler=ldc2
  dub test --root="$package" --compiler=ldc2
done
```

The root manifest currently uses the Foundation and Framework main branches and vibe.d 0.10.7-compatible releases. A successful root build does not replace individual subpackage tests. CI must validate the baseline before release.

## Architecture direction

See [modernization plan](docs/modernization.md).
