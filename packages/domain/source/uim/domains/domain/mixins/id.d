module uim.domains.domain.mixins.id;

import uim.domains.domain;

mixin(ShowModule!());

@safe:

mixin template IdMixin(TId) {
    string value;

    this(string value) {
        this.value = value;
    }

    void opAssign(UUID newValue) {
        this.value = newValue.toString();
    }

    void opAssign(string newValue) {
        this.value = newValue;
    }

    bool isNull() const {
        return this.value.length == 0;
    }

    bool isEmpty() const {
        return this.value.length == 0;
    }

    string toString() const {
        return this.value;
    }

    Json toJson() const {
        return Json(this.value);
    }

//    static TId fromJson(Json json) {
//        return TId(json.get!string);
//    }
}

/// Exercise the mixin itself without relying on an unrelated identifier template.
unittest {
    struct TestId {
        mixin IdMixin!TestId;
    }
    auto id = TestId("test-id");
    assert(id.toString() == "test-id");
    assert(!id.isNull());
    assert(!id.isEmpty());
    assert(id.toJson() == Json("test-id"));
    id = "";
    assert(id.isNull());
    assert(id.isEmpty());
}

/// Keep the public conversion names and support legacy fromValue types.
string stringIdFunctions(string name) {
    return format(
    `Json toJson(%1$s id) => Json(id.value);
    Json toJson(%1$s[] ids) => Json(ids.map!toJson.array);
    %1$s to%1$s(string value) {
        import uim.foundation.core.datatypes.identifiers.typed : StringId, toStringId;
        static if (is(%1$s == StringId!(%1$s.tag)))
            return toStringId!(%1$s.tag)(value);
        else
            return %1$s.fromValue(value);
    }
    %1$s[] to%1$s(string[] values) {
        import uim.foundation.core.datatypes.identifiers.typed : StringId, toStringId;
        static if (is(%1$s == StringId!(%1$s.tag)))
            return toStringId!(%1$s.tag)(values);
        else
            return values.map!to%1$s.array;
    }
    string toString(%1$s id) => id.value;
    string[] toString(%1$s[] ids) => ids.map!toString.array;`,
    name);
}

string testStringId(string name) {
    return format(`
    %s id0;
    assert(!id0.isAssigned, "Error: New %s must not be aasigned");

    auto id1 = %s("abc");
    assert(id1.value == "abc", "Error: %s id1 should have 'abc'");
    assert(id1.isAssigned, "Error: %s id1 must be aasigned");

    auto id2 = %s("abc");
    assert(id2.value == "abc", "Error: %s id2 should have 'abc'");
    assert(id2.isAssigned, "Error: %s id2 must be aasigned");

    id2.value("xyz");
    assert(id2.value == "xyz", "Error: %s id2 should have 'xyz'");

    assert(to%s(["abc"])[0] == id1, "Error: %s id1 not equal");
    assert(toString([id1])[0] == "abc", "Error: %s id1 not coverted to 'abc'");

    assert(hasId([id1], id1), "Error: %s id1 not exists");
    assert(hasId(["abc"], id1), "Error: %s 'abc'' not exists");
    `, name, name, name, name, name, name, name, name, name, name, name, name, name, name);
}