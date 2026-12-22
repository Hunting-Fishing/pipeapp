"use strict";
const {test} = require("node:test");
const assert = require("node:assert/strict");
const {normalizeTicket, ticketDateStatus, createTicketWallet} = require("../workforce_ticket_wallet");
const input = {id: "ticket1", title: "First aid", issuer: "Training provider",
  issuedOn: "2026-01-01", expiresOn: "2027-01-01", expiryKind: "dated"};
test("normalizes self-reported records", () => {
  assert.equal(normalizeTicket(input).evidenceStatus, "self_reported");
});
test("rejects forged verification and owner fields", () => {
  for (const extra of [{evidenceStatus: "verified"}, {ownerUid: "other"}]) {
    assert.throws(() => normalizeTicket({...input, ...extra}), TypeError);
  }
});
test("rejects impossible dates, reversed dates and unsafe IDs", () => {
  for (const extra of [{issuedOn: "2026-02-30"}, {expiresOn: "2025-01-01"}, {id: "../x"}]) {
    assert.throws(() => normalizeTicket({...input, ...extra}), TypeError);
  }
});
test("unknown expiry is not current", () => {
  const ticket = normalizeTicket({...input, expiryKind: "unknown", expiresOn: null});
  assert.equal(ticketDateStatus(ticket, "2026-12-22"), "unknown");
});
test("date status is independent from verification", () => {
  assert.equal(ticketDateStatus(normalizeTicket(input), "2027-01-02"), "expired");
  assert.equal(ticketDateStatus(normalizeTicket(input), "2027-01-01"), "recorded_current");
});
test("save awaits durable write and propagates failures", async () => {
  let resolve;
  let saved = false;
  const db = {collection: () => ({doc: () => ({collection: () => ({
    doc: () => ({set: () => new Promise((r) => { resolve = r; })}),
  })})})};
  const wallet = createTicketWallet(db, () => 1);
  const pending = wallet.save("owner", input).then(() => { saved = true; });
  await Promise.resolve();
  assert.equal(saved, false);
  resolve();
  await pending;
  assert.equal(saved, true);
  await assert.rejects(wallet.save("", input), TypeError);
});
