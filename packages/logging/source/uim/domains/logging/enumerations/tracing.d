/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.logging.enumerations.tracing;

@safe:

enum SpanKind : string {
  internal = "internal",
  client = "client",
  server = "server",
  producer = "producer",
  consumer = "consumer",
}

enum SpanStatus : string {
  unset = "unset",
  ok = "ok",
  error = "error",
}
