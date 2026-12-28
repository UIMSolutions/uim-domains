// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.domain;

public:
    import uim.oop;

    import uim.domains.domain.enumerations;
    import uim.domains.domain.exceptions;
    import uim.domains.domain.entities;
    import uim.domains.domain.mixins;
    import uim.domains.domain.types;
    import uim.domains.domain.uda;
    import uim.domains.domain.helpers;
    import uim.domains.domain.validation;

    import uim.domains.domain.events : DomainEvent, DomainEventId, createDomainEvent,
        validatedEvent;
