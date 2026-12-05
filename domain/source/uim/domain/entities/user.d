/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domain.entities.user;

import uim.domain;

mixin(ShowModule!());

@safe:
struct User {
    mixin EntityMixin!UserId;

    string userName; // Unique login name
    string email;
    string displayName;
    string firstName;
    string lastName;

    Json toJson() const {
        return entityToJson()
            .set("userName", userName)
            .set("email", email)
            .set("displayName", displayName)
            .set("firstName", firstName)
            .set("lastName", lastName);
    }

    static User fromJson(Json json) {
        auto u = User();
        u.id = UserId.fromJson(json.get("id"));
        u.tenantId = TenantId.fromJson(json.get("tenantId"));
        u.createdAt = SysTime.fromJson(json.get("createdAt"));
        u.createdBy = UserId.fromJson(json.get("createdBy"));
        u.updatedAt = SysTime.fromJson(json.get("updatedAt"));
        u.updatedBy = UserId.fromJson(json.get("updatedBy"));
        u.userName = json.get("userName").str;
        u.email = json.get("email").str;
        u.displayName = json.get("displayName").str;
        u.firstName = json.get("firstName").str;
        u.lastName = json.get("lastName").str;
        return u;
    }
}
