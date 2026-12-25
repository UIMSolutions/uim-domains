// SPDX-License-Identifier: Apache-2.0
module uim.domains.auditlog.ports.repositories;

import uim.domains.domain : TenantId;
import uim.domains.auditlog.entities.audit_log_entry : AuditLogEntry;
import uim.domains.auditlog.entities.retention_policy : RetentionPolicy;
import uim.domains.auditlog.enumerations.category : AuditCategory;

/// Implementations must scope all operations to the supplied assigned tenant.
interface ITimedAuditRepository {
    size_t countByTenant(TenantId tenantId) @safe;
    /// Remove only records of this tenant with timestamp strictly before cutoff.
    void removeOlderThan(TenantId tenantId, long cutoff) @safe;
}

interface IAuditLogRepository : ITimedAuditRepository {
    AuditLogEntry[] search(TenantId tenantId, AuditCategory[] categories,
        long timeFrom, long timeTo, int limit, int offset) @safe;
    AuditLogEntry[] findByCorrelation(TenantId tenantId, string correlationId) @safe;
}

interface ISecurityEventRepository : ITimedAuditRepository {}
interface IDataAccessLogRepository : ITimedAuditRepository {}
interface IConfigChangeLogRepository : ITimedAuditRepository {}

interface IRetentionPolicyRepository {
    bool existsDefault(TenantId tenantId) @safe;
    RetentionPolicy findDefault(TenantId tenantId) @safe;
}
