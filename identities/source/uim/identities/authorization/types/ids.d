/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Typed identifiers (no accidental mix-up of policy and application ids).
module uim.identities.authorization.types.ids;

import uim.identities.authorization;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

alias ManagedApplicationId = StringId!"ManagedApplication";
Json toJson(ManagedApplicationId id)  => Json(id.value);

alias ApplicationApiId = StringId!"ApplicationApi";
Json toJson(ApplicationApiId id)  => Json(id.value);

alias PolicyId = StringId!"Policy";
Json toJson(PolicyId id)  => Json(id.value);