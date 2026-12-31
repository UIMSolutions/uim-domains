/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.database.types.network;

public import uim.domains.common.ip : IpBytes, IpNetwork, parseIpAddress;
import std.algorithm : canFind;
import std.exception : enforce;
import std.string : strip;

import uim.core.mixins.version_ : ShowModule;
mixin(ShowModule!());

@safe:

/// Ob eine Adresse in einer der Listen liegt. Eine leere Liste erlaubt alles; eine unbekannte oder ungültige
/// Adresse ist bei einer nicht leeren Liste nicht erlaubt.
bool isAllowed(const IpNetwork[] networks, string address) {
    if (networks.length == 0)
        return true;
    IpBytes ip;
    try
        ip = parseIpAddress(address);
    catch (Exception)
        return false;
    foreach (n; networks)
        if (n.contains(ip))
            return true;
    return false;
}

/// Prüft und normalisiert eine Liste; doppelte Einträge fallen weg.
IpNetwork[] parseNetworks(string[] entries) {
    IpNetwork[] result;
    foreach (e; entries) {
        if (e.strip.length == 0)
            continue;
        auto n = IpNetwork.parse(e);
        if (!result.canFind(n))
            result ~= n;
    }
    enforce(result.length <= 256, "At most 256 networks per list");
    return result;
}

///
unittest {
    import std.exception : assertThrown;

    auto office = IpNetwork.parse("192.168.10.0/24");
    assert(office.toString == "192.168.10.0/24");
    assert(isAllowed([office], "192.168.10.77") && !isAllowed([office], "192.168.11.1"));
    assert(isAllowed([office], "::ffff:192.168.10.5")); // IPv4 über IPv6 angebunden
    assert(isAllowed([IpNetwork.parse("10.1.2.3")], "10.1.2.3") && !isAllowed([IpNetwork.parse("10.1.2.3")], "10.1.2.4"));
    assert(isAllowed([IpNetwork.parse("0.0.0.0/0")], "8.8.8.8") && !isAllowed([IpNetwork.parse("0.0.0.0/0")], "2001:db8::1"));

    auto v6 = IpNetwork.parse("2001:DB8::/32");
    assert(v6.toString == "2001:db8::/32");
    assert(isAllowed([v6], "2001:db8:1234::1") && !isAllowed([v6], "2001:db9::1"));
    assert(isAllowed([IpNetwork.parse("::1")], "::1") && !isAllowed([IpNetwork.parse("::1")], "127.0.0.1"));
    assert(parseIpAddress("::ffff:1.2.3.4") == parseIpAddress("1.2.3.4"));
    assert(parseIpAddress("[fe80::1]") == parseIpAddress("fe80:0:0:0:0:0:0:1"));
    assert(IpNetwork.parse("fe80:0:0:0:0:0:0:1").toString == "fe80::1");

    // Leere Liste erlaubt alles, sonst gelten unbekannte Adressen als nicht erlaubt
    assert(isAllowed([], "anything") && !isAllowed([office], "") && !isAllowed([office], "unix"));

    foreach (bad; ["", "1.2.3", "1.2.3.4.5", "256.1.1.1", "01.2.3.4", "1.2.3.4/33", "1.2.3.4/x", "1.2.3.4/",
            "10.0.0.1/8", "1:2:3:4:5:6:7:8:9", "1::2::3", "12345::", "g::1", "2001:db8::/129"])
        assertThrown(IpNetwork.parse(bad), bad);

    assert(parseNetworks(["10.0.0.0/8", " ", "10.0.0.0/8", "::1"]).length == 2);
}
