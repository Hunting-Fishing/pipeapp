"use strict";

const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const {
  after,
  before,
  beforeEach,
  test,
} = require("node:test");
const {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} = require("@firebase/rules-unit-testing");
const {
  deleteDoc,
  doc,
  collection,
  getDoc,
  getDocs,
  GeoPoint,
  limit,
  orderBy,
  query,
  setDoc,
  Timestamp,
  updateDoc,
  where,
} = require("firebase/firestore");

const projectId = "demo-pipe-buyer-rules";
let testEnvironment;

function phase1Features(overrides = {}) {
  return {
    marketplace: true,
    wantedAds: true,
    offers: true,
    auctions: true,
    dispatch: true,
    paidFeatures: false,
    regulatedListings: false,
    revision: 1,
    updatedAt: Timestamp.fromDate(new Date("2026-07-19T12:00:00.000Z")),
    updatedByUid: "system",
    ...overrides,
  };
}

const administratorClaims = {
  admin: true,
  role: "administrator",
  firebase: {sign_in_second_factor: "phone"},
};

before(async () => {
  const [firestoreHost, firestorePort] = String(
      process.env.FIRESTORE_EMULATOR_HOST || "127.0.0.1:8080",
  ).split(":");
  const rules = fs.readFileSync(
      path.join(__dirname, "..", "firestore.rules"),
      "utf8",
  );
  testEnvironment = await initializeTestEnvironment({
    projectId,
    firestore: {
      rules,
      host: firestoreHost,
      port: Number(firestorePort),
    },
  });
});

beforeEach(async () => {
  await testEnvironment.clearFirestore();
  await testEnvironment.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, "users", "seller"), {
      accountType: "business",
      accountVerified: true,
      profileCompletion: 100,
      userScore: 100,
    });
    await setDoc(
        doc(db, "platform_configuration", "phase1_features"),
        phase1Features(),
    );
    await setDoc(doc(db, "public_listings", "auction"), {
      sellerUid: "seller",
      status: "active",
      transactionType: "Auction",
      auctionStatus: "live",
      currentBid: 100,
      bidCount: 1,
      notifyNewBids: true,
    });
    await setDoc(doc(db, "public_listings", "listing"), {
      sellerUid: "seller",
      status: "active",
      transactionType: "Marketplace",
    });
    await setDoc(doc(db, "marketplace_listing_drafts", "seller-draft"), {
      sellerUid: "seller",
      status: "awaiting_media",
      expectedPhotoCount: 2,
    });
    await setDoc(doc(db, "public_listings", "listing", "revisions", "2"), {
      actorUid: "seller",
      event: "details_updated",
      revision: 2,
    });
    await setDoc(doc(db, "users", "buyer", "saved_listings", "listing"), {
      listingId: "listing",
      savedAt: Timestamp.fromDate(new Date("2026-07-19T12:00:00.000Z")),
    });
    await setDoc(doc(db, "verification_requests", "buyer"), {
      userUid: "buyer",
      displayName: "Buyer Business",
      status: "pending",
      revision: 1,
    });
    await setDoc(doc(db, "verification_review_events", "buyer-1-submitted"), {
      userUid: "buyer",
      event: "submitted",
      status: "pending",
      revision: 1,
    });
    await setDoc(doc(db, "trust_reports", "report-1"), {
      reporterUid: "buyer",
      reportedUid: "seller",
      targetType: "listing",
      listingId: "listing",
      reason: "fraud_or_scam",
      status: "violation_confirmed",
    });
    await setDoc(doc(db, "trust_reports", "automated-report"), {
      reporterUid: "automated-moderation",
      reportedUid: "seller",
      targetType: "message",
      reason: "possible_payment_fraud",
      status: "pending",
      humanReviewRequired: true,
      automaticEnforcement: false,
    });
    await setDoc(doc(db, "trust_report_events", "report-1-reviewed"), {
      reportId: "report-1",
      event: "reviewed",
      actorUid: "admin",
    });
    await setDoc(doc(db, "moderation_notices", "report-1"), {
      reportId: "report-1",
      reportedUid: "seller",
      status: "violation_confirmed",
    });
    await setDoc(doc(db, "moderation_command_receipts", "buyer-receipt"), {
      actorUid: "buyer",
      command: "appealModerationDecision",
    });
    await setDoc(doc(db, "support_cases", "support-1"), {
      ownerUid: "buyer",
      category: "technical",
      subject: "Unable to upload a listing photo",
      status: "open",
    });
    await setDoc(doc(db, "support_case_events", "support-1-submitted"), {
      caseId: "support-1",
      ownerUid: "buyer",
      event: "submitted",
      status: "open",
    });
    await setDoc(doc(db, "support_command_receipts", "support-receipt"), {
      actorUid: "buyer",
      command: "createSupportCase",
    });
    await setDoc(doc(db, "platform_policies", "privacy_notice"), {
      policyId: "privacy_notice",
      title: "Privacy Notice",
      version: "2026.07",
      contentSha256: "a".repeat(64),
      documentUrl: "https://example.test/privacy",
      status: "published",
      required: true,
    });
    await setDoc(doc(db, "policy_acceptances", "buyer"), {
      ownerUid: "buyer",
      acceptedVersions: {privacy_notice: "2026.07"},
    });
    await setDoc(doc(db, "policy_acceptance_events", "buyer-accepted"), {
      ownerUid: "buyer",
      event: "required_policies_accepted",
    });
    await setDoc(doc(db, "policy_publication_events", "privacy-1"), {
      policyId: "privacy_notice",
      actorUid: "admin",
      event: "published",
    });
    await setDoc(doc(db, "policy_enforcement_events", "enable-1"), {
      actorUid: "admin",
      event: "enabled",
      enabled: true,
    });
    await setDoc(
        doc(db, "platform_configuration", "policy_enforcement"),
        {enabled: false, revision: 1},
    );
    await setDoc(doc(db, "policy_command_receipts", "policy-receipt"), {
      actorUid: "buyer",
      command: "acceptRequiredPolicies",
    });
    await setDoc(doc(db, "account_exports", "buyer-export"), {
      ownerUid: "buyer",
      status: "ready",
      chunkCount: 1,
    });
    await setDoc(doc(
        db,
        "account_exports",
        "buyer-export",
        "chunks",
        "000000",
    ), {ownerUid: "buyer", index: 0, content: "{}"});
    await setDoc(doc(db, "account_deletion_requests", "buyer"), {
      ownerUid: "buyer",
      status: "scheduled",
    });
    await setDoc(doc(db, "account_privacy_events", "buyer-exported"), {
      ownerUid: "buyer",
      type: "data_export_generated",
    });
    await setDoc(doc(db, "users", "buyer", "account_devices", "browser"), {
      ownerUid: "buyer",
      label: "Web browser",
      platform: "web",
      status: "active",
      firstSeenAt: Timestamp.fromDate(new Date("2026-07-19T12:00:00.000Z")),
      lastSeenAt: Timestamp.fromDate(new Date("2026-07-19T12:00:00.000Z")),
    });
    await setDoc(doc(db, "users", "buyer", "notification_endpoints", "phone"), {
      ownerUid: "buyer",
      platform: "android",
      status: "active",
      token: "server-owned-registration-token",
    });
    await setDoc(doc(db, "users", "buyer", "notifications", "offer-update"), {
      recipientUid: "buyer",
      type: "offer",
      title: "Offer update",
      read: false,
      externalDeliveryStatus: "delivered",
    });
    await setDoc(doc(db, "offers", "offer"), {
      sellerUid: "seller",
      buyerUid: "buyer",
      listingId: "listing",
      status: "pending",
    });
    await setDoc(doc(db, "marketplace_transactions", "accepted-offer"), {
      offerId: "accepted-offer",
      listingId: "listing",
      buyerUid: "buyer",
      sellerUid: "seller",
      status: "pending_completion",
      buyerConfirmed: false,
      sellerConfirmed: false,
      revision: 1,
    });
    await setDoc(doc(
        db,
        "marketplace_transactions",
        "accepted-offer",
        "revisions",
        "1",
    ), {
      event: "offer_accepted",
      actorUid: "seller",
      revision: 1,
    });
    await setDoc(doc(db, "conversations", "conversation"), {
      memberUids: ["buyer", "seller"],
      listingId: "listing",
      sellerUid: "seller",
      messageCount: 0,
      unreadCounts: {buyer: 0, seller: 0},
    });
    await setDoc(doc(db, "auction_private", "auction"), {
      ownerUid: "seller",
      reservePrice: 175,
    });
    await setDoc(doc(db, "auction_transactions", "auction"), {
      listingId: "auction",
      buyerUid: "buyer",
      sellerUid: "seller",
      status: "pending_completion",
      buyerConfirmed: false,
      sellerConfirmed: false,
      revision: 1,
    });
    await setDoc(doc(
        db,
        "auction_transactions",
        "auction",
        "revisions",
        "1",
    ), {
      event: "auction_won",
      actorUid: "auction_scheduler",
      revision: 1,
    });
    await setDoc(doc(db, "dispatch_carriers", "carrier"), {
      ownerUid: "carrier",
      operatingName: "Test Carrier",
      status: "active",
      availableForHire: true,
      providerReviewVersion: 1,
    });
    await setDoc(doc(db, "dispatch_provider_review_events", "carrier-1"), {
      providerUid: "carrier",
      revision: 1,
      event: "approved",
      status: "active",
      actorUid: "admin",
      createdAt: Timestamp.fromDate(new Date("2026-07-19T12:00:00.000Z")),
    });
    await setDoc(
        doc(db, "dispatch_carriers", "carrier", "vehicles", "truck"),
        {
          ownerUid: "carrier",
          name: "Truck 1",
          maximumPayloadKg: 25000,
          available: true,
        },
    );
    await setDoc(doc(db, "dispatch_jobs", "job"), {
      createdByUid: "buyer",
      title: "Pipe load",
      pickupLabel: "Grande Prairie",
      deliveryLabel: "Dawson Creek",
      loadDetails: "54 joints",
      status: "open",
      bidCount: 1,
      revision: 1,
      createdAt: Timestamp.fromDate(new Date("2026-07-19T12:00:00.000Z")),
      updatedAt: Timestamp.fromDate(new Date("2026-07-19T12:00:00.000Z")),
    });
    await setDoc(doc(db, "dispatch_bids", "bid"), {
      jobId: "job",
      carrierUid: "carrier",
      amount: 2500,
      status: "pending",
      revision: 1,
      vehicleId: "truck",
      updatedAt: Timestamp.fromDate(new Date("2026-07-19T12:00:00.000Z")),
    });
    await setDoc(doc(db, "dispatch_transactions", "job"), {
      jobId: "job",
      customerUid: "buyer",
      carrierUid: "carrier",
      bidId: "bid",
      amount: 2500,
      status: "awarded",
      revision: 1,
    });
    await setDoc(doc(
        db,
        "dispatch_transactions",
        "job",
        "revisions",
        "1",
    ), {
      event: "carrier_awarded",
      actorUid: "buyer",
      revision: 1,
    });
  });
});

after(async () => {
  await testEnvironment.cleanup();
});

test("normal users cannot read or write jurisdiction policies", async () => {
  const userDb = testEnvironment
      .authenticatedContext("ordinary-user")
      .firestore();
  const policy = doc(userDb, "jurisdiction_policies", "ca-ab-test");

  await assertFails(getDoc(policy));
  await assertFails(setDoc(policy, {status: "active"}));
});

test("admin claims can manage control-plane configuration", async () => {
  const adminDb = testEnvironment
      .authenticatedContext("admin-user", administratorClaims)
      .firestore();
  const policy = doc(adminDb, "jurisdiction_policies", "ca-ab-test");

  await assertSucceeds(setDoc(policy, {status: "designOnly"}));
  const snapshot = await assertSucceeds(getDoc(policy));
  assert.equal(snapshot.data().status, "designOnly");
});

test("administrator rules fail closed for email or incomplete claims", async () => {
  const emailOnly = testEnvironment.authenticatedContext("email-only", {
    email: "jordilwbailey@gmail.com",
    email_verified: true,
  }).firestore();
  const adminWithoutMfa = testEnvironment.authenticatedContext(
      "admin-without-mfa",
      {admin: true, role: "administrator"},
  ).firestore();
  const adminWithoutRole = testEnvironment.authenticatedContext(
      "admin-without-role",
      {admin: true, firebase: {sign_in_second_factor: "phone"}},
  ).firestore();

  await assertFails(getDoc(doc(
      emailOnly,
      "jurisdiction_policies",
      "ca-ab-test",
  )));
  await assertFails(getDoc(doc(
      adminWithoutMfa,
      "jurisdiction_policies",
      "ca-ab-test",
  )));
  await assertFails(getDoc(doc(
      adminWithoutRole,
      "jurisdiction_policies",
      "ca-ab-test",
  )));
});

test("administrator role records and audits are server owned", async () => {
  const adminDb = testEnvironment
      .authenticatedContext("admin-user", administratorClaims)
      .firestore();
  const role = doc(adminDb, "administrator_roles", "admin-user");
  const audit = doc(adminDb, "administrator_role_audits", "audit-1");

  await assertFails(setDoc(role, {active: true}));
  await assertFails(setDoc(audit, {action: "grant"}));
});

test("feature configuration is public read and admin-only validated write", async () => {
  const publicDb = testEnvironment.unauthenticatedContext().firestore();
  const userDb = testEnvironment
      .authenticatedContext("ordinary-user")
      .firestore();
  const adminDb = testEnvironment
      .authenticatedContext("admin-user", administratorClaims)
      .firestore();
  const publicFlags = doc(
      publicDb,
      "platform_configuration",
      "phase1_features",
  );
  const userFlags = doc(
      userDb,
      "platform_configuration",
      "phase1_features",
  );
  const adminFlags = doc(
      adminDb,
      "platform_configuration",
      "phase1_features",
  );

  await assertSucceeds(getDoc(publicFlags));
  await assertFails(setDoc(userFlags, phase1Features({
    updatedByUid: "ordinary-user",
  })));
  await assertSucceeds(setDoc(adminFlags, phase1Features({
    auctions: false,
    revision: 2,
    updatedByUid: "admin-user",
  })));
  await assertFails(setDoc(adminFlags, phase1Features({
    revision: 4,
    updatedByUid: "admin-user",
  })));
  await assertFails(setDoc(adminFlags, phase1Features({
    revision: 3,
    updatedAt: "not-a-timestamp",
    updatedByUid: "admin-user",
  })));
  await assertFails(setDoc(adminFlags, {
    ...phase1Features({
      revision: 3,
      updatedByUid: "admin-user",
    }),
    unsupportedFlag: true,
  }));
});

test("property listings remain closed even to signed-in clients", async () => {
  const adminDb = testEnvironment
      .authenticatedContext("admin-user", administratorClaims)
      .firestore();
  const listing = doc(adminDb, "property_listings", "not-yet-enabled");

  await assertFails(getDoc(listing));
  await assertFails(setDoc(listing, {status: "draft"}));
});

test("property audit events cannot be forged by client admins", async () => {
  const adminDb = testEnvironment
      .authenticatedContext("admin-user", administratorClaims)
      .firestore();
  const event = doc(adminDb, "property_audit_events", "forged-event");

  await assertFails(setDoc(event, {action: "approved"}));
});

test("auction state and bid records cannot be written by clients", async () => {
  const bidderDb = testEnvironment
      .authenticatedContext("buyer")
      .firestore();
  const auction = doc(bidderDb, "public_listings", "auction");
  const bid = doc(bidderDb, "auction_bids", "forged-bid");

  await assertFails(updateDoc(auction, {
    currentBid: 1000,
    highBidderUid: "buyer",
  }));
  await assertFails(setDoc(bid, {
    listingId: "auction",
    sellerUid: "seller",
    bidderUid: "buyer",
    amount: 1000,
    status: "leading",
  }));
});

test("seller cannot accept an offer with a direct client update", async () => {
  const sellerDb = testEnvironment
      .authenticatedContext("seller")
      .firestore();
  const offer = doc(sellerDb, "offers", "offer");

  await assertFails(updateDoc(offer, {
    status: "accepted",
    acceptedByUid: "seller",
  }));
});

test("transaction state and history are participant-readable and server-only", async () => {
  const buyerDb = testEnvironment
      .authenticatedContext("buyer")
      .firestore();
  const sellerDb = testEnvironment
      .authenticatedContext("seller")
      .firestore();
  const strangerDb = testEnvironment
      .authenticatedContext("stranger")
      .firestore();
  const buyerTransaction = doc(
      buyerDb,
      "marketplace_transactions",
      "accepted-offer",
  );

  await assertSucceeds(getDoc(buyerTransaction));
  await assertSucceeds(getDoc(doc(
      sellerDb,
      "marketplace_transactions",
      "accepted-offer",
      "revisions",
      "1",
  )));
  await assertFails(getDoc(doc(
      strangerDb,
      "marketplace_transactions",
      "accepted-offer",
  )));
  await assertFails(updateDoc(buyerTransaction, {
    status: "completed",
    buyerConfirmed: true,
  }));
  await assertFails(setDoc(doc(
      buyerDb,
      "marketplace_transactions",
      "accepted-offer",
      "revisions",
      "2",
  ), {event: "forged", actorUid: "buyer", revision: 2}));
});

test("auction settlement and history are participant-readable and server-only", async () => {
  const buyerDb = testEnvironment.authenticatedContext("buyer").firestore();
  const sellerDb = testEnvironment.authenticatedContext("seller").firestore();
  const strangerDb = testEnvironment.authenticatedContext("stranger").firestore();
  const settlement = doc(buyerDb, "auction_transactions", "auction");

  await assertSucceeds(getDoc(settlement));
  await assertSucceeds(getDoc(doc(
      sellerDb,
      "auction_transactions",
      "auction",
      "revisions",
      "1",
  )));
  await assertFails(getDoc(doc(
      strangerDb,
      "auction_transactions",
      "auction",
  )));
  await assertFails(updateDoc(settlement, {
    status: "completed",
    buyerConfirmed: true,
  }));
  await assertFails(setDoc(doc(
      buyerDb,
      "auction_transactions",
      "auction",
      "revisions",
      "2",
  ), {event: "forged", actorUid: "buyer", revision: 2}));
});

test("conversation participants cannot bypass server communication commands", async () => {
  const buyerDb = testEnvironment
      .authenticatedContext("buyer")
      .firestore();
  const conversation = doc(buyerDb, "conversations", "conversation");

  await assertFails(updateDoc(conversation, {
    memberUids: ["buyer", "attacker"],
  }));
  await assertFails(updateDoc(conversation, {
    latestNegotiation: {
      unitPrice: 1,
      proposedByUid: "buyer",
    },
  }));
  await assertFails(updateDoc(conversation, {
    unreadCounts: {buyer: 0, seller: 0},
  }));
  await assertFails(setDoc(
      doc(buyerDb, "conversations", "conversation", "messages", "forged"),
      {
        senderUid: "buyer",
        text: "Direct client write",
        createdAt: Timestamp.fromDate(new Date("2026-07-19T12:00:00.000Z")),
      },
  ));
  await assertFails(setDoc(doc(buyerDb, "conversations", "forged"), {
    memberUids: ["buyer", "seller"],
    listingId: "listing",
    sellerUid: "seller",
  }));
});

test("reports, upload grants, and command receipts are server-owned", async () => {
  const buyerDb = testEnvironment
      .authenticatedContext("buyer")
      .firestore();
  await assertFails(setDoc(doc(buyerDb, "trust_reports", "forged"), {
    reporterUid: "buyer",
    reportedUid: "seller",
    targetType: "listing",
    listingId: "listing",
    reason: "fraud_or_scam",
    details: "This direct client report must be rejected.",
    attachmentCount: 0,
    status: "pending",
  }));
  await assertFails(setDoc(
      doc(buyerDb, "media_upload_authorizations", "forged"),
      {
        ownerUid: "buyer",
        purpose: "chat_attachment",
        targetId: "conversation",
        status: "authorized",
      },
  ));
  await assertFails(setDoc(
      doc(buyerDb, "communication_command_receipts", "forged"),
      {actorUid: "buyer", command: "sendMarketplaceMessage"},
  ));
  await assertFails(updateDoc(
      doc(buyerDb, "trust_reports", "report-1"),
      {status: "dismissed"},
  ));
  await assertFails(setDoc(
      doc(buyerDb, "trust_report_events", "forged"),
      {reportId: "report-1", event: "reviewed"},
  ));
  await assertFails(setDoc(
      doc(buyerDb, "moderation_notices", "forged"),
      {reportedUid: "buyer", status: "dismissed"},
  ));
  await assertFails(setDoc(
      doc(buyerDb, "moderation_command_receipts", "forged"),
      {actorUid: "buyer", command: "reviewModerationReport"},
  ));
});

test("moderation notices are private and audit history is administrator-only", async () => {
  const reporterDb = testEnvironment.authenticatedContext("buyer").firestore();
  const reportedDb = testEnvironment.authenticatedContext("seller").firestore();
  const strangerDb = testEnvironment.authenticatedContext("stranger").firestore();
  const adminDb = testEnvironment
      .authenticatedContext("admin", administratorClaims)
      .firestore();

  await assertSucceeds(getDoc(doc(reporterDb, "trust_reports", "report-1")));
  await assertFails(getDoc(doc(reportedDb, "trust_reports", "report-1")));
  await assertFails(getDoc(
      doc(reporterDb, "trust_reports", "automated-report"),
  ));
  await assertFails(getDoc(
      doc(reportedDb, "trust_reports", "automated-report"),
  ));
  await assertFails(getDoc(
      doc(strangerDb, "trust_reports", "automated-report"),
  ));
  await assertSucceeds(getDoc(
      doc(adminDb, "trust_reports", "automated-report"),
  ));
  await assertSucceeds(getDoc(doc(
      reportedDb,
      "moderation_notices",
      "report-1",
  )));
  await assertFails(getDoc(doc(
      reporterDb,
      "moderation_notices",
      "report-1",
  )));
  await assertFails(getDoc(doc(
      strangerDb,
      "moderation_notices",
      "report-1",
  )));
  await assertSucceeds(getDoc(doc(
      adminDb,
      "trust_report_events",
      "report-1-reviewed",
  )));
  await assertFails(getDoc(doc(
      reporterDb,
      "trust_report_events",
      "report-1-reviewed",
  )));
  await assertSucceeds(getDoc(doc(
      reporterDb,
      "moderation_command_receipts",
      "buyer-receipt",
  )));
});

test("support cases are owner-private and all writes are server-only", async () => {
  const ownerDb = testEnvironment.authenticatedContext("buyer").firestore();
  const strangerDb = testEnvironment.authenticatedContext("stranger").firestore();
  const adminDb = testEnvironment
      .authenticatedContext("admin", administratorClaims)
      .firestore();

  await assertSucceeds(getDoc(doc(ownerDb, "support_cases", "support-1")));
  await assertSucceeds(getDocs(query(
      collection(ownerDb, "support_cases"),
      where("ownerUid", "==", "buyer"),
      limit(50),
  )));
  await assertSucceeds(getDoc(doc(
      ownerDb,
      "support_case_events",
      "support-1-submitted",
  )));
  await assertSucceeds(getDocs(query(
      collection(ownerDb, "support_case_events"),
      where("caseId", "==", "support-1"),
      where("ownerUid", "==", "buyer"),
      limit(100),
  )));
  await assertSucceeds(getDoc(doc(
      ownerDb,
      "support_command_receipts",
      "support-receipt",
  )));
  await assertSucceeds(getDoc(doc(adminDb, "support_cases", "support-1")));
  await assertFails(getDoc(doc(strangerDb, "support_cases", "support-1")));
  await assertFails(getDoc(doc(
      strangerDb,
      "support_case_events",
      "support-1-submitted",
  )));
  await assertFails(setDoc(doc(ownerDb, "support_cases", "forged"), {
    ownerUid: "buyer",
    category: "safety",
    status: "urgent",
  }));
  await assertFails(updateDoc(
      doc(ownerDb, "support_cases", "support-1"),
      {status: "resolved"},
  ));
  await assertFails(setDoc(
      doc(adminDb, "support_case_events", "forged"),
      {caseId: "support-1", ownerUid: "buyer", event: "resolved"},
  ));
});

test("published policies are public while acceptance history stays private", async () => {
  const publicDb = testEnvironment.unauthenticatedContext().firestore();
  const ownerDb = testEnvironment.authenticatedContext("buyer").firestore();
  const strangerDb = testEnvironment.authenticatedContext("stranger").firestore();
  const adminDb = testEnvironment
      .authenticatedContext("admin", administratorClaims)
      .firestore();

  await assertSucceeds(getDoc(doc(
      publicDb,
      "platform_policies",
      "privacy_notice",
  )));
  await assertSucceeds(getDoc(doc(ownerDb, "policy_acceptances", "buyer")));
  await assertSucceeds(getDoc(doc(
      ownerDb,
      "policy_acceptance_events",
      "buyer-accepted",
  )));
  await assertFails(getDoc(doc(strangerDb, "policy_acceptances", "buyer")));
  await assertFails(getDoc(doc(
      strangerDb,
      "policy_acceptance_events",
      "buyer-accepted",
  )));
  await assertSucceeds(getDoc(doc(
      adminDb,
      "policy_publication_events",
      "privacy-1",
  )));
  await assertSucceeds(getDoc(doc(
      adminDb,
      "policy_enforcement_events",
      "enable-1",
  )));
  await assertFails(getDoc(doc(
      ownerDb,
      "policy_publication_events",
      "privacy-1",
  )));
  await assertFails(getDoc(doc(
      ownerDb,
      "policy_enforcement_events",
      "enable-1",
  )));
  await assertSucceeds(getDoc(doc(
      publicDb,
      "platform_configuration",
      "policy_enforcement",
  )));
  await assertFails(setDoc(doc(
      adminDb,
      "platform_policies",
      "forged",
  ), {status: "published"}));
  await assertFails(updateDoc(doc(
      adminDb,
      "platform_configuration",
      "policy_enforcement",
  ), {enabled: true}));
  await assertFails(updateDoc(
      doc(ownerDb, "policy_acceptances", "buyer"),
      {acceptedVersions: {privacy_notice: "forged"}},
  ));
  await assertFails(setDoc(doc(
      ownerDb,
      "policy_acceptance_events",
      "forged",
  ), {ownerUid: "buyer", event: "required_policies_accepted"}));
  await assertFails(getDoc(doc(
      ownerDb,
      "policy_command_receipts",
      "policy-receipt",
  )));
});

test("buyer cannot forge the seller identity on a new offer", async () => {
  const buyerDb = testEnvironment
      .authenticatedContext("buyer")
      .firestore();
  const forged = doc(buyerDb, "offers", "forged-offer");

  await assertFails(setDoc(forged, {
    proposedByUid: "buyer",
    buyerUid: "buyer",
    sellerUid: "buyer",
    listingId: "listing",
    status: "pending",
  }));
  await assertFails(setDoc(
      doc(buyerDb, "offers", "direct-client-offer"),
      {
        proposedByUid: "buyer",
        buyerUid: "buyer",
        sellerUid: "seller",
        listingId: "listing",
        offeredUnitPrice: 70,
        requestedQuantity: 54,
        status: "pending",
      },
  ));
});

test("saved listings are private and can only be changed by server commands", async () => {
  const buyerDb = testEnvironment
      .authenticatedContext("buyer")
      .firestore();
  const strangerDb = testEnvironment
      .authenticatedContext("stranger")
      .firestore();
  const saved = doc(buyerDb, "users", "buyer", "saved_listings", "listing");

  await assertSucceeds(getDoc(saved));
  await assertFails(getDoc(doc(
      strangerDb,
      "users",
      "buyer",
      "saved_listings",
      "listing",
  )));
  await assertFails(setDoc(doc(
      buyerDb,
      "users",
      "buyer",
      "saved_listings",
      "another-listing",
  ), {listingId: "another-listing"}));
  await assertFails(deleteDoc(saved));
  await assertFails(setDoc(doc(buyerDb, "listing_events", "forged-save"), {
    listingId: "listing",
    actorUid: "buyer",
    type: "save",
    createdAt: Timestamp.fromDate(new Date("2026-07-19T12:00:00.000Z")),
  }));
});

test("seller can still change safe auction notification preferences", async () => {
  const sellerDb = testEnvironment
      .authenticatedContext("seller")
      .firestore();
  const auction = doc(sellerDb, "public_listings", "auction");

  await assertSucceeds(updateDoc(auction, {
    notifyNewBids: false,
    updatedAt: new Date("2026-07-19T12:00:00.000Z"),
  }));
  await assertFails(deleteDoc(auction));
});

test("clients cannot create or convert authoritative auction state", async () => {
  const sellerDb = testEnvironment
      .authenticatedContext("seller")
      .firestore();
  const auction = doc(sellerDb, "public_listings", "new-auction");
  const validAuction = {
    sellerUid: "seller",
    status: "active",
    transactionType: "Auction",
    auctionStatus: "scheduled",
    auctionStartAt: Timestamp.fromDate(
        new Date("2026-07-20T12:00:00.000Z"),
    ),
    auctionEndAt: Timestamp.fromDate(
        new Date("2026-07-27T12:00:00.000Z"),
    ),
    startingBid: 100,
    minimumBidIncrement: 5,
    currentBid: 0,
    bidCount: 0,
  };

  const privateAuction = doc(sellerDb, "auction_private", "new-auction");
  await assertFails(setDoc(auction, validAuction));
  await assertFails(setDoc(privateAuction, {
    ownerUid: "seller",
    reservePrice: 175,
  }));
  await assertFails(updateDoc(
      doc(sellerDb, "public_listings", "listing"),
      {
        transactionType: "Auction",
        auctionStatus: "live",
        startingBid: 100,
        currentBid: 0,
        minimumBidIncrement: 5,
      },
  ));
});

test("listing revision history is immutable and private to owner or admin", async () => {
  const sellerDb = testEnvironment
      .authenticatedContext("seller")
      .firestore();
  const buyerDb = testEnvironment
      .authenticatedContext("buyer")
      .firestore();
  const adminDb = testEnvironment
      .authenticatedContext("admin", administratorClaims)
      .firestore();
  const sellerRevision = doc(
      sellerDb,
      "public_listings",
      "listing",
      "revisions",
      "2",
  );

  await assertSucceeds(getDoc(sellerRevision));
  await assertSucceeds(getDoc(doc(
      adminDb,
      "public_listings",
      "listing",
      "revisions",
      "2",
  )));
  await assertFails(getDoc(doc(
      buyerDb,
      "public_listings",
      "listing",
      "revisions",
      "2",
  )));
  await assertFails(updateDoc(sellerRevision, {event: "forged"}));
  await assertFails(setDoc(doc(
      sellerDb,
      "public_listings",
      "listing",
      "revisions",
      "3",
  ), {
    actorUid: "seller",
    event: "forged",
    revision: 3,
  }));
  await assertFails(deleteDoc(sellerRevision));
});

test("disabled auction and Dispatch flags block legacy direct clients", async () => {
  await testEnvironment.withSecurityRulesDisabled(async (context) => {
    await setDoc(
        doc(context.firestore(), "platform_configuration", "phase1_features"),
        phase1Features({auctions: false, dispatch: false, revision: 2}),
    );
  });
  const sellerDb = testEnvironment
      .authenticatedContext("seller")
      .firestore();
  const carrierDb = testEnvironment
      .authenticatedContext("carrier")
      .firestore();

  await assertFails(setDoc(
      doc(sellerDb, "public_listings", "disabled-auction"),
      {
        sellerUid: "seller",
        status: "active",
        transactionType: "Auction",
        auctionStatus: "scheduled",
        auctionStartAt: Timestamp.fromDate(
            new Date("2026-07-20T12:00:00.000Z"),
        ),
        auctionEndAt: Timestamp.fromDate(
            new Date("2026-07-27T12:00:00.000Z"),
        ),
        startingBid: 100,
        minimumBidIncrement: 5,
        currentBid: 0,
        bidCount: 0,
      },
  ));
  await assertFails(getDoc(
      doc(carrierDb, "dispatch_carriers", "carrier"),
  ));
});

test("ownership verification and Dispatch provider approval cannot be forged", async () => {
  const unverifiedDb = testEnvironment
      .authenticatedContext("unverified")
      .firestore();
  const verifiedDb = testEnvironment
      .authenticatedContext("verified-provider", {
        email_verified: true,
        phone_number: "+12505550123",
      })
      .firestore();
  const sellerDb = testEnvironment
      .authenticatedContext("seller")
      .firestore();

  await assertFails(updateDoc(doc(sellerDb, "users", "seller"), {
    emailOwnershipVerified: true,
    phoneOwnershipVerified: true,
    verifiedPhoneE164: "+12505550123",
  }));
  await assertFails(setDoc(
      doc(unverifiedDb, "dispatch_carriers", "unverified"),
      {ownerUid: "unverified", operatingName: "Unverified Transport"},
  ));
  await assertFails(setDoc(
      doc(verifiedDb, "dispatch_carriers", "verified-provider"),
      {
        ownerUid: "verified-provider",
        operatingName: "Verified Transport",
        status: "active",
        availableForHire: true,
      },
  ));
  await assertFails(setDoc(
      doc(verifiedDb, "account_phone_registry", "forged"),
      {uid: "verified-provider", phoneE164: "+12505550123"},
  ));
  await assertFails(setDoc(
      doc(verifiedDb, "security_rate_limits", "forged"),
      {actorUid: "verified-provider", scope: "marketplace", count: 0},
  ));
  await assertFails(getDoc(
      doc(verifiedDb, "security_rate_limits", "forged"),
  ));
});

test("Dispatch provider review history is immutable and participant limited", async () => {
  const carrierDb = testEnvironment
      .authenticatedContext("carrier")
      .firestore();
  const strangerDb = testEnvironment
      .authenticatedContext("buyer")
      .firestore();
  const adminDb = testEnvironment
      .authenticatedContext("admin", administratorClaims)
      .firestore();
  await assertSucceeds(getDoc(doc(carrierDb, "dispatch_carriers", "carrier")));
  await assertSucceeds(getDoc(doc(adminDb, "dispatch_carriers", "carrier")));
  await assertFails(getDoc(doc(strangerDb, "dispatch_carriers", "carrier")));
  const eventPath = "dispatch_provider_review_events/carrier-1";
  await assertSucceeds(getDoc(doc(carrierDb, eventPath)));
  await assertSucceeds(getDoc(doc(adminDb, eventPath)));
  await assertFails(getDoc(doc(strangerDb, eventPath)));
  await assertFails(updateDoc(doc(carrierDb, eventPath), {status: "active"}));
  await assertFails(setDoc(
      doc(adminDb, "dispatch_provider_review_events", "forged"),
      {providerUid: "carrier", status: "active"},
  ));
});

test("only the auction owner can read the reserve amount", async () => {
  const sellerDb = testEnvironment
      .authenticatedContext("seller")
      .firestore();
  const buyerDb = testEnvironment
      .authenticatedContext("buyer")
      .firestore();

  await assertSucceeds(
      getDoc(doc(sellerDb, "auction_private", "auction")),
  );
  await assertFails(
      getDoc(doc(buyerDb, "auction_private", "auction")),
  );
});

test("listing drafts are private and command-owned", async () => {
  const sellerDb = testEnvironment
      .authenticatedContext("seller")
      .firestore();
  const buyerDb = testEnvironment
      .authenticatedContext("buyer")
      .firestore();
  const adminDb = testEnvironment
      .authenticatedContext("admin", administratorClaims)
      .firestore();
  const draft = doc(sellerDb, "marketplace_listing_drafts", "seller-draft");

  await assertSucceeds(getDoc(draft));
  await assertSucceeds(getDoc(doc(
      adminDb,
      "marketplace_listing_drafts",
      "seller-draft",
  )));
  await assertFails(getDoc(doc(
      buyerDb,
      "marketplace_listing_drafts",
      "seller-draft",
  )));
  await assertFails(updateDoc(draft, {status: "ready_to_publish"}));
  await assertFails(deleteDoc(draft));
  await assertFails(setDoc(
      doc(sellerDb, "marketplace_listing_drafts", "forged"),
      {sellerUid: "seller", status: "ready_to_publish"},
  ));
});

test("Dispatch job, quote, and award state cannot be forged by clients", async () => {
  const carrierDb = testEnvironment
      .authenticatedContext("carrier")
      .firestore();
  const ownerDb = testEnvironment
      .authenticatedContext("buyer")
      .firestore();

  await assertFails(setDoc(doc(carrierDb, "dispatch_bids", "forged"), {
    jobId: "job",
    carrierUid: "carrier",
    amount: 1,
    status: "pending",
    revision: 1,
    vehicleId: "truck",
  }));
  await assertFails(updateDoc(doc(carrierDb, "dispatch_bids", "bid"), {
    amount: 1,
    revision: 2,
  }));
  await assertFails(updateDoc(doc(ownerDb, "dispatch_jobs", "job"), {
    status: "awarded",
    awardedBidId: "bid",
    awardedCarrierUid: "carrier",
    awardedAmount: 1,
    revision: 2,
  }));
  await assertFails(updateDoc(doc(ownerDb, "dispatch_jobs", "job"), {
    title: "Updated pipe load",
    revision: 2,
    updatedAt: Timestamp.fromDate(
        new Date("2026-07-19T12:00:00.000Z"),
    ),
  }));
  await assertFails(setDoc(doc(ownerDb, "dispatch_jobs", "forged"), {
    createdByUid: "buyer",
    title: "Forged job",
    pickupLabel: "A",
    deliveryLabel: "B",
    truckingDate: Timestamp.fromDate(
        new Date("2026-07-20T12:00:00.000Z"),
    ),
    loadDetails: "Pipe",
    status: "open",
    bidCount: 0,
    revision: 1,
  }));
  await assertFails(setDoc(
      doc(ownerDb, "dispatch_jobs", "job", "revisions", "2"),
      {
        actorUid: "buyer",
        event: "request_updated",
        revision: 2,
      },
  ));
});

test("bounded Dispatch discovery queries preserve participant access", async () => {
  const carrierDb = testEnvironment
      .authenticatedContext("carrier")
      .firestore();
  const ownerDb = testEnvironment
      .authenticatedContext("buyer")
      .firestore();
  const strangerDb = testEnvironment
      .authenticatedContext("stranger")
      .firestore();

  await assertSucceeds(getDocs(query(
      collection(carrierDb, "dispatch_jobs"),
      where("status", "==", "open"),
      orderBy("createdAt", "desc"),
      limit(24),
  )));
  await assertSucceeds(getDocs(query(
      collection(ownerDb, "dispatch_jobs"),
      where("createdByUid", "==", "buyer"),
      orderBy("updatedAt", "desc"),
      limit(24),
  )));
  await assertSucceeds(getDocs(query(
      collection(carrierDb, "dispatch_bids"),
      where("carrierUid", "==", "carrier"),
      orderBy("updatedAt", "desc"),
      limit(24),
  )));
  await assertSucceeds(getDocs(query(
      collection(ownerDb, "dispatch_bids"),
      where("jobId", "==", "job"),
      orderBy("updatedAt", "desc"),
      limit(24),
  )));
  await assertFails(getDocs(query(
      collection(strangerDb, "dispatch_bids"),
      where("jobId", "==", "job"),
      orderBy("updatedAt", "desc"),
      limit(24),
  )));
});

test("Dispatch transaction and proof history are participant-only", async () => {
  const carrierDb = testEnvironment
      .authenticatedContext("carrier")
      .firestore();
  const customerDb = testEnvironment
      .authenticatedContext("buyer")
      .firestore();
  const strangerDb = testEnvironment
      .authenticatedContext("stranger")
      .firestore();
  const settlement = doc(customerDb, "dispatch_transactions", "job");

  await assertSucceeds(getDoc(settlement));
  await assertSucceeds(getDoc(doc(
      carrierDb,
      "dispatch_transactions",
      "job",
      "revisions",
      "1",
  )));
  await assertFails(getDoc(doc(strangerDb, "dispatch_transactions", "job")));
  await assertFails(updateDoc(settlement, {
    status: "closed",
    proofOfDelivery: {receiverName: "Forged"},
  }));
  await assertFails(setDoc(doc(
      carrierDb,
      "dispatch_transactions",
      "job",
      "revisions",
      "2",
  ), {
    event: "mark_delivered",
    revision: 2,
  }));
});

test("account verification decisions are server-only and privately readable", async () => {
  const ownerDb = testEnvironment.authenticatedContext("buyer").firestore();
  const strangerDb = testEnvironment
      .authenticatedContext("stranger")
      .firestore();
  const adminDb = testEnvironment
      .authenticatedContext("admin", administratorClaims)
      .firestore();
  const requestRef = doc(ownerDb, "verification_requests", "buyer");

  await assertSucceeds(getDoc(requestRef));
  await assertSucceeds(getDoc(doc(
      ownerDb,
      "verification_review_events",
      "buyer-1-submitted",
  )));
  await assertSucceeds(getDoc(doc(
      adminDb,
      "verification_requests",
      "buyer",
  )));
  await assertFails(getDoc(doc(
      strangerDb,
      "verification_requests",
      "buyer",
  )));
  await assertFails(updateDoc(requestRef, {status: "approved"}));
  await assertFails(updateDoc(doc(
      adminDb,
      "verification_requests",
      "buyer",
  ), {status: "approved"}));
  await assertFails(setDoc(doc(
      ownerDb,
      "verification_review_events",
      "forged",
  ), {
    userUid: "buyer",
    event: "approved",
    status: "approved",
  }));
});

test("account privacy records are owner-readable and server-only", async () => {
  const ownerDb = testEnvironment.authenticatedContext("buyer").firestore();
  const strangerDb = testEnvironment
      .authenticatedContext("stranger")
      .firestore();
  const exportRef = doc(ownerDb, "account_exports", "buyer-export");
  const chunkRef = doc(
      ownerDb,
      "account_exports",
      "buyer-export",
      "chunks",
      "000000",
  );

  await assertSucceeds(getDoc(exportRef));
  await assertSucceeds(getDoc(chunkRef));
  await assertSucceeds(getDoc(doc(
      ownerDb,
      "account_deletion_requests",
      "buyer",
  )));
  await assertSucceeds(getDoc(doc(
      ownerDb,
      "account_privacy_events",
      "buyer-exported",
  )));
  await assertSucceeds(getDoc(doc(
      ownerDb,
      "users",
      "buyer",
      "account_devices",
      "browser",
  )));
  await assertFails(getDoc(doc(
      strangerDb,
      "account_exports",
      "buyer-export",
  )));
  await assertFails(setDoc(doc(ownerDb, "account_exports", "forged"), {
    ownerUid: "buyer",
    status: "ready",
  }));
  await assertFails(updateDoc(exportRef, {status: "expired"}));
  await assertFails(setDoc(doc(
      ownerDb,
      "users",
      "buyer",
      "account_devices",
      "forged",
  ), {
    ownerUid: "buyer",
    label: "Forged device",
    platform: "web",
    status: "active",
  }));
  await assertFails(getDoc(doc(
      strangerDb,
      "users",
      "buyer",
      "account_devices",
      "browser",
  )));
  await assertFails(deleteDoc(doc(ownerDb, "users", "buyer")));
});

test("paused accounts retain their own privacy controls and cannot write or read other accounts", async () => {
  const owner = testEnvironment.authenticatedContext("buyer").firestore();
  const stranger = testEnvironment.authenticatedContext("stranger").firestore();
  const ownerLock = doc(owner, "account_deletion_tombstones", "buyer");
  await assertSucceeds(getDoc(ownerLock));
  await testEnvironment.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), "account_deletion_tombstones", "buyer"), {
      status: "paused",
    });
  });
  const status = await assertSucceeds(getDoc(ownerLock));
  assert.equal(status.data().status, "paused");
  await assertSucceeds(getDoc(doc(owner, "account_deletion_requests", "buyer")));
  await assertSucceeds(getDoc(doc(owner, "account_exports", "buyer-export")));
  await assertSucceeds(getDocs(collection(owner, "account_exports", "buyer-export", "chunks")));
  await assertFails(getDoc(doc(stranger, "account_deletion_tombstones", "buyer")));
  await assertFails(updateDoc(doc(owner, "users", "buyer"), {display_name: "Locked"}));
  await assertFails(deleteDoc(ownerLock));
  await assertFails(getDoc(doc(owner, "anonymous_usage_totals", "2026-11-30")));
  await testEnvironment.withSecurityRulesDisabled(async (context) => {
    await deleteDoc(doc(context.firestore(), "account_deletion_tombstones", "buyer"));
  });
  await assertSucceeds(getDoc(doc(owner, "users", "buyer")));
});

test("deletion tombstones block cached authenticated tokens", async () => {
  await testEnvironment.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, "users", "deleting-user"), {
      accountType: "personal",
      accountVerified: false,
      userScore: 70,
    });
    await setDoc(doc(db, "account_deletion_tombstones", "deleting-user"), {
      ownerUid: "deleting-user",
      status: "processing",
    });
  });
  const cachedTokenDb = testEnvironment
      .authenticatedContext("deleting-user")
      .firestore();
  await assertFails(getDoc(doc(cachedTokenDb, "users", "deleting-user")));
  await assertFails(updateDoc(doc(
      cachedTokenDb,
      "users",
      "deleting-user",
  ), {displayName: "Recreated data"}));
  await assertFails(setDoc(doc(
      cachedTokenDb,
      "users",
      "deleting-user",
      "saved_listings",
      "listing",
  ), {listingId: "listing"}));
});

test("notification endpoints and delivery evidence are server-controlled", async () => {
  const ownerDb = testEnvironment.authenticatedContext("buyer").firestore();
  const strangerDb = testEnvironment.authenticatedContext("stranger").firestore();
  const endpoint = doc(
      ownerDb, "users", "buyer", "notification_endpoints", "phone",
  );
  const notification = doc(
      ownerDb, "users", "buyer", "notifications", "offer-update",
  );

  await assertSucceeds(getDoc(endpoint));
  await assertFails(getDoc(doc(
      strangerDb, "users", "buyer", "notification_endpoints", "phone",
  )));
  await assertFails(setDoc(doc(
      ownerDb, "users", "buyer", "notification_endpoints", "forged",
  ), {
    ownerUid: "buyer",
    platform: "web",
    status: "active",
    token: "forged-client-token",
  }));
  await assertFails(updateDoc(endpoint, {status: "active"}));
  await assertSucceeds(updateDoc(notification, {
    read: true,
    readAt: Timestamp.fromDate(new Date("2026-07-19T13:00:00.000Z")),
  }));
  await assertFails(updateDoc(notification, {
    externalDeliveryStatus: "failed",
  }));
  await assertFails(getDoc(doc(
      ownerDb, "notification_delivery_events", "private-event",
  )));
  await assertFails(setDoc(doc(
      ownerDb, "notification_delivery_failures", "forged-failure",
  ), {status: "open"}));
});

test("new personal profile baseline and mapped community are writable", async () => {
  const uid = "new-profile-user";
  const db = testEnvironment.authenticatedContext(uid).firestore();
  const updatedAt = Timestamp.fromDate(new Date("2026-08-06T00:00:00.000Z"));

  await assertSucceeds(setDoc(doc(db, "users", uid), {
    uid,
    accountType: "personal",
    userScore: 70,
    accountVerified: false,
    display_name: "New Seller",
    pendingPhoneE164: "+12507194015",
    baseCommunity: "Grande Prairie, Alberta",
    primaryCommunityLocation: {
      ownerUid: uid,
      exactGeoPoint: new GeoPoint(55.1707, -118.7947),
      fullAddress: "Private street address",
      nearestTown: "Grande Prairie",
      region: "Alberta",
      postalCode: "T8V 0X9",
      country: "Canada",
      accessNotes: "Private notes",
      visibility: "approximate",
      publicName: "Grande Prairie, Alberta",
      updatedAt,
    },
    sellerBio: "Oilfield marketplace seller and buyer.",
    preferredContact: "In-app message",
    personalProfileComplete: true,
    profileComplete: true,
    profileCompletion: 100,
    profileUpdatedAt: updatedAt,
  }));

  await assertSucceeds(setDoc(doc(db, "public_seller_profiles", uid), {
    ownerUid: uid,
    displayName: "New Seller",
    description: "Oilfield marketplace seller and buyer.",
    baseCommunity: "Grande Prairie, Alberta",
    primaryCommunity: {
      locationVisibility: "approximate",
      publicLocationName: "Grande Prairie, Alberta",
      nearestTown: "Grande Prairie",
      region: "Alberta",
      country: "Canada",
      approximateRadiusKm: 10,
      publicGeoPoint: new GeoPoint(55.15, -118.8),
    },
    primaryCommunityGeoPoint: new GeoPoint(55.15, -118.8),
    primaryCommunityTown: "Grande Prairie",
    primaryCommunityRegion: "Alberta",
    primaryCommunityCountry: "Canada",
    updatedAt,
  }));
});

test("Partner With Us and Commercial Insurance collections enforce public read projection, submitter-only access, and server-only writes", async () => {
  await testEnvironment.withSecurityRulesDisabled(async (context) => {
    const seedDb = context.firestore();
    await setDoc(doc(seedDb, "partner_public_showcases", "ford-fleet-2026"), {
      partnerName: "Ford Pro Commercial Fleet",
      active: true,
    });
    await setDoc(doc(seedDb, "partner_showcases", "ford-fleet-2026"), {
      partnerName: "Ford Pro Commercial Fleet",
      contactEmail: "fleet@ford.example.com",
    });
    await setDoc(doc(seedDb, "partner_inquiries", "inq-1"), {
      companyName: "Ford Pro Commercial Fleet",
      submitterUid: "buyer",
    });
    await setDoc(doc(seedDb, "partner_deal_leads", "lead-1"), {
      companyName: "Redwater Hauling",
      submitterUid: "buyer",
    });
    await setDoc(doc(seedDb, "partner_program_audit_events", "aud-1"), {
      action: "review_partner_inquiry",
    });
    await setDoc(doc(seedDb, "insurance_public_providers", "prov-1"), {
      companyName: "Lone Star Basin Risk MGA",
      active: true,
    });
    await setDoc(doc(seedDb, "insurance_providers", "prov-1"), {
      companyName: "Lone Star Basin Risk MGA",
      adminNotes: "Internal underwriting contact",
    });
    await setDoc(doc(seedDb, "insurance_provider_applications", "papp-1"), {
      companyName: "Lone Star Basin Risk MGA",
      submitterUid: "seller",
    });
    await setDoc(doc(seedDb, "insurance_rate_applications", "rapp-1"), {
      companyName: "Redwater Hauling",
      submitterUid: "buyer",
    });
    await setDoc(doc(seedDb, "insurance_audit_events", "iaud-1"), {
      action: "review_provider_application",
    });
  });

  const publicDb = testEnvironment.unauthenticatedContext().firestore();
  const buyerDb = testEnvironment.authenticatedContext("buyer").firestore();
  const sellerDb = testEnvironment.authenticatedContext("seller").firestore();
  const strangerDb = testEnvironment.authenticatedContext("stranger").firestore();
  const adminDb = testEnvironment
      .authenticatedContext("admin", administratorClaims)
      .firestore();

  // Public projections are readable by everyone, never client-writable
  await assertSucceeds(getDoc(doc(publicDb, "partner_public_showcases", "ford-fleet-2026")));
  await assertSucceeds(getDoc(doc(publicDb, "insurance_public_providers", "prov-1")));
  await assertFails(setDoc(doc(adminDb, "partner_public_showcases", "forged"), {active: true}));
  await assertFails(setDoc(doc(adminDb, "insurance_public_providers", "forged"), {active: true}));

  // Admin master records & audit logs are strictly admin-readable and server-only writable
  await assertFails(getDoc(doc(buyerDb, "partner_showcases", "ford-fleet-2026")));
  await assertFails(getDoc(doc(buyerDb, "insurance_providers", "prov-1")));
  await assertSucceeds(getDoc(doc(adminDb, "partner_showcases", "ford-fleet-2026")));
  await assertSucceeds(getDoc(doc(adminDb, "insurance_providers", "prov-1")));
  await assertFails(getDoc(doc(buyerDb, "partner_program_audit_events", "aud-1")));
  await assertFails(getDoc(doc(buyerDb, "insurance_audit_events", "iaud-1")));
  await assertSucceeds(getDoc(doc(adminDb, "partner_program_audit_events", "aud-1")));
  await assertSucceeds(getDoc(doc(adminDb, "insurance_audit_events", "iaud-1")));

  // Inquiries, deal leads, provider apps, and rate apps are submitter- or admin-readable only, server-only writable
  await assertSucceeds(getDoc(doc(buyerDb, "partner_inquiries", "inq-1")));
  await assertFails(getDoc(doc(strangerDb, "partner_inquiries", "inq-1")));
  await assertSucceeds(getDoc(doc(adminDb, "partner_inquiries", "inq-1")));
  await assertFails(setDoc(doc(buyerDb, "partner_inquiries", "forged"), {submitterUid: "buyer"}));

  await assertSucceeds(getDoc(doc(buyerDb, "partner_deal_leads", "lead-1")));
  await assertFails(getDoc(doc(strangerDb, "partner_deal_leads", "lead-1")));

  await assertSucceeds(getDoc(doc(sellerDb, "insurance_provider_applications", "papp-1")));
  await assertFails(getDoc(doc(buyerDb, "insurance_provider_applications", "papp-1")));
  await assertSucceeds(getDoc(doc(adminDb, "insurance_provider_applications", "papp-1")));
  await assertFails(setDoc(doc(sellerDb, "insurance_provider_applications", "forged"), {submitterUid: "seller"}));

  await assertSucceeds(getDoc(doc(buyerDb, "insurance_rate_applications", "rapp-1")));
  await assertFails(getDoc(doc(strangerDb, "insurance_rate_applications", "rapp-1")));
  await assertSucceeds(getDoc(doc(adminDb, "insurance_rate_applications", "rapp-1")));
  await assertFails(setDoc(doc(buyerDb, "insurance_rate_applications", "forged"), {submitterUid: "buyer"}));
});

test("shop_product_suggestions allows public & signed-in item suggestions while restricting read/review to Store Staff & Admins", async () => {
  await testEnvironment.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, "shop_staff", "joan"), {
      uid: "joan",
      email: "joan@example.com",
      role: "store_manager",
      active: true,
    });
  });

  const publicDb = testEnvironment.unauthenticatedContext().firestore();
  const shopperDb = testEnvironment.authenticatedContext("shopper").firestore();
  const joanDb = testEnvironment
      .authenticatedContext("joan", {email_verified: true})
      .firestore();
  const adminDb = testEnvironment
      .authenticatedContext("admin", administratorClaims)
      .firestore();

  const now = Timestamp.fromDate(new Date("2026-11-07T10:00:00.000Z"));

  // Unauthenticated visitor can suggest a helpful product
  await assertSucceeds(setDoc(doc(publicDb, "shop_product_suggestions", "sug-guest-1"), {
    productName: "Klein Tools 935DAG Digital Angle Gauge",
    productUrl: "https://www.amazon.com/dp/B07ZWW3BW5",
    categoryCode: "measuring_inspection",
    notes: "Essential magnetic bevel box for pipefitters",
    submitterName: "Field Welder",
    contactEmail: "",
    submitterUid: null,
    status: "pending",
    createdAt: now,
  }));

  // Signed-in user can suggest a helpful product with matching uid
  await assertSucceeds(setDoc(doc(shopperDb, "shop_product_suggestions", "sug-user-1"), {
    productName: "Makita 18V Brushless Cordless Angle Grinder",
    productUrl: "https://shopee.ph/Makita-Grinder",
    categoryCode: "power_hand_tools",
    notes: "Great cordless grinder",
    submitterName: "Alex",
    contactEmail: "alex@example.com",
    submitterUid: "shopper",
    status: "pending",
    createdAt: now,
  }));

  // Forged status, non-HTTPS URL, or spoofed submitterUid are rejected
  await assertFails(setDoc(doc(publicDb, "shop_product_suggestions", "sug-bad-1"), {
    productName: "Klein Tools 935DAG",
    productUrl: "javascript:alert(1)",
    categoryCode: "measuring_inspection",
    notes: "",
    submitterName: "",
    contactEmail: "",
    submitterUid: null,
    status: "pending",
    createdAt: now,
  }));
  await assertFails(setDoc(doc(shopperDb, "shop_product_suggestions", "sug-bad-2"), {
    productName: "Klein Tools 935DAG",
    productUrl: "",
    categoryCode: "measuring_inspection",
    notes: "",
    submitterName: "",
    contactEmail: "",
    submitterUid: "other-user",
    status: "pending",
    createdAt: now,
  }));

  // General public and ordinary shoppers cannot read or update suggestions
  await assertFails(getDoc(doc(publicDb, "shop_product_suggestions", "sug-guest-1")));
  await assertFails(getDoc(doc(shopperDb, "shop_product_suggestions", "sug-guest-1")));
  await assertFails(updateDoc(doc(shopperDb, "shop_product_suggestions", "sug-guest-1"), {
    status: "added",
  }));

  // Active Store Staff (Joan) and Administrators can read and mark suggestions added/dismissed
  await assertSucceeds(getDoc(doc(joanDb, "shop_product_suggestions", "sug-guest-1")));
  await assertSucceeds(getDoc(doc(adminDb, "shop_product_suggestions", "sug-user-1")));
  await assertSucceeds(updateDoc(doc(joanDb, "shop_product_suggestions", "sug-guest-1"), {
    status: "added",
    reviewedByUid: "joan",
    reviewedAt: now,
  }));
});
