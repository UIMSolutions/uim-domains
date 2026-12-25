/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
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

    import uim.domains.domain.events : DomainEvent, DomainEventId, createDomainEvent;
