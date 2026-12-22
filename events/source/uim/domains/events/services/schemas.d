/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Checks of schema contents (well-formed for their format) and of payloads
/// against a schema. JSON payloads must be valid JSON and carry the type,
/// the required members and the member types the JSON schema (or the record
/// fields the Avro schema) names on its top level; other formats are not
/// checked beyond being present.
module uim.domains.events.services.schemas;

import uim.domains.events;

mixin(ShowModule!());

@safe:

private bool tryParse(string text, out Json json) @trusted {
  try {
    json = parseJsonString(text);
    return true;
  } catch (Exception)
    return false;
}

/// Is the content plausible for the format? Throws invalid.
void requireSchemaContent(SchemaFormat format, string content) {
  Json j;
  auto text = content.strip;
  bool ok;
  final switch (format) {
  case SchemaFormat.json:
    ok = tryParse(text, j) && (j.isObject || j.type == Json.Type.bool_);
    break;
  case SchemaFormat.avro:
    ok = tryParse(text, j) && (j.isObject || j.type == Json.Type.array || j.type == Json.Type.string);
    break;
  case SchemaFormat.protobuf:
    ok = ["message", "enum", "service"].any!(k => text.canFind(k)) && text.count('{') == text.count('}');
    break;
  case SchemaFormat.xml:
    ok = text.startsWith("<") && text.endsWith(">");
    break;
  case SchemaFormat.asyncapi: // JSON or YAML
    ok = tryParse(text, j) ? j.isObject && ("asyncapi" in j) !is null : text.canFind("asyncapi:");
    break;
  }
  if (!ok)
    throw EventMeshException.invalid("error.schemaContent", cast(string) format);
}

private bool hasType(Json v, string type) {
  switch (type) {
  case "object":
    return v.type == Json.Type.object;
  case "array":
    return v.type == Json.Type.array;
  case "string":
    return v.type == Json.Type.string;
  case "boolean":
    return v.type == Json.Type.bool_;
  case "integer":
    return v.type == Json.Type.int_ || v.type == Json.Type.bigInt;
  case "number":
    return v.type == Json.Type.int_ || v.type == Json.Type.bigInt || v.type == Json.Type.float_;
  case "null":
    return v.type == Json.Type.null_;
  default:
    return true; // unknown types are not judged
  }
}

/// Throw invalid if the payload does not fit the schema.
void requirePayloadFits(const EventSchema schema, string payload) @trusted {
  if (schema.format != SchemaFormat.json && schema.format != SchemaFormat.avro)
    return;
  Json p, s;
  if (!tryParse(payload, p))
    throw EventMeshException.invalid("error.payloadJson", schema.name);
  if (!tryParse(schema.schemaContent, s) || !s.isObject)
    return;
  EventMeshException missing(string member) {
    return EventMeshException.invalid("error.payloadMember", member, schema.name);
  }

  if (schema.format == SchemaFormat.avro) {
    if (!p.isObject || "fields" !in s || s["fields"].type != Json.Type.array)
      return;
    foreach (f; s["fields"])
      if (f.isObject && "name" in f && "default" !in f && f["name"].get!string !in p)
        throw missing(f["name"].get!string);
    return;
  }
  if ("type" in s && s["type"].type == Json.Type.string && !hasType(p, s["type"].get!string))
    throw EventMeshException.invalid("error.payloadType", schema.name, s["type"].get!string);
  if (!p.isObject)
    return;
  if ("required" in s && s["required"].type == Json.Type.array)
    foreach (r; s["required"])
      if (r.type == Json.Type.string && r.get!string !in p)
        throw missing(r.get!string);
  if ("properties" in s && s["properties"].isObject)
    foreach (string name, d; s["properties"])
      if (name in p && d.isObject && "type" in d && d["type"].type == Json.Type.string
        && !hasType(p[name], d["type"].get!string))
        throw EventMeshException.invalid("error.payloadMemberType", name, schema.name, d["type"].get!string);
}

///
unittest {
  requireSchemaContent(SchemaFormat.protobuf, "message Order { string id = 1; }");
  requireSchemaContent(SchemaFormat.asyncapi, "asyncapi: 2.6.0\ninfo:\n  title: x");
  assert(failsWith(EventMeshErrorKind.invalid, () { requireSchemaContent(SchemaFormat.xml, "x"); }));
  EventSchema s;
  s.name = "Order";
  s.schemaContent = `{"type":"object","required":["id"],"properties":{"id":{"type":"string"},"total":{"type":"number"}}}`;
  requirePayloadFits(s, `{"id":"1","total":5}`);
  foreach (bad; ["x", "[]", `{"total":5}`, `{"id":7}`])
    assert(failsWith(EventMeshErrorKind.invalid, () { requirePayloadFits(s, bad); }), bad);
  s.format = SchemaFormat.avro;
  s.schemaContent = `{"type":"record","fields":[{"name":"id","type":"string"},{"name":"note","type":"string","default":""}]}`;
  requirePayloadFits(s, `{"id":"1"}`);
  assert(failsWith(EventMeshErrorKind.invalid, () { requirePayloadFits(s, `{"note":"x"}`); }));
}
