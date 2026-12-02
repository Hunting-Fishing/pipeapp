"use strict";

const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const {
  DIRECTORY_CRM_RPC,
  DIRECTORY_CRM_SUPABASE_SERVICE_ROLE_KEY_NAME,
  DIRECTORY_CRM_SUPABASE_URL_NAME,
  createDirectoryCrmAdmin,
  directoryCrmSecretBindings,
  stableRequestId,
  validateDashboardInput,
  validateOutreachInput,
  validateProspectInput,
  validateStatusInput,
  validateSupabaseProjectUrl,
} = require("../directory_crm_admin");

const UUIDS = Object.freeze({
  company: "11111111-1111-4111-8111-111111111111",
  source: "22222222-2222-4222-8222-222222222222",
  batch: "33333333-3333-4333-8333-333333333333",
  record: "44444444-4444-4444-8444-444444444444",
  provenance: "55555555-5555-4555-8555-555555555555",
  location: "66666666-6666-4666-8666-666666666666",
  contact: "77777777-7777-4777-8777-777777777777",
  service: "88888888-8888-4888-8888-888888888888",
  attempt: "99999999-9999-4999-8999-999999999999",
  event: "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa",
  response: "bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb",
  suppression: "cccccccc-cccc-4ccc-8ccc-cccccccccccc",
  lifecycleEvent: "dddddddd-dddd-4ddd-8ddd-dddddddddddd",
});
const NOW = Date.parse("2026-10-18T10:00:00.000Z");
const SECRET = "service-role-secret-that-must-never-leak";

function administratorRequest(data) {
  return {
    auth: {
      uid: "admin-uid-1",
      token: {
        admin: true,
        role: "administrator",
        firebase: {sign_in_second_factor: "phone"},
      },
    },
    data,
  };
}

function jsonResponse(value, status = 200, headers = {}) {
  const body = JSON.stringify(value);
  return {
    ok: status >= 200 && status < 300,
    status,
    headers: {
      get(name) {
        if (String(name).toLowerCase() === "content-length") {
          return headers.contentLength == null ?
            String(Buffer.byteLength(body, "utf8")) :
            String(headers.contentLength);
        }
        return null;
      },
    },
    async text() {
      return body;
    },
  };
}

function dashboardResult() {
  return {
    summary: {
      totalProspects: 20,
      needsReview: 4,
      verifiedActive: 8,
      inactiveOrClosed: 2,
      suppressed: 1,
      contacted: 6,
      responses: 3,
      publishedListings: 2,
    },
    prospects: [{
      companyId: UUIDS.company,
      companyName: "Example Oilfield Services Ltd.",
      lifecycleStatus: "ready_for_review",
      operationalStatus: "unverified",
      primaryLocation: {
        city: "Calgary",
        region: "Alberta",
        countryCode: "CA",
      },
      contacts: [{contactType: "email", value: "ops@example.test"}],
      services: [{name: "Pipe inspection"}],
      lastOutreachAt: null,
      outreachStatus: null,
      suppressed: false,
      updatedAt: "2026-10-18T09:00:00.000Z",
      mustNotReachClient: SECRET,
    }],
    nextCursor: {
      updatedAt: "2026-10-18T09:00:00.000Z",
      id: UUIDS.company,
    },
    limit: 25,
    mustNotReachClient: SECRET,
  };
}

function upsertResult() {
  return {
    companyId: UUIDS.company,
    sourceId: UUIDS.source,
    importBatchId: UUIDS.batch,
    sourceRecordId: UUIDS.record,
    provenanceId: UUIDS.provenance,
    locationId: UUIDS.location,
    contactIds: [UUIDS.contact],
    serviceCategoryIds: [UUIDS.service],
    created: true,
    updatedAt: "2026-10-18T09:05:00.000Z",
  };
}

function outreachResult() {
  return {
    attemptId: UUIDS.attempt,
    eventId: UUIDS.event,
    responseId: UUIDS.response,
    suppressionId: null,
    status: "response_received",
    recordedAt: "2026-10-18T09:06:00.000Z",
  };
}

function statusResult() {
  return {
    entityType: "company",
    entityId: UUIDS.company,
    fromStatus: "ready_for_review",
    toStatus: "contact_eligible",
    lifecycleEventId: UUIDS.lifecycleEvent,
    updatedAt: "2026-10-18T09:07:00.000Z",
  };
}

function fixture(responses) {
  const calls = [];
  const rateLimits = [];
  const queue = Array.isArray(responses) ? [...responses] : [responses];
  const db = {fixture: "firestore"};
  const admin = {firestore: () => db};
  const bridge = createDirectoryCrmAdmin(admin, {
    nowMillis: () => NOW,
    readSecret(name) {
      if (name === DIRECTORY_CRM_SUPABASE_URL_NAME) {
        return "https://project-ref.supabase.co";
      }
      if (name === DIRECTORY_CRM_SUPABASE_SERVICE_ROLE_KEY_NAME) return SECRET;
      throw new Error(`Unexpected secret: ${name}`);
    },
    async enforceRateLimit(options) {
      rateLimits.push(options);
      return {allowed: true};
    },
    async fetchImpl(url, options) {
      calls.push({url, options});
      const next = queue.shift();
      return typeof next === "function" ? next(url, options) :
        jsonResponse(next);
    },
  });
  return {bridge, calls, rateLimits, db};
}

test("Directory CRM uses only the two named Firebase secret bindings", () => {
  assert.deepEqual(
      directoryCrmSecretBindings.map((binding) => binding.name),
      [
        DIRECTORY_CRM_SUPABASE_URL_NAME,
        DIRECTORY_CRM_SUPABASE_SERVICE_ROLE_KEY_NAME,
      ],
  );
});

test("Supabase endpoint validation prevents cleartext and lookalike hosts", () => {
  assert.equal(
      validateSupabaseProjectUrl("https://project-ref.supabase.co/"),
      "https://project-ref.supabase.co",
  );
  for (const value of [
    "http://project-ref.supabase.co",
    "https://project-ref.supabase.co.evil.test",
    "https://supabase.co",
    "https://project-ref.supabase.co/rest/v1",
    "https://user:password@project-ref.supabase.co",
  ]) {
    assert.throws(
        () => validateSupabaseProjectUrl(value),
        (error) => error && error.code === "failed-precondition",
    );
  }
});

test("dashboard validation is bounded and rejects unsupported fields", () => {
  assert.deepEqual(validateDashboardInput({}), {
    query: null,
    lifecycleStatus: null,
    outreachStatus: null,
    limit: 50,
    cursor: null,
  });
  assert.throws(() => validateDashboardInput({limit: 101}), /limit/u);
  assert.throws(
      () => validateDashboardInput({query: "x".repeat(161)}),
      /query/u,
  );
  assert.throws(
      () => validateDashboardInput({includeSecrets: true}),
      /unsupported field/u,
  );
});

test("MFA admin dashboard read is rate limited and returns a fixed shape", async () => {
  const {bridge, calls, rateLimits, db} = fixture(dashboardResult());
  const result = await bridge.getDirectorySourcingAdmin(administratorRequest({
    query: "inspection",
    lifecycleStatus: "ready_for_review",
    outreachStatus: "planned",
    limit: 25,
  }));
  assert.equal(calls.length, 1);
  assert.equal(
      calls[0].url,
      `https://project-ref.supabase.co/rest/v1/rpc/${
        DIRECTORY_CRM_RPC.dashboard}`,
  );
  assert.equal(calls[0].options.method, "POST");
  assert.equal(calls[0].options.redirect, "error");
  assert.equal(calls[0].options.headers.apikey, SECRET);
  assert.equal(calls[0].options.headers.authorization, `Bearer ${SECRET}`);
  const payload = JSON.parse(calls[0].options.body);
  assert.deepEqual(payload, {
    p_query: "inspection",
    p_lifecycle_status: "ready_for_review",
    p_outreach_status: "planned",
    p_limit: 25,
    p_cursor: null,
    p_actor_uid: "admin-uid-1",
  });
  assert.equal(rateLimits.length, 1);
  assert.equal(rateLimits[0].db, db);
  assert.equal(rateLimits[0].scope, "administration");
  assert.equal(rateLimits[0].limitOverride, 120);
  assert.equal(result.summary.totalProspects, 20);
  assert.equal(result.prospects.length, 1);
  assert.equal(result.prospects[0].companyName, "Example Oilfield Services Ltd.");
  assert.equal(JSON.stringify(result).includes(SECRET), false);
  assert.equal("mustNotReachClient" in result, false);
  assert.equal("mustNotReachClient" in result.prospects[0], false);
});

test("dashboard rejects non-MFA administrators before rate limit or fetch", async () => {
  const {bridge, calls, rateLimits} = fixture(dashboardResult());
  await assert.rejects(
      bridge.getDirectorySourcingAdmin({
        auth: {
          uid: "admin-uid-1",
          token: {admin: true, role: "administrator", firebase: {}},
        },
        data: {},
      }),
      (error) => error && error.code === "permission-denied",
  );
  assert.equal(calls.length, 0);
  assert.equal(rateLimits.length, 0);
});

test("one-company upsert maps flat fields to provenance and private contacts", async () => {
  const {bridge, calls} = fixture(upsertResult());
  const result = await bridge.upsertDirectoryProspectAdmin(
      administratorRequest({
        companyName: "Example Oilfield Services Ltd.",
        phone: "+1 (403) 555-0100",
        email: "OPS@EXAMPLE.TEST",
        website: "https://example.test/services",
        city: "Calgary",
        region: "Alberta",
        countryCode: "ca",
        serviceSummary: "Pipe inspection and integrity services",
        sourceType: "scanned_phonebook",
        sourceUrl: "https://www.cossd.com/directory",
        sourcePage: 415,
        sourceEdition: "2015-2016 Cossd directory",
        notes: "Transcribed from a historical directory page.",
        consentBasis: "unknown",
        noSolicitationNotice: false,
      }),
  );
  assert.equal(result.companyId, UUIDS.company);
  assert.equal(result.created, true);
  assert.equal(calls.length, 1);
  assert.equal(
      calls[0].url.endsWith(`/rpc/${DIRECTORY_CRM_RPC.upsertProspect}`),
      true,
  );
  const payload = JSON.parse(calls[0].options.body);
  assert.equal(payload.p_actor_uid, "admin-uid-1");
  assert.match(payload.p_input.dedupeKey, /^firebase-source-[0-9a-f]{64}$/u);
  assert.deepEqual(payload.p_input.location, {
    city: "Calgary",
    region: "Alberta",
    countryCode: "CA",
  });
  assert.deepEqual(payload.p_input.contacts, [
    {contactType: "phone", value: "+1 (403) 555-0100", isPrimary: true},
    {contactType: "email", value: "ops@example.test", isPrimary: false},
  ]);
  assert.deepEqual(payload.p_input.services, [{
    name: "Pipe inspection and integrity services",
  }]);
  assert.equal(payload.p_input.provenance.sourceType, "scanned_phonebook");
  assert.equal(payload.p_input.provenance.pageNumber, 415);
  assert.equal(payload.p_input.provenance.rightsStatus, "unknown");
  assert.equal(
      payload.p_input.provenance.importMethod,
      "firebase_admin_callable",
  );
  assert.equal(payload.p_input.operationalStatus, "unverified");
  assert.equal(payload.p_input.consentEvidence[0].consentBasis, "unknown");
  assert.equal(JSON.stringify(payload).includes(SECRET), false);
});

test("explicit prospect updates are bound to the supplied company UUID", async () => {
  const {bridge, calls} = fixture(upsertResult());
  await bridge.upsertDirectoryProspectAdmin(administratorRequest({
    prospectId: UUIDS.company,
    companyName: "Example Oilfield Services Ltd.",
    sourceType: "manual",
  }));
  const input = JSON.parse(calls[0].options.body).p_input;
  assert.equal(input.companyId, UUIDS.company);
  assert.equal(input.prospectId, UUIDS.company);
  assert.equal("dedupeKey" in input, false);
  assert.equal(input.provenance.matchMethod, "explicit_company_id");
});

test("prospect validation rejects malformed contacts and unknown fields", () => {
  assert.throws(
      () => validateProspectInput({
        companyName: "Example",
        sourceType: "phonebook",
        email: "not-an-email",
      }),
      /valid email/u,
  );
  assert.throws(
      () => validateProspectInput({
        companyName: "Example",
        sourceType: "phonebook",
        sendEmailNow: true,
      }),
      /unsupported field/u,
  );
});

test("outreach callable records an append-only response and never sends it", async () => {
  const {bridge, calls} = fixture(outreachResult());
  const request = administratorRequest({
    companyId: UUIDS.company,
    contactId: UUIDS.contact,
    eventType: "response_received",
    channel: "email",
    occurredAt: "2026-10-18T09:00:00.000Z",
    notes: "Company confirmed it is active and requested signup details.",
  });
  const result = await bridge.recordDirectoryOutreachAdmin(request);
  assert.equal(result.eventId, UUIDS.event);
  assert.equal(calls.length, 1);
  assert.equal(
      calls[0].url.endsWith(`/rpc/${DIRECTORY_CRM_RPC.appendOutreachEvent}`),
      true,
  );
  const payload = JSON.parse(calls[0].options.body);
  assert.deepEqual(payload.p_input, {
    companyId: UUIDS.company,
    contactId: UUIDS.contact,
    eventType: "response_received",
    channel: "email",
    occurredAt: "2026-10-18T09:00:00.000Z",
    notes: "Company confirmed it is active and requested signup details.",
    requestId: stableRequestId(
        "outreach",
        "admin-uid-1",
        validateOutreachInput(request.data, NOW),
    ),
  });
  assert.equal("destination" in payload.p_input, false);
  assert.equal("send" in payload.p_input, false);
  assert.equal("subject" in payload.p_input, false);
});

test("outreach validation rejects future, unsupported, and extra actions", () => {
  const base = {
    companyId: UUIDS.company,
    eventType: "note",
    channel: "phone",
    occurredAt: "2026-10-18T09:00:00.000Z",
  };
  assert.throws(
      () => validateOutreachInput({...base, eventType: "send_email"}, NOW),
      /eventType/u,
  );
  assert.throws(
      () => validateOutreachInput({
        ...base,
        occurredAt: "2026-10-19T09:00:00.000Z",
      }, NOW),
      /time range/u,
  );
  assert.throws(
      () => validateOutreachInput({...base, emailBody: "Send now"}, NOW),
      /unsupported field/u,
  );
});

test("lifecycle update maps only to the audited company transition RPC", async () => {
  const {bridge, calls} = fixture(statusResult());
  const result = await bridge.updateDirectoryProspectStatusAdmin(
      administratorRequest({
        companyId: UUIDS.company,
        lifecycleStatus: "contact_eligible",
        notes: "Research was reviewed and contact eligibility was approved.",
      }),
  );
  assert.equal(result.toStatus, "contact_eligible");
  const payload = JSON.parse(calls[0].options.body);
  assert.equal(
      calls[0].url.endsWith(`/rpc/${DIRECTORY_CRM_RPC.updateProspectStatus}`),
      true,
  );
  assert.equal(payload.p_input.entityType, "company");
  assert.equal(payload.p_input.entityId, UUIDS.company);
  assert.equal(payload.p_input.toStatus, "contact_eligible");
  assert.equal(
      payload.p_input.reason,
      "Research was reviewed and contact eligibility was approved.",
  );
  assert.match(payload.p_input.requestId, /^firebase-status-[0-9a-f]{48}$/u);
});

test("lifecycle status notes are optional but strict when supplied", () => {
  const withoutNotes = validateStatusInput({
    companyId: UUIDS.company,
    lifecycleStatus: "archived",
  });
  assert.match(withoutNotes.notes, /Administrator updated/u);
  assert.throws(
      () => validateStatusInput({
        companyId: UUIDS.company,
        lifecycleStatus: "archived",
        notes: "short",
      }),
      /between 10 and 1000/u,
  );
});

test("upstream errors expose neither response details nor service credentials", async () => {
  const {bridge} = fixture((_url, _options) => jsonResponse({
    message: `database rejected ${SECRET}`,
    details: SECRET,
  }, 400));
  await assert.rejects(
      bridge.updateDirectoryProspectStatusAdmin(administratorRequest({
        companyId: UUIDS.company,
        lifecycleStatus: "archived",
      })),
      (error) => {
        assert.equal(error.code, "failed-precondition");
        assert.equal(String(error.message).includes(SECRET), false);
        assert.equal(String(error.message).includes("database rejected"), false);
        return true;
      },
  );
});

test("production bootstrap exports all four callables with both secrets", () => {
  const source = fs.readFileSync(
      path.resolve(__dirname, "..", "production_bootstrap.js"),
      "utf8",
  );
  assert.match(source, /secrets:\s*directoryCrmSecretBindings/u);
  for (const callable of [
    "getDirectorySourcingAdmin",
    "upsertDirectoryProspectAdmin",
    "recordDirectoryOutreachAdmin",
    "updateDirectoryProspectStatusAdmin",
  ]) {
    assert.match(
        source,
        new RegExp(
            `exports\\.${callable}\\s*=\\s*onCall\\(\\s*` +
            `directoryCrmCallableOptions`,
            "u",
        ),
    );
  }
});
