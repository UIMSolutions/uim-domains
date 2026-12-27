/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Query value objects.
module uim.domains.documents.types.query;

@safe:

/// One page of results plus the total number of matches.
struct Page(T) {
  T[] items;
  size_t total;
}

/// Criteria of a document search. All set criteria are AND-ed.
struct DocumentQuery {
  string repositoryId;
  /// "" = any folder, "root" = repository root only, otherwise a folder id
  string folderId;
  /// include documents of all sub folders of `folderId`
  bool recursive;
  /// case-insensitive match on name, description and tags
  string text;
  string tag;
  /// DocumentStatus value or "" (any)
  string status;
  /// only documents checked out by this user id
  string checkedOutBy;
  /// archived documents are hidden unless asked for (status / text / tag / this flag)
  bool includeArchived;
  /// name | updatedAt | createdAt | fileSize (prefix "-" = descending)
  string orderBy = "name";
  size_t offset;
  /// 0 = unlimited
  size_t limit = 200;
}

/// Version number "major.minor".
struct VersionNumber {
  int major;
  int minor;

  /// Next number: 1.0 for the first version; major → (n+1).0; minor → n.(m+1).
  VersionNumber next(bool majorChange) const pure nothrow @nogc {
    if (major == 0 && minor == 0)
      return VersionNumber(1, 0);
    return majorChange ? VersionNumber(major + 1, 0) : VersionNumber(major, minor + 1);
  }

  string label() const pure {
    import std.conv : to;

    return major.to!string ~ "." ~ minor.to!string;
  }
}

///
unittest {
  auto v = VersionNumber.init.next(false);
  assert(v.label == "1.0");
  assert(v.next(false).label == "1.1" && v.next(true).label == "2.0");
  assert(VersionNumber(2, 3).next(true) == VersionNumber(3, 0));
}
