// SPDX-License-Identifier: Apache-2.0
/// Network plan checks. Callers must separately authorize the parent network.
module uim.domains.connectivity.services.cloud_network;

import std.algorithm : canFind;
import std.ascii : isAlphaNum;
import std.string : split, toUpper;
import uim.domains.common.ip : IpNetwork, parseIpAddress;

@safe:

/// Require explicit CIDRs and a gateway from the same IP family.
/// Provider-specific reservations and existing allocations are checked separately.
bool validSubnetPlan(string parent, string subnet, string gateway) {
    if (!parent.canFind('/') || !subnet.canFind('/'))
        return false;
    try {
        auto network = IpNetwork.parse(parent);
        auto child = IpNetwork.parse(subnet);
        return network.v4 == child.v4 && child.v4 == !gateway.canFind(':') &&
            child.prefix >= network.prefix && network.contains(child.address) &&
            child.contains(parseIpAddress(gateway));
    } catch (Exception) {
        return false;
    }
}

enum DnsRecordType { unknown, A, AAAA, CNAME, TXT }

DnsRecordType parseDnsRecordType(string text) {
    switch (toUpper(text)) {
        case "A": return DnsRecordType.A;
        case "AAAA": return DnsRecordType.AAAA;
        case "CNAME": return DnsRecordType.CNAME;
        case "TXT": return DnsRecordType.TXT;
        default: throw new Exception("Unsupported DNS record type");
    }
}

/// Restricted ASCII host records. Use an empty relative name for the zone apex.
struct DnsRecord {
    string zone;
    string name;
    DnsRecordType type;
    string value;
    uint ttl;

    string fqdn() const {
        return name.length ? name ~ "." ~ zone : zone;
    }

    bool valid() const {
        if (!hostName(zone) || !hostName(fqdn) || !value.length || ttl > int.max)
            return false;
        switch (type) {
            case DnsRecordType.A, DnsRecordType.AAAA:
                if ((type == DnsRecordType.AAAA) != value.canFind(':'))
                    return false;
                foreach (char c; value)
                    if (!isAlphaNum(c) && c != ':' && c != '.')
                        return false;
                try {
                    parseIpAddress(value);
                    return true;
                } catch (Exception) {
                    return false;
                }
            case DnsRecordType.CNAME:
                return name.length != 0 && hostName(value);
            case DnsRecordType.TXT:
                foreach (char c; value)
                    if (c < 32 || c > 126)
                        return false;
                return value.length <= 255;
            default: return false;
        }
    }
}

private bool hostName(string text) {
    if (!text.length || text.length > 253)
        return false;
    foreach (part; text.split(".")) {
        if (!part.length || part.length > 63 || part[0] == '-' || part[$ - 1] == '-')
            return false;
        foreach (char c; part)
            if (!isAlphaNum(c) && c != '-')
                return false;
    }
    return true;
}

unittest {
    import std.exception : assertThrown;
    assert(validSubnetPlan("10.0.0.0/8", "10.1.0.0/16", "10.1.0.1"));
    assert(validSubnetPlan("2001:db8::/32", "2001:db8:1::/64", "2001:db8:1::1"));
    foreach (bad; ["10.1.1.1/16", "11.1.0.0/16", "10.0.0.0/7", "::/0", "bad"])
        assert(!validSubnetPlan("10.0.0.0/8", bad, "10.1.0.1"));
    assert(!validSubnetPlan("10.0.0.0/8", "10.1.0.0/16", "10.2.0.1"));
    assert(!validSubnetPlan("10.0.0.0/8", "10.1.0.0/16", "::ffff:10.1.0.1"));
    assertThrown(parseDnsRecordType("unsupported"));
    auto r = DnsRecord("example.local", "api", parseDnsRecordType("a"), "10.0.0.5", 120);
    assert(r.valid && r.fqdn == "api.example.local");
    r.name = "";
    assert(r.valid && r.fqdn == r.zone);
    r.type = parseDnsRecordType("aaaa");
    assert(!r.valid);
    r.value = "2001:db8::1";
    assert(r.valid);
    r.type = DnsRecordType.CNAME;
    r.value = "target.example.local";
    assert(!r.valid);
    r.name = "api";
    assert(r.valid);
    r.type = parseDnsRecordType("TXT");
    r.value = "hello";
    assert(r.valid);
    r.name = "bad..label";
    assert(!r.valid);
}
