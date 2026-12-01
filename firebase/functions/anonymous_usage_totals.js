"use strict";

const COLLECTION = "anonymous_usage_totals";
const METRICS = new Set([
  "listingViews", "listingSaves", "listingUnsaves", "listingShares",
  "listingMessageStarts", "listingOffers", "shopOutboundClicks",
]);

function usageDay(date) {
  // Retain the whole UTC day for three years after its close.
  const expiresAt = new Date(Date.UTC(
      date.getUTCFullYear(), date.getUTCMonth(), date.getUTCDate() + 1,
  ));
  expiresAt.setUTCFullYear(expiresAt.getUTCFullYear() + 3);
  return {key: date.toISOString().slice(0, 10), expiresAt};
}

function addAnonymousUsageTotal(db, writer, FieldValue, metric, date = new Date()) {
  if (!METRICS.has(metric)) throw new Error("Unknown anonymous usage metric.");
  const {key, expiresAt} = usageDay(date);
  if (expiresAt <= new Date()) return;
  writer.set(db.collection(COLLECTION).doc(key), {
    expiresAt,
    [metric]: FieldValue.increment(1),
  }, {merge: true});
}

async function cleanupExpiredAnonymousUsageTotals(db, now = new Date()) {
  const query = db.collection(COLLECTION).where("expiresAt", "<=", now).limit(400);
  let removed = 0;
  let page = await query.get();
  while (!page.empty) {
    const batch = db.batch();
    for (const day of page.docs) batch.delete(day.ref);
    await batch.commit();
    removed += page.size;
    if (page.size < 400) break;
    page = await query.get();
  }
  return removed;
}

module.exports = {addAnonymousUsageTotal, cleanupExpiredAnonymousUsageTotals};
