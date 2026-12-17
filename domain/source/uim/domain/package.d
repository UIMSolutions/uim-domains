/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domain;

public:
    import uim.oop;

    import uim.domain.enumerations;
    import uim.domain.exceptions;
    import uim.domain.entities;
    import uim.domain.mixins;
    import uim.domain.types;
    import uim.domain.uda;
    import uim.domain.helpers;
<<<<<<< HEAD
    import uim.domain.validation;

    import uim.domain.events : DomainEvent, DomainEventId, createDomainEvent;
=======
    import uim.domain.validation : DomainRule, validateDomain, validateCandidate;
>>>>>>> b4067ff (Add reusable domain validation rules and Foundation outcomes)
