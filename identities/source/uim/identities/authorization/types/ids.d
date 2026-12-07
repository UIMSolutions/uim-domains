/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Typed identifiers (no accidental mix-up of policy and application ids).
module uim.identities.authorization.types.ids;

import uim.identities.authorization;

mixin(ShowModule!());

@safe:

struct ManagedApplicationId {
  mixin IdMixin!ManagedApplicationId;
}

struct ApplicationApiId {
  mixin IdMixin!ApplicationApiId;
}

struct PolicyId {
  mixin IdMixin!PolicyId;
}

struct PolicyAssignmentId {
  mixin IdMixin!PolicyAssignmentId;
}

struct DecisionRecordId {
  mixin IdMixin!DecisionRecordId;
}
