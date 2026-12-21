/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Topic addresses and topic filters (SMF syntax): levels separated by "/",
/// "*" matches one level ("ab*" a level with that prefix), a last level ">"
/// matches one or more levels.
module uim.domains.events.services.topics;

import uim.domains.events;

mixin(ShowModule!());

@safe:

enum size_t maxTopicLength = 250;
enum size_t maxTopicLevels = 128;

private void requireLevels(string text, string field) {
  requireText(text, field);
  auto levels = text.split("/");
  if (text.length > maxTopicLength || levels.length > maxTopicLevels || levels.any!(l => l.length == 0)
    || text.any!(c => c <= ' '))
    throw EventMeshException.invalid("error.invalidTopic", "@field." ~ field, text);
}

/// The address of a topic: no empty levels, no blanks, no wildcards.
void requireTopicString(string topic, string field = "topicString") {
  requireLevels(topic, field);
  if (topic.canFind('*') || topic.canFind('>'))
    throw EventMeshException.invalid("error.topicWildcard", "@field." ~ field, topic);
}

/// A filter: "*" only at the end of a level, ">" only as the last level.
void requireTopicFilter(string filter, string field = "topicFilter") {
  requireLevels(filter, field);
  auto levels = filter.split("/");
  foreach (i, l; levels) {
    auto star = l.indexOf('*');
    if ((star >= 0 && star != cast(ptrdiff_t) l.length - 1) || (l.canFind('>') && (l != ">" || i + 1 != levels.length)))
      throw EventMeshException.invalid("error.invalidFilter", "@field." ~ field, filter);
  }
}

/// Does the topic (or a narrower filter) match the filter?
bool topicMatches(string filter, string topic) pure {
  auto f = filter.split("/");
  auto t = topic.split("/");
  foreach (i, level; f) {
    if (level == ">" && i + 1 == f.length)
      return t.length > i;
    if (i >= t.length || t[i] == ">")
      return false;
    if (level.length && level[$ - 1] == '*') {
      if (!t[i].startsWith(level[0 .. $ - 1]))
        return false;
    } else if (level != t[i])
      return false;
  }
  return f.length == t.length;
}

///
unittest {
  assert(topicMatches("orders/eu/created", "orders/eu/created") && !topicMatches("orders/eu", "orders/eu/created"));
  assert(topicMatches("orders/*/created", "orders/eu/created") && !topicMatches("orders/*", "orders/eu/created"));
  assert(topicMatches("orders/>", "orders/eu/created") && !topicMatches("orders/>", "orders"));
  assert(topicMatches(">", "a") && topicMatches("orders/e*/created", "orders/eu/created"));
  assert(!topicMatches("orders/u*/created", "orders/eu/created") && !topicMatches("orders/*", "orders/>"));
  requireTopicFilter("a/b*/>");
  foreach (bad; ["a//b", "a/>/b", "a/*b", "a b", "", "a/x>"])
    assert(failsWith(EventMeshErrorKind.invalid, () { requireTopicFilter(bad); }), bad);
  assert(failsWith(EventMeshErrorKind.invalid, () { requireTopicString("a/>"); }));
}
