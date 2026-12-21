/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Names, paths and file types.
module uim.domains.documents.services.naming;

import std.algorithm : any, canFind, map;
import std.array : array;
import std.string : lastIndexOf, strip, toLower;
import std.uni : sicmp;

@safe:

enum size_t maxNameLength = 255;

/// Problems with a folder / document / repository name (empty = valid).
string[] nameProblems(string name, string what = "name") pure {
  string[] errors;
  auto n = name.strip;
  if (n.length == 0)
    errors ~= what ~ " is required";
  else {
    if (n.length > maxNameLength)
      errors ~= what ~ " must not exceed 255 characters";
    if (n == "." || n == "..")
      errors ~= what ~ " must not be '.' or '..'";
    if (n.any!(c => c == '/' || c == '\\' || c < 0x20 || c == 0x7f))
      errors ~= what ~ " must not contain '/', '\\' or control characters";
  }
  return errors;
}

/// Lower case extension without dot ("Report.PDF" → "pdf", "README" → "").
string fileExtension(string fileName) pure {
  auto dot = fileName.lastIndexOf('.');
  if (dot <= 0 || dot == cast(ptrdiff_t) fileName.length - 1)
    return "";
  return fileName[dot + 1 .. $].toLower;
}

/// Normalize a list of extensions: lower case, no leading dot, no blanks.
string[] normalizeExtensions(const string[] raw) pure {
  string[] list;
  foreach (r; raw) {
    auto e = r.strip.toLower;
    while (e.length > 0 && e[0] == '.')
      e = e[1 .. $];
    if (e.length > 0 && !list.canFind(e))
      list ~= e;
  }
  return list;
}

/// Path of a child below `parentPath` ("" = root).
string childPath(string parentPath, string name) pure {
  return (parentPath == "/" ? "" : parentPath) ~ "/" ~ name;
}

/// Case-insensitive name equality (names are unique per container ignoring case).
bool sameName(string a, string b) pure {
  return sicmp(a.strip, b.strip) == 0;
}

/// Reduce a client supplied file name to its last path segment.
string baseFileName(string fileName) pure {
  auto n = fileName.strip;
  foreach (sep; ['/', '\\']) {
    auto i = n.lastIndexOf(sep);
    if (i >= 0)
      n = n[i + 1 .. $];
  }
  return n;
}

/// Guess a MIME type from the extension (used when the client sends none).
string mimeTypeFor(string extension) pure {
  switch (extension) {
  case "pdf": return "application/pdf";
  case "txt", "log": return "text/plain";
  case "md": return "text/markdown";
  case "csv": return "text/csv";
  case "json": return "application/json";
  case "xml": return "application/xml";
  case "html", "htm": return "text/html";
  case "png": return "image/png";
  case "jpg", "jpeg": return "image/jpeg";
  case "gif": return "image/gif";
  case "svg": return "image/svg+xml";
  case "zip": return "application/zip";
  case "doc": return "application/msword";
  case "docx": return "application/vnd.openxmlformats-officedocument.wordprocessingml.document";
  case "xls": return "application/vnd.ms-excel";
  case "xlsx": return "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet";
  case "ppt": return "application/vnd.ms-powerpoint";
  case "pptx": return "application/vnd.openxmlformats-officedocument.presentationml.presentation";
  default: return "application/octet-stream";
  }
}

///
unittest {
  assert(nameProblems("Report 2026.pdf").length == 0);
  assert(nameProblems("  ").length == 1);
  assert(nameProblems("a/b").length == 1 && nameProblems("..").length == 1);
  assert(fileExtension("Report.PDF") == "pdf" && fileExtension("README") == "" && fileExtension(".env") == "");
  assert(normalizeExtensions([".PDF", "docx", " pdf ", ""]) == ["pdf", "docx"]);
  assert(childPath("", "A") == "/A" && childPath("/A", "B") == "/A/B");
  assert(sameName("Contracts", "contracts "));
  assert(baseFileName(`C:\Users\x\file.txt`) == "file.txt" && baseFileName("../../etc/passwd") == "passwd");
  assert(mimeTypeFor("pdf") == "application/pdf" && mimeTypeFor("xyz") == "application/octet-stream");
}
