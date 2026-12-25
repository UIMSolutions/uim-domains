module uim.domains.domain.entities.repository;

import uim.domains.domain;

mixin(ShowModule!());

@safe:

interface IEntityRepository(TEntity, TId) {

    /// Retrieves an entity by its identifier. Throws an exception if not found.
    TEntity getById(TId id);

    /// Checks if an entity with the given identifier exists.
    bool exists(TId id);

    /// Saves the given entity.
    void save(TEntity entity);

    /// Deletes the given entity.
    void remove(TEntity entity);

}