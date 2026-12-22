/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Business validation of the aggregates.
///
/// `validationErrors(x)` returns the list of violated rules; `ensureValid(x)`
/// throws a ValidationException when the list is not empty.
module uim.domains.documents.services.validators;

import std.algorithm : all, canFind, startsWith;
import std.array : join;
import std.regex : ctRegex, matchFirst;
import std.string : strip;
import uim.domains.documents.entities;
import uim.domains.documents.enumerations;
import uim.domains.documents.exceptions;
import uim.domains.documents.services.naming;
import uim.domains.documents.types;

@safe:

enum size_t maxDescriptionLength = 2_000;
enum size_t maxTags = 50;
enum size_t maxProperties = 100;

void ensureValid(T)(const auto ref T value) {
  auto errors = validationErrors(value);
  if (errors.length > 0)
    throw new ValidationException(errors);
}

private void requireEnum(E)(ref string[] errors, E value, string field) {
  if (!isMember!E(cast(string) value))
    errors ~= field ~ " must be one of: " ~ memberValues!E.join(", ");
}

private void requireDescription(ref string[] errors, string description) {
  if (description.length > maxDescriptionLength)
    errors ~= "description must not exceed 2000 characters";
}

bool isHttpUrl(string url) pure {
  return url.startsWith("https://") || url.startsWith("http://");
}

string[] validationErrors(const ref Repository r) {
  string[] errors = nameProblems(r.name);
  requireDescription(errors, r.description);
  requireEnum(errors, r.status, "status");
  if (r.maxFileSize < 0)
    errors ~= "maxFileSize must not be negative";
  foreach (e; r.allowedFileTypes)
    if (e.length == 0 || e.length > 16 || !e.all!(c => (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9')))
      errors ~= "allowedFileTypes must be lower case extensions without dot (e.g. pdf)";
  return errors;
}

string[] validationErrors(const ref Folder f) {
  string[] errors = nameProblems(f.name);
  requireDescription(errors, f.description);
  if (!f.repositoryId.isAssigned)
    errors ~= "repositoryId is required";
  return errors;
}

string[] validationErrors(const ref Document d) {
  string[] errors = nameProblems(d.name);
  requireDescription(errors, d.description);
  if (!d.repositoryId.isAssigned)
    errors ~= "repositoryId is required";
  requireEnum(errors, d.contentCategory, "contentCategory");
  requireEnum(errors, d.status, "status");
  if (d.contentCategory == ContentCategory.link && !isHttpUrl(d.linkUrl))
    errors ~= "linkUrl must be an http(s) URL for link documents";
  if (d.tags.length > maxTags)
    errors ~= "at most 50 tags are allowed";
  foreach (t; d.tags)
    if (t.strip.length == 0 || t.length > 64) {
      errors ~= "tags must have 1 to 64 characters";
      break;
    }
  if (d.properties.length > maxProperties)
    errors ~= "at most 100 properties are allowed";
  foreach (k, v; d.properties)
    if (k.length == 0 || k.length > 64 || v.length > 1_000) {
      errors ~= "property keys must have 1 to 64, values at most 1000 characters";
      break;
    }
  return errors;
}

string[] validationErrors(const ref Share s) {
  string[] errors;
  if (!s.documentId.isAssigned)
    errors ~= "documentId is required";
  requireEnum(errors, s.shareType, "shareType");
  requireEnum(errors, s.permissionLevel, "permissionLevel");
  if (s.shareType == ShareType.internal && s.sharedWith.strip.length == 0)
    errors ~= "sharedWith (user name) is required for internal shares";
  if (s.shareType == ShareType.external && !s.sharedWith.canFind('@'))
    errors ~= "sharedWith must be an e-mail address for external shares";
  if (s.permissionLevel == PermissionLevel.none || s.permissionLevel == PermissionLevel.owner)
    errors ~= "permissionLevel must be read, write or admin";
  if (s.isLink && s.permissionLevel != PermissionLevel.read)
    errors ~= "link shares (external, public) are read only";
  if (s.note.length > 500)
    errors ~= "note must not exceed 500 characters";
  return errors;
}

string[] validationErrors(const ref Permission p) {
  string[] errors;
  requireEnum(errors, p.resourceType, "resourceType");
  requireEnum(errors, p.level, "level");
  if (p.resourceId.length == 0)
    errors ~= "resourceId is required";
  if (p.userName.strip.length == 0)
    errors ~= "userName is required";
  if (p.level == PermissionLevel.none)
    errors ~= "level must be read, write, admin or owner";
  return errors;
}

string[] validationErrors(const ref User u) {
  string[] errors;
  if (u.userName.strip.length == 0)
    errors ~= "userName is required";
  else if (u.userName.length > 120)
    errors ~= "userName must not exceed 120 characters";
  if (u.userName.length > 0 && !matchFirst(u.userName, ctRegex!(`^[A-Za-z0-9._@-]+$`)))
    errors ~= "userName may only contain letters, digits and . _ @ -";
  if (u.email.length > 0 && !u.email.canFind('@'))
    errors ~= "email is not valid";
  if (u.roles.length == 0)
    errors ~= "at least one role is required";
  foreach (r; u.roles)
    requireEnum(errors, r, "role");
  return errors;
}

///
unittest {
  Repository r;
  assert(validationErrors(r).length == 1);
  r.name = "Contracts";
  r.allowedFileTypes = ["pdf", ".DOC"];
  assert(validationErrors(r).length == 1);
  r.allowedFileTypes = ["pdf"];
  assert(validationErrors(r).length == 0);

  Document d;
  d.name = "x";
  d.repositoryId = RepositoryId("r");
  d.contentCategory = ContentCategory.link;
  assert(validationErrors(d).length == 1);
  d.linkUrl = "https://example.org";
  assert(validationErrors(d).length == 0);

  Share s;
  s.documentId = DocumentId("d");
  s.shareType = ShareType.public_;
  s.permissionLevel = PermissionLevel.write;
  assert(validationErrors(s).length == 1);
  s.permissionLevel = PermissionLevel.read;
  assert(validationErrors(s).length == 0);

  bool thrown;
  try ensureValid(r.init); catch (ValidationException) thrown = true;
  assert(thrown);
}
