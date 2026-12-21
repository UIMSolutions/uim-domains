/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.logging.enumerations.resources;

@safe:

/// Origin of the entries of a log stream.
enum LogSourceType : string {
  application = "application",
  request = "request",
  system = "system",
  cloudFoundry = "cloudFoundry",
  kyma = "kyma",
  kubernetes = "kubernetes",
  custom = "custom",
}

enum DataType : string {
  all = "all",
  logs = "logs",
  traces = "traces",
}

enum PanelType : string {
  logView = "logView",
  lineChart = "lineChart",
  barChart = "barChart",
  pieChart = "pieChart",
  table = "table",
  counter = "counter",
  traceView = "traceView",
}
