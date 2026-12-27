// SPDX-License-Identifier: Apache-2.0
module uim.domains.auditlog.types.requests;

import uim.domains.domain : TenantId;
import uim.domains.auditlog.types.ids.auditconfig : AuditConfigId;
import uim.domains.auditlog.enumerations.config_status : ConfigStatus;
import uim.domains.auditlog.enumerations.severity : AuditSeverity;

/// Full update command; authorization and validation belong to the caller.
struct UpdateAuditConfigRequest {
    AuditConfigId id;
    TenantId tenantId;
    string name;
    ConfigStatus status = ConfigStatus.enabled;
    bool logDataAccess = true;
    bool logDataModification = true;
    bool logSecurityEvents = true;
    bool logConfigurationChanges = true;
    bool enableDataMasking;
    string[] maskedFields;
    string[] excludedServices;
    AuditSeverity minimumSeverity = AuditSeverity.info;
    int rateLimitPerSecond;
}
