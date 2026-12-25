/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Domain layer: entities, value types, enumerations, business exceptions and
/// pure domain services. Depends on nothing but neko-services-platform:service basics.
module uim.domains.authorization;

public:
  import uim.domains.domain;
  
  import uim.domains.authorization.types;
  import uim.domains.authorization.enumerations;
  import uim.domains.authorization.exceptions;
  import uim.domains.authorization.entities;
  import uim.domains.authorization.services;
