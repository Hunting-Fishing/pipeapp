"use strict";

const {HttpsError} = require("firebase-functions/v2/https");

const SHOP_CATEGORIES = Object.freeze([
  {
    code: "pipe_welding_fab",
    label: "Pipefitting, Welding & Fab",
    shortLabel: "Pipe & Welding",
    subtitle: "Pipe wrenches, chain vises, beveling, welding helmets, leads & flange alignment tools.",
    marketplaceCategories: ["Pipe", "Oilfield Equipment"],
    iconAsset: "assets/images/industrial_icons/26-marketplace-catalog-photos/welding-machine.svg",
    subcategories: [
      "Pipe Wrenches, Chain Tongs & Vises",
      "Pipe Cutting, Threading & Beveling",
      "Pipe Alignment, Jacks & Fit-Up Tools",
      "Welding Machines, Leads & Torches",
      "Welding Rods, Wire & Abrasives",
      "Valves, Pipe Fittings, Flanges & Sealants",
    ],
  },
  {
    code: "power_hand_tools",
    label: "Power & Cordless Tools",
    shortLabel: "Power Tools",
    subtitle: "High-torque impacts, grinders, portable bandsaws, torque wrenches & jobsite tool kits.",
    marketplaceCategories: ["Heavy Equipment", "Oilfield Equipment", "Pipe"],
    iconAsset: "assets/images/industrial_icons/09-software-and-administration/04-maintenance-tools.svg",
    subcategories: [
      "Cordless Impact Wrenches & Socket Sets",
      "Angle Grinders, Bandsaws & Mag Drills",
      "Heavy Wrenches, Ratchets & Torque Tools",
      "Pliers, Hammers, Spuds & Pry Bars",
      "Mechanics, Electrician & Tap/Die Kits",
      "Cordless Batteries, Chargers & Packout",
    ],
  },
  {
    code: "rigging_hauling_cargo",
    label: "Rigging, Chains & Cargo Control",
    shortLabel: "Rigging & Hauling",
    subtitle: "Grade 70/100 transport chains, load binders, lifting slings, shackles & oversize load gear.",
    marketplaceCategories: ["Transport & Hauling"],
    iconAsset: "assets/images/industrial_icons/20-transport-and-dispatch-equipment/05-pipe-hauling-truck-trailer.svg",
    subcategories: [
      "Shackles, Hooks, Swivels & Hardware",
      "Web Slings, Round Slings & Wire Chokers",
      "Chain Hoists, Lever Pullers & Clamps",
      "Grade 70/100 Chains & Load Binders",
      "Flatbed Winch Straps, Tarps & Stakes",
      "Oversize Load Banners, Beacons & Safety",
    ],
  },
  {
    code: "ppe_fr_safety",
    label: "FR Workwear, PPE & Gas Detection",
    shortLabel: "FR & Safety PPE",
    subtitle: "Flame-resistant workwear, H2S/4-gas monitors, ANSI impact gloves, hard hats & spill kits.",
    marketplaceCategories: ["Oilfield Equipment", "Tanks & Containers", "Portable Buildings"],
    iconAsset: "assets/images/industrial_icons/08-safety-and-security/06-safety-hardhat.svg",
    subcategories: [
      "FR Shirts, Coveralls & Winter Outerwear",
      "Pipeline & Oilfield Safety Work Boots",
      "Hard Hats, Welding Shields & Safety Glasses",
      "ANSI Impact, Rigging & Cut Gloves",
      "H2S / 4-Gas Monitors & Respiratory",
      "Fall Protection, Spill Kits & First Aid",
    ],
  },
  {
    code: "hydraulics_fleet_shop",
    label: "Fleet, Hydraulics & Field Service",
    shortLabel: "Fleet & Hydraulics",
    subtitle: "Cordless grease guns, diesel transfer pumps, jump starters, hydraulic gauges & shop gear.",
    marketplaceCategories: ["Heavy Equipment", "Tanks & Containers", "Transport & Hauling"],
    iconAsset: "assets/images/industrial_icons/03-fuel-and-fluid-equipment/05-industrial-pump.svg",
    subcategories: [
      "Diesel Transfer Pumps, Meters & Filters",
      "Grease Guns, Hose Reels & Lubrication",
      "Hydraulic Jacks, Rams, Pumps & Couplers",
      "Service Truck Compressors & Air Tools",
      "12V/24V Jump Packs, Chargers & HD Scanners",
      "Tire Service, Mud Flaps & Shop Consumables",
    ],
  },
  {
    code: "lighting_power_jobsite",
    label: "Jobsite Lighting, Power & Comms",
    shortLabel: "Lighting & Power",
    subtitle: "Magnetic LED work lights, inverter generators, heavy cords, two-way radios & jobsite boxes.",
    marketplaceCategories: ["Portable Buildings", "Heavy Equipment", "Land & Commercial Property"],
    iconAsset: "assets/images/industrial_icons/07-oil-and-gas-equipment/05-generator-units.svg",
    subcategories: [
      "Cordless Tower, Magnetic & Flood Lights",
      "Intrinsically Safe Flashlights & Headlamps",
      "Generators, Power Stations & Spider Boxes",
      "Heavy Cold-Weather Cords & Welding Adapters",
      "Jobsite Gang Boxes, Truck Chests & Cases",
      "Two-Way Radios, Coolers & Jobsite Heaters",
    ],
  },
  {
    code: "measuring_inspection",
    label: "Inspection, Gauges & Pipe Testing",
    shortLabel: "Inspection & Gauges",
    subtitle: "Ultrasonic wall-thickness gauges, pipe calipers, thread gauges, thermal & laser levels.",
    marketplaceCategories: ["Pipe", "Oilfield Equipment"],
    iconAsset: "assets/images/industrial_icons/17-pipe-and-materials/12-pipe-inspection-equipment.svg",
    subcategories: [
      "Ultrasonic Wall Thickness & NDT Kits",
      "Liquid-Filled Pressure Gauges & Hydrotest",
      "Pipe Calipers, Tally Tapes & Thread Gauges",
      "Borescopes, Sewer Cameras & Pipe Locators",
      "Thermal Imagers, Pyrometers & Leak Detectors",
      "Rotary Lasers, Digital Levels & Multimeters",
    ],
  },
  {
    code: "ranch_fencing_ag",
    label: "Farm, Ranch & Pipe Fencing Gear",
    shortLabel: "Ranch & Fencing",
    subtitle: "Post drivers, weld-on pipe hinges, gate latches, solar fencers & livestock water hardware.",
    marketplaceCategories: ["Farm & Ranch"],
    iconAsset: "assets/images/industrial_icons/18-farm-ranch-listings/10-custom-pipe-fabrication.svg",
    subcategories: [
      "Pipe Fence Coping, Saddles & Notchers",
      "Weld-On Hinges, Latches & Gate Hardware",
      "Gas Post Drivers, Augers & T-Post Tools",
      "Solar Fence Chargers, Wire & Strainers",
      "Stock Tank Valves, Waterers & Ag Pumps",
      "Livestock Chute, Trailer & Ranch Hardware",
    ],
  },
]);

const SHOP_CATEGORY_BY_CODE = new Map(
    SHOP_CATEGORIES.map((category) => [category.code, category]),
);

const SHOP_SOURCE_TYPES = new Set([
  "amazon_affiliate",
  "brand_partner",
  "distributor_affiliate",
  "vendor_catalog",
]);

const SHOP_PRODUCT_STATUSES = new Set([
  "active",
  "paused",
  "draft",
  "archived",
]);

const VENDOR_PARTNERSHIP_TRACKS = new Set([
  "brand_manufacturer",
  "industrial_distributor",
  "verified_business_vendor",
  "affiliate_network_partner",
]);

const VENDOR_APPLICATION_STATUSES = new Set([
  "pending",
  "under_review",
  "approved",
  "waitlisted",
  "declined",
]);

const SHOP_PLACEMENTS = new Set([
  "store_grid",
  "store_detail",
  "home_showcase",
  "listing_contextual",
  "brand_spotlight",
  "admin_preview",
]);

const SHOP_STAFF_ROLES = new Set([
  "catalog_editor",
  "store_manager",
]);

const ALL_SHOP_ROLES = new Set([
  "catalog_editor",
  "store_manager",
  "administrator",
]);

const KNOWN_INDUSTRIAL_BRANDS = Object.freeze([
  "Lincoln Electric",
  "BW Technologies",
  "Klein Tools",
  "Milwaukee",
  "RIDGID",
  "DeWalt",
  "DEWALT",
  "Miller",
  "Carhartt",
  "Crosby",
  "Fluke",
  "Ariat",
  "Honeywell",
  "MSA",
  "Starrett",
  "Makita",
  "Bosch",
  "Knipex",
  "Proto",
  "Enerpac",
  "Fill-Rite",
  "Honda",
  "Pelican",
  "Midland",
  "Gallagher",
  "Sumner",
  "ESAB",
  "Hobart",
]);

const DEFAULT_STORE_SETTINGS = Object.freeze({
  storeEnabled: true,
  vendorApplicationsOpen: true,
  amazonAssociateTagUs: "pipebuyer-20",
  amazonAssociateTagCa: "pipebuyer0c-20",
  amazonAssociateTagUk: "",
  amazonAssociateTagAu: "",
  forceOverrideAmazonTag: false,
  defaultUtmSource: "pipebuyer",
  defaultUtmMedium: "affiliate_store",
  disclosureText:
    "As an Amazon Associate and authorized industrial affiliate partner, Pipe Buyer earns from qualifying purchases at no additional cost to you.",
  priceDisclaimerText:
    "Product prices and availability are accurate as of the time shown on the partner site and are subject to change.",
  hiddenStarterIds: Object.freeze([]),
});

function cleanText(value, maxLength = 240) {
  if (value == null) return "";
  return String(value)
      .replace(/[\u0000-\u001F\u007F]/g, " ")
      .replace(/\s+/g, " ")
      .trim()
      .slice(0, maxLength);
}

function cleanStringList(value, {maxItems = 20, maxItemLength = 80} = {}) {
  if (!Array.isArray(value)) return [];
  const seen = new Set();
  const output = [];
  for (const raw of value) {
    const item = cleanText(raw, maxItemLength);
    if (!item) continue;
    const key = item.toLowerCase();
    if (seen.has(key)) continue;
    seen.add(key);
    output.push(item);
    if (output.length >= maxItems) break;
  }
  return output;
}

function normalizeAssociateTag(value) {
  const tag = cleanText(value, 64);
  if (!tag) return "";
  if (!/^[A-Za-z0-9._-]{2,64}$/.test(tag)) {
    throw new HttpsError(
        "invalid-argument",
        `Affiliate tag "${tag}" may only contain letters, numbers, hyphens, underscores, or dots.`,
    );
  }
  return tag;
}

function isPrivateOrLocalHostname(hostname) {
  const host = String(hostname || "").trim().toLowerCase();
  if (!host) return true;
  if (
    host === "localhost" ||
    host.endsWith(".localhost") ||
    host.endsWith(".local") ||
    host === "[::1]" ||
    host === "::1"
  ) {
    return true;
  }
  const ipv4Match = host.match(/^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})$/);
  if (ipv4Match) {
    const octets = ipv4Match.slice(1).map((part) => Number(part));
    if (octets.some((n) => n < 0 || n > 255)) return true;
    const [a, b] = octets;
    if (a === 10 || a === 127 || a === 0) return true;
    if (a === 169 && b === 254) return true;
    if (a === 192 && b === 168) return true;
    if (a === 172 && b >= 16 && b <= 31) return true;
  }
  return false;
}

function parseSafeHttpsUrl(rawUrl, fieldLabel = "Destination URL") {
  const trimmed = cleanText(rawUrl, 2000);
  if (!trimmed) {
    throw new HttpsError("invalid-argument", `${fieldLabel} is required.`);
  }
  let parsed;
  try {
    parsed = new URL(trimmed);
  } catch {
    throw new HttpsError("invalid-argument", `${fieldLabel} must be a valid HTTPS URL.`);
  }
  if (parsed.protocol !== "https:") {
    throw new HttpsError("invalid-argument", `${fieldLabel} must use HTTPS.`);
  }
  if (parsed.username || parsed.password) {
    throw new HttpsError("invalid-argument", `${fieldLabel} must not embed credentials.`);
  }
  if (isPrivateOrLocalHostname(parsed.hostname) || !parsed.hostname.includes(".")) {
    throw new HttpsError("invalid-argument", `${fieldLabel} must point to a public domain.`);
  }
  return parsed;
}

function isAmazonFullHostname(hostname) {
  const host = String(hostname || "").toLowerCase();
  return (
    host === "amazon.com" ||
    host.endsWith(".amazon.com") ||
    host === "amazon.ca" ||
    host.endsWith(".amazon.ca") ||
    host === "amazon.co.uk" ||
    host.endsWith(".amazon.co.uk") ||
    host === "amazon.com.au" ||
    host.endsWith(".amazon.com.au")
  );
}

function isAmazonShortHostname(hostname) {
  const host = String(hostname || "").toLowerCase();
  return (
    host === "amzn.to" ||
    host === "a.co" ||
    host === "link.amazon" ||
    host.endsWith(".link.amazon")
  );
}

function extractAmazonAsin(value) {
  const raw = cleanText(value, 2000);
  if (!raw) return "";
  if (/^[A-Z0-9]{10}$/i.test(raw)) {
    return raw.toUpperCase();
  }
  const patterns = [
    /\/dp\/([A-Z0-9]{10})(?:[/?#]|$)/i,
    /\/gp\/product\/([A-Z0-9]{10})(?:[/?#]|$)/i,
    /\/gp\/aw\/d\/([A-Z0-9]{10})(?:[/?#]|$)/i,
    /\/exec\/obidos\/ASIN\/([A-Z0-9]{10})(?:[/?#]|$)/i,
    /\/product\/([A-Z0-9]{10})(?:[/?#]|$)/i,
  ];
  for (const pattern of patterns) {
    const match = raw.match(pattern);
    if (match && match[1]) {
      return match[1].toUpperCase();
    }
  }
  return "";
}

function resolveAmazonHostForRegion(regionCode) {
  const normalized = cleanText(regionCode, 8).toUpperCase();
  if (normalized === "CA") return "www.amazon.ca";
  if (normalized === "UK" || normalized === "GB") return "www.amazon.co.uk";
  if (normalized === "AU") return "www.amazon.com.au";
  return "www.amazon.com";
}

function resolveAmazonAssociateTag(hostname, settings = DEFAULT_STORE_SETTINGS) {
  const host = String(hostname || "").toLowerCase();
  const merged = {...DEFAULT_STORE_SETTINGS, ...(settings || {})};
  if (host === "amazon.ca" || host.endsWith(".amazon.ca")) {
    return cleanText(merged.amazonAssociateTagCa || merged.amazonAssociateTagUs, 64);
  }
  if (host === "amazon.co.uk" || host.endsWith(".amazon.co.uk")) {
    return cleanText(merged.amazonAssociateTagUk || merged.amazonAssociateTagUs, 64);
  }
  if (host === "amazon.com.au" || host.endsWith(".amazon.com.au")) {
    return cleanText(merged.amazonAssociateTagAu || merged.amazonAssociateTagUs, 64);
  }
  return cleanText(merged.amazonAssociateTagUs, 64);
}

function buildMonetizedDestinationUrl(product, settings = DEFAULT_STORE_SETTINGS, options = {}) {
  const mergedSettings = {...DEFAULT_STORE_SETTINGS, ...(settings || {})};
  const regionCode = cleanText(options.regionCode, 8).toUpperCase();
  const sourceType = cleanText(product && product.sourceType, 40) || "amazon_affiliate";
  const asin = extractAmazonAsin(product && (product.asin || product.destinationUrl));
  const rawDestination = cleanText(product && product.destinationUrl, 2000);
  const rawCaDestination = cleanText(product && product.destinationUrlCa, 2000);

  let effectiveRawUrl = rawDestination;
  if (regionCode === "CA" && rawCaDestination) {
    effectiveRawUrl = rawCaDestination;
  } else if (!effectiveRawUrl && asin) {
    effectiveRawUrl = `https://${resolveAmazonHostForRegion(regionCode)}/dp/${asin}`;
  }

  const parsed = parseSafeHttpsUrl(effectiveRawUrl, "Product destination URL");

  if (isAmazonShortHostname(parsed.hostname)) {
    return parsed.toString();
  }

  if (sourceType === "amazon_affiliate" || isAmazonFullHostname(parsed.hostname)) {
    if (regionCode === "CA" && !rawCaDestination && parsed.hostname.endsWith("amazon.com")) {
      parsed.hostname = "www.amazon.ca";
    }
    const associateTag = resolveAmazonAssociateTag(parsed.hostname, mergedSettings);
    const existingTag = cleanText(parsed.searchParams.get("tag"), 64);
    if (associateTag && (!existingTag || mergedSettings.forceOverrideAmazonTag === true)) {
      parsed.searchParams.set("tag", associateTag);
    }
    return parsed.toString();
  }

  // Brand partner, industrial distributor, or verified business vendor storefront
  const utmSource = cleanText(mergedSettings.defaultUtmSource, 64) || "pipebuyer";
  const utmMedium = cleanText(mergedSettings.defaultUtmMedium, 64) || "affiliate_store";
  const campaign = cleanText(product && product.categoryCode, 64) || "pipebuyer_shop";
  if (!parsed.searchParams.has("utm_source")) {
    parsed.searchParams.set("utm_source", utmSource);
  }
  if (!parsed.searchParams.has("utm_medium")) {
    parsed.searchParams.set("utm_medium", utmMedium);
  }
  if (!parsed.searchParams.has("utm_campaign")) {
    parsed.searchParams.set("utm_campaign", campaign);
  }
  return parsed.toString();
}

function decodeHtmlEntities(value) {
  return String(value || "")
      .replace(/&amp;/gi, "&")
      .replace(/&quot;/gi, "\"")
      .replace(/&#39;|&apos;/gi, "'")
      .replace(/&lt;/gi, "<")
      .replace(/&gt;/gi, ">");
}

function inferBrandFromText(rawText) {
  const haystack = String(rawText || "").toLowerCase();
  if (!haystack) return "";
  for (const candidate of KNOWN_INDUSTRIAL_BRANDS) {
    const escaped = candidate.toLowerCase().replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
    if (new RegExp(`(?:^|[^a-z0-9])${escaped}(?:$|[^a-z0-9])`, "i").test(haystack)) {
      return candidate === "DEWALT" ? "DeWalt" : candidate;
    }
  }
  return "";
}

function inferCategoryCodeFromText(rawText) {
  const text = String(rawText || "").toLowerCase();
  if (!text) return "power_hand_tools";
  if (/\b(chain|binder|shackle|sling|rigging|winch|cargo|strap|tie[- ]down|clevis|tow)\b/.test(text)) {
    return "rigging_hauling_cargo";
  }
  if (/\b(weld|welding|welder|tig|mig|stick|pipe wrench|straight wrench|ridgid|chain vise|tristand|bevel|flange|threader|threading|torch)\b/.test(text)) {
    return "pipe_welding_fab";
  }
  if (/\b(fr\b|flame[- ]resistant|hardhat|hard hat|h2s|gas monitor|gas detector|glove|respirator|ppe|eyewear|safety vest|spill)\b/.test(text)) {
    return "ppe_fr_safety";
  }
  if (/\b(grease gun|transfer pump|diesel|fuel|hydraulic|hose|jump starter|oil filter|lubricat)\b/.test(text)) {
    return "hydraulics_fleet_shop";
  }
  if (/\b(work light|floodlight|lantern|headlamp|generator|inverter|extension cord|radio|jobsite box)\b/.test(text)) {
    return "lighting_power_jobsite";
  }
  if (/\b(ultrasonic|thickness gauge|caliper|micrometer|laser level|thermal|multimeter|clamp meter|pressure test|thread gauge)\b/.test(text)) {
    return "measuring_inspection";
  }
  if (/\b(fence|fencing|post driver|ranch|livestock|gate latch|hinge|t-post|cattle)\b/.test(text)) {
    return "ranch_fencing_ag";
  }
  return "power_hand_tools";
}

function extractTitleFromAmazonSlug(urlObject) {
  if (!urlObject || !urlObject.pathname) return "";
  const match = urlObject.pathname.match(/^\/([^/]+)\/(?:dp|gp\/product)\/[A-Z0-9]{10}/i);
  if (!match || !match[1]) return "";
  const rawSlug = decodeURIComponent(match[1]);
  if (!rawSlug || rawSlug.toLowerCase() === "gp" || rawSlug.toLowerCase() === "dp") return "";
  return cleanText(
      rawSlug
          .replace(/[-_]+/g, " ")
          .replace(/\s+/g, " "),
      160,
  );
}

function parseAmazonAffiliateSubmission(rawInput, settings = DEFAULT_STORE_SETTINGS) {
  const mergedSettings = {...DEFAULT_STORE_SETTINGS, ...(settings || {})};
  const decoded = decodeHtmlEntities(String(rawInput || "")).trim();
  if (!decoded) {
    throw new HttpsError(
        "invalid-argument",
        "Paste an Amazon SiteStripe link, amzn.to short link, HTML snippet, or 10-character ASIN.",
    );
  }

  // Case 1: Bare 10-character Amazon ASIN
  if (/^[A-Z0-9]{10}$/i.test(decoded)) {
    const asin = decoded.toUpperCase();
    const baseUrl = `https://www.amazon.com/dp/${asin}`;
    const monetizedUs = buildMonetizedDestinationUrl(
        {sourceType: "amazon_affiliate", asin, destinationUrl: baseUrl},
        mergedSettings,
        {regionCode: "US"},
    );
    const monetizedCa = buildMonetizedDestinationUrl(
        {sourceType: "amazon_affiliate", asin, destinationUrl: baseUrl},
        mergedSettings,
        {regionCode: "CA"},
    );
    return {
      destinationUrl: baseUrl,
      asin,
      sourceType: "amazon_affiliate",
      suggestedTitle: "",
      suggestedBrand: "",
      suggestedCategoryCode: "power_hand_tools",
      imageUrl: "",
      isAmazonLink: true,
      isShortLink: false,
      embeddedAssociateTag: "",
      effectiveAssociateTag: mergedSettings.amazonAssociateTagUs || "",
      monetizedPreviewUs: monetizedUs,
      monetizedPreviewCa: monetizedCa,
      complianceWarnings: mergedSettings.amazonAssociateTagUs ?
        [] :
        ["Configure your US Amazon Associate Tag in Store Settings so ASIN links earn commissions."],
    };
  }

  let extractedHref = "";
  let extractedImg = "";
  let anchorTitle = "";

  // Case 2: SiteStripe / Associates Central HTML snippet (<a href="...">...</a> / <img src="...">)
  const hrefMatch = decoded.match(/href\s*=\s*["']([^"']+)["']/i);
  if (hrefMatch && hrefMatch[1]) {
    extractedHref = hrefMatch[1].trim();
  }
  const imgMatch = decoded.match(/<img[^>]*\ssrc\s*=\s*["']([^"']+)["']/i);
  if (imgMatch && imgMatch[1]) {
    const candidateImg = imgMatch[1].trim();
    const normalizedImg = candidateImg.startsWith("//") ? `https:${candidateImg}` : candidateImg;
    try {
      const parsedImg = parseSafeHttpsUrl(normalizedImg, "Image URL");
      // Ignore 1x1 tracking pixels from legacy Associates HTML snippets
      if (!/ir-na\.amazon-adsystem\.com|assoc-amazon\.com/i.test(parsedImg.hostname)) {
        extractedImg = parsedImg.toString();
      }
    } catch {
      extractedImg = "";
    }
  }
  const anchorTextMatch = decoded.match(/<a[^>]*>([\s\S]*?)<\/a>/i);
  if (anchorTextMatch && anchorTextMatch[1]) {
    anchorTitle = cleanText(anchorTextMatch[1].replace(/<[^>]+>/g, " "), 160);
  }

  // Case 3: Mobile Associate Share text ("Milwaukee M18 Impact https://amzn.to/3XyZ") or direct URL
  let surroundingText = "";
  if (!extractedHref) {
    const urlMatch = decoded.match(/https?:\/\/[^\s"'<>]+/i);
    if (urlMatch && urlMatch[0]) {
      extractedHref = urlMatch[0].replace(/[),.;!?]+$/, "");
      surroundingText = cleanText(
          decoded
              .replace(urlMatch[0], " ")
              .replace(/^(check this out(?: on amazon)?|deal(?: of the day)?|amazon(?:\.com|\.ca)?)[\s:,-]*/i, ""),
          160,
      );
    } else {
      extractedHref = decoded;
    }
  }

  if (/^http:\/\/(?:www\.)?(?:amazon\.|amzn\.to|a\.co|link\.amazon)/i.test(extractedHref)) {
    extractedHref = extractedHref.replace(/^http:\/\//i, "https://");
  } else if (/^(?:www\.)?(?:amazon\.com|amazon\.ca|amzn\.to|a\.co|link\.amazon)\//i.test(extractedHref)) {
    extractedHref = `https://${extractedHref}`;
  }

  const parsedUrl = parseSafeHttpsUrl(extractedHref, "Affiliate link");
  const isShort = isAmazonShortHostname(parsedUrl.hostname);
  const isFullAmazon = isAmazonFullHostname(parsedUrl.hostname);
  const isAmazon = isShort || isFullAmazon;
  const sourceType = isAmazon ? "amazon_affiliate" : "brand_partner";
  const asin = extractAmazonAsin(parsedUrl.toString());
  const slugTitle = isFullAmazon ? extractTitleFromAmazonSlug(parsedUrl) : "";
  const suggestedTitle = anchorTitle || surroundingText || slugTitle;
  const combinedHint = [suggestedTitle, slugTitle, parsedUrl.pathname].filter(Boolean).join(" ");
  const suggestedBrand = inferBrandFromText(combinedHint);
  const suggestedCategoryCode = inferCategoryCodeFromText(combinedHint);

  const embeddedTag = cleanText(parsedUrl.searchParams.get("tag"), 64);
  const storeTag = resolveAmazonAssociateTag(parsedUrl.hostname, mergedSettings);
  const effectiveTag = isShort ?
    "Embedded in Amazon Short Link" :
    ((embeddedTag && !mergedSettings.forceOverrideAmazonTag) ? embeddedTag : storeTag);

  const draftProduct = {
    sourceType,
    asin,
    categoryCode: suggestedCategoryCode,
    destinationUrl: parsedUrl.toString(),
  };
  const monetizedPreviewUs = buildMonetizedDestinationUrl(draftProduct, mergedSettings, {regionCode: "US"});
  const monetizedPreviewCa = buildMonetizedDestinationUrl(draftProduct, mergedSettings, {regionCode: "CA"});

  const warnings = [];
  if (isFullAmazon && !embeddedTag && !storeTag) {
    warnings.push("No Amazon Associate tag is set yet. Enter your Tracking ID in Store Settings.");
  }

  return {
    destinationUrl: parsedUrl.toString(),
    asin,
    sourceType,
    suggestedTitle,
    suggestedBrand,
    suggestedCategoryCode,
    imageUrl: extractedImg,
    isAmazonLink: isAmazon,
    isShortLink: isShort,
    embeddedAssociateTag: embeddedTag,
    effectiveAssociateTag: effectiveTag,
    monetizedPreviewUs,
    monetizedPreviewCa,
    complianceWarnings: warnings,
  };
}

function normalizeHiddenStarterIds(value) {
  if (!Array.isArray(value)) return [];
  const seen = new Set();
  const output = [];
  for (const raw of value) {
    const id = cleanText(raw, 80)
        .toLowerCase()
        .replace(/[^a-z0-9_-]+/g, "-")
        .replace(/^-+|-+$/g, "");
    if (!id || seen.has(id)) continue;
    seen.add(id);
    output.push(id);
    if (output.length >= 200) break;
  }
  return output;
}

function normalizeStoreSettings(input = {}, existing = {}) {
  const base = {...DEFAULT_STORE_SETTINGS, ...(existing || {})};
  const next = {
    storeEnabled:
      typeof input.storeEnabled === "boolean" ? input.storeEnabled : Boolean(base.storeEnabled),
    vendorApplicationsOpen:
      typeof input.vendorApplicationsOpen === "boolean" ?
        input.vendorApplicationsOpen :
        Boolean(base.vendorApplicationsOpen),
    amazonAssociateTagUs:
      input.amazonAssociateTagUs !== undefined ?
        normalizeAssociateTag(input.amazonAssociateTagUs) :
        normalizeAssociateTag(base.amazonAssociateTagUs),
    amazonAssociateTagCa:
      input.amazonAssociateTagCa !== undefined ?
        normalizeAssociateTag(input.amazonAssociateTagCa) :
        normalizeAssociateTag(base.amazonAssociateTagCa),
    amazonAssociateTagUk:
      input.amazonAssociateTagUk !== undefined ?
        normalizeAssociateTag(input.amazonAssociateTagUk) :
        normalizeAssociateTag(base.amazonAssociateTagUk),
    amazonAssociateTagAu:
      input.amazonAssociateTagAu !== undefined ?
        normalizeAssociateTag(input.amazonAssociateTagAu) :
        normalizeAssociateTag(base.amazonAssociateTagAu),
    forceOverrideAmazonTag:
      typeof input.forceOverrideAmazonTag === "boolean" ?
        input.forceOverrideAmazonTag :
        Boolean(base.forceOverrideAmazonTag),
    defaultUtmSource:
      cleanText(input.defaultUtmSource ?? base.defaultUtmSource, 64) || "pipebuyer",
    defaultUtmMedium:
      cleanText(input.defaultUtmMedium ?? base.defaultUtmMedium, 64) || "affiliate_store",
    disclosureText:
      cleanText(input.disclosureText ?? base.disclosureText, 400) ||
      DEFAULT_STORE_SETTINGS.disclosureText,
    priceDisclaimerText:
      cleanText(input.priceDisclaimerText ?? base.priceDisclaimerText, 400) ||
      DEFAULT_STORE_SETTINGS.priceDisclaimerText,
    hiddenStarterIds:
      input.hiddenStarterIds !== undefined ?
        normalizeHiddenStarterIds(input.hiddenStarterIds) :
        normalizeHiddenStarterIds(base.hiddenStarterIds),
  };
  return next;
}

function buildProductSearchTokens(product) {
  const combined = [
    product.title,
    product.brand,
    product.vendorName,
    product.categoryCode,
    product.subcategory,
    product.asin,
    product.sku,
    ...(Array.isArray(product.highlights) ? product.highlights : []),
    ...(Array.isArray(product.tags) ? product.tags : []),
    ...(Array.isArray(product.marketplaceCategories) ? product.marketplaceCategories : []),
  ]
      .filter(Boolean)
      .join(" ")
      .toLowerCase()
      .replace(/[^a-z0-9+#/-]+/g, " ");

  const seen = new Set();
  const tokens = [];
  for (const part of combined.split(/\s+/)) {
    if (part.length < 2) continue;
    if (seen.has(part)) continue;
    seen.add(part);
    tokens.push(part);
    if (tokens.length >= 60) break;
  }
  return tokens;
}

function validateShopProductInput(raw = {}, existing = null) {
  const base = existing || {};
  const rawSubmission = cleanText(raw.rawAffiliateInput ?? raw.destinationUrl ?? "", 3000);
  let parsedSubmission = null;
  if (rawSubmission && (
    Boolean(raw.rawAffiliateInput) ||
    /^https?:\/\//i.test(rawSubmission) ||
    /<a\s/i.test(rawSubmission) ||
    /&amp;/i.test(rawSubmission) ||
    /\shttps?:\/\//i.test(rawSubmission) ||
    /^[A-Z0-9]{10}$/i.test(rawSubmission)
  )) {
    try {
      parsedSubmission = parseAmazonAffiliateSubmission(rawSubmission);
    } catch {
      parsedSubmission = null;
    }
  }

  const title = cleanText(
      raw.title ?? (parsedSubmission && parsedSubmission.suggestedTitle) ?? base.title,
      160,
  );
  if (title.length < 3) {
    throw new HttpsError("invalid-argument", "Product title must be at least 3 characters.");
  }

  const categoryCode = cleanText(
      raw.categoryCode ??
      (parsedSubmission && parsedSubmission.suggestedCategoryCode) ??
      base.categoryCode,
      64,
  );
  if (!SHOP_CATEGORY_BY_CODE.has(categoryCode)) {
    throw new HttpsError("invalid-argument", "Select a valid Store category.");
  }
  const category = SHOP_CATEGORY_BY_CODE.get(categoryCode);

  const sourceType = cleanText(
      raw.sourceType ?? (parsedSubmission && parsedSubmission.sourceType) ?? base.sourceType,
      40,
  ) || "amazon_affiliate";
  if (!SHOP_SOURCE_TYPES.has(sourceType)) {
    throw new HttpsError("invalid-argument", "Select a valid partner source type.");
  }

  const status = cleanText(raw.status ?? base.status, 24) || "active";
  if (!SHOP_PRODUCT_STATUSES.has(status)) {
    throw new HttpsError("invalid-argument", "Select a valid product status.");
  }

  const explicitAsin = extractAmazonAsin(
      raw.asin ?? (parsedSubmission && parsedSubmission.asin) ?? base.asin,
  );
  const rawDestination = decodeHtmlEntities(
      cleanText(
          (parsedSubmission && parsedSubmission.destinationUrl) ||
          (raw.destinationUrl ?? base.destinationUrl),
          2000,
      ),
  );
  const inferredAsin = explicitAsin || extractAmazonAsin(rawDestination);

  let normalizedDestination = rawDestination;
  if (!normalizedDestination && sourceType === "amazon_affiliate" && inferredAsin) {
    normalizedDestination = `https://www.amazon.com/dp/${inferredAsin}`;
  }
  const parsedDestination = parseSafeHttpsUrl(normalizedDestination, "Product destination URL");
  normalizedDestination = parsedDestination.toString();

  const rawDestinationCa = decodeHtmlEntities(
      cleanText(raw.destinationUrlCa ?? base.destinationUrlCa, 2000),
  );
  const normalizedDestinationCa = rawDestinationCa ?
    parseSafeHttpsUrl(rawDestinationCa, "Canada destination URL").toString() :
    "";

  const rawImageUrl = decodeHtmlEntities(
      cleanText(
          raw.imageUrl ||
          (parsedSubmission && parsedSubmission.imageUrl) ||
          base.imageUrl,
          2000,
      ),
  );
  const normalizedImageUrl = rawImageUrl ?
    parseSafeHttpsUrl(rawImageUrl, "Product image URL").toString() :
    "";

  const brand = cleanText(
      raw.brand || (parsedSubmission && parsedSubmission.suggestedBrand) || base.brand,
      80,
  ) || "Industrial Select";
  const vendorName = cleanText(
      raw.vendorName ?? base.vendorName,
      100,
  ) || (sourceType === "amazon_affiliate" ? "Amazon" : brand);

  const priceDisplay = cleanText(raw.priceDisplay ?? base.priceDisplay, 48);
  const badgeText = cleanText(raw.badgeText ?? base.badgeText, 48);
  const ctaLabel = cleanText(raw.ctaLabel ?? base.ctaLabel, 48) ||
    (sourceType === "amazon_affiliate" ? "View on Amazon" : `Shop ${vendorName}`);
  const description = cleanText(raw.description ?? base.description, 1200);
  const subcategory = cleanText(raw.subcategory ?? base.subcategory, 80);
  const sku = cleanText(raw.sku ?? base.sku, 80);
  const vendorId = cleanText(raw.vendorId ?? base.vendorId, 80);
  const featured =
    typeof raw.featured === "boolean" ? raw.featured : Boolean(base.featured);
  const priorityRank = Math.max(
      0,
      Math.min(1000, Math.trunc(Number(raw.priorityRank ?? base.priorityRank ?? 100) || 100)),
  );

  const highlights = cleanStringList(raw.highlights ?? base.highlights, {
    maxItems: 8,
    maxItemLength: 100,
  });
  const tags = cleanStringList(raw.tags ?? base.tags, {
    maxItems: 16,
    maxItemLength: 48,
  });
  const marketplaceCategories = cleanStringList(
      raw.marketplaceCategories ?? base.marketplaceCategories ?? category.marketplaceCategories,
      {maxItems: 10, maxItemLength: 64},
  );

  const normalized = {
    title,
    brand,
    vendorName,
    vendorId: vendorId || null,
    sourceType,
    status,
    categoryCode,
    categoryLabel: category.label,
    subcategory,
    description,
    asin: inferredAsin,
    sku,
    destinationUrl: normalizedDestination,
    destinationUrlCa: normalizedDestinationCa,
    destinationHost: parsedDestination.hostname.toLowerCase(),
    imageUrl: normalizedImageUrl,
    fallbackIconAsset: cleanText(raw.fallbackIconAsset ?? base.fallbackIconAsset, 240) ||
      category.iconAsset,
    priceDisplay,
    badgeText,
    ctaLabel,
    featured,
    priorityRank,
    highlights,
    tags,
    marketplaceCategories: marketplaceCategories.length > 0 ?
      marketplaceCategories :
      category.marketplaceCategories,
  };
  normalized.searchTokens = buildProductSearchTokens(normalized);
  return normalized;
}

function buildPublicShopProduct(id, productData, settings = DEFAULT_STORE_SETTINGS) {
  if (!productData || productData.status !== "active") {
    return null;
  }
  const monetizedUrlUs = buildMonetizedDestinationUrl(productData, settings, {regionCode: "US"});
  const monetizedUrlCa = buildMonetizedDestinationUrl(productData, settings, {regionCode: "CA"});
  return {
    id,
    title: productData.title,
    brand: productData.brand,
    vendorName: productData.vendorName,
    vendorId: productData.vendorId || null,
    sourceType: productData.sourceType,
    categoryCode: productData.categoryCode,
    categoryLabel: productData.categoryLabel,
    subcategory: productData.subcategory || "",
    description: productData.description || "",
    asin: productData.asin || "",
    destinationUrl: monetizedUrlUs,
    destinationUrlCa: monetizedUrlCa,
    destinationHost: productData.destinationHost || "",
    imageUrl: productData.imageUrl || "",
    fallbackIconAsset: productData.fallbackIconAsset || "",
    priceDisplay: productData.priceDisplay || "",
    badgeText: productData.badgeText || "",
    ctaLabel: productData.ctaLabel || "View Offer",
    featured: Boolean(productData.featured),
    priorityRank: Number(productData.priorityRank || 100),
    highlights: Array.isArray(productData.highlights) ? productData.highlights : [],
    tags: Array.isArray(productData.tags) ? productData.tags : [],
    marketplaceCategories: Array.isArray(productData.marketplaceCategories) ?
      productData.marketplaceCategories :
      [],
    searchTokens: Array.isArray(productData.searchTokens) ? productData.searchTokens : [],
    clickCount: Number(productData.clickCount || 0),
    updatedAt: productData.updatedAt || null,
  };
}

function validateVendorApplicationInput(raw = {}, submitterUid) {
  if (!submitterUid) {
    throw new HttpsError("unauthenticated", "Sign in to submit a Store partner application.");
  }
  const companyName = cleanText(raw.companyName, 140);
  if (companyName.length < 2) {
    throw new HttpsError("invalid-argument", "Company or brand name is required.");
  }
  const contactName = cleanText(raw.contactName, 120);
  if (contactName.length < 2) {
    throw new HttpsError("invalid-argument", "Primary contact name is required.");
  }
  const email = cleanText(raw.email, 160).toLowerCase();
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(email)) {
    throw new HttpsError("invalid-argument", "Enter a valid business email address.");
  }
  const phone = cleanText(raw.phone, 40);
  if (phone.replace(/\D/g, "").length < 7) {
    throw new HttpsError("invalid-argument", "Enter a valid contact phone number.");
  }
  const partnershipTrack = cleanText(raw.partnershipTrack, 48) || "industrial_distributor";
  if (!VENDOR_PARTNERSHIP_TRACKS.has(partnershipTrack)) {
    throw new HttpsError("invalid-argument", "Select a valid partnership track.");
  }

  const rawWebsite = cleanText(raw.websiteUrl, 1000);
  let websiteUrl = "";
  if (rawWebsite) {
    const withProtocol = /^https?:\/\//i.test(rawWebsite) ?
      rawWebsite.replace(/^http:\/\//i, "https://") :
      `https://${rawWebsite}`;
    websiteUrl = parseSafeHttpsUrl(withProtocol, "Company website URL").toString();
  }

  const categories = cleanStringList(raw.categories, {maxItems: 8, maxItemLength: 64})
      .filter((code) => SHOP_CATEGORY_BY_CODE.has(code));
  if (categories.length === 0) {
    throw new HttpsError("invalid-argument", "Select at least one Store product category.");
  }

  const brandsCarried = cleanStringList(raw.brandsCarried, {maxItems: 20, maxItemLength: 80});
  const fulfillmentRegions = cleanStringList(raw.fulfillmentRegions, {
    maxItems: 10,
    maxItemLength: 40,
  });
  const estimatedSkuCount = cleanText(raw.estimatedSkuCount, 40) || "1-50 SKUs";
  const affiliateProgramDetails = cleanText(raw.affiliateProgramDetails, 500);
  const catalogNotes = cleanText(raw.catalogNotes, 1200);

  return {
    submitterUid,
    companyName,
    contactName,
    email,
    phone,
    websiteUrl,
    partnershipTrack,
    categories,
    brandsCarried,
    fulfillmentRegions: fulfillmentRegions.length > 0 ? fulfillmentRegions : ["US", "CA"],
    estimatedSkuCount,
    affiliateProgramDetails,
    catalogNotes,
    status: "pending",
  };
}

module.exports = {
  ALL_SHOP_ROLES,
  DEFAULT_STORE_SETTINGS,
  KNOWN_INDUSTRIAL_BRANDS,
  SHOP_CATEGORIES,
  SHOP_CATEGORY_BY_CODE,
  SHOP_PLACEMENTS,
  SHOP_PRODUCT_STATUSES,
  SHOP_SOURCE_TYPES,
  SHOP_STAFF_ROLES,
  VENDOR_APPLICATION_STATUSES,
  VENDOR_PARTNERSHIP_TRACKS,
  buildMonetizedDestinationUrl,
  buildProductSearchTokens,
  buildPublicShopProduct,
  cleanStringList,
  cleanText,
  decodeHtmlEntities,
  extractAmazonAsin,
  extractTitleFromAmazonSlug,
  inferBrandFromText,
  inferCategoryCodeFromText,
  isAmazonFullHostname,
  isAmazonShortHostname,
  isPrivateOrLocalHostname,
  normalizeAssociateTag,
  normalizeHiddenStarterIds,
  normalizeStoreSettings,
  parseAmazonAffiliateSubmission,
  parseSafeHttpsUrl,
  resolveAmazonAssociateTag,
  resolveAmazonHostForRegion,
  validateShopProductInput,
  validateVendorApplicationInput,
};
