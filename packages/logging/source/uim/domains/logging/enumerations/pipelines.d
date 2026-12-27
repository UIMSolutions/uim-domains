/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.logging.enumerations.pipelines;

@safe:

enum PipelineSourceType : string {
  custom = "custom",
  cloudFoundry = "cloudFoundry",
  kyma = "kyma",
  kubernetes = "kubernetes",
  otel = "otel",
}

enum PipelineFormat : string {
  json = "json",
  otel = "otel",
  syslog = "syslog",
  plaintext = "plaintext",
}

/// Processing step applied to an entry before it is stored.
enum ProcessorType : string {
  /// drop entries whose message contains config
  filter = "filter",
  /// mask every occurrence of the regex in config with "***"
  redact = "redact",
  /// add the tag in config
  enrich = "enrich",
  /// set the minimum level ("warning" drops trace/debug/info)
  minLevel = "minLevel",
}
