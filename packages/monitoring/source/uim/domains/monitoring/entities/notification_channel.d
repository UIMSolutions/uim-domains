/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.monitoring.entities.notification_channel;

import uim.domains.monitoring.entities.base;
import uim.domains.monitoring.enumerations;
import uim.domains.monitoring.types;

@safe:

/// Where alerts are delivered.
struct NotificationChannel {
  mixin TenantScoped!NotificationChannelId;

  string name;
  string description;
  ChannelType channelType = ChannelType.email;
  ChannelState state = ChannelState.active;
  /// email
  string[] emailRecipients;
  string emailSubjectPrefix = "[Monitoring]";
  /// webhook / slack
  string url;
  /// webhook: HMAC-SHA256 signing secret (write-only, masked on read)
  string secret;
  string slackChannel;
  /// Only alerts of at least this severity are delivered.
  AlertSeverity minSeverity = AlertSeverity.warning;

  // runtime
  long lastDeliveryAt;
  string lastError;
}
