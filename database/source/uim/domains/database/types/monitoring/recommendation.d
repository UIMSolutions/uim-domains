/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Werte der Überwachung: Traces von Anweisungen, Messpunkte, Empfehlungen und Zusammenfassungen von Problemen.
module uim.domains.database.types.monitoring.recommendation;

import uim.domains.database.enumerations.cloud;

@safe:

/// Empfehlung eines Advisors.
struct Recommendation {
    string id;
    AdvisorKind advisor;
    Severity severity = Severity.info;
    string target; // Tabelle, Spalte oder Instanz
    string title;
    string detail;
    string action; // ausführbare Anweisung oder Handlungsanweisung
    bool executable; // action ist eine SQL-Anweisung
    double benefit = 0; // geschätzter Nutzen 0..1 für die Sortierung
    string createdAt;
}
