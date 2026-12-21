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
{
    static if (is(typeof(id.isAssigned()) == bool)) {
        if (!id.isAssigned()) return false;
    }
    return ids.canFind(id.value);
}


/// Explicit conversion for legacy IDs; preserve nominal type through the kind.
/// No UUID validation or normalization is performed.
import uim.foundation.core.identifiers : FoundationId = Id;
import std.traits : fullyQualifiedName;

/// An unassigned typed identifier maps to an empty Foundation ID and back.
FoundationId!(fullyQualifiedName!T) toFoundationId(T)(T id)
if (isStringIdentifier!T) {
    static if (is(typeof(id.isAssigned()) == bool)) {
        if (!id.isAssigned())
            return typeof(return).init;
    }
    return FoundationId!(fullyQualifiedName!T)(id.value);
}

T fromFoundationId(T)(FoundationId!(fullyQualifiedName!T) id)
if (isStringIdentifier!T) {
    static if (is(typeof(T.fromValue(id.value)) == T))
        return id.isEmpty ? T.init : T.fromValue(id.value);
    else
        return T(id.value);
}

/// True for structs whose `value` reads as a string, be it a field or a method.
private enum isStringIdentifier(T) = is(T == struct)
    && is(typeof((T id) { string text = id.value; }));

/// Text of an identifier; empty when it is unassigned.
string idToText(T)(const T id)
if (isStringIdentifier!T)
{
    static if (is(typeof(id.isAssigned()) == bool))
        return id.isAssigned() ? id.value : "";
    else
        return id.isNull ? "" : id.value;
}

/// Identifier from text; empty text yields the unassigned identifier.
T idFromText(T)(string text)
if (isStringIdentifier!T) {
    T id;
    if (text.length > 0)
        id = text;
    return id;
}

unittest {
    assert(idToText(TenantId.init) == "");
    assert(idToText(toTenantId("t1")) == "t1");
    assert(idToText(toTenantId("000123")) == "000123");
    assert(!hasId([""], TenantId.init));
    assert(idFromText!TenantId.fromValue("") == TenantId.init);
    assert(idFromText!TenantId.fromValue("t1") == toTenantId("t1"));
}

unittest {
    auto tenant = toTenantId("legacy-tenant");
    auto user = toUserId("legacy-tenant");
    auto foundationTenant = toFoundationId(tenant);
    auto foundationUser = toFoundationId(user);
    static assert(!is(typeof(foundationTenant) == typeof(foundationUser)));
    static assert(!__traits(compiles, fromFoundationId!TenantId(foundationUser)));
    assert(fromFoundationId!TenantId(foundationTenant) == tenant);
    assert(fromFoundationId!UserId(foundationUser) == user);
    assert(toFoundationId(TenantId.init).isEmpty);
    assert(!fromFoundationId!TenantId(typeof(foundationTenant).init).isAssigned);
}
