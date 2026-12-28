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

import uim.foundation.core.validation : ValidationResult;
import uim.foundation.core.errors : Outcome, ErrorContext;
import uim.domains.domain.validation : validatedDomainValue;

@safe:

enum size_t maxDescriptionLength = 2_000;
enum size_t maxTags = 50;
enum size_t maxProperties = 100;

void ensureValid(T)(const auto ref T value) {
  auto errors = validationErrors(value);
  if (errors.length > 0)
    throw new ValidationException(errors);
}

/// Preserve the original diagnostics for validationErrors and ensureValid.
private string[] messages(ValidationResult validation) {
  string[] result;
  foreach (issue; validation.issues)
    result ~= issue.message;
  return result;
}

/// Check a documents aggregate without throwing for business violations.
Outcome!T validatedDocumentValue(T)(T value, ErrorContext context = ErrorContext.init) {
  auto validation = validateDocumentValue(value);
  return validatedDomainValue(value, validation, context);
}

private void requireEnum(E)(ref ValidationResult errors, E value, string field) {
  if (!isMember!E(cast(string) value))
    errors.addError("documents.enum.invalid", field, field ~ " must be one of: " ~ memberValues!E.join(", "));
}

private void requireName(ref ValidationResult errors, string name) {
  foreach (problem; nameProblems(name))
    errors.addError("documents.name.invalid", "name", problem);
}

private void requireDescription(ref ValidationResult errors, string description) {
  if (description.length > maxDescriptionLength)
    errors.addError("documents.description.length", "description", "description must not exceed 2000 characters");
}

bool isHttpUrl(string url) pure {
  return url.startsWith("https://") || url.startsWith("http://");
}

string[] validationErrors(const ref Repository r) {
  return messages(validateDocumentValue(r));
}

ValidationResult validateDocumentValue(const ref Repository r) {
  ValidationResult errors;
  requireName(errors, r.name);
  requireDescription(errors, r.description);
  requireEnum(errors, r.status, "status");
  if (r.maxFileSize < 0)
    errors.addError("documents.file_size.negative", "maxFileSize", "maxFileSize must not be negative");
  foreach (e; r.allowedFileTypes)
    if (e.length == 0 || e.length > 16 || !e.all!(c => (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9')))
      errors.addError("documents.extension.invalid", "allowedFileTypes", "allowedFileTypes must be lower case extensions without dot (e.g. pdf)");
  return errors;
}

string[] validationErrors(const ref Folder f) {
  return messages(validateDocumentValue(f));
}

ValidationResult validateDocumentValue(const ref Folder f) {
  ValidationResult errors;
  requireName(errors, f.name);
  requireDescription(errors, f.description);
  if (!f.repositoryId.isAssigned)
    errors.addError("documents.repository.required", "repositoryId", "repositoryId is required");
  return errors;
}

string[] validationErrors(const ref Document d) {
  return messages(validateDocumentValue(d));
}

ValidationResult validateDocumentValue(const ref Document d) {
  ValidationResult errors;
  requireName(errors, d.name);
  requireDescription(errors, d.description);
  if (!d.repositoryId.isAssigned)
    errors.addError("documents.repository.required", "repositoryId", "repositoryId is required");
  requireEnum(errors, d.contentCategory, "contentCategory");
  requireEnum(errors, d.status, "status");
  if (d.contentCategory == ContentCategory.link && !isHttpUrl(d.linkUrl))
    errors.addError("documents.link.invalid", "linkUrl", "linkUrl must be an http(s) URL for link documents");
  if (d.tags.length > maxTags)
    errors.addError("documents.tags.count", "tags", "at most 50 tags are allowed");
  foreach (t; d.tags)
    if (t.strip.length == 0 || t.length > 64) {
      errors.addError("documents.tags.length", "tags", "tags must have 1 to 64 characters");
      break;
    }
  if (d.properties.length > maxProperties)
    errors.addError("documents.properties.count", "properties", "at most 100 properties are allowed");
  foreach (k, v; d.properties)
    if (k.length == 0 || k.length > 64 || v.length > 1_000) {
      errors.addError("documents.properties.length", "properties", "property keys must have 1 to 64, values at most 1000 characters");
      break;
    }
  return errors;
}

string[] validationErrors(const ref Share s) {
  return messages(validateDocumentValue(s));
}

ValidationResult validateDocumentValue(const ref Share s) {
  ValidationResult errors;
  if (!s.documentId.isAssigned)
    errors.addError("documents.document.required", "documentId", "documentId is required");
  requireEnum(errors, s.shareType, "shareType");
  requireEnum(errors, s.permissionLevel, "permissionLevel");
  if (s.shareType == ShareType.internal && s.sharedWith.strip.length == 0)
    errors.addError("documents.recipient.required", "sharedWith", "sharedWith (user name) is required for internal shares");
  if (s.shareType == ShareType.external && !s.sharedWith.canFind('@'))
    errors.addError("documents.recipient.email", "sharedWith", "sharedWith must be an e-mail address for external shares");
  if (s.permissionLevel == PermissionLevel.none || s.permissionLevel == PermissionLevel.owner)
    errors.addError("documents.permission.invalid", "permissionLevel", "permissionLevel must be read, write or admin");
  if (s.isLink && s.permissionLevel != PermissionLevel.read)
    errors.addError("documents.permission.read_only", "permissionLevel", "link shares (external, public) are read only");
  if (s.note.length > 500)
    errors.addError("documents.note.length", "note", "note must not exceed 500 characters");
  return errors;
}

string[] validationErrors(const ref Permission p) {
  return messages(validateDocumentValue(p));
}

ValidationResult validateDocumentValue(const ref Permission p) {
  ValidationResult errors;
  requireEnum(errors, p.resourceType, "resourceType");
  requireEnum(errors, p.level, "level");
  if (p.resourceId.length == 0)
    errors.addError("documents.resource.required", "resourceId", "resourceId is required");
  if (p.userName.strip.length == 0)
    errors.addError("documents.username.required", "userName", "userName is required");
  if (p.level == PermissionLevel.none)
    errors.addError("documents.permission.invalid", "level", "level must be read, write, admin or owner");
  return errors;
}

string[] validationErrors(const ref User u) {
  return messages(validateDocumentValue(u));
}

ValidationResult validateDocumentValue(const ref User u) {
  ValidationResult errors;
  if (u.userName.strip.length == 0)
    errors.addError("documents.username.required", "userName", "userName is required");
  else if (u.userName.length > 120)
    errors.addError("documents.username.length", "userName", "userName must not exceed 120 characters");
  if (u.userName.length > 0 && !matchFirst(u.userName, ctRegex!(`^[A-Za-z0-9._@-]+$`)))
    errors.addError("documents.username.format", "userName", "userName may only contain letters, digits and . _ @ -");
  if (u.email.length > 0 && !u.email.canFind('@'))
    errors.addError("documents.email.invalid", "email", "email is not valid");
  if (u.roles.length == 0)
    errors.addError("documents.roles.required", "roles", "at least one role is required");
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

@safe unittest {
  import uim.foundation.core.errors : ErrorCategory;
  Document doc;
  doc.contentCategory = ContentCategory.link;
  auto rejected = validatedDocumentValue(doc, ErrorContext("store", "doc-42"));
  assert(rejected.isErr);
  auto error = rejected.error();
  assert(error.category == ErrorCategory.validation);
  assert(error.context.correlationId == "doc-42");
  auto issues = error.issues;
  assert(issues == validateDocumentValue(doc).issues);
  assert(issues.length == 3);
  assert(issues[0].field == "name");
  assert(issues[1].field == "repositoryId" && issues[1].code == "documents.repository.required");
  assert(issues[2].field == "linkUrl" && issues[2].code == "documents.link.invalid");
  string[] expected = ["name is required", "repositoryId is required",
                       "linkUrl must be an http(s) URL for link documents"];
  assert(validationErrors(doc) == expected);
  try {
    ensureValid(doc);
    assert(false);
  } catch (ValidationException e) {
    assert(e.errors == expected && e.msg == expected.join("; "));
  }
  doc.name = "Contract";
  doc.repositoryId = RepositoryId("0001");
  doc.linkUrl = "https://example.org";
  auto accepted = validatedDocumentValue(doc);
  assert(accepted.isOk && accepted.value().repositoryId == doc.repositoryId);

  import std.meta : AliasSeq;
  static foreach (T; AliasSeq!(Repository, Folder, Share, Permission, User)) {
    {
      T item;
      auto outcome = validatedDocumentValue(item);
      assert(outcome.isErr);
      assert(outcome.error().issues == validateDocumentValue(item).issues);
      assert(messages(validateDocumentValue(item)) == validationErrors(item));
    }
  }
}
