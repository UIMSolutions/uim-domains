/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.domain.uda.general;

import std.string;

struct ConvertWith(alias ConverterFunc) {
    alias convert = ConverterFunc;
}

/// Represents a default value for a field, specified as a string.
struct DefaultVal {
    string value;
}

/// Sanitizes and trims a raw string by removing leading and trailing whitespace.
string sanitizeAndTrim(string raw) @safe {
    return raw.strip();
}

