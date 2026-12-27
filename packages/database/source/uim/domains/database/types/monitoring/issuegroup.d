/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Werte der Überwachung: Traces von Anweisungen, Messpunkte, Empfehlungen und Zusammenfassungen von Problemen.
module uim.domains.database.types.monitoring.issuegroup;

import uim.domains.database.enumerations.cloud;

@safe:

/// Gruppe gleichartiger Fehler.
struct IssueGroup {
    string pattern;
    size_t count;
    string firstSeen, lastSeen;
    string example;
    string[] users;
    string cause, resolution;
}

