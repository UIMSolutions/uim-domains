module uim.domains.events.types.ids;

public import uim.domains.events.types.ids.brokerservice : BrokerServiceId;
public import uim.domains.events.types.ids.eventapplication : EventApplicationId;
public import uim.domains.events.types.ids.eventmessage : EventMessageId;
public import uim.domains.events.types.ids.eventqueue : EventQueueId;
public import uim.domains.events.types.ids.eventschema : EventSchemaId;
public import uim.domains.events.types.ids.eventsubscription : EventSubscriptionId;
public import uim.domains.events.types.ids.logentry : LogEntryId;
public import uim.domains.events.types.ids.meshbridge : MeshBridgeId;
public import uim.domains.events.types.ids.role : RoleId;
public import uim.domains.events.types.ids.storedfile : StoredFileId;
public import uim.domains.events.types.ids.tenantentry : TenantEntryId;
public import uim.domains.events.types.ids.topic : TopicId;
public import uim.domains.events.types.ids.useraccount : UserAccountId;

import uim.domains.events.exceptions : EventMeshException;

/// Validate an event identifier without reading its value when unassigned.
void requireId(T)(T id, string field) @safe
if (is(T.Representation == string) && __traits(hasMember, T, "isAssigned")) {
    requireId(id.isAssigned ? id.value : "", field);
}

/// Enforce the identifier rules at event-domain validation boundaries.
void requireId(string value, string field) @safe {
    static bool isAlnum(char c) {
        return (c >= '0' && c <= '9') || (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z');
    }

    bool valid = value.length > 0 && value.length <= 64 && isAlnum(value[0]);
    if (valid) {
        foreach (c; value[1 .. $]) {
            if (!(isAlnum(c) || c == '.' || c == '_' || c == '-')) {
                valid = false;
                break;
            }
        }
    }

    if (!valid)
        throw EventMeshException.invalid("error.invalidId", "@field." ~ field, value);
}

@safe unittest {
    import std.exception : assertThrown;
    static assert(!is(TopicId == EventQueueId));
    assert(TopicId.fromValue("0001").value == "0001");
    requireId("a._-09", "topicId");
    assertThrown!EventMeshException(requireId("", "topicId"));
    assertThrown!EventMeshException(requireId(TopicId.init, "topicId"));
    assertThrown!EventMeshException(requireId("-bad", "topicId"));
    assertThrown!EventMeshException(requireId("a b", "topicId"));
}
