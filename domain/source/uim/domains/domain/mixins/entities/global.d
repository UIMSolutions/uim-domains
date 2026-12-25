/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.domain.mixins.entities.global;

import uim.domains.domain;
import uim.foundation.core.datatypes.uuids.nulls : NULLID;

mixin(ShowModule!());

@safe:

mixin template GlobalEntity(TId) {
    GlobalAccountId globalAccountId = GlobalAccountId(NULLID); // required for multi-tenancy support
    TId id = TId(NULLID); // unique identifier for the entity
    UserId createdBy = UserId(NULLID); // user who created the entity
    SysTime createdAt; // timestamp of when the entity was created
    UserId updatedBy = UserId(NULLID); // user who last updated the entity
    SysTime updatedAt; // timestamp of when the entity was last updated

    // Helper method to check if the entity is new (i.e. has no ID assigned yet)
    bool isNull() const {
        return id.isNull;
    }

    void initEntity(GlobalAccountId globalAccountId) {
        this.id = randomUUID().toString;
        this.globalAccountId = globalAccountId;
        this.createdAt = currentTime();
        this.updatedAt = createdAt;
    }

    void initEntity(GlobalAccountId globalAccountId, UserId userId) {
        this.id = randomUUID();
        this.globalAccountId = globalAccountId;
        this.createdAt = currentTime();
        this.createdBy = userId;
        this.updatedAt = this.createdAt;
        this.updatedBy = this.createdBy;
    }

    // Call this method when creating a new entity to initialize ID, globalAccountId, and timestamps
    void createEntity(GlobalAccountId globalAccountId) {
        id = randomUUID();
        this.globalAccountId = globalAccountId;
        createdAt = currentTime();
        updatedAt = createdAt;
    }

    // Call this method when updating an existing entity to update timestamps
    void updateEntity(GlobalAccountId newGlobalAccountId, TId newId) {
        id = newId;
        globalAccountId = newGlobalAccountId;
        updatedAt = currentTime();
    }

    // Convert the entity to a JSON object, excluding internal fields like createdBy/createdAt
    Json entityToJson() const {
        return Json.emptyObject
            .set("id", id)
            .set("globalAccountId", globalAccountId)
            .set("createdBy", createdBy)
            .set("createdAt", createdAt)
            .set("updatedBy", updatedBy)
            .set("updatedAt", updatedAt);
    }
}
