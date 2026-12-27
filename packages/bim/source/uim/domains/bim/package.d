// SPDX-License-Identifier: Apache-2.0
// Copyright © 2018-2026 Ozan Nurettin Süel
module uim.domains.bim;

public import uim.domains.bim.geometry;
public import uim.domains.bim.spatial;

unittest {
    auto project = new BimProject(BimProjectId.fromValue("p1"), "Example");
    project.addSite(BimSpatialId.fromValue("s1"), "Site");
    assert(project.size == 1);
    assert(BoxGeometry(2, 3, 4).volumeCubicMeters == 24);
}
