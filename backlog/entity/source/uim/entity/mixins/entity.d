module uim.domains.domain.mixins.entity;

import uim.domains.domain;

mixin template EntityData()
{
    @ReadOnly long createdAt;   // Unix-Zeit, später SysTime
    @ReadOnly string createdBy;
    @ReadOnly long changedAt;
    @ReadOnly string changedBy;
}