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

## ERP snapshots

Import the desired subpackage directly. Each exports `validateSnapshot`
(diagnostics), `validatedSnapshot` (checked value) and `createSnapshotEvent`
(schema 1 event outcome).

| Package | Model | Key within a tenant |
| --- | --- | --- |
| businesspartner | BusinessPartner | Text partner number |
| product | Product | Text product number |
| inventory | StockBalance | Warehouse and product number |
| procurement | PurchaseOrderLine | Numeric row ID unique across orders, including zero |

```d
import uim.domains.product;
import uim.domains.domain.types.ids.tenant : TenantId;

auto tenant = TenantId("t1");
auto item = Product(tenant, ProductId("00042"), "Bolt", "EA");
auto result = validatedSnapshot(tenant, item);
assert(result.isOk);
```

Supply the trusted tenant from the application and authorize separately.
Call `createSnapshotEvent(tenant, item, revision, clock, generator)` with a
positive stream revision. Invalid candidates consume no event ID. The caller
owns revision concurrency, persistence and publication. Recheck received
payloads and match their tenant and key against the envelope.

The original StockBalance and PurchaseOrderLine use whole quantities. Stock
reservations cannot exceed on-hand quantity. Procurement uses the partner
and product ID types directly. Resolve references, supplier eligibility and
unit consistency within the authorized tenant before committing changes.

## Measured stock and purchase orders

Use `uim-domains:measurement` for `Amount` (Foundation FixedDecimal with
six decimal places) and `MeasuredQuantity`. Supported units are pc, kg, g, m
and L. Pieces must be whole. Convert explicitly before posting.

```d
import uim.domains.measurement;
import uim.domains.inventory;

auto receipt = MeasuredQuantity.from!Kilogram(Quantity!Kilogram.parse("0.125"));
auto next = applyStockAction(tenant, stock, StockAction.receive, receipt);
```

Supply an authorized tenant and a MeasuredStock in the product base unit.
The operation returns a new balance or validation errors. Reserve and issue
use free stock. Release reduces the reservation total. A reserved issue
reduces both totals. These totals do not identify individual reservations.
The application must verify allocation ownership, prevent repeated postings
and persist the new balance and its snapshot event atomically.

### Order reservations and material documents

Use one `InventoryLedger` per trusted tenant, starting with empty stock.
Post receipts before issuing or reserving goods. A reservation document ID
identifies an allocation against an order reference.

```d
alias Doc = MaterialDocumentId;
auto ledger = new InventoryLedger(tenant);
auto order = OrderReference("PO-0001");
auto incoming = ledger.post(tenant, Doc("1"), Movement.receipt, stock.id, receipt);
if (incoming.isOk) {
    auto held = ledger.post(tenant, Doc("2"), Movement.reserve, stock.id,
        receipt, StockBalanceId.init, order);
    if (held.isOk) {
        auto consumed = ledger.settle(tenant, Doc("3"), Doc("2"), order, Movement.consume);
    }
}
```

Use `Movement.release` to free the remaining reservation instead. Transfers
require distinct stock addresses for the same product and unit. Both legs are
checked before changing balances. A reversal uses a fresh ID and the original
document ID, for example `ledger.reverse(tenant, Doc("4"), Doc("3"))`.
It rechecks current balances and restores the reservation for a reversed
consumption. Reverse a settlement before reversing its reservation.
The journal retains the original plus a compensating document.

The ledger is in memory and single-writer. The application must authorize
the caller and order reference, ensure the correct product unit at first
receipt, serialize operations and provide durable transactional storage.
Duplicate IDs are rejected within the ledger lifetime.

PurchaseOrder owns the tenant, supplier and text order number. Use
`order.items = rows.idup;` for an immutable copy of an OrderItem array.
Each item has a numeric line ID, product ID and measured quantity. Line IDs
must be unique within the order. The application resolves product units and
supplier references. Both models support the ERP snapshot functions above.

### Purchase requisitions (BANF)

1. Submit a `PurchaseRequisition` with tenant, requisition ID, requester
   and immutable order items via `ledger.submitRequisition(tenant, request, actor)`.
   The actor must be the requester.
2. Call `ledger.decideRequisition(tenant, id, reviewer, decision)` with
   `RequisitionDecision.approve` or `.reject` and a different user.
   Rejection is final. Submit revisions under a new ID.
3. Call `ledger.convertRequisition(tenant, id, orderId, supplier)` once
   approved. All lines become one managed draft. Invalid suppliers or
   order ID conflicts leave the approval available for retry. The draft
   still needs purchase approval and placement.
4. Read the reviewer, status and resulting order ID with
   `ledger.findRequisition(tenant, id, record)`.

The application must authenticate and authorize canonical user IDs,
serialize writes and persist both records atomically. Direct purchase
creation remains available. Enforce mandatory requisition policies in
the application. Splitting a request across orders is unsupported.

### Supplier quotations for approved requisitions

Before conversion, use `ledger.submitQuote(tenant, quote)` for a firm total
covering all requested lines in the same order. Each requisition accepts
one quote per supplier and unique local quote IDs. Use positive `QuoteTotal`
values (Money with six decimal places) in a single currency. The caller
must verify supplier eligibility, validity dates and comparable terms
including taxes and freight.

- `compareQuotes(tenant, id)` returns a copy sorted by increasing total.
  Equal totals retain submission order. There is no automatic award.
- `selectQuote(tenant, id, quoteId, buyer, reason)` records a final choice
  and freezes submission. A higher total requires a nonblank reason.
  Authenticate and authorize the buyer in the application.
- Once a quote exists, `convertRequisition` requires the selected supplier.
  Without quotes, direct conversion remains available. The draft keeps its
  existing schema. Read the selected total, buyer and reason through
  `findSelection(tenant, id, selection)` even after conversion.
  Persist offers and selections with the requisition and draft.

### Three-way matching for full supplier invoices

Use `ledger.matchInvoice(tenant, invoice)` to check a candidate without
recording it. Only a successful result with `paymentBlocked == false`
passes. Treat errors as blocked. The check requires all of the following.

- A managed order in the ordered or closed phase and the same supplier.
- Exactly the ordered products, units and quantities by line ID, in any
  sequence, with full net receipts after reversals.
- The exact currency and total from the selected quote at draft creation.
  Orders without an agreed total remain blocked.
- A fresh supplier invoice number and no prior invoice for this order.

`recordMatchedInvoice` repeats the check and stores only passing invoices.
A failed attempt leaves both keys free for correction. Immediately before
payment, call `reviewRecordedInvoice(tenant, orderId)` under the same
serialization boundary as receipts. A reversal can reinstate the block.
Persist the agreed total, invoice and uniqueness indexes with the ledger.
The application handles authorization, payment execution and payment
idempotency. This path supports one active full invoice per order.

### Planned partial invoices and credits

An authorized caller can instead register a fixed allocation with
`setBillingPlan(tenant, orderId, parts)` after placement and before billing.
Each BillingPart lists immutable BillingLine entries and a monetary total.
Across the plan, quantities must exactly cover every ordered line and
totals must equal the selected quote in its currency. Plan registration
disables the full invoice path for that order.

- Use `recordPartialInvoice(tenant, zeroBasedIndex, invoice)` once per
  active part. Absolute price tolerance per part and quantity tolerance
  per line default to zero in the quote currency and line unit respectively.
  Active quantities cannot exceed net receipts, even within tolerance.
- Use `creditInvoice(tenant, orderId, originalNumber, creditNumber)` for a
  full credit against one active partial or full invoice. Both numbers stay
  reserved. Only the credited slot reopens, requiring a new invoice number.
- Recheck `invoiceBalance(tenant, orderId)` before paying any active part.
  A receipt reversal can block the order again. Outstanding and excess
  compare the agreed amount to active invoices after credits. These are
  unbilled and overbilled amounts, not cash balances. A tolerated difference
  can remain after every slot is filled. A credit does not reverse stock.

Serialize and persist plans, documents, credits and number reservations
together. The application authorizes tolerances and handles payments.
Partial credits within a single invoice and tax calculation are unsupported.

### General ledger

Create one `GeneralLedger(tenant)` per book. Register accounts with
`addAccount` and open inclusive, nonoverlapping date ranges with `openPeriod`.
Use `closePeriod(tenant, firstDay)` for permanent closure. Manual postings
require a unique reference, at least two accounts, positive amounts, one
currency and equal debit and credit totals. Document numbers start at one.
`findDocument` returns a copy. `accountTotals` reports cumulative turnover
per currency in millionths with a positive net debit.

For automatic posting, pass the journal and a `PayableAccounts` mapping as
the third and fourth arguments of `PayablesLedger`. The two-argument
constructor keeps standalone operation. Configure the four accounts before
constructing the linked book.

| Operation | Posting date | Debit | Credit |
| --- | --- | --- | --- |
| Invoice | Terms baseline | Purchases or inventory | Trade creditors |
| Settlement | Settlement date | Trade creditors | Bank and any discount |
| Full credit before settlement | Explicit credit date | Trade creditors | Original purchases account |

Call `recognizeCredit(tenant, key, on)` when processing a confirmed credit.
Review is read-only. Rejected journal entries leave payable writes pending
for retry. Application code must authorize account mappings, serialize
writes and persist both books in one transaction. The mapping uses gross
amounts without tax splitting or currency conversion.

### Accounts payable

Create a tenant book with `new PayablesLedger(tenant, &ledger.invoiceStanding)`.
The lookup resolves a single recorded invoice by order and number, including
partial invoices and credits. Finance has no dependency on the inventory package.

- `post(tenant, order, key, baseline, terms)` reserves a supplier and invoice
  number pair. Blocked invoices remain open. Unknown or credited sources cannot
  be posted. Use the agreed baseline date, independent of wall-clock time.
- `PaymentTerms(30, 10, 200, 2)` means net 30 calendar days and 2% discount
  through day 10 inclusive. Day zero is the baseline. Overdue starts the day
  after maturity. Specify decimal places explicitly for currency rounding
  (default six). Gross amounts must fit that precision. Discounts round half up.
- `openItems(tenant, supplier, on)` and `review(tenant, key, on)` evaluate
  terms on the supplied date using current source status. A blocked item has
  zero payable cash and retains its gross amount. Settled history is preserved.
- `settle(tenant, key, on, reference, paid)` records one external settlement
  for the exact discounted or net amount. References must be unique per book.

Authorize inputs and serialize source changes with ledger writes. Persist the
book and references transactionally. No transfers, partial settlements, holiday
adjustments or automatic recovery of credits after settlement are performed.

### Purchase order lifecycle

Use `new InventoryLedger(tenant, PurchaseMode.managed)` to require registration
before any purchase receipt. The original constructor keeps external order
approval for unregistered orders. In both modes, registration binds the exact
snapshot including item order and is only possible before the first receipt.

Call `ledger.transitionPurchase(tenant, purchase, action)` with a
`PurchaseAction` and check its outcome. Read the current `PurchaseState`
with `ledger.purchaseState(tenant, purchase)`.

| Action or observation | Prior state | Result |
| --- | --- | --- |
| create | unused ID | draft |
| approve | draft | approved |
| place | approved | ordered |
| net receipts | ordered | partiallyDelivered or delivered |
| close | delivered | closed |
| cancel | draft, approved or ordered with zero net receipts | cancelled |

Use `receiveDelivery` for purchase receipts. Reversals before closure
recompute fulfillment down to ordered when all receipts are reversed.
Closed and cancelled orders are final. Generic stock movements do not count
as purchase receipts. The application must authorize actions, serialize
writes and persist the order phase together with the journal.

### Partial fulfillment and stock tracking

- `settlePartial(tenant, doc, reservation, order, movement, quantity)` consumes
  or releases a positive portion. `settle` processes the remainder.
  `findRemaining` reports the open amount, including zero for completed
  allocations. Undo each active settlement before cancelling a reservation.
- `ledger.deliveryProgress(tenant, purchase)` returns a detached report for
  a complete, authorized order snapshot. Each line retains its ID, ordered,
  received and outstanding quantities in its original unit. The order is
  `open` when nothing is received, `complete` when every line is fulfilled
  and `partial` otherwise. Reversals reduce received quantities.
  A supplier change or a missing or altered previously received line is
  rejected, even after reversal. The caller supplies all unposted lines.
- `receiveDelivery(tenant, doc, purchase, line, stock, quantity)` receives
  part of an authorized PurchaseOrder line. The first successful receipt fixes
  the supplier for the whole order. Each line's first receipt fixes its
  product, quantity and unit. Reversals reopen only the reversed quantity
  and preserve both the supplier and line terms. Use this API for purchase receipts. Generic
  receipts carry no order limit.
- `StockKey(warehouse, productNumber, batch, serial)` defaults the last two
  fields to empty for untracked goods. A transfer preserves both codes.
  Each nonempty serial represents one piece per product and tenant, across
  all warehouses and batches. Issuing it retains its registration. Only
  reversing the receipt frees it for a corrected receipt.

Rebuild dependent binaries after the StockKey and MaterialDocument layout
changes. Map legacy keys to empty tracking fields. The application enforces
the product's tracking policy and supplies canonical, case-sensitive codes.

### Storage addresses, stock limits and physical counts

StockKey accepts optional plant, storageLocation and bin codes after batch
and serial. A bin requires a location, and a location requires a plant.
The warehouse remains required. Codes are case-sensitive. For example,
`StockKey("W", "P", "", "", "01", "L1", "B4")` identifies bin B4.
Existing positional calls remain valid. Rebuild consumers and map missing
address fields to empty strings when reading old records. MaterialDocument
also gains a trailing countId.

Use `assessStock(tenant, stock, limits)` with StockLimits for the exact
address, product, batch, serial and unit. Available stock is on-hand minus
reserved. Reorder at or below the reorder point. Report a shortage strictly
below the minimum. The minimum cannot exceed the reorder point.

1. Call `ledger.beginCount(tenant, countId, stockId, unit)` to capture
   the current balance and its last document. Unknown stock starts at zero.
2. Use `recordCount` for the physical quantity or a recount.
3. Use `postCount` with a fresh material document ID for a difference.
   Omit that ID if the quantities agree. A shortage cannot consume reserved
   stock. A rejected adjustment leaves the observation available.
4. Cancel stale counts with `cancelCount` and start again with a fresh ID.
   Every successful movement on the key invalidates the baseline, including
   either leg of a transfer and any subsequent reversal.

A posted count remains a historical record. Reverse its correction through
the journal if necessary. The caller manages stock address master data,
posting authority, durable storage and concurrency.

## Architecture direction

See [modernization plan](docs/modernization.md).
