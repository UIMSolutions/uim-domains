/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domain.types.ids.helper;

import uim.domain;

mixin(ShowModule!());

@safe:

bool hasId(T)(T[] ids, T id)
    => ids.canFind(id);

bool hasId(T)(string[] ids, T id)
    => ids.canFind(id.value);


/// Explicit conversion for legacy IDs; preserve nominal type through the kind.
/// No UUID validation or normalization is performed.
import uim.foundation.core.identifiers : FoundationId = Id;
import std.traits : fullyQualifiedName;

FoundationId!(fullyQualifiedName!T) toFoundationId(T)(T id)
if (is(T == struct) && is(typeof(id.value) == string)) {
    return FoundationId!(fullyQualifiedName!T)(id.value);
}

T fromFoundationId(T)(FoundationId!(fullyQualifiedName!T) id)
if (is(T == struct) && is(typeof(T.init.value) == string)) {
    return T(id.value);
}

unittest {
    auto tenant = TenantId("legacy-tenant");
    auto user = UserId("legacy-tenant");
    auto foundationTenant = toFoundationId(tenant);
    auto foundationUser = toFoundationId(user);
    static assert(!is(typeof(foundationTenant) == typeof(foundationUser)));
    static assert(!__traits(compiles, fromFoundationId!TenantId(foundationUser)));
    assert(fromFoundationId!TenantId(foundationTenant) == tenant);
    assert(fromFoundationId!UserId(foundationUser) == user);
    assert(toFoundationId(TenantId.init).isEmpty);
    assert(fromFoundationId!TenantId(typeof(foundationTenant).init).isEmpty);
}
