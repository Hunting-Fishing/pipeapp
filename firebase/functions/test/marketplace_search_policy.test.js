"use strict";

const assert = require("node:assert/strict");
const test = require("node:test");
const {
  buildMarketplaceSearchTokens,
  normalizeMarketplaceSearchText,
  searchIndexVersion,
} = require("../marketplace_listing_policy");

test("marketplace search normalization is bounded and deterministic", () => {
  assert.equal(
      normalizeMarketplaceSearchText("  CAT-320 Hydraulic Excavator extra "),
      "cat 320 hydraulic",
  );
  assert.equal(normalizeMarketplaceSearchText("A"), "a");
  assert.equal(searchIndexVersion, 2);
  assert.equal(
      normalizeMarketplaceSearchText("Montréal, Québec"),
      "montreal quebec",
  );
  assert.equal(normalizeMarketplaceSearchText("México"), "mexico");
});

test("listing index supports prefixes and adjacent industrial terms", () => {
  const tokens = buildMarketplaceSearchTokens({
    title: "CAT 320 Hydraulic Excavator",
    category: "Heavy Equipment",
    nearestTown: "Dawson Creek",
    description: "Low-hour tracked machine",
  });

  assert.ok(tokens.includes("cat"));
  assert.ok(tokens.includes("cat 320"));
  assert.ok(tokens.includes("hydraulic exc"));
  assert.ok(tokens.includes("dawson cr"));
  assert.ok(tokens.includes("tracked machine"));
  assert.equal(tokens.length, new Set(tokens).size);
  assert.ok(tokens.length <= 480);
});

test("listing index does not accept unlimited description growth", () => {
  const tokens = buildMarketplaceSearchTokens({
    title: "Pipe",
    description: Array.from({length: 600}, (_, index) => `term${index}`)
        .join(" "),
  });

  assert.ok(tokens.length <= 480);
  assert.ok(tokens.every((token) => token.length <= 64));
});

test("listing index tokenizes pipe color bands and tubular inspection status", () => {
  const redTokens = buildMarketplaceSearchTokens({
    title: "2-7/8 in Structural Tubing Lot",
    category: "Pipe, Tubing & Materials",
    productType: "Tubing",
    pipeBand: "Red band / structural",
    inspectionStatus: "Yard inspected & color-banded",
    inspectionDetails: "EMI tally >50% wall loss No. 5 structural",
  });

  assert.ok(redTokens.includes("red"));
  assert.ok(redTokens.includes("red ban"));
  assert.ok(redTokens.includes("red band"));
  assert.ok(redTokens.includes("structural"));
  assert.ok(redTokens.includes("inspected"));
  assert.ok(redTokens.includes("emi tally"));

  const mtrWhiteTokens = buildMarketplaceSearchTokens({
    title: "5-1/2 in L-80 Casing",
    category: "Pipe, Tubing & Materials",
    productType: "Casing",
    pipeBand: "Double yellow band",
    inspectionStatus: "Mill Test Report (MTR) available",
  });

  assert.ok(mtrWhiteTokens.includes("double yellow"));
  assert.ok(mtrWhiteTokens.includes("yellow band"));
  assert.ok(mtrWhiteTokens.includes("mtr"));
  assert.ok(mtrWhiteTokens.includes("inspected"));

  const fullPipeWithLongNotes = buildMarketplaceSearchTokens({
    title: "5-1/2 L80 BTC OCTG Casing — 420 Joints",
    category: "Pipe, Tubing & Materials",
    productType: "Casing",
    pipeSize: "5-1/2 in",
    pipeSchedule: "Casing — 20.00 lb/ft (5-1/2 in)",
    pipeGrade: "L-80 (API 5CT Sour Service)",
    pipeConnection: "Buttress Thread (BTC)",
    pipeLengthRange: "Range 3 (38–45 ft / ~12.5 m)",
    pipeBand: "Yellow band",
    condition: "Used — Premium class",
    inspectionStatus: "Third-party inspected — report available",
    inspectionDetails:
        "Electromagnetic inspection completed September 2026 by independent inspector",
    publicLocationName: "Midland, Texas",
    nearestTown: "Midland",
    region: "Texas",
    country: "USA",
  });

  assert.ok(fullPipeWithLongNotes.includes("midland"));
  assert.ok(fullPipeWithLongNotes.includes("texas"));
  assert.ok(fullPipeWithLongNotes.includes("usa"));
  assert.ok(fullPipeWithLongNotes.includes("yellow band"));
});
