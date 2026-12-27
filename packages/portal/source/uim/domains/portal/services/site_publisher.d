// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.portal.services.site_publisher;
// import uim.domains.portal.entities.site;
// import uim.domains.portal.types;
import uim.domains.portal;

mixin(ShowModule!());

@safe:
/// Domain service: validates whether a site is ready for publishing.
struct PublishValidationResult {
  bool valid;
  string[] errors;
}

PublishValidationResult validateForPublish(const ref Site site) {
  string[] errors;

  if (site.name.isEmpty)
    errors ~= "Site must have a name";
  if (site.pageIds.length == 0)
    errors ~= "Site must have at least one page";
  if (site.status == SiteStatus.archived)
    errors ~= "Cannot publish an archived site";

  return PublishValidationResult(errors.length == 0, errors);
}
