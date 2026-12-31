# Infrastructure consolidation

Apache-2.0 baselines by Ozan Nurettin Süel, [uim-iaas](https://github.com/UIMSolutions/uim-iaas/tree/581af90ea14e7d7fde5aa0edbc2f580086b6b779) and [uim-infrastructure](https://github.com/UIMSolutions/uim-infrastructure/tree/559581a8478a9d75052933589238490d9789b9ba).
This inventory records ownership and remaining work. Only the extractions explicitly identified below have code in this change set. A matching context does not imply API or data compatibility.

## Extracted rules

| Source | Destination | Compatibility boundary |
| --- | --- | --- |
| iaas/objectstore storage manager | [Foundation strings](https://github.com/UIMSolutions/uim-foundation/pull/97) | isRelativeAsciiKey(key, 255) rejects empty and traversal segments. Decode once before validation. Adapters own reserved names, filesystem containment and access checks. |
| infrastructure/load-balancing | [Framework service](https://github.com/UIMSolutions/uim-framework/pull/55) | HealthyRoundRobin selects a snapshot index. Treat length as unavailable. Discovery, probes, HTTP forwarding and retries remain external. |
| iaas/compute, iaas/storage, infrastructure/block-storage, infrastructure/cinder | uim.domains.management.services.compute | Scoped compute transitions and exclusive block attachment. Resolve tenant, global account and subaccount from trusted records before use. Reject missing mappings and quarantine multi-attachment data. Snapshots, flavors, sizes, images and provider jobs remain open. |
| iaas/network, infrastructure/dns | Domains connectivity cloud_network | IPv4 and IPv6 subnet and gateway checks, restricted A, AAAA, TXT and CNAME records. The database module re-exports the shared common.ip types. Rebuild consumers because the declaring module changed. Database allow lists stay local. |

Use an authorized, versioned snapshot and compare-and-swap when persisting transitions. Require the exact instance on detach. Check canDelete before deletion. Correlate callbacks with a pending operation. Never infer ownership from request headers. No provider calls, implicit provisioning or migration of stored data occur here.

## Remaining ownership and gaps

| Source contexts | Candidate owner and action |
| --- | --- |
| iaas/core, infrastructure/service, root launchers | Reuse Foundation typed identifiers and Framework service contracts. Retain deployment-specific bootstrapping outside both libraries. |
| iaas/auth, scim, unix-auth | Domains authentication, authorization and directory plus Neko Services. Map identities and test tenant isolation before adding protocol adapters. Exclude demo authentication. |
| iaas/network, dns, infobox, archer | Domains connectivity and management. Map allocations, DHCP, DNS persistence, security groups and endpoint quotas. Preserve authentication policy semantics. |
| iaas/storage buckets, iaas/objectstore, file-storage, manila | Neko Services objects for bucket operations. File shares require separate access, mount and retention contracts. |
| iaas/monitoring, monitoring, metrics, logging, maia | Domains monitoring and logging plus Neko Services. Verify alert semantics, time series and retention. |
| iaas/gateway, iaas/webclient-d, ui5-server | Neko Platform approuter and UI. Inventory routes and session boundaries before replacing clients. |
| ca, barbican, vault, waf | Neko Security Foundation for policy boundaries. Keep key custody, certificate issuance and enforcement in reviewed adapters. |
| ansible, crossplane, gardener, jenkins, openstack, terraform, keppel, mistral | Neko Platform provider adapters. Require explicit execution permissions, idempotency, job reconciliation and artifact provenance. |
| kafka, smtp-relay, odata, cds | Neko Integration Foundation, Domains events and vibe-odata. Verify delivery semantics, schemas and protocol compatibility. |
| mongo, redis | Framework persistence adapters. Verify store contracts, expiry and isolation before adoption. |
| dlang-compiler, dlang-formatter | UIM Developer tooling. Keep execution isolated from service processes. |
| mcp, sdk-ai | Neko AI Foundation. Review tool grants and model access independently. |
| acdoca, ros, hts | Retain specialist models in source pending finance, robotics and sequencing domain review. |
| database, vpc | Only test.md in each baseline directory. No D implementation to port. |

Keep both source repositories available until consumer searches, adapter parity tests and recovery checks are complete. Exclude generated binaries, credentials, deployment manifests and local state from shared packages.
