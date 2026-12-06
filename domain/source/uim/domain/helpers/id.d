module uim.domain.helpers.id;

import uim.domain;

/// A new random resource id.
string newResourceId() @trusted {
  return randomUUID().toString;
}
