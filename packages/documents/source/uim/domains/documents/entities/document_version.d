/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.documents.entities.document_version;

import uim.domains.documents.entities.base;
import uim.domains.documents.enumerations;
import uim.domains.documents.types;

@safe:

/// Immutable snapshot of a document's content.
struct DocumentVersion {
  mixin TenantScoped!DocumentVersionId;

  DocumentId documentId;
  int major;
  int minor;
  /// "major.minor"
  string label;
  VersionStatus status = VersionStatus.current;
  string fileName;
  string mimeType;
  long fileSize;
  /// hex SHA-256 of the content
  string checksum;
  string comment;
  /// key of the content in the content store
  string contentKey;
  string createdByName;
}
