"use strict";

// Preserve the complete marketplace function surface and add the MFA-admin
// production-readiness control plane as a thin wrapper.
const coreExports = require("./bootstrap");
Object.assign(exports, coreExports);

const {onDocumentUpdated} = require("firebase-functions/v2/firestore");
const {HttpsError, onCall, onRequest} = require("firebase-functions/v2/https");
const {createAdminRuntime} = require("./admin_runtime");
const {protectedCallableOptions} = require("./app_check_config");
const {
  AccountSecurityError,
  requireAuthenticatedIdentity,
} = require("./account_security");
const {CommandPolicyError} = require("./marketplace_command_policy");
const {
  createPaymentReadinessAdmin,
} = require("./payment_readiness_admin");
const {createMarketplaceFeeAdmin} = require("./marketplace_fee_admin");
const {
  createMarketplaceTaxCompliance,
} = require("./marketplace_tax_compliance");
const {
  createMarketplaceTaxClaimLink,
} = require("./marketplace_tax_claim_link");
const {
  createMarketplaceTaxRegistrationAdmin,
} = require("./marketplace_tax_registration_admin");
const {
  createMarketplaceTaxRecovery,
} = require("./marketplace_tax_recovery");
const {
  createMembershipPlanManagement,
} = require("./membership_plan_management");
const {
  createMembershipProviderStateSync,
} = require("./membership_provider_state_sync");
const {createDispatchCommands} = require("./dispatch_commands");
const {
  adaptDispatchRequestInput,
} = require("./dispatch_request_input_adapter");
const {
  createDispatchFieldRequestCommands,
} = require("./dispatch_field_request_commands");
const {
  createDispatchRequestAttachmentCommands,
} = require("./dispatch_request_attachment_commands");
const {
  createDispatchSubscriptionProviderAccess,
} = require("./dispatch_subscription_provider_access");
const {
  createDispatchRequestLifecycleCommands,
} = require("./dispatch_request_lifecycle_commands");
const {
  createVipSubscriptionCommands,
} = require("./vip_subscription_commands");
const {
  createPolicyAcceptanceCommands,
} = require("./policy_acceptance_commands");
const {
  createNativeMembershipBilling,
} = require("./native_membership_billing");
const {
  APPLE_IAP_SECRET_NAMES,
  createAppleSandboxServerNotificationComposition,
} = require("./apple_native_billing_composition");
const {stripeSecretKey} = require("./stripe_marketplace_commands");
const {stripeSecretNames} = require("./stripe_runtime_environment");
const {
  createStripeProviderMigration,
} = require("./stripe_provider_migration");
const {
  createDirectoryCrmAdmin,
  directoryCrmSecretBindings,
} = require("./directory_crm_admin");

const admin = createAdminRuntime();
const readinessAdmin = createPaymentReadinessAdmin(admin);
const marketplaceFeeAdmin = createMarketplaceFeeAdmin(admin);
const marketplaceTaxCompliance = createMarketplaceTaxCompliance(admin);
const marketplaceTaxClaimLink = createMarketplaceTaxClaimLink(admin);
const marketplaceTaxRegistrationAdmin =
  createMarketplaceTaxRegistrationAdmin(admin);
const marketplaceTaxRecovery = createMarketplaceTaxRecovery(admin);
const membershipPlanManagement = createMembershipPlanManagement(admin);
const membershipProviderStateSync = createMembershipProviderStateSync(admin);
const dispatchCommands = createDispatchCommands(admin);
const dispatchFieldRequestCommands = createDispatchFieldRequestCommands(admin);
const dispatchRequestAttachmentCommands =
  createDispatchRequestAttachmentCommands(admin);
const membershipProviderAccess = createDispatchSubscriptionProviderAccess(admin);
const dispatchRequestLifecycleCommands =
  createDispatchRequestLifecycleCommands(admin);
const vipSubscriptionCommands = createVipSubscriptionCommands(admin);
const policyAcceptanceCommands = createPolicyAcceptanceCommands(admin);
const nativeMembershipBilling = createNativeMembershipBilling(admin, {
  appleSandboxCohortOnly: true,
});
const stripeProviderMigration = createStripeProviderMigration(admin);
const directoryCrmAdmin = createDirectoryCrmAdmin(admin);
const membershipStripeCallableOptions = Object.freeze({
  ...protectedCallableOptions,
  secrets: [stripeSecretKey.name],
});
const stripeMigrationCallableOptions = Object.freeze({
  ...protectedCallableOptions,
  secrets: stripeSecretNames,
});
const appleMembershipVerificationCallableOptions = Object.freeze({
  ...protectedCallableOptions,
  secrets: APPLE_IAP_SECRET_NAMES,
});
const appleSandboxNotificationOptions = Object.freeze({
  cors: false,
  invoker: "public",
  secrets: APPLE_IAP_SECRET_NAMES,
});
const directoryCrmCallableOptions = Object.freeze({
  ...protectedCallableOptions,
  secrets: directoryCrmSecretBindings,
});
let appleSandboxNotificationHandler = null;

function handleAppStoreServerNotificationsSandbox(request, response) {
  if (!appleSandboxNotificationHandler) {
    const composition = createAppleSandboxServerNotificationComposition({
      admin,
    });
    appleSandboxNotificationHandler = composition.httpHandler;
  }
  return appleSandboxNotificationHandler(request, response);
}

async function createVipSubscriptionCheckoutWithProviderGuard(request) {
  await membershipProviderAccess.requireNoBlockingProviderSubscription(request);
  return vipSubscriptionCommands.createVipSubscriptionCheckout(request);
}

function sameStrings(first, second) {
  if (!Array.isArray(first) || !Array.isArray(second) ||
      first.length !== second.length) {
    return false;
  }
  return first.every((value, index) => value === second[index]);
}

function dispatchJobId(request) {
  const jobId = String(request.data && request.data.jobId || "").trim();
  if (!jobId || jobId.length > 180 || jobId.includes("/")) {
    throw new HttpsError("invalid-argument", "jobId is missing or invalid.");
  }
  return jobId;
}

async function stampDispatchRequestMetadata(jobId, metadata) {
  const db = admin.firestore();
  const FieldValue = admin.firestore.FieldValue;
  const jobRef = db.collection("dispatch_jobs").doc(jobId);
  const privateRef = db.collection("dispatch_job_private").doc(jobId);
  await db.runTransaction(async (transaction) => {
    const [jobSnapshot, privateSnapshot] = await Promise.all([
      transaction.get(jobRef),
      transaction.get(privateRef),
    ]);
    if (!jobSnapshot.exists || !privateSnapshot.exists) {
      throw new HttpsError(
          "failed-precondition",
          "The Dispatch request could not be finalized.",
      );
    }
    const job = jobSnapshot.data() || {};
    const privateJob = privateSnapshot.data() || {};
    if (Number(job.requestSchemaVersion || 0) >= 2) {
      const samePublic = job.requestPath === metadata.requestPath &&
        job.routeRelevant === metadata.routeRelevant &&
        sameStrings(job.serviceCodes, metadata.serviceCodes);
      const samePrivate =
        privateJob.contactPreference === metadata.contactPreference;
      if (!samePublic || !samePrivate) {
        throw new HttpsError(
            "already-exists",
            "This Dispatch request identifier is already used with different service details.",
        );
      }
      return;
    }

    const publicMetadata = {
      requestSchemaVersion: metadata.requestSchemaVersion,
      requestPath: metadata.requestPath,
      routeRelevant: metadata.routeRelevant,
      serviceCodes: metadata.serviceCodes,
    };
    const privateMetadata = {
      requestSchemaVersion: metadata.requestSchemaVersion,
      contactPreference: metadata.contactPreference,
    };
    transaction.set(jobRef, {
      ...publicMetadata,
      updatedAt: FieldValue.serverTimestamp(),
    }, {merge: true});
    transaction.set(jobRef.collection("revisions").doc("1"),
        publicMetadata, {merge: true});
    transaction.set(privateRef, {
      ...privateMetadata,
      updatedAt: FieldValue.serverTimestamp(),
    }, {merge: true});
    transaction.set(privateRef.collection("revisions").doc("1"),
        privateMetadata, {merge: true});
  });
}

async function createDispatchJobWithRequestAdapter(request) {
  let adapted;
  let identity;
  try {
    identity = requireAuthenticatedIdentity(request);
    adapted = adaptDispatchRequestInput(request.data || {}, identity);
  } catch (error) {
    if (error instanceof HttpsError) throw error;
    if (error instanceof AccountSecurityError || error instanceof CommandPolicyError) {
      throw new HttpsError(error.code, error.message);
    }
    throw error;
  }

  if (adapted.enhanced && adapted.metadata &&
      adapted.metadata.requestPath === "field_service") {
    const result = await dispatchFieldRequestCommands.createFieldServiceRequest(
        {...request, data: adapted.commandData},
        adapted.metadata,
    );
    const jobId = String(result && result.jobId ||
      request.data && request.data.jobId || "").trim();
    await dispatchRequestAttachmentCommands.finalizeDispatchRequestAttachments({
      uid: identity.uid,
      jobId,
      attachments: adapted.metadata.attachments,
    });
    return result;
  }

  const result = await dispatchCommands.createDispatchJob({
    ...request,
    data: adapted.commandData,
  });
  if (adapted.enhanced && adapted.metadata) {
    const jobId = String(result && result.jobId ||
      request.data && request.data.jobId || "").trim();
    if (!jobId || jobId.includes("/")) {
      throw new HttpsError(
          "internal",
          "The Dispatch request identifier is unavailable.",
      );
    }
    await stampDispatchRequestMetadata(jobId, adapted.metadata);
    await dispatchRequestAttachmentCommands.finalizeDispatchRequestAttachments({
      uid: identity.uid,
      jobId,
      attachments: adapted.metadata.attachments,
    });
  }
  return result;
}

async function updateDispatchJobWithRequestRouter(request) {
  requireAuthenticatedIdentity(request);
  const jobId = dispatchJobId(request);
  const snapshot = await admin.firestore().collection("dispatch_jobs").doc(jobId).get();
  if (snapshot.exists && snapshot.data().requestPath === "field_service") {
    return dispatchFieldRequestCommands.updateFieldServiceRequest(request);
  }
  return dispatchCommands.updateDispatchJob(request);
}

exports.getPaymentProviderReadiness = onCall(
    protectedCallableOptions,
    readinessAdmin.getPaymentProviderReadiness,
);

exports.setPaymentProviderReadiness = onCall(
    protectedCallableOptions,
    readinessAdmin.setPaymentProviderReadiness,
);

exports.getDirectorySourcingAdmin = onCall(
    directoryCrmCallableOptions,
    directoryCrmAdmin.getDirectorySourcingAdmin,
);

exports.upsertDirectoryProspectAdmin = onCall(
    directoryCrmCallableOptions,
    directoryCrmAdmin.upsertDirectoryProspectAdmin,
);

exports.recordDirectoryOutreachAdmin = onCall(
    directoryCrmCallableOptions,
    directoryCrmAdmin.recordDirectoryOutreachAdmin,
);

exports.updateDirectoryProspectStatusAdmin = onCall(
    directoryCrmCallableOptions,
    directoryCrmAdmin.updateDirectoryProspectStatusAdmin,
);

exports.prepareLegacyStripeSellerMigration = onCall(
    stripeMigrationCallableOptions,
    stripeProviderMigration.prepareLegacyStripeSellerMigration,
);

exports.createLegacyStripeSellerMigrationOnboardingLink = onCall(
    stripeMigrationCallableOptions,
    stripeProviderMigration.createLegacyStripeSellerMigrationOnboardingLink,
);

exports.activateLegacyStripeSellerMigration = onCall(
    stripeMigrationCallableOptions,
    stripeProviderMigration.activateLegacyStripeSellerMigration,
);

exports.getMarketplaceFeeCatalog = onCall(
    protectedCallableOptions,
    marketplaceFeeAdmin.getMarketplaceFeeCatalog,
);

exports.getPublicMarketplaceFeeCatalog = onCall(
    protectedCallableOptions,
    marketplaceFeeAdmin.getPublicMarketplaceFeeCatalog,
);

exports.setMarketplaceListingFeeClassification = onCall(
    protectedCallableOptions,
    marketplaceFeeAdmin.setMarketplaceListingFeeClassification,
);

exports.getMarketplaceTaxProfile = onCall(
    protectedCallableOptions,
    marketplaceTaxCompliance.getMarketplaceTaxProfile,
);

exports.updateMarketplaceTaxProfile = onCall(
    protectedCallableOptions,
    marketplaceTaxCompliance.updateMarketplaceTaxProfile,
);

exports.submitMarketplaceTaxExemptionClaim = onCall(
    protectedCallableOptions,
    async (request) => {
      const result = await marketplaceTaxCompliance
          .submitMarketplaceTaxExemptionClaim(request);
      const transactionId = String(
          request.data && request.data.transactionId || "",
      ).trim();
      const claimId = String(result && result.claimId || "").trim();
      if (transactionId && claimId) {
        await marketplaceTaxClaimLink.attachMarketplaceTaxExemptionClaim({
          ...request,
          data: {transactionId, claimId},
        });
      }
      return result;
    },
);

exports.attachMarketplaceTaxExemptionClaim = onCall(
    protectedCallableOptions,
    marketplaceTaxClaimLink.attachMarketplaceTaxExemptionClaim,
);

exports.getMarketplaceTaxComplianceAdmin = onCall(
    protectedCallableOptions,
    marketplaceTaxCompliance.getMarketplaceTaxComplianceAdmin,
);

exports.reviewMarketplaceTaxExemptionClaim = onCall(
    protectedCallableOptions,
    marketplaceTaxCompliance.reviewMarketplaceTaxExemptionClaim,
);

exports.getMarketplaceTaxRegistrationAdmin = onCall(
    protectedCallableOptions,
    marketplaceTaxRegistrationAdmin.getMarketplaceTaxRegistrationAdmin,
);

exports.reviewMarketplaceTaxRegistration = onCall(
    protectedCallableOptions,
    marketplaceTaxRegistrationAdmin.reviewMarketplaceTaxRegistration,
);

exports.getMarketplaceTaxRecoveryAdmin = onCall(
    protectedCallableOptions,
    marketplaceTaxRecovery.getMarketplaceTaxRecoveryAdmin,
);

exports.createMarketplaceTaxRecoveryCase = onCall(
    protectedCallableOptions,
    marketplaceTaxRecovery.createMarketplaceTaxRecoveryCase,
);

exports.resolveMarketplaceTaxRecoveryCase = onCall(
    protectedCallableOptions,
    marketplaceTaxRecovery.resolveMarketplaceTaxRecoveryCase,
);

exports.getMembershipPlanStatus = onCall(
    protectedCallableOptions,
    membershipPlanManagement.getMembershipPlanStatus,
);

exports.changeMembershipPlan = onCall(
    membershipStripeCallableOptions,
    membershipPlanManagement.changeMembershipPlan,
);

// Override the legacy freight-shaped create callable without changing its
// public name or authoritative command. R4 metadata is server-derived and
// retry-safe, while legacy clients continue to pass through unchanged.
exports.createDispatchJob = onCall(
    protectedCallableOptions,
    policyAcceptanceCommands.requireCurrentPolicies(
        createDispatchJobWithRequestAdapter,
    ),
);

// Keep the existing public edit callable. Field-service drafts route to the R4
// field command; freight jobs continue through the established route-aware edit.
exports.updateDispatchJob = onCall(
    protectedCallableOptions,
    policyAcceptanceCommands.requireCurrentPolicies(
        updateDispatchJobWithRequestRouter,
    ),
);

exports.authorizeDispatchRequestUpload = onCall(
    protectedCallableOptions,
    policyAcceptanceCommands.requireCurrentPolicies(
        dispatchRequestAttachmentCommands.authorizeDispatchRequestUpload,
    ),
);

exports.cancelDispatchJob = onCall(
    protectedCallableOptions,
    policyAcceptanceCommands.requireCurrentPolicies(
        dispatchRequestLifecycleCommands.cancelDispatchJob,
    ),
);

// Override bootstrap's VIP checkout with the same cross-provider guard already
// used by Dispatch checkout. This prevents a second Stripe subscription and,
// once native store billing is active, prevents Stripe/store overlap as well.
exports.createVipSubscriptionCheckout = onCall(
    membershipStripeCallableOptions,
    policyAcceptanceCommands.requireCurrentPolicies(
        createVipSubscriptionCheckoutWithProviderGuard,
    ),
);

// This status endpoint itself has no store credentials. Deploy the cohort
// callables below with App Check enforcement enabled; current tester claims,
// exact server intents, readiness entry gates, and Apple-only verification
// secrets provide independent authorization and provider boundaries.
exports.getNativeMembershipBillingStatus = onCall(
    protectedCallableOptions,
    nativeMembershipBilling.getNativeMembershipBillingStatus,
);

// This internal-cohort stage is iOS-only. Entry and verification recheck the
// current Apple Sandbox tester claim, while every purchase remains bound to an
// opaque server intent. Android, scheduled reconciliation, and Production App
// Store notifications remain absent from the exported function surface.
exports.preflightNativeMembershipPurchase = onCall(
    protectedCallableOptions,
    nativeMembershipBilling.preflightNativeMembershipPurchase,
);

exports.preflightNativeMembershipRestore = onCall(
    protectedCallableOptions,
    nativeMembershipBilling.preflightNativeMembershipRestore,
);

exports.resumeNativeMembershipPurchaseIntent = onCall(
    protectedCallableOptions,
    nativeMembershipBilling.resumeNativeMembershipPurchaseIntent,
);

exports.markNativeMembershipPurchasePending = onCall(
    protectedCallableOptions,
    nativeMembershipBilling.markNativeMembershipPurchasePending,
);

exports.releaseNativeMembershipPurchaseIntent = onCall(
    protectedCallableOptions,
    nativeMembershipBilling.releaseNativeMembershipPurchaseIntent,
);

exports.verifyNativeMembershipPurchase = onCall(
    appleMembershipVerificationCallableOptions,
    nativeMembershipBilling.verifyNativeMembershipPurchase,
);

// Sandbox notification mutations use the environment-specific Firestore gate.
// Production notifications remain intentionally unexported.
exports.appStoreServerNotificationsSandbox = onRequest(
    appleSandboxNotificationOptions,
    handleAppStoreServerNotificationsSandbox,
);

exports.onDispatchMembershipProviderTerminalSync = onDocumentUpdated(
    "dispatch_subscription_provider_state/{uid}",
    membershipProviderStateSync.onDispatchProviderUpdated,
);

exports.onVipMembershipProviderTerminalSync = onDocumentUpdated(
    "vip_subscription_provider_state/{uid}",
    membershipProviderStateSync.onVipProviderUpdated,
);
