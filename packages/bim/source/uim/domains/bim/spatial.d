// SPDX-License-Identifier: Apache-2.0
// Copyright © 2018-2026 Ozan Nurettin Süel
// Migrated from uim-base/bim; see the migration document.
module uim.domains.bim.spatial;

import uim.foundation.core.datatypes.identifiers.typed : StringId;
import std.exception : enforce;
import std.string : strip;

/// Exact business text keys, including legacy textual UUIDs and leading zeros.
/// Foundation distinguishes the unassigned default from an assigned ID.
alias BimProjectId = StringId!"BimProject";
alias BimSpatialId = StringId!"BimSpatialElement";

enum SpatialKind { site, building, storey, space }

/// Read-only snapshot of a spatial element; the aggregate owns parent links.
struct SpatialNode {
    private BimSpatialId id_;
    private BimSpatialId parent_;
    private SpatialKind kind_;
    private string name_;

    private this(BimSpatialId id, BimSpatialId parent, SpatialKind kind, string name) {
        id_ = id;
        parent_ = parent;
        kind_ = kind;
        name_ = name;
    }

    bool isAssigned() const { return id_.isAssigned; }
    BimSpatialId id() const { return id_; }
    BimSpatialId parentId() const { return parent_; }
    SpatialKind kind() const { enforce(isAssigned, "Unassigned BIM node"); return kind_; }
    string name() const { return name_; }
}

/// Project aggregate with one site and a strict site -> building -> storey
/// -> space hierarchy. Identity is unique within this project; caller owns
/// import, persistence, authorization and cross-project references.
final class BimProject {
    private BimProjectId id_;
    private string name_;
    private BimSpatialId site_;
    private SpatialNode[BimSpatialId] nodes_;
    private BimSpatialId[] insertionOrder_;

    this(BimProjectId id, string name) {
        enforce(id.isAssigned, "BIM project requires an assigned ID");
        enforce(name.strip.length != 0, "BIM project requires a name");
        id_ = id;
        name_ = name;
    }

    BimProjectId id() const { return id_; }
    string name() const { return name_; }
    BimSpatialId siteId() const { return site_; }
    size_t size() const { return nodes_.length; }

    void addSite(BimSpatialId id, string name) {
        enforce(!site_.isAssigned, "BIM project already has a site");
        addNode(id, BimSpatialId.init, SpatialKind.site, name);
        site_ = id;
    }

    void addBuilding(BimSpatialId parent, BimSpatialId id, string name) {
        requireParent(parent, SpatialKind.site);
        addNode(id, parent, SpatialKind.building, name);
    }

    void addStorey(BimSpatialId parent, BimSpatialId id, string name) {
        requireParent(parent, SpatialKind.building);
        addNode(id, parent, SpatialKind.storey, name);
    }

    void addSpace(BimSpatialId parent, BimSpatialId id, string name) {
        requireParent(parent, SpatialKind.storey);
        addNode(id, parent, SpatialKind.space, name);
    }

    private void requireParent(BimSpatialId id, SpatialKind expected) {
        enforce(id.isAssigned, "BIM parent ID must be assigned");
        auto found = id in nodes_;
        enforce(found !is null && found.kind_ == expected,
            "BIM parent is missing or has the wrong kind");
    }

    private void addNode(BimSpatialId id, BimSpatialId parent, SpatialKind kind, string name) {
        enforce(id.isAssigned, "BIM spatial element requires an assigned ID");
        enforce(name.strip.length != 0, "BIM spatial element requires a name");
        enforce((id in nodes_) is null, "Duplicate BIM spatial ID");
        // Parent links point only to earlier nodes and are never mutated.
        // Validation completes before any state is changed.
        nodes_[id] = SpatialNode(id, parent, kind, name);
        insertionOrder_ ~= id;
    }

    /// Missing and default states are explicit, not disguised as a valid site.
    bool tryGet(BimSpatialId id, out SpatialNode result) {
        if (!id.isAssigned) return false;
        auto found = id in nodes_;
        if (found is null) return false;
        result = *found;
        return true;
    }

    /// Independent ordered array of immediate child snapshots, not a view of
    /// the aggregate. Unknown and unassigned parent IDs are rejected.
    SpatialNode[] childrenOf(BimSpatialId parent) {
        enforce(parent.isAssigned && (parent in nodes_) !is null, "Unknown BIM parent");
        SpatialNode[] result;
        foreach (id; insertionOrder_) {
            auto node = nodes_[id];
            if (node.parent_ == parent) result ~= node;
        }
        return result;
    }
}

unittest {
    import std.exception : assertThrown;
    static assert(!is(BimProjectId == BimSpatialId));
    static assert(!__traits(compiles, { BimProjectId p; BimSpatialId s; s = p; }));
    auto pid = BimProjectId.fromValue("0001");
    auto site = BimSpatialId.fromValue("SITE");
    auto building = BimSpatialId.fromValue("0001");
    auto building2 = BimSpatialId.fromValue("1");
    auto storey = BimSpatialId.fromValue("L-0");
    auto room = BimSpatialId.fromValue("R-101");
    auto missing = BimSpatialId.fromValue("missing");

    assertThrown(new BimProject(BimProjectId.init, "Project"));
    assertThrown(new BimProject(pid, "   "));
    auto project = new BimProject(pid, "Project");
    assert(project.id.value == "0001" && !project.siteId.isAssigned);
    assert(project.size == 0);
    assertThrown(project.addBuilding(site, building, "Building"));
    assertThrown(project.addSite(BimSpatialId.init, "Site"));
    assertThrown(project.addSite(site, ""));
    assert(project.size == 0 && !project.siteId.isAssigned);

    project.addSite(site, "Site");
    assert(project.siteId == site);
    assertThrown(project.addSite(building, "Other site"));
    project.addBuilding(site, building, "Building 1");
    project.addBuilding(site, building2, "Building 2");
    project.addStorey(building, storey, "Ground");
    project.addSpace(storey, room, "Office");
    assert(project.size == 5);
    assertThrown(project.addBuilding(site, building, "Duplicate"));
    assertThrown(project.addStorey(site, missing, "Wrong parent"));
    assertThrown(project.addSpace(building, missing, "Wrong parent"));
    assertThrown(project.addSpace(room, missing, "A space cannot contain a space"));
    assertThrown(project.addStorey(missing, BimSpatialId.fromValue("new"), "Missing parent"));
    assertThrown(project.addStorey(building, building, "Self reference"));
    assertThrown(project.addSpace(storey, BimSpatialId.init, "Missing ID"));
    assert(project.size == 5);

    SpatialNode found;
    assert(project.tryGet(room, found));
    assert(found.kind == SpatialKind.space && found.parentId == storey);
    assert(found.name == "Office");
    auto changed = found.id;
    changed.value("other");
    assert(project.tryGet(room, found) && found.id == room);
    assert(!project.tryGet(missing, found) && !found.isAssigned);
    assertThrown(found.kind());
    assert(!project.tryGet(BimSpatialId.init, found));
    assert(project.tryGet(site, found) && !found.parentId.isAssigned);
    auto children = project.childrenOf(site);
    assert(children.length == 2 && children[0].id == building && children[1].id == building2);
    children[0] = SpatialNode.init;
    assert(project.childrenOf(site)[0].id == building);
    assert(project.childrenOf(room).length == 0);
    assertThrown(project.childrenOf(missing));
}
