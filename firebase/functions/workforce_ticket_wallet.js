"use strict";

const {randomUUID} = require("node:crypto");

const fields = new Set(["id", "title", "issuer", "issuedOn", "expiresOn", "expiryKind"]);
function normalizeTicket(input) {
  if (!input || typeof input !== "object" || Array.isArray(input) ||
      Object.keys(input).some((key) => !fields.has(key))) {
    throw new TypeError("Invalid ticket fields");
  }
  function label(key) {
    const value = input[key];
    if (typeof value !== "string" || !value.trim() || value.length > 160) {
      throw new TypeError("Invalid " + key);
    }
    return value.trim();
  }
  function date(key) {
    const value = input[key];
    if (value == null || value === "") return null;
    if (typeof value !== "string" || !/^\d{4}-\d{2}-\d{2}$/.test(value)) {
      throw new TypeError("Invalid " + key);
    }
    const parsed = new Date(value + "T00:00:00Z");
    if (!Number.isFinite(parsed.getTime()) ||
        parsed.toISOString().slice(0, 10) !== value) {
      throw new TypeError("Invalid " + key);
    }
    return value;
  }
  const id = input.id == null ? randomUUID() : input.id;
  if (typeof id !== "string" || !/^[a-zA-Z0-9_-]{1,80}$/.test(id)) {
    throw new TypeError("Invalid ticket id");
  }
  const issuedOn = date("issuedOn");
  const expiresOn = date("expiresOn");
  const expiryKind = input.expiryKind;
  if (!["dated", "unknown", "no_fixed_expiry"].includes(expiryKind) ||
      (expiryKind === "dated") !== Boolean(expiresOn) ||
      (issuedOn && expiresOn && issuedOn > expiresOn)) {
    throw new TypeError("Invalid expiry");
  }
  return {id, title: label("title"), issuer: label("issuer"),
    issuedOn, expiresOn, expiryKind, evidenceStatus: "self_reported"};
}

function ticketDateStatus(ticket, today) {
  if (ticket.issuedOn && ticket.issuedOn > today) return "not_yet_effective";
  if (ticket.expiryKind === "unknown") return "unknown";
  if (ticket.expiryKind === "no_fixed_expiry") return "no_fixed_expiry";
  return ticket.expiresOn < today ? "expired" : "recorded_current";
}

// Dependency-injected private persistence. Not exported as a callable until
// account guard, feature flags, deletion lifecycle and emulator gates are wired.
function createTicketWallet(db, timestamp) {
  function collection(uid) {
    if (typeof uid !== "string" || !uid || uid.includes("/")) {
      throw new TypeError("Authenticated owner required");
    }
    return db.collection("users").doc(uid).collection("worker_credentials");
  }
  return {
    async save(uid, input) {
      const ticket = normalizeTicket(input);
      await collection(uid).doc(ticket.id).set({...ticket, updatedAt: timestamp()});
      return ticket;
    },
    async list(uid) {
      const result = await collection(uid).orderBy("updatedAt", "desc").limit(100).get();
      return result.docs.map((doc) => doc.data());
    },
    async remove(uid, id) {
      if (typeof id !== "string" || !/^[a-zA-Z0-9_-]{1,80}$/.test(id)) {
        throw new TypeError("Invalid ticket id");
      }
      await collection(uid).doc(id).delete();
    },
  };
}

module.exports = {normalizeTicket, ticketDateStatus, createTicketWallet};
