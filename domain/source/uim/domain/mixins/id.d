module uim.domain.mixins.id;

import uim.domain;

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

///
unittest {
    mixin(ShowTest!"Testing IdDefinition mixin...");
    // // writeln("IdDefinition for 'Test':");
    struct TestId {
        mixin IdMixin!TestId;
    }

    // auto id = TestId("test-id");
    // assert(id.toString() == "test-id");
    // assert(!id.isNull());
    // assert(!id.isEmpty());
    // assert(id.toJson().getString() == "test-id");

    // TestId id2 = "test-id";
    // assert(id2.toString() == "test-id");
    // assert(!id2.isNull());
    // assert(!id2.isEmpty());
    // // assert(id2 == "test-id");
    // assert(id2.toJson().getString() == "test-id");

    // id = UUID("12345678-1234-5678-1234-567812345678");
    // assert(id.toString() == "12345678-1234-5678-1234-567812345678");
    // // assert(id == UUID("12345678-1234-5678-1234-567812345678"));

    // id = "";
    // assert(id.isNull());
    // assert(id.isEmpty());
}

string stringIdFunctions(string name) {
    return format(
    `Json toJson(%s id) => Json(id.value);
    Json toJson(%s[] ids) => Json(ids.map!toJson.array); 
    %s to%s(string value) => %s.fromValue(value);
    %s[] to%s(string[] values) => values.map!to%s.array;
    string toString(%s id) => id.value;
    string[] toString(%s[] ids) => ids.map!toString.array;`,
    name, name, name, name, name, name, name, name, name, name);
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