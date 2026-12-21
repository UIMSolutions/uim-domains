/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.common.users.repository;

import uim.domains.common;

mixin(ShowModule!());

@safe:
interface IUserRepository : IEntityRepository!(UserEntity, UserId) {

    /// Retrieves a user by their unique login name. Throws if no user is found.
    UserEntity getByUserName(string userName);

    /// Retrieves a user by their email address. Throws if no user is found.
    UserEntity getByEmail(string email);

    /// Checks whether a user with the given login name exists.
    bool existsByUserName(string userName);

    /// Checks whether a user with the given email address exists.
    bool existsByEmail(string email);
    
}
///
unittest {
    import uim.domains.common.users.user;

    final class DummyUserRepository : IUserRepository {
        UserEntity getById(UserId id) { return UserEntity(); }
        bool exists(UserId id) { return true; }
        UserEntity getByUserName(string userName) { return UserEntity(); }
        UserEntity getByEmail(string email) { return UserEntity(); }
        bool existsByUserName(string userName) { return true; }
        bool existsByEmail(string email) { return true; }
        void save(UserEntity entity) {}
        void remove(UserEntity entity) {}
    }

    auto repo = new DummyUserRepository();
    auto userId = UserId.fromValue("dummy");
    assert(repo.exists(userId));
    auto user = repo.getById(userId);
    repo.save(user);
    repo.remove(user);
}
