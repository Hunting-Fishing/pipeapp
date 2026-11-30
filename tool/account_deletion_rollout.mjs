import { readFileSync } from 'node:fs';
import { createRequire } from 'node:module';

const require = createRequire(import.meta.url);
const marketplace = require('../firebase/functions/production_bootstrap');
const agents = require('../firebase/agent-functions');
const exportsByCodebase = { marketplace, functions: agents };

const accountPrivacy = process.env.PIPE_DEPLOYMENT_SCOPE === 'account-privacy';
const entryNames = [
  'requestAccountDeletion', 'checkAccountDeletionReadiness',
  ...(accountPrivacy ? ['resumeAccount'] : []),
];
const workerNames = [
  'finalizeScheduledAccountDeletions',
  'cleanupExpiredAccountDeletionAuthorizations',
  'cleanupExpiredDeletionTombstones',
  ...(accountPrivacy ? ['onListingEventCreated', 'cleanupExpiredAnonymousUsageTotals'] : []),
];
const activityNames = accountPrivacy ? ['recordShopAffiliateClick'] : [];
const projectionNames = Object.keys(marketplace).filter((name) =>
  name.startsWith('syncPublicTrustOn') || name === 'reconcilePublicTrust');

function readInventory(path) {
  const inventory = JSON.parse(readFileSync(path, 'utf8'));
  if (inventory.status !== 'success' || !Array.isArray(inventory.result) ||
      inventory.result.length === 0) {
    throw new Error('Firebase Functions inventory is missing or incomplete.');
  }
  return inventory.result;
}

function target(codebase, name) {
  if (!exportsByCodebase[codebase]?.[name]?.__endpoint) {
    throw new Error(`No source export for ${codebase}/${name}.`);
  }
  return `functions:${codebase}:${name}`;
}

const live = readInventory(process.argv[2]);
const protectedCallables = live.filter((endpoint) => endpoint.callableTrigger);
if (!protectedCallables.some((endpoint) => endpoint.id === 'cancelAccountDeletion')) {
  throw new Error('The deployed cancellation route is missing from the inventory.');
}
for (const endpoint of protectedCallables) {
  const source = exportsByCodebase[endpoint.codebase]?.[endpoint.id]?.__endpoint;
  if (!source?.callableTrigger || endpoint.region !== 'us-central1') {
    throw new Error(`Review the deployed callable before proceeding: ${endpoint.id}.`);
  }
}

const plan = {
  agent: protectedCallables.filter(({ codebase }) => codebase === 'functions')
    .map(({ codebase, id }) => target(codebase, id)).sort(),
  protect: [
    ...new Set([
      ...protectedCallables.filter(({ codebase, id }) =>
        codebase === 'marketplace' && id !== 'pauseAccount' && !entryNames.includes(id))
        .map(({ id }) => id),
      ...projectionNames,
      ...activityNames,
    ]),
  ].map((name) => target('marketplace', name)).sort(),
  finalize: workerNames.map((name) => target('marketplace', name)),
  entry: entryNames.map((name) => target('marketplace', name)),
  activate: accountPrivacy ? [target('marketplace', 'pauseAccount')] : [],
};
if (plan.agent.length === 0 || plan.protect.length === 0) {
  throw new Error('Both protected Functions codebases must be present before opening account deletion.');
}

if (process.argv[3]) {
  const deployed = new Map(readInventory(process.argv[3])
    .map((endpoint) => [`functions:${endpoint.codebase}:${endpoint.id}`, endpoint]));
  const planned = Object.values(plan).flat();
  const missing = planned.filter((name) => deployed.get(name)?.state !== 'ACTIVE');
  if (missing.length > 0) {
    throw new Error(`Account protections deployment is incomplete: ${missing.join(', ')}.`);
  }
  process.stdout.write(`Verified ${planned.length} active account protection endpoints.\n`);
} else {
  process.stdout.write(`${JSON.stringify(plan, null, 2)}\n`);
}
