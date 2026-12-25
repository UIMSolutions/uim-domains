/*********************************************************************************************************
*	Copyright: © 2015-2023 Ozan Nurettin Süel (Sicherheitsschmiede)                                        *
*	License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.  *
*	Authors: Ozan Nurettin Süel (Sicherheitsschmiede)                                                      *
**********************************************************************************************************/
module uim.domains.models.tools.objclasses;

import uim.domains.domain;

/* DOOPObjclass objclassOf(DOOPModel myModel, UUID id) {
  if (myModel) {
    if (auto classes = myModel.objclasses) {
      return classes.entity(id);
  }}
  return null;
}

DOOPObjclass objclassOf(DOOPModel myModel, string idOrName) {
  if (myModel) {
    if (auto classes = myModel.objclasses) {
      return classes.entity(idOrName);
  }}
  return null;
}

DOOPObjclass objclassOf(DOOPModel myModel, UUID id, string idOrName) {
  if (myModel) {
    if (auto classes = myModel.objclasses) {
      if (auto found = classes.entity(id)) return found;
      if (auto found = classes.entity(idOrName)) return found;
  }}
  return null;
} */