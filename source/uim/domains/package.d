/*********************************************************************************************************
*	Copyright: © 2015-2023 Ozan Nurettin Süel (Sicherheitsschmiede)                                        *
*	License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.  *
*	Authors: Ozan Nurettin Süel (Sicherheitsschmiede)                                                      *
**********************************************************************************************************/
/// Public entry point. Use a qualified domain alias to avoid collisions between
/// domain-specific names (e.g. PolicyId, GroupId and RoleId).
module uim.domains;

public import domainBase = uim.domains.domain;
public import auditlogDomain = uim.domains.auditlog;
public import bimDomain = uim.domains.bim;
public import authenticationDomain = uim.domains.authentication;
public import authorizationDomain = uim.domains.authorization;
public import commonDomain = uim.domains.common;
public import connectivityDomain = uim.domains.connectivity;
public import databaseDomain = uim.domains.database;
public import directoryDomain = uim.domains.directory;
public import documentsDomain = uim.domains.documents;
public import eventsDomain = uim.domains.events;
public import loggingDomain = uim.domains.logging;
public import managementDomain = uim.domains.management;
public import monitoringDomain = uim.domains.monitoring;
public import portalDomain = uim.domains.portal;
public import trustDomain = uim.domains.trust;

