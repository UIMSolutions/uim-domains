# Dependency and artifact audit

Status: review findings; no migration or binary deletion yet.

Domain baseline: `8e06e96ddba6696567a6b5c83ec4ccb74dfe07c1`.
Foundation inspected tree: `a5f978122f29518df7dbf27c1f766ac04b76a667`.
Framework inspected tree: `2d7a0506d2312e4a3be303d58b3b117f4f1a4b23`.

## Enumeration compatibility

| Contract | Domains | Foundation conversion | Migration gate |
|---|---|---|---|
| String enum formatting | Underlying string value | Underlying string value | Verify const values |
| Numeric enum formatting | std.conv.to!string | First declared alias; strips trailing underscore | Preserve existing wire output |
| Parsing | External values only; std.uni.sicmp | Names or external values; std.string.icmp | Do not widen accepted values silently |
| Failed parse | out parameter reset on entry | ref parameter retained | Preserve legacy failure behavior |
| Enumeration listing | EnumMembers order | Separate metadata API | Test aliases and order |

Use explicit compatibility wrappers, not blanket public imports. Foundation's metadata API and Framework's foundationcompat module are additional candidates. Test Unicode, aliases, string member names distinct from wire values, trailing underscores, unknown values and qualified inputs before switching. Pin an actual released or verified revision before changing manifests.

## Additional overlap to investigate

Framework service contains tenant/user entities, ID types, entity mixins and repository ports. Domains already contains common tenant/user models and generic domain helpers. Compare their identity and tenancy semantics before moving ownership; do not introduce a Domains–Framework dependency cycle. Preserve current public module names during transition.

## Tracked artifact inventory

| Path | Bytes |
|---|---:|
| common/build/common-test-default | 57763008 |
| identities/build/libuim-domains.a | 23213490 |
| libcrypto-1_1-x64.dll | 3386880 |
| libssl-1_1-x64.dll | 679424 |
| uim-domains-test-library | 1044384 |
| Total | 86086066 |

Review scripts, fixture use and downstream Windows runtime dependencies before deletion. Replace any needed runtime library with a maintained dependency, never execute tracked legacy binaries to test them. Update ignore rules for generated build directories; retain the tracked DUB selection file pending an explicit lockfile policy. Removing files from the current tree does not shrink existing history.

## Sequence

PR #3 passed all four candidate workflows and merged at `271792447fbe589f6570f98f8fd032577a096511`; verify the resulting master CI before merging subsequent changes. Next: verify artifact references, remove only confirmed generated/unneeded artifacts, run all four workflows, then implement a tested enum compatibility adapter. No dependency pins or public API changes in this audit.
