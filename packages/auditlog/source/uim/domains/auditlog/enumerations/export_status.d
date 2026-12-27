// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.auditlog.enumerations.export_status;

import uim.domains.domain;

mixin(ShowModule!());

@safe:

/// Export job status.
enum ExportStatus {
  pending,
  inProgress,
  completed,
  failed,
}

ExportStatus toExportStatus(string value) {
  mixin(EnumSwitch("ExportStatus", "pending"));
}

ExportStatus[] toExportStatus(string[] values) {
  return values.map!toExportStatus.array;
}

string toString(ExportStatus s) {
  return s.to!string;
}

string[] toString(ExportStatus[] statuses) {
  return statuses.map!toString.array;
}
/// 
unittest {
  mixin(ShowTest!("ExportStatus"));

  assert("pending".toExportStatus == ExportStatus.pending);
  assert("inProgress".toExportStatus == ExportStatus.inProgress);
  assert("completed".toExportStatus == ExportStatus.completed);
  assert("failed".toExportStatus == ExportStatus.failed);

  assert(ExportStatus.pending.toString == "pending");
  assert(ExportStatus.inProgress.toString == "inProgress");
  assert(ExportStatus.completed.toString == "completed");
  assert(ExportStatus.failed.toString == "failed");

  assert(["pending", "completed"].toExportStatus == [ExportStatus.pending, ExportStatus.completed
    ]);
  assert([ExportStatus.pending, ExportStatus.completed].toString == ["pending", "completed"
    ]);
}

