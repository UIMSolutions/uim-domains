# UIM Domains

Domain-driven design libraries for D and the UIM ecosystem (Apache-2.0).

## Packages

| DUB package | Module | Responsibility |
| --- | --- | --- |
| `uim-domains:domain` | `uim.domain` | Shared domain infrastructure and value objects |
| `uim-domains:common` | `uim.domains.common` | Common application, account, connection and user models |
| `uim-domains:authentication` | `uim.domains.authentication` | Authentication, sessions, tokens and risk models |
| `uim-domains:authorization` | `uim.domains.authorization` | Authorization policies, assignments and access decisions |
| `uim-domains:directory` | `uim.domains.directory` | User/group directory, schemas and provisioning models |
| `uim-domains:trust` | `uim.domains.trust` | Trust relationships, identity providers, roles and role collections |

The root aggregates these dependencies. `backlog/` and `mydomain/` are not registered root subpackages. The identity models are not a production authentication or authorization implementation.

## Build and test

Install DUB and LDC or DMD. From the repository root:

```sh
dub build
dub test
for package in domain common authentication authorization directory trust; do
  dub build --root="$package"
  dub test --root="$package"
done
```

Root builds alone do not execute all subpackage unit tests. The identity CI workflow tests each of the four identity packages independently with LDC. Current manifests pull Foundation and Framework from their moving main branches; reproducible release pins remain a migration task.

## Architecture direction

See [modernization plan](docs/modernization.md) and [review of the identity-domain split](docs/architecture/identity-domain-review.md). The separation is inspired by enterprise cloud identity services, with independent UIM domain boundaries and contracts rather than an implementation of SAP interfaces.
