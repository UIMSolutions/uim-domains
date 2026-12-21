/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Typed identifiers (value objects).
///
/// Every id is a thin wrapper around a string. `toString` / `fromString`
/// make them serialize as plain JSON strings.
module uim.domains.documents.types.ids;

@safe:

mixin template StringId() {
  string value;

  bool isEmpty() const pure nothrow @nogc {
    return value.length == 0;
  }

  string toString() const pure nothrow @nogc {
    return value;
  }

  static typeof(this) fromString(string s) pure nothrow @nogc {
    return typeof(this)(s);
  }
}

struct TenantId { mixin StringId; }
struct UserId { mixin StringId; }
struct RepositoryId { mixin StringId; }
struct FolderId { mixin StringId; }
struct DocumentId { mixin StringId; }
struct DocumentVersionId { mixin StringId; }
struct ShareId { mixin StringId; }
struct PermissionId { mixin StringId; }
struct FavoriteId { mixin StringId; }
struct RefreshTokenId { mixin StringId; }

/// Generate a new random identifier (UUID v4).
string newId() @trusted {
  import std.uuid : randomUUID;

  return randomUUID().toString();
}

///
unittest {
  auto id = DocumentId("abc");
  assert(!id.isEmpty && id.toString == "abc");
  assert(DocumentId.fromString("x") == DocumentId("x"));
  assert(TenantId.init.isEmpty);
  assert(newId().length == 36 && newId() != newId());
}
