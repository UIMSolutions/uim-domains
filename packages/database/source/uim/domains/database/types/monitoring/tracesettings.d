/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Werte der Überwachung: Traces von Anweisungen, Messpunkte, Empfehlungen und Zusammenfassungen von Problemen.
module uim.domains.database.types.monitoring.tracesettings;

import uim.domains.database.enumerations.cloud;

@safe:

/// Was der SQL-Trace eines Mandanten aufzeichnet.
struct TraceSettings {
    bool sqlTrace; // alle Anweisungen
    bool traceErrors = true; // fehlgeschlagene Anweisungen
    size_t expensiveThresholdMs = 1000; // teure Anweisungen ab dieser Dauer; 0: aus
    size_t maxEntries = 2000;
}
