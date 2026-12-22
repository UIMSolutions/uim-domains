// SPDX-License-Identifier: Apache-2.0
module uim.domains.package_test;

unittest {
    import uim.domains : authenticationDomain, authorizationDomain, directoryDomain, trustDomain;
    static assert(is(authenticationDomain.RiskRuleId));
    static assert(is(authorizationDomain.PolicyId));
    static assert(is(directoryDomain.DirectoryUserId));
    static assert(is(trustDomain.IdentityProviderId));
}
