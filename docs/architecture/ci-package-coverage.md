# CI package coverage

Nine packages were tested twice with the same LDC configuration: the operations,
data and platform matrices already cover exactly the packages repeated by
domain-packages. Preserve the dedicated standalone tests and the root DUB build
and test. The domain-packages workflow becomes a lightweight coverage guard
instead of another compiler matrix.

Before: 25 compiler jobs per full event (15 standalone packages + root + 9
duplicates). After: 16 compiler jobs plus one coverage-check job. This is a
36% reduction in compiler job count, not a measured runtime or cost saving.

The guard reconciles root subpackages, path dependencies, individual manifests
and dedicated workflow package lists. It rejects missing and duplicate
coverage, missing test commands and unexpected working directories. It is
intentionally limited to the repository's current workflow formatting; update
the checker and its tests when changing matrix syntax. It does not execute
DUB or prove the behavior of arbitrary workflow scripts. The dedicated
workflows continue to execute the real builds and tests. Preserve verification
of all eight workflows. Check branch protection requirements for removed
duplicate matrix job names before merging.
