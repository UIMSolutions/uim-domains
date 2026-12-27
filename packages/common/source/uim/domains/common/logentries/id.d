module uim.domains.common.logentries.id;

import uim.domains.domain;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

alias LogEntryId = StringId!"LogEntry";
mixin(stringIdFunctions("LogEntryId"));
unittest {
    mixin(testStringId("LogEntryId"));
}