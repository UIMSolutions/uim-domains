/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.domain.mixins.entity;

import uim.domains.domain;

mixin template EntityMixin(TId) {

    TenantId tenantId = TenantId.init; // required for multi-tenancy support
    TId id = TId.init; // unique identifier for the entity

    UserId createdBy = UserId.init; // user who created the entity
    SysTime createdAt; // timestamp of when the entity was created
    UserId updatedBy = UserId.init; // user who last updated the entity
    SysTime updatedAt; // timestamp of when the entity was last updated

    // Helper method to check if the entity is new (i.e. has no ID assigned yet)
    bool isNull() const {
        return id.isNull;
    }

    // #region create
    // Call this method when creating a new entity to initialize ID, tenantId, and timestamps
    void initEntity() {
        id = randomUUID().toString;
        createdAt = currentTime();
        updatedAt = createdAt;
    }

    void initEntity(UserId userId) {
        this.id = randomUUID().toString;
        this.createdAt = currentTime();
        this.createdBy = userId;
        this.updatedAt = this.createdAt;
        this.updatedBy = this.createdBy;
    }
    // #endregion create

    // #region update
    // Call this method when updating an existing entity to update timestamps
    void updateEntity() {
        updatedAt = currentTime();
    }

    void updateEntity(UserId userId) {
        updateEntity();
        updatedBy = userId;
    }
    // #endregion update

    // #region convert
    Json entityToJson() const {
        return entityToJson(Json.emptyObject);
    }

    Json entityToJson(Json json) const {
        auto result = json;
        if (result.isNull) {
            result = Json.emptyObject;
        }

        if (!result.isObject) {
            throw new JSONException("Expected JSON object for EntityMixin");
        }

        return result
            .set("id", idToText(id))
            .set("tenantId", idToText(tenantId))
            .set("createdAt", createdAt.toJson)
            .set("createdBy", idToText(createdBy))
            .set("updatedAt", updatedAt.toJson)
            .set("updatedBy", idToText(updatedBy));
    }
    // #endregion convert

    void entityFromJson(Json json) {
        id = idFromText!(typeof(id))(json.getString("id"));
        tenantId = idFromText!(typeof(tenantId))(json.getString("tenantId"));
        createdAt = SysTime.fromISOExtString(json.getString("createdAt"));
        createdBy = idFromText!(typeof(createdBy))(json.getString("createdBy"));
        updatedAt = SysTime.fromISOExtString(json.getString("updatedAt"));
        updatedBy = idFromText!(typeof(updatedBy))(json.getString("updatedBy"));
    }
}

///
unittest {
    struct TestEntity {
        mixin EntityMixin!UserId;
    }

    TestEntity entity;
    assert(entity.isNull);
    assert(!entity.id.isAssigned && !entity.tenantId.isAssigned);
    assert(!entity.createdBy.isAssigned && !entity.updatedBy.isAssigned);

    entity.initEntity();
    entity.tenantId = "tenant1";
    assert(!entity.isNull);

    // No user set: the unassigned identifiers must survive a round trip.
    auto json = entity.entityToJson();
    assert(json.getString("id") == entity.id.value);
    assert(json.getString("tenantId") == "tenant1");
    assert(json.getString("createdBy") == "");

    TestEntity copy;
    copy.entityFromJson(json);
    assert(copy == entity);

    entity.updateEntity(toUserId("user1"));
    copy.entityFromJson(entity.entityToJson());
    assert(copy.updatedBy.value == "user1");
}

// T entityFromJson(T)(T entity, Json json) {
    // entity.id.value = json.getString("id");
    // entity.tenantId.value = json.getString("tenantId");
    // entity.createdAt = SysTime.fromISOExtString(json.getString("createdAt"));
    // entity.createdBy.value = json.getString("createdBy");
    // entity.updatedAt = SysTime.fromISOExtString(json.getString("updatedAt"));
    // entity.updatedBy.value = json.getString("updatedBy");
    // return entity;
// }
