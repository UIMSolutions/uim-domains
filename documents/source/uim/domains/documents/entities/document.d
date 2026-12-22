/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.documents.entities.document;

import uim.domains.documents.entities.base;
import uim.domains.documents.enumerations;
import uim.domains.documents.types;
import uim.foundation.core.datatypes.uuids.nulls : NULLID;

mixin(ShowModule!());

@safe:

/// A document: metadata plus a chain of immutable versions.
struct Document {
  mixin TenantScoped!DocumentId;

  RepositoryId repositoryId = RepositoryId(NULLID);
  /// empty = repository root
  FolderId folderId = FolderId(NULLID);
  string name;
  string description;
  ContentCategory contentCategory = ContentCategory.file;
  /// for contentCategory link / reference
  string linkUrl;
  DocumentStatus status = DocumentStatus.draft;
  string[] tags;
  string[string] properties;

  // ── current version (denormalized for listings) ─────────────────────────
  DocumentVersionId currentVersionId;
  string versionLabel;
  int versionMajor;
  int versionMinor;
  int versionCount;
  string mimeType;
  long fileSize;
  string checksum;

  // ── check-out lock ──────────────────────────────────────────────────────
  UserId checkedOutBy;
  string checkedOutByName;
  long checkedOutAt;

  UserId updatedBy;

  bool isCheckedOut() const pure nothrow @nogc {
    return !checkedOutBy.isEmpty;
  }

  bool isLockedFor(UserId user) const pure nothrow @nogc {
    return isCheckedOut && checkedOutBy != user;
  }

  bool hasContent() const pure nothrow @nogc {
    return !currentVersionId.isEmpty;
  }

  VersionNumber versionNumber() const pure nothrow @nogc {
    return VersionNumber(versionMajor, versionMinor);
  }
}
