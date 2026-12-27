/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Werte der Überwachung: Traces von Anweisungen, Messpunkte, Empfehlungen und Zusammenfassungen von Problemen.
module uim.domains.database.types.monitoring.tableaccess;

import uim.domains.database.enumerations.cloud;

@safe:

/// Zugriffe auf eine Tabelle seit dem Start.
struct TableAccess {
    string table;
    size_t reads, writes;
    size_t filters; // Anweisungen mit WHERE auf der Tabelle
    string[] filterColumns; // in WHERE verwendete Spalten (eindeutig)
    string lastAccess;
}
