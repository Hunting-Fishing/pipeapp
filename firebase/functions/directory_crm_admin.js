"use strict";

const crypto = require("node:crypto");
const {defineSecret} = require("firebase-functions/params");
const {HttpsError} = require("firebase-functions/v2/https");
const {enforceUserRateLimit} = require("./abuse_rate_limit");
const {
  AdministratorAuthorizationError,
  requireAdministrator,
} = require("./administrator_authorization");
const {AccountSecurityError} = require("./account_security");

const DIRECTORY_CRM_SUPABASE_URL_NAME = "DIRECTORY_CRM_SUPABASE_URL";
const DIRECTORY_CRM_SUPABASE_SERVICE_ROLE_KEY_NAME =
  "DIRECTORY_CRM_SUPABASE_SERVICE_ROLE_KEY";

const directoryCrmSupabaseUrl = defineSecret(
    DIRECTORY_CRM_SUPABASE_URL_NAME,
);
const directoryCrmSupabaseServiceRoleKey = defineSecret(
    DIRECTORY_CRM_SUPABASE_SERVICE_ROLE_KEY_NAME,
);
const directoryCrmSecretBindings = Object.freeze([
  directoryCrmSupabaseUrl,
  directoryCrmSupabaseServiceRoleKey,
]);

const DIRECTORY_CRM_RPC = Object.freeze({
  dashboard: "directory_crm_admin_dashboard",
  upsertProspect: "directory_crm_upsert_prospect",
  appendOutreachEvent: "directory_crm_append_outreach_event",
  updateProspectStatus: "directory_crm_update_prospect_status",
});

const DEFAULT_DIRECTORY_CRM_LIMIT = 50;
const MAX_DIRECTORY_CRM_LIMIT = 100;
const MAX_RPC_RESPONSE_BYTES = 2 * 1024 * 1024;
const RPC_TIMEOUT_MILLIS = 12 * 1000;
const READ_RATE_LIMIT_PER_HOUR = 120;

const SOURCE_TYPES = new Set([
  "website",
  "phonebook",
  "scanned_phonebook",
  "spreadsheet",
  "api",
  "manual",
  "other",
]);
const LIFECYCLE_STATUSES = new Set([
  "discovered",
  "research_pending",
  "ready_for_review",
  "contact_eligible",
  "contacted",
  "response_received",
  "claim_pending",
  "claimed",
  "converted",
  "archived",
]);
const OUTREACH_STATUSES = new Set([
  "planned",
  "blocked",
  "contact_attempted",
  "provider_accepted",
  "delivered",
  "response_received",
  "failed",
  "bounced",
  "complained",
  "unsubscribed",
  "cancelled",
]);
const OUTREACH_EVENT_TYPES = new Set([
  "planned",
  "blocked",
  "contact_attempted",
  "provider_accepted",
  "delivered",
  "response_received",
  "failed",
  "bounced",
  "complained",
  "unsubscribed",
  "note",
]);
const OUTREACH_CHANNELS = new Set([
  "email",
  "sms",
  "phone",
  "contact_form",
  "postal_mail",
  "in_person",
  "other",
]);
const CONSENT_BASES = new Set([
  "unknown",
  "express_consent",
  "implied_existing_business_relationship",
  "implied_existing_non_business_relationship",
  "implied_conspicuous_publication",
  "implied_voluntary_disclosure",
  "transactional_or_exempt",
  "not_applicable",
]);
const UUID_PATTERN =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/iu;

function invalidArgument(message) {
  return new HttpsError("invalid-argument", message);
}

function isPlainObject(value) {
  if (!value || typeof value !== "object" || Array.isArray(value)) return false;
  const prototype = Object.getPrototypeOf(value);
  return prototype === Object.prototype || prototype === null;
}

function inputObject(value, label = "Request data") {
  if (!isPlainObject(value)) {
    throw invalidArgument(`${label} must be an object.`);
  }
  return value;
}

function assertAllowedKeys(value, allowed, label = "Request data") {
  for (const key of Object.keys(value)) {
    if (!allowed.has(key)) {
      throw invalidArgument(`${label} contains unsupported field: ${key}.`);
    }
  }
}

function normalizedString(value, field, options = {}) {
  const required = options.required === true;
  if (value == null) {
    if (required) throw invalidArgument(`${field} is required.`);
    return null;
  }
  if (typeof value !== "string") {
    throw invalidArgument(`${field} must be a string.`);
  }
  const text = (options.preserveWhitespace ? value.trim() :
    value.trim().replace(/\s+/gu, " "));
  if (!text) {
    if (required) throw invalidArgument(`${field} is required.`);
    return null;
  }
  const minimum = Number.isInteger(options.min) ? options.min : 1;
  const maximum = Number.isInteger(options.max) ? options.max : 500;
  if (text.length < minimum || text.length > maximum) {
    const range = minimum > 1 ? ` between ${minimum} and ${maximum}` :
      ` no longer than ${maximum}`;
    throw invalidArgument(`${field} must be${range} characters.`);
  }
  return text;
}

function optionalEnum(value, field, allowed) {
  const text = normalizedString(value, field, {max: 80});
  if (text == null) return null;
  if (!allowed.has(text)) {
    throw invalidArgument(`${field} is not supported.`);
  }
  return text;
}

function requiredEnum(value, field, allowed) {
  const text = normalizedString(value, field, {required: true, max: 80});
  if (!allowed.has(text)) {
    throw invalidArgument(`${field} is not supported.`);
  }
  return text;
}

function optionalUuid(value, field) {
  const text = normalizedString(value, field, {max: 64});
  if (text == null) return null;
  if (!UUID_PATTERN.test(text)) {
    throw invalidArgument(`${field} must be a UUID.`);
  }
  return text.toLowerCase();
}

function requiredUuid(value, field) {
  const text = optionalUuid(value, field);
  if (!text) throw invalidArgument(`${field} is required.`);
  return text;
}

function optionalWebUrl(value, field, options = {}) {
  const text = normalizedString(value, field, {max: 2048});
  if (text == null) return null;
  let url;
  try {
    url = new URL(text);
  } catch (_) {
    throw invalidArgument(`${field} must be a valid web URL.`);
  }
  const protocols = options.httpsOnly ? new Set(["https:"]) :
    new Set(["http:", "https:"]);
  if (!protocols.has(url.protocol) || url.username || url.password ||
      !url.hostname) {
    throw invalidArgument(`${field} must be a valid web URL.`);
  }
  return url.toString();
}

function optionalEmail(value) {
  const email = normalizedString(value, "email", {max: 254});
  if (email == null) return null;
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/u.test(email)) {
    throw invalidArgument("email must be a valid email address.");
  }
  return email.toLowerCase();
}

function optionalPhone(value) {
  const phone = normalizedString(value, "phone", {max: 40});
  if (phone == null) return null;
  if (!/^[+()\-\s.0-9ext]+$/iu.test(phone)) {
    throw invalidArgument("phone contains unsupported characters.");
  }
  const digitCount = (phone.match(/[0-9]/gu) || []).length;
  if (digitCount < 7 || digitCount > 20) {
    throw invalidArgument("phone must contain between 7 and 20 digits.");
  }
  return phone;
}

function optionalCountryCode(value) {
  const countryCode = normalizedString(value, "countryCode", {max: 2});
  if (countryCode == null) return null;
  if (!/^[A-Za-z]{2}$/u.test(countryCode)) {
    throw invalidArgument("countryCode must be a two-letter code.");
  }
  return countryCode.toUpperCase();
}

function optionalBoolean(value, field, defaultValue = false) {
  if (value == null) return defaultValue;
  if (typeof value !== "boolean") {
    throw invalidArgument(`${field} must be boolean.`);
  }
  return value;
}

function optionalPageNumber(value) {
  if (value == null) return null;
  if (!Number.isSafeInteger(value) || value < 1 || value > 1000000) {
    throw invalidArgument("sourcePage must be an integer from 1 to 1000000.");
  }
  return value;
}

function isoTimestamp(value, field, options = {}) {
  const text = normalizedString(value, field, {
    required: options.required === true,
    max: 64,
  });
  if (text == null) return null;
  const millis = Date.parse(text);
  if (!Number.isFinite(millis)) {
    throw invalidArgument(`${field} must be an ISO-8601 timestamp.`);
  }
  const nowMillis = Number.isFinite(options.nowMillis) ?
    Number(options.nowMillis) : Date.now();
  if (millis < Date.UTC(1900, 0, 1) ||
      millis > nowMillis + 5 * 60 * 1000) {
    throw invalidArgument(`${field} is outside the accepted time range.`);
  }
  return new Date(millis).toISOString();
}

function directoryCrmLimit(value) {
  if (value == null) return DEFAULT_DIRECTORY_CRM_LIMIT;
  if (!Number.isSafeInteger(value) || value < 1 ||
      value > MAX_DIRECTORY_CRM_LIMIT) {
    throw invalidArgument(
        `limit must be an integer from 1 to ${MAX_DIRECTORY_CRM_LIMIT}.`,
    );
  }
  return value;
}

function cursorInput(value, nowMillis) {
  if (value == null) return null;
  const cursor = inputObject(value, "cursor");
  assertAllowedKeys(cursor, new Set(["updatedAt", "id"]), "cursor");
  return {
    updatedAt: isoTimestamp(cursor.updatedAt, "cursor.updatedAt", {
      required: true,
      nowMillis,
    }),
    id: requiredUuid(cursor.id, "cursor.id"),
  };
}

function validateDashboardInput(data, nowMillis = Date.now()) {
  const value = inputObject(data || {});
  assertAllowedKeys(value, new Set([
    "query",
    "lifecycleStatus",
    "outreachStatus",
    "limit",
    "cursor",
  ]));
  return {
    query: normalizedString(value.query, "query", {max: 160}),
    lifecycleStatus: optionalEnum(
        value.lifecycleStatus,
        "lifecycleStatus",
        LIFECYCLE_STATUSES,
    ),
    outreachStatus: optionalEnum(
        value.outreachStatus,
        "outreachStatus",
        OUTREACH_STATUSES,
    ),
    limit: directoryCrmLimit(value.limit),
    cursor: cursorInput(value.cursor, nowMillis),
  };
}

function validateProspectInput(data, nowMillis = Date.now()) {
  const value = inputObject(data);
  assertAllowedKeys(value, new Set([
    "prospectId",
    "companyName",
    "phone",
    "email",
    "website",
    "city",
    "region",
    "countryCode",
    "serviceSummary",
    "sourceType",
    "sourceUrl",
    "sourcePage",
    "sourceEdition",
    "notes",
    "consentBasis",
    "consentEvidenceUrl",
    "consentObservedAt",
    "noSolicitationNotice",
  ]));
  const consentBasis = optionalEnum(
      value.consentBasis,
      "consentBasis",
      CONSENT_BASES,
  );
  const consentEvidenceUrl = optionalWebUrl(
      value.consentEvidenceUrl,
      "consentEvidenceUrl",
      {httpsOnly: true},
  );
  const consentObservedAt = isoTimestamp(
      value.consentObservedAt,
      "consentObservedAt",
      {nowMillis},
  );
  return {
    prospectId: optionalUuid(value.prospectId, "prospectId"),
    companyName: normalizedString(value.companyName, "companyName", {
      required: true,
      min: 2,
      max: 300,
    }),
    phone: optionalPhone(value.phone),
    email: optionalEmail(value.email),
    website: optionalWebUrl(value.website, "website"),
    city: normalizedString(value.city, "city", {max: 160}),
    region: normalizedString(value.region, "region", {max: 160}),
    countryCode: optionalCountryCode(value.countryCode),
    serviceSummary: normalizedString(
        value.serviceSummary,
        "serviceSummary",
        {max: 2000, preserveWhitespace: true},
    ),
    sourceType: requiredEnum(value.sourceType, "sourceType", SOURCE_TYPES),
    sourceUrl: optionalWebUrl(value.sourceUrl, "sourceUrl"),
    sourcePage: optionalPageNumber(value.sourcePage),
    sourceEdition: normalizedString(
        value.sourceEdition,
        "sourceEdition",
        {max: 160},
    ),
    notes: normalizedString(value.notes, "notes", {
      max: 4000,
      preserveWhitespace: true,
    }),
    consentBasis,
    consentEvidenceUrl,
    consentObservedAt,
    noSolicitationNotice: optionalBoolean(
        value.noSolicitationNotice,
        "noSolicitationNotice",
    ),
  };
}

function validateOutreachInput(data, nowMillis = Date.now()) {
  const value = inputObject(data);
  assertAllowedKeys(value, new Set([
    "companyId",
    "eventType",
    "channel",
    "occurredAt",
    "notes",
    "contactId",
  ]));
  const eventType = requiredEnum(
      value.eventType,
      "eventType",
      OUTREACH_EVENT_TYPES,
  );
  const notes = normalizedString(value.notes, "notes", {
    max: 4000,
    preserveWhitespace: true,
  });
  if (eventType === "response_received" && !notes) {
    throw invalidArgument(
        "notes are required when recording a company response.",
    );
  }
  return {
    companyId: requiredUuid(value.companyId, "companyId"),
    eventType,
    channel: requiredEnum(value.channel, "channel", OUTREACH_CHANNELS),
    occurredAt: isoTimestamp(value.occurredAt, "occurredAt", {
      required: true,
      nowMillis,
    }),
    notes,
    contactId: optionalUuid(value.contactId, "contactId"),
  };
}

function validateStatusInput(data) {
  const value = inputObject(data);
  assertAllowedKeys(value, new Set([
    "companyId",
    "lifecycleStatus",
    "notes",
  ]));
  const lifecycleStatus = requiredEnum(
      value.lifecycleStatus,
      "lifecycleStatus",
      LIFECYCLE_STATUSES,
  );
  const notes = normalizedString(value.notes, "notes", {
    min: 10,
    max: 1000,
    preserveWhitespace: true,
  });
  return {
    companyId: requiredUuid(value.companyId, "companyId"),
    lifecycleStatus,
    notes: notes ||
      `Administrator updated company lifecycle status to ${lifecycleStatus}.`,
  };
}

function stableHash(value) {
  return crypto.createHash("sha256").update(JSON.stringify(value)).digest("hex");
}

function stableRequestId(kind, actorUid, value) {
  return `firebase-${kind}-${stableHash([actorUid, value]).slice(0, 48)}`;
}

function sourceIdentity(input) {
  return [
    input.sourceType,
    input.sourceUrl || "",
    input.sourceEdition || "",
    input.sourcePage || 0,
    input.companyName.toLocaleLowerCase("en-US"),
    (input.city || "").toLocaleLowerCase("en-US"),
    (input.region || "").toLocaleLowerCase("en-US"),
    input.countryCode || "",
    input.email || "",
    input.phone || "",
  ];
}

function sourceDisplayName(input) {
  if (input.sourceEdition) return input.sourceEdition;
  if (input.sourceUrl) {
    try {
      return new URL(input.sourceUrl).hostname;
    } catch (_) {
      // The URL is validated before this function; retain the safe fallback.
    }
  }
  return `${input.sourceType} administrator import`;
}

function buildProspectRpcInput(input, nowIso) {
  const identityHash = stableHash(sourceIdentity(input));
  const dedupeKey = `firebase-source-${identityHash}`;
  const sourceKey = `firebase-${input.sourceType}-${
    stableHash([input.sourceUrl, input.sourceEdition]).slice(0, 32)}`;
  const contacts = [];
  if (input.phone) {
    contacts.push({
      contactType: "phone",
      value: input.phone,
      isPrimary: true,
    });
  }
  if (input.email) {
    contacts.push({
      contactType: "email",
      value: input.email,
      isPrimary: input.phone == null,
    });
  }
  const consentEvidence = [];
  if (input.consentBasis || input.consentEvidenceUrl ||
      input.consentObservedAt || input.noSolicitationNotice) {
    consentEvidence.push({
      consentBasis: input.consentBasis || "unknown",
      evidenceUrl: input.consentEvidenceUrl,
      observedAt: input.consentObservedAt || nowIso,
      noSolicitationNotice: input.noSolicitationNotice,
      notes: input.notes,
    });
  }
  return {
    ...(input.prospectId ? {
      companyId: input.prospectId,
      prospectId: input.prospectId,
    } : {dedupeKey}),
    companyName: input.companyName,
    websiteUrl: input.website,
    description: input.serviceSummary,
    operationalStatus: "unverified",
    noSolicitationNotice: input.noSolicitationNotice,
    location: input.city || input.region || input.countryCode ? {
      city: input.city,
      region: input.region,
      countryCode: input.countryCode,
    } : null,
    contacts,
    services: input.serviceSummary ? [{name: input.serviceSummary}] : [],
    provenance: {
      sourceKey,
      sourceName: sourceDisplayName(input),
      sourceType: input.sourceType,
      sourceUrl: input.sourceUrl,
      editionLabel: input.sourceEdition,
      publicationYear: null,
      rightsStatus: "unknown",
      reuseNotes: input.notes,
      batchKey: `${sourceKey}-${stableHash([
        input.sourceEdition,
        input.sourceUrl,
      ]).slice(0, 24)}`,
      batchLabel: input.sourceEdition || sourceDisplayName(input),
      importMethod: "firebase_admin_callable",
      recordKey: dedupeKey,
      pageNumber: input.sourcePage,
      rawPayload: null,
      fieldEvidence: {
        companyName: input.sourceType,
        phone: input.phone ? input.sourceType : null,
        email: input.email ? input.sourceType : null,
        location: input.city || input.region || input.countryCode ?
          input.sourceType : null,
      },
      observedAt: nowIso,
      matchMethod: input.prospectId ?
        "explicit_company_id" : "source_record_key",
      matchConfidence: input.prospectId ? 1 : 0.75,
    },
    consentEvidence,
  };
}

function validateSupabaseProjectUrl(value) {
  if (typeof value !== "string" || !value.trim()) {
    throw new HttpsError(
        "failed-precondition",
        "The Directory CRM connection is not configured.",
    );
  }
  let url;
  try {
    url = new URL(value.trim());
  } catch (_) {
    throw new HttpsError(
        "failed-precondition",
        "The Directory CRM connection is not configured correctly.",
    );
  }
  const host = url.hostname.toLowerCase();
  if (url.protocol !== "https:" || !host.endsWith(".supabase.co") ||
      host === ".supabase.co" || url.username || url.password ||
      (url.port && url.port !== "443") ||
      (url.pathname !== "/" && url.pathname !== "") ||
      url.search || url.hash) {
    throw new HttpsError(
        "failed-precondition",
        "The Directory CRM connection must use a Supabase HTTPS project URL.",
    );
  }
  return url.origin;
}

function validateServiceRoleKey(value) {
  if (typeof value !== "string") {
    throw new HttpsError(
        "failed-precondition",
        "The Directory CRM credential is unavailable.",
    );
  }
  const key = value.trim();
  if (key.length < 20 || key.length > 8192 || /\s/u.test(key)) {
    throw new HttpsError(
        "failed-precondition",
        "The Directory CRM credential is unavailable.",
    );
  }
  return key;
}

function defaultSecretReader(name) {
  if (name === DIRECTORY_CRM_SUPABASE_URL_NAME) {
    return directoryCrmSupabaseUrl.value();
  }
  if (name === DIRECTORY_CRM_SUPABASE_SERVICE_ROLE_KEY_NAME) {
    return directoryCrmSupabaseServiceRoleKey.value();
  }
  throw new Error("Unknown Directory CRM secret binding.");
}

async function parseRpcResponse(response) {
  const lengthHeader = response && response.headers &&
    typeof response.headers.get === "function" ?
    response.headers.get("content-length") : null;
  const declaredLength = Number(lengthHeader);
  if (Number.isFinite(declaredLength) && declaredLength > MAX_RPC_RESPONSE_BYTES) {
    throw new HttpsError(
        "resource-exhausted",
        "The Directory CRM returned more data than this request allows.",
    );
  }
  if (!response || typeof response.text !== "function") {
    throw new HttpsError("unavailable", "The Directory CRM is unavailable.");
  }
  const text = await response.text();
  if (Buffer.byteLength(text, "utf8") > MAX_RPC_RESPONSE_BYTES) {
    throw new HttpsError(
        "resource-exhausted",
        "The Directory CRM returned more data than this request allows.",
    );
  }
  if (!response.ok) {
    if (response.status === 429) {
      throw new HttpsError(
          "resource-exhausted",
          "The Directory CRM is busy. Wait and try again.",
      );
    }
    if (response.status >= 400 && response.status < 500) {
      throw new HttpsError(
          "failed-precondition",
          "The Directory CRM rejected this operation.",
      );
    }
    throw new HttpsError("unavailable", "The Directory CRM is unavailable.");
  }
  try {
    return JSON.parse(text);
  } catch (_) {
    throw new HttpsError(
        "unavailable",
        "The Directory CRM returned an invalid response.",
    );
  }
}

async function callDirectoryCrmRpc({
  rpcName,
  payload,
  fetchImpl = globalThis.fetch,
  readSecret = defaultSecretReader,
  timeoutMillis = RPC_TIMEOUT_MILLIS,
}) {
  if (!Object.values(DIRECTORY_CRM_RPC).includes(rpcName)) {
    throw new HttpsError("internal", "The Directory CRM operation is invalid.");
  }
  if (typeof fetchImpl !== "function") {
    throw new HttpsError("unavailable", "The Directory CRM is unavailable.");
  }
  const projectUrl = validateSupabaseProjectUrl(
      readSecret(DIRECTORY_CRM_SUPABASE_URL_NAME),
  );
  const serviceRoleKey = validateServiceRoleKey(
      readSecret(DIRECTORY_CRM_SUPABASE_SERVICE_ROLE_KEY_NAME),
  );
  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), timeoutMillis);
  if (typeof timeout.unref === "function") timeout.unref();
  let response;
  try {
    response = await fetchImpl(
        `${projectUrl}/rest/v1/rpc/${encodeURIComponent(rpcName)}`,
        {
          method: "POST",
          headers: {
            accept: "application/json",
            apikey: serviceRoleKey,
            authorization: `Bearer ${serviceRoleKey}`,
            "cache-control": "no-store",
            "content-type": "application/json",
          },
          body: JSON.stringify(payload),
          cache: "no-store",
          redirect: "error",
          signal: controller.signal,
        },
    );
  } catch (_) {
    throw new HttpsError("unavailable", "The Directory CRM is unavailable.");
  } finally {
    clearTimeout(timeout);
  }
  return parseRpcResponse(response);
}

function rpcObject(value) {
  if (!isPlainObject(value)) {
    throw new HttpsError(
        "unavailable",
        "The Directory CRM returned an invalid response.",
    );
  }
  return value;
}

function outputInteger(value, field) {
  if (!Number.isSafeInteger(value) || value < 0) {
    throw new HttpsError(
        "unavailable",
        `The Directory CRM returned an invalid ${field}.`,
    );
  }
  return value;
}

function outputString(value, field, maximum = 500, options = {}) {
  if (value == null && options.nullable === true) return null;
  if (typeof value !== "string" || !value.trim() || value.length > maximum) {
    throw new HttpsError(
        "unavailable",
        `The Directory CRM returned an invalid ${field}.`,
    );
  }
  return value;
}

function outputUuid(value, field, options = {}) {
  if (value == null && options.nullable === true) return null;
  const text = outputString(value, field, 64);
  if (!UUID_PATTERN.test(text)) {
    throw new HttpsError(
        "unavailable",
        `The Directory CRM returned an invalid ${field}.`,
    );
  }
  return text.toLowerCase();
}

function outputTimestamp(value, field, options = {}) {
  if (value == null && options.nullable === true) return null;
  const text = outputString(value, field, 64);
  if (!Number.isFinite(Date.parse(text))) {
    throw new HttpsError(
        "unavailable",
        `The Directory CRM returned an invalid ${field}.`,
    );
  }
  return text;
}

function boundedObject(value, field, maximumBytes = 64 * 1024) {
  if (value == null) return null;
  if (!isPlainObject(value)) {
    throw new HttpsError(
        "unavailable",
        `The Directory CRM returned an invalid ${field}.`,
    );
  }
  const serialized = JSON.stringify(value);
  if (Buffer.byteLength(serialized, "utf8") > maximumBytes) {
    throw new HttpsError(
        "resource-exhausted",
        `The Directory CRM returned an oversized ${field}.`,
    );
  }
  return value;
}

function boundedArray(value, field, maximumItems, maximumBytes = 256 * 1024) {
  if (!Array.isArray(value) || value.length > maximumItems) {
    throw new HttpsError(
        "unavailable",
        `The Directory CRM returned an invalid ${field}.`,
    );
  }
  const serialized = JSON.stringify(value);
  if (Buffer.byteLength(serialized, "utf8") > maximumBytes) {
    throw new HttpsError(
        "resource-exhausted",
        `The Directory CRM returned an oversized ${field}.`,
    );
  }
  return value;
}

function normalizeDashboardResult(value, requestedLimit) {
  const result = rpcObject(value);
  const summary = rpcObject(result.summary);
  const prospects = boundedArray(
      result.prospects,
      "prospects",
      requestedLimit,
  ).map((item, index) => {
    const prospect = rpcObject(item);
    return {
      companyId: outputUuid(
          prospect.companyId,
          `prospects[${index}].companyId`,
      ),
      companyName: outputString(
          prospect.companyName,
          `prospects[${index}].companyName`,
          300,
      ),
      lifecycleStatus: outputString(
          prospect.lifecycleStatus,
          `prospects[${index}].lifecycleStatus`,
          80,
      ),
      operationalStatus: outputString(
          prospect.operationalStatus,
          `prospects[${index}].operationalStatus`,
          80,
      ),
      primaryLocation: boundedObject(
          prospect.primaryLocation,
          `prospects[${index}].primaryLocation`,
      ),
      contacts: boundedArray(
          prospect.contacts || [],
          `prospects[${index}].contacts`,
          50,
      ),
      services: boundedArray(
          prospect.services || [],
          `prospects[${index}].services`,
          100,
      ),
      lastOutreachAt: outputTimestamp(
          prospect.lastOutreachAt,
          `prospects[${index}].lastOutreachAt`,
          {nullable: true},
      ),
      outreachStatus: outputString(
          prospect.outreachStatus,
          `prospects[${index}].outreachStatus`,
          80,
          {nullable: true},
      ),
      suppressed: prospect.suppressed === true,
      updatedAt: outputTimestamp(
          prospect.updatedAt,
          `prospects[${index}].updatedAt`,
      ),
    };
  });
  const nextCursor = result.nextCursor == null ? null : cursorInput(
      result.nextCursor,
      Number.POSITIVE_INFINITY,
  );
  return {
    summary: {
      totalProspects: outputInteger(summary.totalProspects, "totalProspects"),
      needsReview: outputInteger(summary.needsReview, "needsReview"),
      verifiedActive: outputInteger(summary.verifiedActive, "verifiedActive"),
      inactiveOrClosed: outputInteger(
          summary.inactiveOrClosed,
          "inactiveOrClosed",
      ),
      suppressed: outputInteger(summary.suppressed, "suppressed"),
      contacted: outputInteger(summary.contacted, "contacted"),
      responses: outputInteger(summary.responses, "responses"),
      publishedListings: outputInteger(
          summary.publishedListings,
          "publishedListings",
      ),
    },
    prospects,
    nextCursor,
    limit: directoryCrmLimit(result.limit),
  };
}

function normalizeUpsertResult(value) {
  const result = rpcObject(value);
  const contactIds = boundedArray(result.contactIds || [], "contactIds", 50)
      .map((id, index) => outputUuid(id, `contactIds[${index}]`));
  const serviceCategoryIds = boundedArray(
      result.serviceCategoryIds || [],
      "serviceCategoryIds",
      100,
  ).map((id, index) => outputUuid(id, `serviceCategoryIds[${index}]`));
  return {
    companyId: outputUuid(result.companyId, "companyId"),
    sourceId: outputUuid(result.sourceId, "sourceId", {nullable: true}),
    importBatchId: outputUuid(
        result.importBatchId,
        "importBatchId",
        {nullable: true},
    ),
    sourceRecordId: outputUuid(
        result.sourceRecordId,
        "sourceRecordId",
        {nullable: true},
    ),
    provenanceId: outputUuid(
        result.provenanceId,
        "provenanceId",
        {nullable: true},
    ),
    locationId: outputUuid(result.locationId, "locationId", {nullable: true}),
    contactIds,
    serviceCategoryIds,
    created: result.created === true,
    updatedAt: outputTimestamp(result.updatedAt, "updatedAt"),
  };
}

function normalizeOutreachResult(value) {
  const result = rpcObject(value);
  return {
    attemptId: outputUuid(result.attemptId, "attemptId"),
    eventId: outputUuid(result.eventId, "eventId"),
    responseId: outputUuid(result.responseId, "responseId", {nullable: true}),
    suppressionId: outputUuid(
        result.suppressionId,
        "suppressionId",
        {nullable: true},
    ),
    status: outputString(result.status, "status", 80),
    recordedAt: outputTimestamp(result.recordedAt, "recordedAt"),
  };
}

function normalizeStatusResult(value) {
  const result = rpcObject(value);
  return {
    entityType: outputString(result.entityType, "entityType", 40),
    entityId: outputUuid(result.entityId, "entityId"),
    fromStatus: outputString(
        result.fromStatus,
        "fromStatus",
        80,
        {nullable: true},
    ),
    toStatus: outputString(result.toStatus, "toStatus", 80),
    lifecycleEventId: outputUuid(
        result.lifecycleEventId,
        "lifecycleEventId",
    ),
    updatedAt: outputTimestamp(result.updatedAt, "updatedAt"),
  };
}

function command(handler) {
  return async (request) => {
    try {
      return await handler(request);
    } catch (error) {
      if (error instanceof HttpsError) throw error;
      if (error instanceof AdministratorAuthorizationError ||
          error instanceof AccountSecurityError) {
        throw new HttpsError(error.code, error.message);
      }
      // Never log the upstream URL, request headers, response body, or secrets.
      console.error("Directory CRM operation failed.", {
        errorName: String(error && error.name || "Error").slice(0, 80),
      });
      throw new HttpsError("internal", "The Directory CRM operation failed.");
    }
  };
}

function createDirectoryCrmAdmin(admin, options = {}) {
  const db = admin && typeof admin.firestore === "function" ?
    admin.firestore() : null;
  const fetchImpl = options.fetchImpl || globalThis.fetch;
  const readSecret = options.readSecret || defaultSecretReader;
  const enforceRateLimit = options.enforceRateLimit || enforceUserRateLimit;
  const nowMillis = typeof options.nowMillis === "function" ?
    options.nowMillis : () => Date.now();

  async function rpc(rpcName, payload) {
    return callDirectoryCrmRpc({
      rpcName,
      payload,
      fetchImpl,
      readSecret,
      timeoutMillis: options.timeoutMillis,
    });
  }

  const getDirectorySourcingAdmin = command(async (request) => {
    const actorUid = requireAdministrator(request);
    const input = validateDashboardInput(request.data || {}, nowMillis());
    if (!db) {
      throw new HttpsError(
          "failed-precondition",
          "Directory CRM abuse controls are unavailable.",
      );
    }
    await enforceRateLimit({
      db,
      admin,
      request,
      scope: "administration",
      limitOverride: READ_RATE_LIMIT_PER_HOUR,
    });
    const result = await rpc(DIRECTORY_CRM_RPC.dashboard, {
      p_query: input.query,
      p_lifecycle_status: input.lifecycleStatus,
      p_outreach_status: input.outreachStatus,
      p_limit: input.limit,
      p_cursor: input.cursor,
      p_actor_uid: actorUid,
    });
    return normalizeDashboardResult(result, input.limit);
  });

  const upsertDirectoryProspectAdmin = command(async (request) => {
    const actorUid = requireAdministrator(request);
    const currentMillis = nowMillis();
    const input = validateProspectInput(request.data, currentMillis);
    const result = await rpc(DIRECTORY_CRM_RPC.upsertProspect, {
      p_input: buildProspectRpcInput(
          input,
          new Date(currentMillis).toISOString(),
      ),
      p_actor_uid: actorUid,
    });
    return normalizeUpsertResult(result);
  });

  const recordDirectoryOutreachAdmin = command(async (request) => {
    const actorUid = requireAdministrator(request);
    const input = validateOutreachInput(request.data, nowMillis());
    const result = await rpc(DIRECTORY_CRM_RPC.appendOutreachEvent, {
      p_input: {
        companyId: input.companyId,
        contactId: input.contactId,
        eventType: input.eventType,
        channel: input.channel,
        occurredAt: input.occurredAt,
        notes: input.notes,
        requestId: stableRequestId("outreach", actorUid, input),
      },
      p_actor_uid: actorUid,
    });
    return normalizeOutreachResult(result);
  });

  const updateDirectoryProspectStatusAdmin = command(async (request) => {
    const actorUid = requireAdministrator(request);
    const input = validateStatusInput(request.data);
    const result = await rpc(DIRECTORY_CRM_RPC.updateProspectStatus, {
      p_input: {
        entityType: "company",
        entityId: input.companyId,
        toStatus: input.lifecycleStatus,
        reason: input.notes,
        requestId: stableRequestId("status", actorUid, input),
      },
      p_actor_uid: actorUid,
    });
    return normalizeStatusResult(result);
  });

  return {
    getDirectorySourcingAdmin,
    recordDirectoryOutreachAdmin,
    updateDirectoryProspectStatusAdmin,
    upsertDirectoryProspectAdmin,
  };
}

module.exports = {
  CONSENT_BASES,
  DEFAULT_DIRECTORY_CRM_LIMIT,
  DIRECTORY_CRM_RPC,
  DIRECTORY_CRM_SUPABASE_SERVICE_ROLE_KEY_NAME,
  DIRECTORY_CRM_SUPABASE_URL_NAME,
  LIFECYCLE_STATUSES,
  MAX_DIRECTORY_CRM_LIMIT,
  OUTREACH_CHANNELS,
  OUTREACH_EVENT_TYPES,
  OUTREACH_STATUSES,
  SOURCE_TYPES,
  buildProspectRpcInput,
  callDirectoryCrmRpc,
  createDirectoryCrmAdmin,
  directoryCrmSecretBindings,
  directoryCrmSupabaseServiceRoleKey,
  directoryCrmSupabaseUrl,
  normalizeDashboardResult,
  normalizeOutreachResult,
  normalizeStatusResult,
  normalizeUpsertResult,
  stableRequestId,
  validateDashboardInput,
  validateOutreachInput,
  validateProspectInput,
  validateStatusInput,
  validateSupabaseProjectUrl,
};
