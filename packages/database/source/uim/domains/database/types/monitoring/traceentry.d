/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Werte der Überwachung: Traces von Anweisungen, Messpunkte, Empfehlungen und Zusammenfassungen von Problemen.
module uim.domains.database.types.monitoring.traceentry;

import uim.domains.database.enumerations.cloud;

@safe:

/// Ein Eintrag im Trace.
struct TraceEntry {
    ulong id;
    string time; // ISO, UTC
    string user;
    string kind; // sql, expensive, error, violation
    string statement; // gekürzt
    string verb; // SELECT, INSERT, ...
    string[] tables;
    double durationMs = 0;
    size_t rows;
    long affected;
    string error;
    string workloadClass;
}
