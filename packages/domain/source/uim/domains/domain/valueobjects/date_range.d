// SPDX-License-Identifier: Apache-2.0
module uim.domains.domain.valueobjects.date_range;

import std.datetime.date : Date;
import uim.foundation.core.option : Option;

/// Closed calendar-date interval [start, end], both boundaries inclusive.
/// No timezone, time-of-day or business-calendar assumptions.
/// Default construction is invalid; a single-day interval is valid.
struct DateRange {
    private Date start_;
    private Date end_;
    private bool initialized;

    this(Date start, Date end) {
        if (end < start)
            throw new Exception("Date range end precedes start");
        start_ = start;
        end_ = end;
        initialized = true;
    }

    bool isValid() const pure nothrow @nogc { return initialized; }

    private void requireValid() const {
        if (!isValid) throw new Exception("Uninitialized date range");
    }

    Date start() const { requireValid(); return start_; }
    Date end() const { requireValid(); return end_; }

    bool contains(Date date) const {
        requireValid();
        return start_ <= date && date <= end_;
    }

    bool overlaps(const DateRange other) const {
        requireValid();
        other.requireValid();
        return start_ <= other.end_ && other.start_ <= end_;
    }

    /// Missing intersection is represented explicitly, not by an invalid range.
    Option!DateRange intersection(const DateRange other) const {
        if (!overlaps(other)) return Option!DateRange.none();
        return Option!DateRange.some(DateRange(
            start_ > other.start_ ? start_ : other.start_,
            end_ < other.end_ ? end_ : other.end_));
    }

    bool opEquals(const DateRange other) const {
        if (initialized != other.initialized) return false;
        return !initialized || (start_ == other.start_ && end_ == other.end_);
    }
}
///
unittest {
    import std.exception : assertThrown;
    auto first = Date(2028, 2, 28);
    auto leap = Date(2028, 2, 29);
    auto last = Date(2028, 3, 1);
    auto period = DateRange(first, last);
    assert(period.isValid && period.start == first && period.end == last);
    assert(period.contains(first) && period.contains(leap) && period.contains(last));
    assert(!period.contains(Date(2028, 3, 2)));
    auto single = DateRange(leap, leap);
    assert(single.contains(leap) && !single.contains(first));
    auto touching = DateRange(last, Date(2028, 3, 2));
    assert(period.overlaps(touching) && touching.overlaps(period));
    auto overlap = period.intersection(touching);
    assert(overlap.hasValue && overlap.get() == DateRange(last, last));
    auto disjoint = DateRange(Date(2028, 3, 2), Date(2028, 3, 3));
    assert(!period.overlaps(disjoint));
    assert(!period.intersection(disjoint).hasValue);
    assert(period.intersection(single).get() == single);
    assert(period == DateRange(first, last));
    assert(!DateRange.init.isValid);
    assert(DateRange.init != period);
    assertThrown!Exception(DateRange(last, first));
    assertThrown!Exception(DateRange.init.contains(first));
    assertThrown!Exception(period.overlaps(DateRange.init));
}
