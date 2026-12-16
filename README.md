# UIM Domains

Domain-driven design libraries for D and the UIM ecosystem (Apache-2.0).

## Packages

| DUB package | Module | Responsibility |
| --- | --- | --- |
| `uim-domains:domain` | `uim.domain` | Existing entity and domain infrastructure |
| `uim-domains:common` | `uim.domains.common` | Shared application, account, tenant and user models |
| `uim-domains:identities` | `uim.identities` | Authentication, authorization, directory and trust models |

The root package aggregates these dependencies. `backlog/` and `mydomain/` are not registered root subpackages and are not supported public APIs.

## Build and test

Install DUB and a D compiler (LDC or DMD). From the repository root:

```sh
dub build
dub test
for package in domain common identities; do
  dub build --root="$package"
  dub test --root="$package"
done
```

The existing manifests depend on UIM Framework 26.12.1 and the root selects vibe.d 0.10.7-compatible releases. These are legacy dependencies, not a claim that the current Foundation integration is complete. CI must validate the baseline before release.

## Architecture direction

See [modernization plan](docs/modernization.md). Existing module names and public APIs remain unchanged during baseline recovery.
