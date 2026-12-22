"use strict";

const test = require("node:test");
const assert = require("node:assert/strict");
const {
  calculateMarketplaceFeeSnapshot,
  calculateRealEstatePlanEstimate,
  inferMarketplaceFeeClass,
} = require("../marketplace_fee_policy");

test("classifies pipe, tubing, casing and OCTG listings as pipe", () => {
  for (const productType of ["Pipe", "Tubing", "Casing", "OCTG", "Drill Pipe"]) {
    assert.equal(inferMarketplaceFeeClass({productType}), "pipe");
  }
  assert.equal(
      inferMarketplaceFeeClass({
        category: "Site & Property",
        productType: "Industrial Real Estate",
        title: "Pipe Yard & Shop for Sale",
      }),
      "real_estate_advertising",
  );
});

test("charges one dollar per stick for a normal pipe sale", () => {
  const fee = calculateMarketplaceFeeSnapshot({
    listing: {productType: "Oilfield Pipe"},
    agreedQuantity: 1000,
    agreedTotal: 40000,
    currency: "CAD",
  });
  assert.equal(fee.marketplaceFeeMinor, 100000);
  assert.equal(fee.marketplaceFee, 1000);
  assert.equal(fee.feePayer, "seller");
  assert.equal(fee.affiliateCommissionMinor, 20000);
});

test("enforces the twenty-five dollar minimum on small pipe sales", () => {
  const fee = calculateMarketplaceFeeSnapshot({
    listing: {category: "Tubing"},
    agreedQuantity: 5,
    agreedTotal: 100,
    currency: "CAD",
  });
  assert.equal(fee.marketplaceFeeMinor, 2500);
  assert.equal(fee.marketplaceFee, 25);
});

test("rejects pipe sales whose total is below the minimum marketplace fee", () => {
  assert.throws(() => calculateMarketplaceFeeSnapshot({
    listing: {category: "Tubing"},
    agreedQuantity: 5,
    agreedTotal: 20,
    currency: "CAD",
  }), /minimum Pipe Buyer marketplace fee/);
});

test("caps very large pipe lots at five thousand dollars", () => {
  const fee = calculateMarketplaceFeeSnapshot({
    listing: {category: "Casing"},
    agreedQuantity: 10000,
    agreedTotal: 500000,
    currency: "CAD",
  });
  assert.equal(fee.marketplaceFeeMinor, 500000);
});

test("equipment fee uses launch percentage tiers", () => {
  const cases = [
    [5000, 25000],
    [25000, 75000],
    [100000, 200000],
    [500000, 500000],
  ];
  for (const [total, expectedFeeMinor] of cases) {
    const fee = calculateMarketplaceFeeSnapshot({
      listing: {category: "Heavy Equipment"},
      agreedQuantity: 1,
      agreedTotal: total,
      currency: "CAD",
    });
    assert.equal(fee.marketplaceFeeMinor, expectedFeeMinor);
  }
});

test("supports USD without changing the one-dollar-per-stick concept", () => {
  const fee = calculateMarketplaceFeeSnapshot({
    listing: {productType: "Line Pipe"},
    agreedQuantity: 250,
    agreedTotal: 25000,
    currency: "USD",
  });
  assert.equal(fee.marketplaceFeeMinor, 25000);
  assert.equal(fee.currency, "USD");
});

test("excludes Site & Property real estate listings from percentage seller fees", () => {
  for (const currency of ["CAD", "USD"]) {
    const fee = calculateMarketplaceFeeSnapshot({
      listing: {
        category: "Site & Property",
        productType: "Commercial Property",
        title: "Nisku Industrial Pipe Yard & Shop",
      },
      agreedQuantity: 1,
      agreedTotal: 1250000,
      currency,
    });
    assert.equal(fee.feeClass, "real_estate_advertising");
    assert.equal(fee.marketplaceFeeMinor, 0);
    assert.equal(fee.marketplaceFee, 0);
    assert.equal(fee.feeBps, 0);
    assert.equal(fee.affiliateCommissionMinor, 0);
    assert.equal(fee.sellerProceedsBeforeTaxMinor, 125000000);
    assert.match(fee.feeDisclosure, /0%\s+commission/iu);
  }
});

test("calculates flat-fee listing, branch/office, and multi-branch firm real estate pricing with 0% commission", () => {
  const flatListing = calculateRealEstatePlanEstimate({
    planId: "pay_per_listing",
  });
  assert.equal(flatListing.amountMinor, 4900);
  assert.equal(flatListing.commissionBps, 0);

  const singleBranchYearly = calculateRealEstatePlanEstimate({
    planId: "brokerage_branch",
    branchCount: 1,
    billingCycle: "yearly",
  });
  assert.equal(singleBranchYearly.amountMinor, 199000);
  assert.equal(singleBranchYearly.foundingFreeMonths, 6);
  assert.equal(singleBranchYearly.commissionBps, 0);

  const fiveBranchFirmMonthly = calculateRealEstatePlanEstimate({
    planId: "multi_branch_firm",
    branchCount: 5,
    billingCycle: "monthly",
  });
  assert.equal(fiveBranchFirmMonthly.amountMinor, 69700);
  assert.equal(fiveBranchFirmMonthly.commissionBps, 0);
  assert.equal(fiveBranchFirmMonthly.foundingFreeMonths, 6);
});
