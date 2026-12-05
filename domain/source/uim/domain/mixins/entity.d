/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domain.mixins.entity;

import uim.domain;

mixin template EntityMixin(Tid) {

    TenantId tenantId; // required for multi-tenancy support
    Tid id; // unique identifier for the entity

    UserId createdBy; // user who created the entity
    SysTime createdAt; // timestamp of when the entity was created
    UserId updatedBy; // user who last updated the entity
    SysTime updatedAt; // timestamp of when the entity was last updated

    // Helper method to check if the entity is new (i.e. has no ID assigned yet)
    bool isNull() const {
        return id.value.length == 0;
    }

    // #region create
    // Call this method when creating a new entity to initialize ID, tenantId, and timestamps
    void initEntity() {
        id = randomUUID();
        createdAt = currentTime();
        updatedAt = createdAt;
    }

    void initEntity(UserId userId) {
        this.id = randomUUID();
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
            throw new JSONException("Expected JSON object for TenantEntity");
        }

        return result
            .set("id", id.toJson)
            .set("tenantId", tenantId.toJson)
            .set("createdAt", createdAt.toJson)
            .set("createdBy", createdBy.toJson)
            .set("updatedAt", updatedAt.toJson)
            .set("updatedBy", updatedBy.toJson);
    }
    // #endregion convert

    void fromJson(Json json) {
        id = Tid.fromJson(json.getString("id"));
        tenantId = TenantId.fromJson(json.getString("tenantId"));
        createdAt = SysTime.fromJson(json.getString("createdAt"));
        createdBy = UserId.fromJson(json.getString("createdBy"));
        updatedAt = SysTime.fromJson(json.getString("updatedAt"));
        updatedBy = UserId.fromJson(json.getString("updatedBy"));
    }
}
