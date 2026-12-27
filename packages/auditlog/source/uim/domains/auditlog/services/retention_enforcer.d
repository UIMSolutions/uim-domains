/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.auditlog.services.retention_enforcer;

import uim.domains.domain;
import uim.domains.auditlog;

mixin(ShowModule!());

@safe:

/// Result of one retention run.
struct RetentionOutcome {
  long cutoff; /// stdTime; records older than this were removed
  int retentionDays; /// effective retention period
  size_t removed; /// number of removed records over all log types
}

/// Domain service — enforces retention policies by purging expired entries.
class RetentionEnforcer {
  enum int defaultRetentionDays = 90; // SAP default
  enum long hnsecsPerDay = 24L * 60 * 60 * 10_000_000L;

  protected IAuditLogRepository auditRepo;
  protected IRetentionPolicyRepository policyRepo;
  protected ISecurityEventRepository secRepo;
  protected IDataAccessLogRepository dalRepo;
  protected IConfigChangeLogRepository cclRepo;

  this(IAuditLogRepository auditRepo, IRetentionPolicyRepository policyRepo,
      ISecurityEventRepository secRepo, IDataAccessLogRepository dalRepo,
      IConfigChangeLogRepository cclRepo) {
    this.auditRepo = auditRepo;
    this.policyRepo = policyRepo;
    this.secRepo = secRepo;
    this.dalRepo = dalRepo;
    this.cclRepo = cclRepo;
  }

  /// Effective retention days of a tenant (active default policy or SAP default).
  int retentionDaysFor(TenantId tenantId) {
    if (!tenantId.isAssigned) throw new Exception("Assigned tenant required");
    if (policyRepo.existsDefault(tenantId)) {
      auto policy = policyRepo.findDefault(tenantId);
      if (policy.retentionDays > 0)
        return policy.retentionDays;
    }
    return defaultRetentionDays;
  }

  /// Purge logs older than the tenant's retention policy allows.
  RetentionOutcome enforceForTenant(TenantId tenantId) {
    RetentionOutcome outcome;
    outcome.retentionDays = retentionDaysFor(tenantId);
    outcome.cutoff = currentTime().stdTime - outcome.retentionDays * hnsecsPerDay;

    auto before = total(tenantId);
    auditRepo.removeOlderThan(tenantId, outcome.cutoff);
    secRepo.removeOlderThan(tenantId, outcome.cutoff);
    dalRepo.removeOlderThan(tenantId, outcome.cutoff);
    cclRepo.removeOlderThan(tenantId, outcome.cutoff);
    auto after = total(tenantId);
    outcome.removed = before >= after ? before - after : 0;

    return outcome;
  }

  private size_t total(TenantId tenantId) {
    return auditRepo.countByTenant(tenantId) + secRepo.countByTenant(tenantId)
      + dalRepo.countByTenant(tenantId) + cclRepo.countByTenant(tenantId);
  }
}
///
unittest {
  mixin(ShowTest!("RetentionEnforcer"));

  auto logs = new AuditLogRepository();
  auto policies = new RetentionPolicyRepository();
  auto enforcer = new RetentionEnforcer(logs, policies, new SecurityEventRepository(),
    new DataAccessLogRepository(), new ConfigChangeLogRepository());
  auto tenant = TenantId("t1");

  auto old = AuditLogEntry(tenant);
  old.timestamp = currentTime().stdTime - 100 * RetentionEnforcer.hnsecsPerDay;
  logs.save(old);
  auto fresh = AuditLogEntry(tenant);
  fresh.timestamp = currentTime().stdTime;
  logs.save(fresh);

  auto otherTenant = TenantId.fromValue("t2");
  auto other = AuditLogEntry(otherTenant);
  other.timestamp = old.timestamp;
  logs.save(other);

  assert(enforcer.retentionDaysFor(tenant) == 90);
  auto outcome = enforcer.enforceForTenant(tenant);
  assert(outcome.removed == 1);
  assert(logs.countByTenant(tenant) == 1);
  assert(logs.countByTenant(otherTenant) == 1);
}

version (unittest) {
  // Test-only repositories. Production persistence and authorization belong to adapters.
  private mixin template TestTimedLog(T) {
    private T[] entries;
    void save(T entry) @safe { entries ~= entry; }
    size_t countByTenant(TenantId tenant) @safe {
      size_t count;
      foreach (entry; entries) if (entry.tenantId == tenant) ++count;
      return count;
    }
    void removeOlderThan(TenantId tenant, long cutoff) @safe {
      T[] kept;
      foreach (entry; entries)
        if (entry.tenantId != tenant || entry.timestamp >= cutoff) kept ~= entry;
      entries = kept;
    }
  }

  private final class AuditLogRepository : IAuditLogRepository {
    mixin TestTimedLog!AuditLogEntry;
    AuditLogEntry[] search(TenantId tenant, AuditCategory[] categories,
        long timeFrom, long timeTo, int limit, int offset) @safe {
      AuditLogEntry[] result;
      if (limit <= 0 || offset < 0) return result;
      foreach (entry; entries) {
        if (entry.tenantId != tenant || entry.timestamp < timeFrom ||
            entry.timestamp > timeTo || (categories.length && !categories.canFind(entry.category)))
          continue;
        if (offset > 0) { --offset; continue; }
        result ~= entry;
        if (result.length >= limit) break;
      }
      return result;
    }
    AuditLogEntry[] findByCorrelation(TenantId tenant, string correlation) @safe {
      AuditLogEntry[] result;
      foreach (entry; entries)
        if (entry.tenantId == tenant && entry.correlationId == correlation) result ~= entry;
      return result;
    }
  }
  private final class SecurityEventRepository : ISecurityEventRepository {
    mixin TestTimedLog!SecurityEvent;
  }
  private final class DataAccessLogRepository : IDataAccessLogRepository {
    mixin TestTimedLog!DataAccessLog;
  }
  private final class ConfigChangeLogRepository : IConfigChangeLogRepository {
    mixin TestTimedLog!ConfigChangeLog;
  }
  private final class RetentionPolicyRepository : IRetentionPolicyRepository {
    bool existsDefault(TenantId tenant) @safe { return false; }
    RetentionPolicy findDefault(TenantId tenant) @safe {
      throw new Exception("No configured default policy");
    }
  }
}
