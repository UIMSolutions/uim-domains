// SPDX-License-Identifier: Apache-2.0
// Copyright © 2018-2026 Ozan Nurettin Süel
// Migrated from uim-base/bim; see the migration document.
module uim.domains.bim.geometry;

import std.exception : enforce;
import std.math : isFinite, PI;
import uim.foundation.types.units.quantity : Quantity;
import uim.foundation.types.units.unit : Meter;

/// The existing Foundation quantity, not a second length/unit type.
alias MeterQuantity = Quantity!Meter;

private bool positiveFinite(double value) @safe {
    return isFinite(value) && value > 0;
}

private double checkedMeasure(real value) @safe {
    double converted = cast(double)value;
    enforce(isFinite(value) && positiveFinite(converted),
        "Geometry measure is not representable as a positive finite double");
    return converted;
}

private double meters(MeterQuantity quantity) {
    // Foundation's default quantity is a fixed six-decimal coefficient.
    static assert(MeterQuantity.Value.scale == 6);
    return cast(double)quantity.value.raw / 1_000_000.0;
}

/// Axis-aligned bounds with meter coordinates in an explicitly local frame.
/// Degenerate extents are permitted; nonfinite or inverted bounds are not.
struct Bounds3 {
    private double[3] lower_;
    private double[3] upper_;

    this(double[3] lowerMeters, double[3] upperMeters) @safe {
        lower_ = lowerMeters;
        upper_ = upperMeters;
        enforce(isValid, "Invalid or unrepresentable bounding box");
    }

    bool isValid() const @safe {
        foreach (i; 0 .. 3) {
            if (!isFinite(lower_[i]) || !isFinite(upper_[i]) ||
                upper_[i] < lower_[i] || !isFinite(upper_[i] - lower_[i]))
                return false;
        }
        return true;
    }

    private void requireValid() const @safe {
        enforce(isValid, "Uninitialized bounding box");
    }

    double[3] minMeters() const @safe {
        requireValid();
        return lower_;
    }

    double[3] maxMeters() const @safe {
        requireValid();
        return upper_;
    }

    double widthMeters() const @safe {
        requireValid();
        return upper_[0] - lower_[0];
    }

    double depthMeters() const @safe {
        requireValid();
        return upper_[1] - lower_[1];
    }

    double heightMeters() const @safe {
        requireValid();
        return upper_[2] - lower_[2];
    }
}

/// Local rectangular solid at the origin. No implicit placement or rotation.
/// Geometry calculations are floating point, not exact commercial quantities.
struct BoxGeometry {
    private double width_, depth_, height_, volume_, surface_;

    this(double widthMeters, double depthMeters, double heightMeters) @safe {
        enforce(positiveFinite(widthMeters) && positiveFinite(depthMeters) &&
            positiveFinite(heightMeters), "Box dimensions must be positive and finite");
        width_ = widthMeters;
        depth_ = depthMeters;
        height_ = heightMeters;
        real w = width_, d = depth_, h = height_;
        volume_ = checkedMeasure(w * d * h);
        surface_ = checkedMeasure(2 * (w * d + w * h + d * h));
    }

    this(MeterQuantity width, MeterQuantity depth, MeterQuantity height) {
        this(meters(width), meters(depth), meters(height));
    }

    bool isValid() const @safe {
        return positiveFinite(width_) && positiveFinite(depth_) &&
            positiveFinite(height_) && positiveFinite(volume_) && positiveFinite(surface_);
    }

    private void requireValid() const @safe {
        enforce(isValid, "Uninitialized box geometry");
    }

    double widthMeters() const @safe { requireValid(); return width_; }
    double depthMeters() const @safe { requireValid(); return depth_; }
    double heightMeters() const @safe { requireValid(); return height_; }
    double volumeCubicMeters() const @safe { requireValid(); return volume_; }
    double surfaceSquareMeters() const @safe { requireValid(); return surface_; }

    Bounds3 bounds() const @safe {
        requireValid();
        return Bounds3([0.0, 0.0, 0.0], [width_, depth_, height_]);
    }
}

/// Local vertical circular cylinder centered on the z axis, base at z=0.
struct CylinderGeometry {
    private double radius_, height_, volume_, surface_;

    this(double radiusMeters, double heightMeters) @safe {
        enforce(positiveFinite(radiusMeters) && positiveFinite(heightMeters) &&
            isFinite(radiusMeters * 2), "Cylinder dimensions must be positive, finite and representable");
        radius_ = radiusMeters;
        height_ = heightMeters;
        real r = radius_, h = height_;
        volume_ = checkedMeasure(PI * r * r * h);
        surface_ = checkedMeasure(2 * PI * r * (r + h));
    }

    this(MeterQuantity radius, MeterQuantity height) {
        this(meters(radius), meters(height));
    }

    bool isValid() const @safe {
        return positiveFinite(radius_) && positiveFinite(height_) &&
            isFinite(radius_ * 2) && positiveFinite(volume_) && positiveFinite(surface_);
    }

    private void requireValid() const @safe {
        enforce(isValid, "Uninitialized cylinder geometry");
    }

    double radiusMeters() const @safe { requireValid(); return radius_; }
    double heightMeters() const @safe { requireValid(); return height_; }
    double volumeCubicMeters() const @safe { requireValid(); return volume_; }
    double surfaceSquareMeters() const @safe { requireValid(); return surface_; }

    Bounds3 bounds() const @safe {
        requireValid();
        return Bounds3([-radius_, -radius_, 0.0], [radius_, radius_, height_]);
    }
}

unittest {
    import std.math : abs;
    import std.exception : assertThrown;
    auto box = BoxGeometry(2.0, 3.0, 4.0);
    assert(box.isValid && box.volumeCubicMeters == 24.0);
    assert(box.surfaceSquareMeters == 52.0);
    assert(box.bounds.widthMeters == 2.0 && box.bounds.depthMeters == 3.0);
    assert(box.bounds.heightMeters == 4.0);
    assert(box.bounds.minMeters == [0.0, 0.0, 0.0]);
    assert(box.bounds.maxMeters == [2.0, 3.0, 4.0]);
    auto cylinder = CylinderGeometry(2.0, 3.0);
    assert(abs(cylinder.volumeCubicMeters - 12 * PI) < 1e-12);
    assert(abs(cylinder.surfaceSquareMeters - 20 * PI) < 1e-12);
    assert(cylinder.bounds.minMeters == [-2.0, -2.0, 0.0]);
    assert(cylinder.bounds.widthMeters == 4.0);
    assert(cylinder.bounds.heightMeters == 3.0);

    auto metricBox = BoxGeometry(MeterQuantity.parse("2"), MeterQuantity.parse("3"),
        MeterQuantity.parse("4"));
    assert(metricBox.volumeCubicMeters == box.volumeCubicMeters);
    auto metricCylinder = CylinderGeometry(MeterQuantity.parse("2"), MeterQuantity.parse("3"));
    assert(metricCylinder.volumeCubicMeters == cylinder.volumeCubicMeters);
    assertThrown(BoxGeometry(MeterQuantity.init, MeterQuantity.parse("3"), MeterQuantity.parse("4")));

    assert(!BoxGeometry.init.isValid && !CylinderGeometry.init.isValid && !Bounds3.init.isValid);
    assertThrown(BoxGeometry.init.volumeCubicMeters());
    assertThrown(CylinderGeometry.init.bounds());
    assertThrown(Bounds3.init.minMeters());
    assertThrown(BoxGeometry(0.0, 1.0, 1.0));
    assertThrown(BoxGeometry(-1.0, 2.0, 3.0));
    assertThrown(BoxGeometry(double.nan, 2.0, 3.0));
    assertThrown(BoxGeometry(double.infinity, 2.0, 3.0));
    assertThrown(BoxGeometry(double.max, 2.0, 3.0));
    assertThrown(BoxGeometry(1e-200, 1e-200, 1e-200));
    assertThrown(CylinderGeometry(0.0, 1.0));
    assertThrown(CylinderGeometry(1.0, -1.0));
    assertThrown(CylinderGeometry(1.0, double.nan));
    assertThrown(CylinderGeometry(double.max, 1.0));
    assertThrown(CylinderGeometry(1e-200, 1e-200));
    assertThrown(Bounds3([1.0, 0, 0], [0.0, 1, 1]));
    assertThrown(Bounds3([double.nan, 0, 0], [1.0, 1, 1]));
    assertThrown(Bounds3([-double.max, 0, 0], [double.max, 1, 1]));
    auto point = Bounds3([1.0, -2, 3], [1.0, -2, 3]);
    assert(point.isValid && point.widthMeters == 0.0);
    auto snapshot = point.minMeters;
    snapshot[0] = 100;
    assert(point.minMeters[0] == 1.0);
}
