# Grundschutz ownership records

The [archived source](https://github.com/UIMSolutions/uim-grundschutz/tree/06d279bf06f29a23755a8ca559f46d7b57bd06fe)
has parallel entity and data trees. Use the [Neko mapping](https://github.com/UIMSolutions/neko-grundschutz/blob/main/docs/uim-grundschutz/pools.csv)
for classification. Neko Grundschutz owns target objects and protection assessments.
Keep the following records in the ownership review ledger.

| Legacy pool | Reconciliation |
| --- | --- |
| `bsi_organization` | Resolve within the authenticated tenant against an existing organization and retain its `OrganizationId`. Keep `OrgId` separate unless the provider supplies an explicit mapping. |
| `bsi_department` | Verify its parent organization and retain the department's own source identifier. A parent alone cannot identify a department. |
| `bsi_person` | Preserve a person reference. Attach an existing `UserId` only after a directory match has been reviewed. Account provisioning and role assignments require separate decisions. |
| `bsi_information_domain` | Review the scope against the selected Neko project. Keep the tenant and project IDs separate. |
| `bsi_information` | Preserve information owners and links to business processes in the ledger until a destination supports the associations. |

## Identity and replay

Use the [existing ID types](../../packages/domain/source/uim/domains/domain/types/ids/package.d)
backed by Foundation. Resolve the tenant from trusted context under the
[tenant authorization contract](tenant-scoped-authorization.md). Keep a mapping per
tenant, source installation, project, pool and exact source ID. Preserve leading zeros.
A repeated key with different destinations needs review. Identical names or IDs
across tenants provide no evidence for a merge.

For example, organization `007` and person `007` in the same project have
distinct ledger keys. A second representation of the same organization under
`data/` and `classes/entities/` can share a destination after its provenance is
confirmed. Retain the source paths as evidence and record the review decision.

[Identifier namespaces](domain-identifier-namespaces.md) describes the type boundaries.
The [Neko migration guide](https://github.com/UIMSolutions/neko-grundschutz/blob/main/docs/uim-grundschutz/README.md)
covers the project-specific transfer.
