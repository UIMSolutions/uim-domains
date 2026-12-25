module uim.domains.domain.helpers.id;

import uim.domains.domain;

/// A new random resource id.
string newResourceId() @trusted {
  return randomUUID().toString;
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