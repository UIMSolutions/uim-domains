/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// A version of an event schema. Name and version are unique together. The
/// content can only change while it is a draft; the lifecycle runs forward
/// only (draft → active → deprecated → retired).
module uim.domains.events.entities.event_schema;

import uim.domains.events;

mixin(ShowModule!());

@safe:

enum long maxSchemaBytes = 512 * 1024;

struct EventSchema {
  mixin TenantEntity!EventSchemaId;

  string name;
  string description;
  SchemaFormat format = SchemaFormat.json;
  SchemaStatus status = SchemaStatus.draft;
  string version_ = "1.0.0";
  string schemaContent;
  string applicationDomainId;
  bool shared_;

  /// Topics may refer to it (drafts and retired versions may not be used).
  bool isUsable() const {
    return status == SchemaStatus.active || status == SchemaStatus.deprecated_;
  }

  void validate() const {
    requireName(name);
    requireMaxLength(description, maxDescriptionLength, "description");
    requireText(version_, "version");
    requireMaxLength(version_, 50, "version");
    requireMaxLength(applicationDomainId, 200, "applicationDomainId");
    requireText(schemaContent, "schemaContent");
    if (schemaContent.length > maxSchemaBytes)
      throw EventMeshException.invalid("error.tooLarge", "@field.schemaContent", maxSchemaBytes.to!string);
    requireSchemaContent(format, schemaContent);
  }
}

/// May a schema go from one status to the other (forward only)?
bool canBecome(SchemaStatus from, SchemaStatus to) pure {
  static int rank(SchemaStatus s) {
    final switch (s) {
    case SchemaStatus.draft:
      return 0;
    case SchemaStatus.active:
      return 1;
    case SchemaStatus.deprecated_:
      return 2;
    case SchemaStatus.retired:
      return 3;
    }
  }

  return rank(to) >= rank(from);
}

///
unittest {
  EventSchema s;
  s.name = "OrderCreated";
  s.schemaContent = `{"type":"object"}`;
  s.validate();
  s.schemaContent = "{";
  assert(failsWith(EventMeshErrorKind.invalid, () { s.validate(); }));
  assert(canBecome(SchemaStatus.draft, SchemaStatus.active) && !canBecome(SchemaStatus.retired, SchemaStatus.active));
}
