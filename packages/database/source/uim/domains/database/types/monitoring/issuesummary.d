/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Werte der Überwachung: Traces von Anweisungen, Messpunkte, Empfehlungen und Zusammenfassungen von Problemen.
module uim.domains.database.types.monitoring.issuesummary;

import uim.domains.database.types.monitoring.issuegroup : IssueGroup;

@safe:

/// Lesbare Zusammenfassung aus dem Trace.
struct IssueSummary {
    string generatedAt, from, until;
    size_t errors, expensive, violations;
    IssueGroup[] groups;
    string rootCause, resolution;
    string text;
}
