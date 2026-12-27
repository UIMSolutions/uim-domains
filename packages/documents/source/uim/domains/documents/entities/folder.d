/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.documents.entities.folder;

import uim.domains.documents.entities.base;
import uim.domains.documents.types;

@safe:

/// Hierarchical folder inside a repository.
struct Folder {
  mixin TenantScoped!FolderId;

  RepositoryId repositoryId;
  /// empty for a folder at the repository root
  FolderId parentFolderId;
  string name;
  string description;
  /// Materialized path, e.g. "/Contracts/2026" (kept in sync on rename / move).
  string path;

  bool isRoot() const pure nothrow @nogc {
    return !parentFolderId.isAssigned;
  }
}
