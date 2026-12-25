/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.logging.entities.pipeline;

import uim.domains.logging.entities.base;
import uim.domains.logging.enumerations;
import uim.domains.logging.types;
import uim.domains.domain.types.ids.tenant;
import uim.domains.domain.types.ids.user;

@safe:

struct PipelineProcessor {
  ProcessorType type = ProcessorType.filter;
  string name;
  string config;
  int order;
}

/// Ingestion pipeline: entries sent to a pipeline are processed by its
/// processors (in `order`) and stored in the target stream.
struct Pipeline {
  mixin TenantScoped!PipelineId;

  string name;
  string description;
  PipelineSourceType sourceType = PipelineSourceType.custom;
  PipelineFormat format = PipelineFormat.json;
  PipelineProcessor[] processors;
  LogStreamId targetStreamId;
  bool isActive = true;
  long processedCount;
  long droppedCount;
}
