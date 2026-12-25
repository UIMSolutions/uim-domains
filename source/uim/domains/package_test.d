// SPDX-License-Identifier: Apache-2.0
module uim.domains.package_test;

unittest {
    import uim.domains : authenticationDomain, authorizationDomain, directoryDomain, trustDomain;
    static assert(is(authenticationDomain.RiskRuleId));
    static assert(is(authorizationDomain.PolicyId));
    static assert(is(directoryDomain.DirectoryUserId));
    static assert(is(trustDomain.IdentityProviderId));
}
///
unittest {
    import uim.domains : authenticationDomain, authorizationDomain, directoryDomain,
        documentsDomain, monitoringDomain, eventsDomain, portalDomain, trustDomain,
        domainBase;

    alias AuthGroup = authenticationDomain.GroupId;
    alias DirectoryGroup = directoryDomain.GroupId;
    alias PortalGroup = portalDomain.GroupId;
    alias AuthPolicy = authenticationDomain.PolicyId;
    alias AccessPolicy = authorizationDomain.PolicyId;
    alias DocumentToken = documentsDomain.RefreshTokenId;
    alias MonitoringToken = monitoringDomain.RefreshTokenId;
    alias EventRole = eventsDomain.RoleId;
    alias PortalRole = portalDomain.RoleId;
    alias TrustRole = trustDomain.RoleId;

    static assert(!is(AuthGroup == DirectoryGroup));
    static assert(!is(AuthGroup == PortalGroup));
    static assert(!is(DirectoryGroup == PortalGroup));
    static assert(!is(AuthPolicy == AccessPolicy));
    static assert(!is(DocumentToken == MonitoringToken));
    static assert(!is(EventRole == PortalRole));
    static assert(!is(EventRole == TrustRole));
    static assert(!is(PortalRole == TrustRole));

    static assert(!__traits(compiles, { AuthPolicy a; AccessPolicy b; a = b; }));
    static assert(!__traits(compiles, { AuthGroup a; DirectoryGroup b; a = b; }));
    static assert(!__traits(compiles, { DocumentToken a; MonitoringToken b; a = b; }));
    static assert(!__traits(compiles, { PortalRole a; TrustRole b; a = b; }));

    // The tags are nominal types, not prefixes on serialized business values.
    import std.meta : AliasSeq;
    alias DistinctIds = AliasSeq!(AuthGroup, DirectoryGroup, PortalGroup, AuthPolicy,
        AccessPolicy, DocumentToken, MonitoringToken, EventRole, PortalRole, TrustRole);
    static foreach (Id; DistinctIds) {
        static assert(is(Id.Representation == string));
        assert(domainBase.idToText(Id.fromValue("000123")) == "000123");
        assert(domainBase.idFromText!Id("000123") == Id.fromValue("000123"));
        assert(!domainBase.idFromText!Id("").isAssigned);
    }
}
