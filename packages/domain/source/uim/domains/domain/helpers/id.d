module uim.domains.domain.helpers.id;

import uim.domains.domain;

/// A new random resource id.
string newResourceId() @safe {
  // Domain resources use full UUIDs, including hyphens.
  import uim.foundation.core.datatypes.uuids.uuid : generateUuid;
  return generateUuid().toString();
}

@safe unittest {
  import uim.foundation.core.datatypes.uuids.uuid : isUuidText;
  auto id = newResourceId();
  assert(id.length == 36 && isUuidText(id));
}

string EnumSwitch(string enumType, string defaultvalue, bool ignoreCase = true) {
    return `
    switch (`
        ~ (ignoreCase ? "value.toLower()" : "value") ~ `) {
        static foreach (member; __traits(allMembers, `
        ~ enumType ~ `)) {
    case `
        ~ (ignoreCase ? "member.toLower()" : "member") ~ `:
            return __traits(getMember, `
        ~ enumType ~ `, member);
        }
    default:
        return `
        ~ enumType ~ `.` ~ defaultvalue ~ `;
    }`;
}