/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Werte der Überwachung: Traces von Anweisungen, Messpunkte, Empfehlungen und Zusammenfassungen von Problemen.
module uim.domains.database.types.monitoring.metricaample;

import uim.domains.database.enumerations.cloud;

@safe:

/// Messpunkt eines Mandanten (bzw. der ganzen Instanz) in einem Intervall.
struct MetricSample {
    string time;
    size_t statements, errors, expensive;
    double avgMs = 0, maxMs = 0;
    size_t tables, rows;
    ulong memoryBytes; // geschätzte Größe der Spalten
    double cpuPercent = 0; // des Serverprozesses
    ulong residentBytes; // des Serverprozesses
    size_t reads, writes;
}
