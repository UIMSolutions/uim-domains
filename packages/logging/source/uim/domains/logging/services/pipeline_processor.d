/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.logging.services.pipeline_processor;

import std.algorithm : sort, canFind;
import std.uni : toLower;
import std.string : indexOf;
import uim.domains.logging.entities;
import uim.domains.logging.enumerations;

@safe:

/// Applies the processors of a pipeline to a log entry.
struct PipelineProcessorService {
  /// Returns false if the entry must be dropped.
  static bool apply(ref LogEntry entry, const ref Pipeline pipeline) @trusted {
    import std.regex : regex, replaceAll;

    auto steps = pipeline.processors.dup;
    steps.sort!((a, b) => a.order < b.order);
    foreach (step; steps) {
      final switch (step.type) {
      case ProcessorType.filter:
        if (step.config.length > 0 && entry.message.toLower.indexOf(step.config.toLower) >= 0)
          return false;
        break;
      case ProcessorType.minLevel:
        if (rank(entry.level) < rank(step.config.toLogLevel(LogLevel.trace)))
          return false;
        break;
      case ProcessorType.redact:
        if (step.config.length > 0)
          entry.message = replaceAll(entry.message, regex(step.config), "***");
        break;
      case ProcessorType.enrich:
        if (step.config.length > 0 && !entry.tags.canFind(step.config))
          entry.tags ~= step.config;
        break;
      }
    }
    if (pipeline.targetStreamId.isAssigned)
      entry.streamId = pipeline.targetStreamId;
    return true;
  }
}

///
unittest {
  Pipeline p;
  p.targetStreamId = typeof(p.targetStreamId)("s1");
  p.processors = [
    PipelineProcessor(ProcessorType.enrich, "tag", "pci", 2),
    PipelineProcessor(ProcessorType.redact, "cards", `\d{4}-\d{4}-\d{4}-\d{4}`, 1),
    PipelineProcessor(ProcessorType.filter, "health", "healthcheck", 0),
  ];
  LogEntry e;
  e.message = "paid with 1234-5678-9012-3456";
  assert(PipelineProcessorService.apply(e, p));
  assert(e.message == "paid with ***");
  assert(e.tags == ["pci"] && e.streamId.value == "s1");

  LogEntry h;
  h.message = "GET /HealthCheck 200";
  assert(!PipelineProcessorService.apply(h, p));
}
