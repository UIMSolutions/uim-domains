/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.database.types.columndef;

import uim.domains.database;

import uim.core.mixins.version_ : ShowModule;
mixin(ShowModule!());

@safe:
struct ColumnDef {
    string name;
    ColumnType type;
}
