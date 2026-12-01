"use strict";

const {HttpsError} = require("firebase-functions/v2/https");

async function requireCallableAccountActive(admin, request, {allowPaused = false} = {}) {
  const uid = request && request.auth && request.auth.uid;
  if (!uid) return;
  const tombstone = await admin
      .firestore()
      .collection("account_deletion_tombstones")
      .doc(uid)
      .get();
  if (tombstone.exists) {
    if (tombstone.data()?.status === "paused") {
      if (allowPaused) return;
      throw new HttpsError(
          "failed-precondition",
          "Your account is paused. Open Account settings to resume it.",
      );
    }
    throw new HttpsError(
        "failed-precondition",
        "Account deletion is processing. Sign-in actions are no longer available.",
    );
  }
}

function guardCallableHandler(admin, handler, options) {
  return async (request) => {
    await requireCallableAccountActive(admin, request, options);
    return handler(request);
  };
}

module.exports = {
  guardCallableHandler,
  requireCallableAccountActive,
};
