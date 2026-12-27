/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.documents.entities.repository;

import std.algorithm : canFind;
import uim.domains.documents.entities.base;
import uim.domains.documents.enumerations;
import uim.domains.documents.types;

@safe:

/// Top-level container of folders and documents with its own upload policy.
struct Repository {
  mixin TenantScoped!RepositoryId;

  string name;
  string description;
  RepositoryStatus status = RepositoryStatus.active;
  /// Maximum size of one uploaded version in bytes (0 = service limit).
  long maxFileSize = 104_857_600;
  /// Allowed file extensions without dot, lower case (empty = any), e.g. ["pdf", "docx"].
  string[] allowedFileTypes;

  bool isWritable() const pure {
    return status == RepositoryStatus.active;
  }

  /// Is a file with this extension (lower case, no dot) allowed?
  bool allowsExtension(string extension) const pure {
    return allowedFileTypes.length == 0 || allowedFileTypes.canFind(extension);
  }
}
