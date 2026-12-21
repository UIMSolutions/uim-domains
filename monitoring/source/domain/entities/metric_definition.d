/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.monitoring.entities.metric_definition;

import uim.domains.monitoring.entities.base;
import uim.domains.monitoring.enumerations;
import uim.domains.monitoring.types;

@safe:

/// Describes a metric (unit, category, default aggregation). Pushed data points
/// whose name matches a definition inherit its unit and category.
struct MetricDefinition {
  mixin TenantScoped!MetricDefinitionId;

  /// technical name, e.g. "cpu.usage" (unique per tenant)
  string name;
  string displayName;
  string description;
  MetricCategory category = MetricCategory.custom;
  MetricUnit unit = MetricUnit.none;
  AggregationMethod aggregation = AggregationMethod.average;
  /// false for the built-in definitions created on first start
  bool isCustom = true;
  /// Data points of disabled definitions are rejected.
  bool isEnabled = true;
}
