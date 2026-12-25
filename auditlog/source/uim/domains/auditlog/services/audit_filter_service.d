/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.auditlog.services.audit_filter_service;
import uim.domains.domain;
import uim.domains.auditlog;

mixin(ShowModule!());
/// Domain service — provides search and filtering over audit logs.
@safe:
class AuditFilterService {
  protected IAuditLogRepository repo;

  this(IAuditLogRepository repo) {
    this.repo = repo;
  }

  /// Paginated search with optional category and time filters.
  AuditLogEntry[] search(TenantId tenantId, AuditCategory[] categories,
      long timeFrom, long timeTo, int limit, int offset) {
    if (!tenantId.isAssigned) throw new Exception("Assigned tenant required");
    return repo.search(tenantId, categories, timeFrom, timeTo, limit, offset);
  }

  /// Find all entries linked by a correlation id.
  AuditLogEntry[] findCorrelated(TenantId tenantId, string correlationId) {
    if (!tenantId.isAssigned) throw new Exception("Assigned tenant required");
    return repo.findByCorrelation(tenantId, correlationId);
  }

  /// Count total entries for a tenant.
  size_t countForTenant(TenantId tenantId) {
    if (!tenantId.isAssigned) throw new Exception("Assigned tenant required");
    return repo.countByTenant(tenantId);
  }
}
