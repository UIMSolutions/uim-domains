// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.auditlog.entities.export_job;
import uim.domains.domain;
import uim.domains.auditlog;

mixin(ShowModule!());
/// An audit log export job.
@safe:
struct ExportJob {
  mixin EntityMixin!(ExportJobId);

  UserId requestedBy;
  ExportFormat format_ = ExportFormat.json;
  ExportStatus status = ExportStatus.pending;
  AuditCategory[] categories; // filter by category
  long timeFrom;
  long timeTo;
  string downloadUrl; // set when completed
  long totalRecords;
  long completedAt;
  string errorMessage;

  Json toJson() const {
    return entityToJson()
      .set("requestedBy", requestedBy.toString)
      .set("format", format_.to!string)
      .set("status", status.to!string)
      .set("categories", categories.map!(c => to!string(c)).array.toJson)
      .set("timeFrom", timeFrom)
      .set("timeTo", timeTo)
      .set("downloadUrl", downloadUrl)
      .set("totalRecords", totalRecords)
      .set("completedAt", completedAt)
      .set("errorMessage", errorMessage);
  }
}
