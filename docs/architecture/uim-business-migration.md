# Migration from uim-business: reusable domain concepts

Source baseline: [uim-business master 2d761bfc](https://github.com/UIMSolutions/uim-business/tree/2d761bfc21caedabecf93066f8633f996f63887b).

| Legacy module(s) | Target / decision |
| --- | --- |
| common/country.d | CountryCode in domain/valueobjects: a two-letter uppercase lexical value, not a country master or authority. The legacy class had no country-specific active fields. |
| common/currency.d | Existing CurrencyCode and Money (domain/valueobjects); do not duplicate or assume exchange-rate or decimal metadata from comments. |
| common/email.d | Existing EmailAddress (domain/valueobjects); not an email-delivery or ownership check. |
| common/address.d, common/contact.d | No generic legacy implementation to move; ERP owns partner addresses/contacts. Extract a reusable value object only after a second concrete consumer appears. |
| base/entity.d, base/entities.d, object_.d, mixins.d, store.d | Do not transplant legacy DBUSObject or REST/string mixins. Foundation typed identifiers, domain entity/tenant semantics and Framework service/repository contracts replace their roles. |
| documents/category.d, documents/document.d, folders/folder.d, ecm/package.d | Existing Documents bounded context (Document, Folder, ContentCategory, immutable versions and access policies); preserve security and document version semantics. The legacy category fields are reference-only. |
| security/group.d, security/right.d, security/user.d | Existing authentication, authorization, directory and trust models. No migration of legacy user data, credentials, permission defaults or unscoped CRUD. |
| models/attclass.d, models/attribute.d, models/objclass.d | Empty entity skeletons; Foundation/Framework EMF and typed domain models already own modelling infrastructure. |
| companies, organization, competitors, customers, invoices, leads, opportunities, orders, products, projects, quotes, sales, services, tasks | ERP/business bounded contexts, not Foundation or generic Domains. |
| grundschutz/*, support/package.d, crm/package.d | Empty shells or commented draft material; no runtime behaviour to transplant. |

Existing APIs and dependency pins are preserved. CountryCode validates syntax only; a trusted registry and versioned master data are separate requirements. Existing ERP address validation is deliberately unchanged until a released Domains dependency is explicitly adopted and verified.

Retire the source only after destination PRs have passed CI and consumers have been audited. Source history remains the reference for unimplemented vendor-specific fields.
