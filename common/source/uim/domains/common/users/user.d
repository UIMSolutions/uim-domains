/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.common.users.user;

import uim.domains.common;

mixin(ShowModule!());

@safe:
struct UserEntity {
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

    static UserEntity fromJson(Json json) {
        auto user = UserEntity();
        user.entityFromJson(json);

        user.userName = json.getString("userName");
        user.email = json.getString("email");
        user.displayName = json.getString("displayName");
        user.firstName = json.getString("firstName");
        user.lastName = json.getString("lastName");
        
        return user;
    }
}
///
unittest {
    auto user = UserEntity();
    user.userName = "dummy";
    user.email = "dummy@example.com";
    user.displayName = "Dummy User";
    user.firstName = "Dummy";
    user.lastName = "User";

    auto json = user.toJson();
    assert(json.getString("id") == "");
    assert(json.getString("tenantId") == "");
    auto userFromJson = UserEntity.fromJson(json);

    assert(!userFromJson.id.isAssigned && !userFromJson.tenantId.isAssigned);
    assert(userFromJson.userName == user.userName);
    assert(userFromJson.email == user.email);
    assert(userFromJson.displayName == user.displayName);
    assert(userFromJson.firstName == user.firstName);
    assert(userFromJson.lastName == user.lastName);
}