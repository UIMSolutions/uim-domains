# Platform service binding

PlatformServiceBinding represents the association of a ServiceInstance with a
consumer application. It is intentionally distinct from the database-specific
ServiceBinding and BindingCredentials models. It reuses existing ServiceBindingId,
ServiceInstanceId and ApplicationId and does not create another application entity.

BindingConsumerScope is an application-resolved reference, not an authorization
decision. The caller must establish the actual consumer and its membership in
the trusted tenant/account/subaccount using authoritative data. It must not
construct the reference from arbitrary client input.

## Lifecycle
creating -> bound / failed; bound or failed -> unbinding;
unbinding -> unbindFailed / unbound; unbindFailed -> unbinding.
The unbound state requires confirmed provider removal and credential-access
revocation, not merely an accepted request. Every nonterminal state blocks
instance deletion (including failed creation and uncertain cleanup).
A failed binding may still have an opaque provider reference and a credential
locator; both must be retained for cleanup and cleared on confirmation.

Internally persist credentialReference securely as an opaque non-secret store
locator; never accept raw passwords, tokens, signed URLs or credential payloads.
The public toJson projection intentionally omits the locator and is not a
complete persistence format. Do not expose internal provider identifiers to
unauthorized callers. Provider and secret adapters are responsible for
sanitization and credential revocation.

## Domain validation
validateServiceBindingSnapshot checks complete scoped instance bindings and
resolved consumers, duplicate identities, references and lifecycle consistency.
At most one nonterminal binding per instance and application is supported in
this first contract. Historical unbound records can remain after application
removal. Existing bindings remain structurally valid during instance updates or
failures, but validateServiceBindingCreation requires a ready instance and a
new creating candidate without provider/credential references.

Call validateServiceInstanceDeletion on the complete candidate state before
ServiceInstance.beginDeletion. This pure function checks for unresolved bindings
and allowable lifecycle state. The original entity transition stays compatible
and is not in itself proof of interlock validity. The application must enforce
this interlock and authorization, atomically reserve/persist new bindings and
coordinate idempotent provider callbacks, retries, concurrency and secret handling.
A stale or partial snapshot cannot establish safe deletion; use transaction/revision
checks and repository uniqueness constraints. Runtime quota integration remains
a separate next step. No SAP API compatibility or runtime calls are claimed.
