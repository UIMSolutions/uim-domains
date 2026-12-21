/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// An application of the mesh: publisher, subscriber or both, with the
/// topics it may publish to and subscribe to (patterns with wildcards; an
/// empty list allows every topic).
module uim.domains.events.entities.event_application;

import uim.domains.events;

mixin(ShowModule!());

@safe:

struct EventApplication {
  mixin TenantEntity!EventApplicationId;

  BrokerServiceId brokerServiceId;
  string name;
  string description;
  EventApplicationStatus status = EventApplicationStatus.registered;
  EventApplicationType applicationType = EventApplicationType.both;
  string applicationDomainId;
  string clientUsername;
  string clientProfile;
  string aclProfile;
  string version_;
  ProtocolType protocol = ProtocolType.smf;
  string[] publishTopics;
  string[] subscribeTopics;
  string webhookUrl;
  long maxConnections = 10;

  bool isUsable() const {
    return status == EventApplicationStatus.registered || status == EventApplicationStatus.active;
  }

  bool mayPublishTo(string topic) const {
    return isUsable && applicationType != EventApplicationType.subscriber && (publishTopics.length == 0
        || publishTopics.any!(p => topicMatches(p, topic)));
  }

  bool maySubscribeTo(string filter) const {
    return isUsable && applicationType != EventApplicationType.publisher && (subscribeTopics.length == 0
        || subscribeTopics.any!(p => p == filter || topicMatches(p, filter)));
  }

  void validate() const {
    requireName(name);
    requireMaxLength(description, maxDescriptionLength, "description");
    requireMaxLength(applicationDomainId, 200, "applicationDomainId");
    requireMaxLength(clientUsername, 189, "clientUsername");
    requireMaxLength(clientProfile, 32, "clientProfile");
    requireMaxLength(aclProfile, 32, "aclProfile");
    requireMaxLength(version_, 50, "version");
    foreach (p; publishTopics)
      requireTopicFilter(p, "publishTopics");
    foreach (p; subscribeTopics)
      requireTopicFilter(p, "subscribeTopics");
    requireAddress(webhookUrl, ["http", "https"], "webhookUrl");
    requireRange(maxConnections, 0, 1_000_000, "maxConnections");
  }
}

///
unittest {
  EventApplication a;
  a.name = "shop";
  a.publishTopics = ["orders/>"];
  a.validate();
  assert(a.mayPublishTo("orders/eu/created") && !a.mayPublishTo("invoices/created") && a.maySubscribeTo("x/>"));
  a.subscribeTopics = ["orders/>"];
  assert(a.maySubscribeTo("orders/*/created") && a.maySubscribeTo("orders/>") && !a.maySubscribeTo("invoices/>"));
  a.applicationType = EventApplicationType.subscriber;
  assert(!a.mayPublishTo("orders/eu/created"));
  a.applicationType = EventApplicationType.both;
  a.status = EventApplicationStatus.suspended;
  assert(!a.mayPublishTo("orders/eu/created"));
}
