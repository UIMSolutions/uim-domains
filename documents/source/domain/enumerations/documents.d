/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Lifecycle enumerations of the document management domain.
module uim.domains.documents.enumerations.documents;

@safe:

enum RepositoryStatus : string {
  /// read and write
  active = "active",
  /// read only (temporarily frozen)
  inactive = "inactive",
  /// read only (retired)
  archived = "archived",
}

enum DocumentStatus : string {
  /// created, no content uploaded yet
  draft = "draft",
  /// has a current version
  active = "active",
  /// locked for editing by one user (check-out)
  checkedOut = "checkedOut",
  /// read only, hidden from default listings
  archived = "archived",
}

enum VersionStatus : string {
  current = "current",
  superseded = "superseded",
}

enum ContentCategory : string {
  /// binary content stored by the service
  file = "file",
  /// pointer to an external URL (no content)
  link = "link",
  /// reference to an object in another system (no content)
  reference = "reference",
}
