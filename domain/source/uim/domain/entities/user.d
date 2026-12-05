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
        u.entityFromJson(json);
        u.userName = json.getString("userName");
        u.email = json.getString("email");
        u.displayName = json.getString("displayName");
        u.firstName = json.getString("firstName");
        u.lastName = json.getString("lastName");
        return u;
    }
}
