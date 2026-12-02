-- UNAPPLIED BLUEPRINT: Pipe Buyer private directory sourcing and outreach CRM.
--
-- This file is intentionally outside supabase/migrations. Review it, run it on a
-- disposable Supabase branch/local database, run the companion contract test,
-- and only then generate a real migration with the installed Supabase CLI.
-- Nothing in this repository applies this file automatically.

begin;

create schema if not exists directory_crm;

comment on schema directory_crm is
  'Private control-plane data for sourced directory prospects, claims, listing plans, and manually authorized outreach. Never expose this schema through the Supabase Data API.';

revoke all on schema directory_crm from public, anon, authenticated;
grant usage on schema directory_crm to service_role;

alter default privileges for role postgres in schema directory_crm
  revoke all on tables from public, anon, authenticated;
alter default privileges for role postgres in schema directory_crm
  revoke all on sequences from public, anon, authenticated;
alter default privileges for role postgres in schema directory_crm
  revoke execute on functions from public, anon, authenticated;

create table directory_crm.sources (
  id uuid primary key default gen_random_uuid(),
  source_key text not null unique check (char_length(source_key) between 3 and 200),
  name text not null check (char_length(btrim(name)) between 1 and 300),
  source_type text not null check (source_type in (
    'website', 'phonebook', 'scanned_phonebook', 'spreadsheet', 'api', 'manual', 'other'
  )),
  publisher text,
  edition_label text,
  publication_year smallint check (publication_year is null or publication_year between 1800 and 2200),
  source_url text,
  access_url text,
  terms_url text,
  acquired_at timestamptz,
  access_method text,
  rights_status text not null default 'unknown' check (rights_status in (
    'unknown', 'permission_granted', 'public_domain', 'licensed',
    'factual_reference_only', 'restricted', 'legal_review_required'
  )),
  rights_evidence_url text,
  rights_reviewed_at timestamptz,
  rights_reviewed_by text,
  reuse_notes text,
  checksum_sha256 text check (
    checksum_sha256 is null or checksum_sha256 ~ '^[0-9a-fA-F]{64}$'
  ),
  metadata jsonb not null default '{}'::jsonb check (jsonb_typeof(metadata) = 'object'),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

comment on column directory_crm.sources.rights_status is
  'Source/reuse review state. factual_reference_only is not permission to republish creative content.';

create table directory_crm.import_batches (
  id uuid primary key default gen_random_uuid(),
  source_id uuid not null references directory_crm.sources(id) on delete restrict,
  batch_key text not null check (char_length(batch_key) between 1 and 200),
  label text not null check (char_length(btrim(label)) between 1 and 300),
  import_method text not null check (import_method in (
    'ocr', 'manual_entry', 'spreadsheet', 'api', 'website_review',
    'firebase_admin_callable', 'other'
  )),
  status text not null default 'staged' check (status in (
    'staged', 'importing', 'needs_review', 'reconciled', 'rejected'
  )),
  file_name text,
  file_checksum_sha256 text check (
    file_checksum_sha256 is null or file_checksum_sha256 ~ '^[0-9a-fA-F]{64}$'
  ),
  page_start integer check (page_start is null or page_start > 0),
  page_end integer check (page_end is null or page_end > 0),
  record_count integer not null default 0 check (record_count >= 0),
  error_count integer not null default 0 check (error_count >= 0),
  started_at timestamptz,
  completed_at timestamptz,
  imported_by text,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (source_id, batch_key),
  check (page_start is null or page_end is null or page_end >= page_start)
);

create table directory_crm.raw_source_records (
  id uuid primary key default gen_random_uuid(),
  source_id uuid not null references directory_crm.sources(id) on delete restrict,
  import_batch_id uuid not null references directory_crm.import_batches(id) on delete restrict,
  source_record_key text not null check (char_length(source_record_key) between 1 and 300),
  page_number integer check (page_number is null or page_number > 0),
  row_number integer check (row_number is null or row_number > 0),
  source_url text,
  captured_at timestamptz not null default now(),
  raw_payload jsonb not null default '{}'::jsonb check (jsonb_typeof(raw_payload) = 'object'),
  raw_company_name text,
  raw_phone text,
  raw_email text,
  raw_location text,
  raw_services text,
  extraction_confidence numeric(5,4) check (
    extraction_confidence is null or extraction_confidence between 0 and 1
  ),
  review_status text not null default 'unreviewed' check (review_status in (
    'unreviewed', 'needs_review', 'accepted', 'rejected', 'duplicate'
  )),
  review_notes text,
  reviewed_at timestamptz,
  reviewed_by text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (import_batch_id, source_record_key)
);

create table directory_crm.companies (
  id uuid primary key default gen_random_uuid(),
  dedupe_key text not null unique check (char_length(dedupe_key) between 3 and 320),
  canonical_name text not null check (char_length(btrim(canonical_name)) between 1 and 300),
  normalized_name text not null check (char_length(normalized_name) between 1 and 300),
  legal_name text,
  website_url text,
  description text,
  lifecycle_status text not null default 'discovered' check (lifecycle_status in (
    'discovered', 'research_pending', 'ready_for_review', 'contact_eligible',
    'contacted', 'response_received', 'claim_pending', 'claimed', 'converted', 'archived'
  )),
  operational_status text not null default 'unverified' check (operational_status in (
    'unverified', 'active', 'inactive', 'closed', 'dissolved', 'duplicate', 'unknown'
  )),
  status_evidence_url text,
  status_evidence_at timestamptz,
  do_not_contact boolean not null default false,
  duplicate_of_company_id uuid references directory_crm.companies(id) on delete restrict,
  first_seen_at timestamptz not null default now(),
  last_seen_at timestamptz not null default now(),
  last_verified_at timestamptz,
  metadata jsonb not null default '{}'::jsonb check (jsonb_typeof(metadata) = 'object'),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (duplicate_of_company_id is null or duplicate_of_company_id <> id),
  check (operational_status <> 'duplicate' or duplicate_of_company_id is not null)
);

create table directory_crm.company_locations (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references directory_crm.companies(id) on delete restrict,
  location_key text not null check (char_length(location_key) between 1 and 320),
  location_type text not null default 'business' check (location_type in (
    'business', 'mailing', 'yard', 'service_area', 'other'
  )),
  display_label text,
  address_line_1 text,
  address_line_2 text,
  locality text,
  region text,
  postal_code text,
  country_code text check (country_code is null or country_code ~ '^[A-Z]{2}$'),
  latitude numeric(9,6) check (latitude is null or latitude between -90 and 90),
  longitude numeric(9,6) check (longitude is null or longitude between -180 and 180),
  public_precision text not null default 'none' check (public_precision in (
    'none', 'country', 'region', 'locality', 'approximate_1km'
  )),
  is_primary boolean not null default false,
  verification_status text not null default 'unverified' check (verification_status in (
    'unverified', 'source_observed', 'company_confirmed', 'invalid'
  )),
  source_record_id uuid references directory_crm.raw_source_records(id) on delete set null,
  first_seen_at timestamptz not null default now(),
  last_seen_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (company_id, location_key)
);

create unique index company_locations_one_primary_idx
  on directory_crm.company_locations (company_id)
  where is_primary;

create table directory_crm.company_contacts (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references directory_crm.companies(id) on delete restrict,
  contact_type text not null check (contact_type in (
    'email', 'sms', 'phone', 'contact_form', 'postal_mail', 'other'
  )),
  contact_value text not null check (char_length(btrim(contact_value)) between 1 and 500),
  normalized_value text not null check (char_length(normalized_value) between 1 and 500),
  contact_name text,
  job_title text,
  is_business_contact boolean not null default true,
  is_publicly_listed boolean not null default false,
  is_primary boolean not null default false,
  contact_status text not null default 'unverified' check (contact_status in (
    'unverified', 'valid', 'invalid', 'bounced', 'unsubscribed', 'complained', 'retired'
  )),
  casl_basis text not null default 'unknown' check (casl_basis in (
    'unknown', 'express_consent', 'implied_existing_business_relationship',
    'implied_existing_non_business_relationship', 'implied_conspicuous_publication',
    'implied_voluntary_disclosure', 'transactional_or_exempt', 'not_applicable'
  )),
  casl_basis_assessed_at timestamptz,
  casl_basis_expires_at timestamptz,
  evidence_url text,
  evidence_captured_at timestamptz,
  no_solicitation_marked boolean not null default false,
  relevance_notes text,
  source_record_id uuid references directory_crm.raw_source_records(id) on delete set null,
  first_seen_at timestamptz not null default now(),
  last_seen_at timestamptz not null default now(),
  last_verified_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (company_id, contact_type, normalized_value),
  check (casl_basis_expires_at is null or casl_basis_assessed_at is null or casl_basis_expires_at >= casl_basis_assessed_at)
);

create index company_contacts_destination_idx
  on directory_crm.company_contacts (contact_type, normalized_value);

create unique index company_contacts_one_primary_per_type_idx
  on directory_crm.company_contacts (company_id, contact_type)
  where is_primary;

create table directory_crm.company_source_links (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references directory_crm.companies(id) on delete restrict,
  source_id uuid not null references directory_crm.sources(id) on delete restrict,
  import_batch_id uuid not null references directory_crm.import_batches(id) on delete restrict,
  raw_source_record_id uuid not null references directory_crm.raw_source_records(id) on delete restrict,
  match_method text not null default 'manual' check (match_method in (
    'manual', 'exact_identifier', 'normalized_name_location', 'contact_match', 'other'
  )),
  match_confidence numeric(5,4) check (match_confidence is null or match_confidence between 0 and 1),
  field_evidence jsonb not null default '{}'::jsonb check (jsonb_typeof(field_evidence) = 'object'),
  observed_at timestamptz not null default now(),
  verified_at timestamptz,
  verified_by text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (company_id, raw_source_record_id)
);

create table directory_crm.service_categories (
  id uuid primary key default gen_random_uuid(),
  parent_id uuid references directory_crm.service_categories(id) on delete restrict,
  code text not null unique check (code ~ '^[a-z0-9][a-z0-9_.:-]{1,95}$'),
  display_name text not null check (char_length(btrim(display_name)) between 1 and 200),
  description text,
  firebase_service_code text,
  status text not null default 'draft' check (status in ('draft', 'active', 'retired')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (parent_id is null or parent_id <> id)
);

create table directory_crm.source_service_mappings (
  id uuid primary key default gen_random_uuid(),
  source_id uuid not null references directory_crm.sources(id) on delete restrict,
  raw_label text not null check (char_length(btrim(raw_label)) between 1 and 300),
  normalized_label text not null check (char_length(normalized_label) between 1 and 300),
  service_category_id uuid references directory_crm.service_categories(id) on delete restrict,
  mapping_status text not null default 'unmapped' check (mapping_status in (
    'unmapped', 'proposed', 'mapped', 'rejected'
  )),
  confidence numeric(5,4) check (confidence is null or confidence between 0 and 1),
  reviewed_at timestamptz,
  reviewed_by text,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (source_id, normalized_label),
  check (mapping_status <> 'mapped' or service_category_id is not null)
);

create table directory_crm.company_service_categories (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references directory_crm.companies(id) on delete restrict,
  service_category_id uuid not null references directory_crm.service_categories(id) on delete restrict,
  source_link_id uuid references directory_crm.company_source_links(id) on delete set null,
  evidence_status text not null default 'source_observed' check (evidence_status in (
    'source_observed', 'company_claimed', 'verified', 'rejected'
  )),
  first_seen_at timestamptz not null default now(),
  last_seen_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (company_id, service_category_id)
);

create table directory_crm.consent_evidence (
  id uuid primary key default gen_random_uuid(),
  evidence_key text not null unique check (char_length(evidence_key) between 3 and 500),
  company_id uuid not null references directory_crm.companies(id) on delete restrict,
  contact_id uuid references directory_crm.company_contacts(id) on delete restrict,
  source_record_id uuid references directory_crm.raw_source_records(id) on delete set null,
  basis text not null check (basis in (
    'unknown', 'express_consent', 'implied_existing_business_relationship',
    'implied_existing_non_business_relationship', 'implied_conspicuous_publication',
    'implied_voluntary_disclosure', 'transactional_or_exempt', 'not_applicable'
  )),
  evidence_type text not null check (evidence_type in (
    'form_submission', 'written_record', 'verbal_record', 'contract', 'inquiry',
    'conspicuous_publication', 'voluntary_disclosure', 'directory_source', 'other'
  )),
  evidence_url text,
  evidence_captured_at timestamptz not null,
  relationship_started_at timestamptz,
  relationship_ended_at timestamptz,
  valid_from timestamptz,
  expires_at timestamptz,
  withdrawn_at timestamptz,
  no_solicitation_observed boolean not null default false,
  relevance_notes text,
  legal_review_status text not null default 'unreviewed' check (legal_review_status in (
    'unreviewed', 'pending', 'approved', 'rejected'
  )),
  reviewed_at timestamptz,
  reviewed_by text,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (expires_at is null or expires_at >= coalesce(valid_from, evidence_captured_at)),
  check (relationship_ended_at is null or relationship_started_at is null or relationship_ended_at >= relationship_started_at)
);

create table directory_crm.advertising_plans (
  id uuid primary key default gen_random_uuid(),
  plan_code text not null unique check (plan_code ~ '^[a-z0-9][a-z0-9_-]{1,63}$'),
  name text not null check (char_length(btrim(name)) between 1 and 200),
  description text,
  currency text not null default 'CAD' check (currency ~ '^[A-Z]{3}$'),
  monthly_price_minor bigint check (monthly_price_minor is null or monthly_price_minor >= 0),
  annual_price_minor bigint check (annual_price_minor is null or annual_price_minor >= 0),
  features jsonb not null default '{}'::jsonb check (jsonb_typeof(features) = 'object'),
  status text not null default 'draft' check (status in ('draft', 'review_pending', 'approved', 'retired')),
  is_customer_visible boolean not null default false,
  price_source_url text,
  price_verified_at timestamptz,
  reviewed_at timestamptz,
  reviewed_by text,
  effective_from timestamptz,
  effective_until timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (not is_customer_visible or status = 'approved'),
  check (effective_until is null or effective_from is null or effective_until >= effective_from)
);

comment on table directory_crm.advertising_plans is
  'Draft planning only. This table does not create Stripe prices, subscriptions, invoices, or entitlements.';

create table directory_crm.directory_listings (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null unique references directory_crm.companies(id) on delete restrict,
  advertising_plan_id uuid references directory_crm.advertising_plans(id) on delete restrict,
  lifecycle_status text not null default 'prospect' check (lifecycle_status in (
    'prospect', 'invited', 'claim_pending', 'profile_draft', 'review_pending',
    'published', 'suspended', 'retired'
  )),
  publication_eligibility text not null default 'not_reviewed' check (publication_eligibility in (
    'not_reviewed', 'ineligible', 'eligible', 'blocked'
  )),
  firebase_company_id text,
  firebase_directory_document_id text,
  public_slug text unique,
  invited_at timestamptz,
  claimed_at timestamptz,
  published_at timestamptz,
  suspended_at timestamptz,
  retired_at timestamptz,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (lifecycle_status <> 'published' or publication_eligibility = 'eligible')
);

create table directory_crm.listing_claims (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null references directory_crm.directory_listings(id) on delete restrict,
  requester_firebase_uid text not null check (char_length(requester_firebase_uid) between 1 and 200),
  requester_contact_id uuid references directory_crm.company_contacts(id) on delete restrict,
  status text not null default 'submitted' check (status in (
    'submitted', 'evidence_required', 'approved', 'rejected', 'withdrawn', 'expired'
  )),
  evidence jsonb not null default '{}'::jsonb check (jsonb_typeof(evidence) = 'object'),
  submitted_at timestamptz not null default now(),
  decided_at timestamptz,
  decided_by text,
  decision_reason text,
  expires_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create unique index listing_claims_one_open_claim_idx
  on directory_crm.listing_claims (listing_id)
  where status in ('submitted', 'evidence_required');

create table directory_crm.outreach_campaigns (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(btrim(name)) between 1 and 300),
  description text,
  channel text not null check (channel in (
    'email', 'sms', 'phone', 'contact_form', 'postal_mail', 'in_person', 'other'
  )),
  status text not null default 'draft' check (status in (
    'draft', 'approved', 'paused', 'completed', 'cancelled'
  )),
  automatic_sending_enabled boolean not null default false check (automatic_sending_enabled = false),
  audience_definition jsonb not null default '{}'::jsonb check (jsonb_typeof(audience_definition) = 'object'),
  message_template text,
  compliance_notes text,
  approved_at timestamptz,
  approved_by text,
  starts_at timestamptz,
  ends_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (ends_at is null or starts_at is null or ends_at >= starts_at)
);

comment on column directory_crm.outreach_campaigns.automatic_sending_enabled is
  'Hard false invariant. This schema records authorized work; it contains no sender, queue, or scheduler.';

create table directory_crm.outreach_attempts (
  id uuid primary key default gen_random_uuid(),
  campaign_id uuid references directory_crm.outreach_campaigns(id) on delete restrict,
  company_id uuid not null references directory_crm.companies(id) on delete restrict,
  contact_id uuid references directory_crm.company_contacts(id) on delete restrict,
  consent_evidence_id uuid references directory_crm.consent_evidence(id) on delete restrict,
  channel text not null check (channel in (
    'email', 'sms', 'phone', 'contact_form', 'postal_mail', 'in_person', 'other'
  )),
  destination_snapshot text,
  status text not null default 'planned' check (status in (
    'planned', 'blocked', 'contact_attempted', 'provider_accepted', 'delivered',
    'response_received', 'failed', 'bounced', 'complained', 'unsubscribed', 'cancelled'
  )),
  casl_basis text not null default 'unknown' check (casl_basis in (
    'unknown', 'express_consent', 'implied_existing_business_relationship',
    'implied_existing_non_business_relationship', 'implied_conspicuous_publication',
    'implied_voluntary_disclosure', 'transactional_or_exempt', 'not_applicable'
  )),
  casl_evidence_url text,
  casl_evidence_captured_at timestamptz,
  no_solicitation_observed boolean not null default false,
  relevance_notes text,
  suppression_checked_at timestamptz,
  authorization_reference text,
  authorized_at timestamptz,
  authorized_by text,
  attempted_at timestamptz,
  delivered_at timestamptz,
  responded_at timestamptz,
  last_event_at timestamptz,
  provider_message_id text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index outreach_attempts_company_timeline_idx
  on directory_crm.outreach_attempts (company_id, last_event_at desc nulls last, created_at desc);

create table directory_crm.outreach_events (
  id uuid primary key default gen_random_uuid(),
  outreach_attempt_id uuid not null references directory_crm.outreach_attempts(id) on delete restrict,
  event_type text not null check (event_type in (
    'planned', 'blocked', 'contact_attempted', 'provider_accepted', 'delivered',
    'response_received', 'failed', 'bounced', 'complained', 'unsubscribed', 'note'
  )),
  event_source text not null default 'firebase_bridge' check (event_source in (
    'manual', 'firebase_bridge', 'provider_webhook', 'import'
  )),
  occurred_at timestamptz not null,
  provider_message_id text,
  request_id text unique check (request_id is null or char_length(request_id) <= 200),
  details jsonb not null default '{}'::jsonb check (jsonb_typeof(details) = 'object'),
  created_at timestamptz not null default now()
);

create index outreach_events_attempt_timeline_idx
  on directory_crm.outreach_events (outreach_attempt_id, occurred_at desc, created_at desc);

create table directory_crm.outreach_responses (
  id uuid primary key default gen_random_uuid(),
  outreach_attempt_id uuid not null references directory_crm.outreach_attempts(id) on delete restrict,
  outreach_event_id uuid not null unique references directory_crm.outreach_events(id) on delete restrict,
  response_type text not null check (response_type in (
    'positive', 'neutral', 'negative', 'not_interested', 'wrong_contact',
    'out_of_business', 'auto_reply', 'other'
  )),
  response_summary text not null check (char_length(btrim(response_summary)) between 1 and 2000),
  received_at timestamptz not null,
  follow_up_required boolean not null default false,
  follow_up_notes text,
  recorded_by text,
  created_at timestamptz not null default now()
);

create table directory_crm.suppressions (
  id uuid primary key default gen_random_uuid(),
  company_id uuid references directory_crm.companies(id) on delete restrict,
  contact_id uuid references directory_crm.company_contacts(id) on delete restrict,
  channel text not null check (channel in (
    'email', 'sms', 'phone', 'contact_form', 'postal_mail', 'in_person', 'other', 'all'
  )),
  normalized_destination text,
  reason text not null check (reason in (
    'unsubscribe', 'bounce', 'complaint', 'no_solicitation', 'invalid_address',
    'legal_request', 'company_do_not_contact', 'manual'
  )),
  source_event_id uuid references directory_crm.outreach_events(id) on delete restrict,
  evidence_url text,
  effective_at timestamptz not null default now(),
  expires_at timestamptz,
  lifted_at timestamptz,
  lifted_by text,
  lift_reason text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (company_id is not null or contact_id is not null or normalized_destination is not null),
  check (expires_at is null or expires_at >= effective_at),
  check (lifted_at is null or lift_reason is not null)
);

create unique index suppressions_active_destination_idx
  on directory_crm.suppressions (channel, normalized_destination)
  where normalized_destination is not null and lifted_at is null;

create unique index suppressions_active_contact_idx
  on directory_crm.suppressions (channel, contact_id, reason)
  where contact_id is not null and lifted_at is null;

create table directory_crm.lifecycle_events (
  id uuid primary key default gen_random_uuid(),
  entity_type text not null check (entity_type in (
    'company', 'listing', 'claim', 'campaign', 'outreach_attempt'
  )),
  entity_id uuid not null,
  from_status text,
  to_status text not null,
  reason text not null check (char_length(btrim(reason)) between 10 and 1000),
  actor_external_id text not null check (char_length(actor_external_id) between 1 and 200),
  request_id text check (request_id is null or char_length(request_id) <= 200),
  occurred_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

create index lifecycle_events_entity_timeline_idx
  on directory_crm.lifecycle_events (entity_type, entity_id, occurred_at desc);

create table directory_crm.audit_log (
  id bigint generated always as identity primary key,
  schema_name text not null,
  table_name text not null,
  operation text not null check (operation in ('INSERT', 'UPDATE', 'DELETE')),
  row_identity jsonb not null default '{}'::jsonb check (jsonb_typeof(row_identity) = 'object'),
  old_row jsonb,
  new_row jsonb,
  changed_at timestamptz not null default clock_timestamp(),
  transaction_id bigint not null default txid_current(),
  database_role text not null default current_user,
  actor_external_id text,
  request_id text,
  reason text,
  jwt_claims jsonb not null default '{}'::jsonb check (jsonb_typeof(jwt_claims) = 'object')
);

create index audit_log_table_timeline_idx
  on directory_crm.audit_log (table_name, changed_at desc, id desc);

create index audit_log_actor_timeline_idx
  on directory_crm.audit_log (actor_external_id, changed_at desc)
  where actor_external_id is not null;

create or replace function directory_crm.touch_updated_at()
returns trigger
language plpgsql
security invoker
set search_path = pg_catalog
as $function$
begin
  new.updated_at := pg_catalog.now();
  return new;
end;
$function$;

create or replace function directory_crm.capture_audit_mutation()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog
as $function$
declare
  v_old jsonb;
  v_new jsonb;
  v_row jsonb;
  v_claims jsonb;
begin
  v_old := case when tg_op in ('UPDATE', 'DELETE') then to_jsonb(old) else null end;
  v_new := case when tg_op in ('INSERT', 'UPDATE') then to_jsonb(new) else null end;
  v_row := coalesce(v_new, v_old, '{}'::jsonb);
  v_claims := coalesce(
    nullif(pg_catalog.current_setting('request.jwt.claims', true), '')::jsonb,
    '{}'::jsonb
  );

  insert into directory_crm.audit_log (
    schema_name,
    table_name,
    operation,
    row_identity,
    old_row,
    new_row,
    database_role,
    actor_external_id,
    request_id,
    reason,
    jwt_claims
  ) values (
    tg_table_schema,
    tg_table_name,
    tg_op,
    case
      when v_row ? 'id' then jsonb_build_object('id', v_row -> 'id')
      else '{}'::jsonb
    end,
    v_old,
    v_new,
    current_user,
    nullif(pg_catalog.current_setting('directory_crm.actor_external_id', true), ''),
    nullif(pg_catalog.current_setting('directory_crm.request_id', true), ''),
    nullif(pg_catalog.current_setting('directory_crm.reason', true), ''),
    v_claims
  );

  if tg_op = 'DELETE' then
    return old;
  end if;
  return new;
end;
$function$;

create or replace function directory_crm.reject_immutable_mutation()
returns trigger
language plpgsql
security invoker
set search_path = pg_catalog
as $function$
begin
  raise exception using
    errcode = '55000',
    message = format('%I.%I is append-only', tg_table_schema, tg_table_name);
end;
$function$;

revoke execute on function directory_crm.touch_updated_at() from public, anon, authenticated, service_role;
revoke execute on function directory_crm.capture_audit_mutation() from public, anon, authenticated, service_role;
revoke execute on function directory_crm.reject_immutable_mutation() from public, anon, authenticated, service_role;

do $block$
declare
  v_table record;
begin
  for v_table in
    select c.table_name
    from information_schema.columns c
    where c.table_schema = 'directory_crm'
      and c.column_name = 'updated_at'
    group by c.table_name
    order by c.table_name
  loop
    execute format(
      'create trigger set_updated_at before update on directory_crm.%I for each row execute function directory_crm.touch_updated_at()',
      v_table.table_name
    );
  end loop;

  for v_table in
    select t.table_name
    from information_schema.tables t
    where t.table_schema = 'directory_crm'
      and t.table_type = 'BASE TABLE'
      and t.table_name <> 'audit_log'
    order by t.table_name
  loop
    execute format(
      'create trigger audit_mutation after insert or update or delete on directory_crm.%I for each row execute function directory_crm.capture_audit_mutation()',
      v_table.table_name
    );
  end loop;
end;
$block$;

create trigger audit_log_is_append_only
before update or delete or truncate on directory_crm.audit_log
for each statement execute function directory_crm.reject_immutable_mutation();

create trigger lifecycle_events_are_append_only
before update or delete or truncate on directory_crm.lifecycle_events
for each statement execute function directory_crm.reject_immutable_mutation();

create trigger outreach_events_are_append_only
before update or delete or truncate on directory_crm.outreach_events
for each statement execute function directory_crm.reject_immutable_mutation();

create trigger outreach_responses_are_append_only
before update or delete or truncate on directory_crm.outreach_responses
for each statement execute function directory_crm.reject_immutable_mutation();

create or replace function directory_crm.normalize_contact_value(
  p_contact_type text,
  p_contact_value text
)
returns text
language sql
immutable
security invoker
set search_path = pg_catalog
as $function$
  select case
    when p_contact_type in ('email', 'contact_form') then lower(btrim(p_contact_value))
    when p_contact_type in ('phone', 'sms') then regexp_replace(p_contact_value, '[^0-9+]', '', 'g')
    else lower(regexp_replace(btrim(p_contact_value), '\s+', ' ', 'g'))
  end
$function$;

create or replace function directory_crm.is_allowed_transition(
  p_entity_type text,
  p_from_status text,
  p_to_status text
)
returns boolean
language sql
immutable
security invoker
set search_path = pg_catalog
as $function$
  select case p_entity_type
    when 'company' then (p_from_status, p_to_status) in (
      ('discovered', 'research_pending'), ('discovered', 'ready_for_review'), ('discovered', 'archived'),
      ('research_pending', 'ready_for_review'), ('research_pending', 'archived'),
      ('ready_for_review', 'research_pending'), ('ready_for_review', 'contact_eligible'), ('ready_for_review', 'archived'),
      ('contact_eligible', 'contacted'), ('contact_eligible', 'claim_pending'), ('contact_eligible', 'archived'),
      ('contacted', 'response_received'), ('contacted', 'claim_pending'), ('contacted', 'archived'),
      ('response_received', 'claim_pending'), ('response_received', 'claimed'), ('response_received', 'archived'),
      ('claim_pending', 'contact_eligible'), ('claim_pending', 'claimed'), ('claim_pending', 'archived'),
      ('claimed', 'converted'), ('claimed', 'archived'),
      ('converted', 'archived'), ('archived', 'research_pending')
    )
    when 'listing' then (p_from_status, p_to_status) in (
      ('prospect', 'invited'), ('prospect', 'retired'),
      ('invited', 'claim_pending'), ('invited', 'retired'),
      ('claim_pending', 'profile_draft'), ('claim_pending', 'retired'),
      ('profile_draft', 'review_pending'), ('profile_draft', 'retired'),
      ('review_pending', 'profile_draft'), ('review_pending', 'published'), ('review_pending', 'retired'),
      ('published', 'suspended'), ('published', 'retired'),
      ('suspended', 'published'), ('suspended', 'retired'),
      ('retired', 'prospect')
    )
    when 'claim' then (p_from_status, p_to_status) in (
      ('submitted', 'evidence_required'), ('submitted', 'approved'), ('submitted', 'rejected'),
      ('submitted', 'withdrawn'), ('submitted', 'expired'),
      ('evidence_required', 'submitted'), ('evidence_required', 'approved'),
      ('evidence_required', 'rejected'), ('evidence_required', 'withdrawn'), ('evidence_required', 'expired')
    )
    when 'campaign' then (p_from_status, p_to_status) in (
      ('draft', 'approved'), ('draft', 'cancelled'),
      ('approved', 'paused'), ('approved', 'completed'), ('approved', 'cancelled'),
      ('paused', 'approved'), ('paused', 'completed'), ('paused', 'cancelled')
    )
    when 'outreach_attempt' then (p_from_status, p_to_status) in (
      ('planned', 'blocked'), ('planned', 'contact_attempted'), ('planned', 'failed'), ('planned', 'cancelled'),
      ('contact_attempted', 'provider_accepted'), ('contact_attempted', 'delivered'),
      ('contact_attempted', 'response_received'), ('contact_attempted', 'failed'),
      ('contact_attempted', 'bounced'), ('contact_attempted', 'complained'),
      ('contact_attempted', 'unsubscribed'), ('contact_attempted', 'cancelled'),
      ('provider_accepted', 'delivered'), ('provider_accepted', 'response_received'),
      ('provider_accepted', 'failed'), ('provider_accepted', 'bounced'),
      ('provider_accepted', 'complained'), ('provider_accepted', 'unsubscribed'),
      ('delivered', 'response_received'), ('delivered', 'bounced'),
      ('delivered', 'complained'), ('delivered', 'unsubscribed'),
      ('response_received', 'unsubscribed'), ('response_received', 'complained')
    )
    else false
  end
$function$;

create or replace function public.directory_crm_admin_dashboard(
  p_query text default null,
  p_lifecycle_status text default null,
  p_outreach_status text default null,
  p_limit integer default 50,
  p_cursor jsonb default null,
  p_actor_uid text default null
)
returns jsonb
language plpgsql
security invoker
set search_path = pg_catalog
as $function$
declare
  v_limit integer := coalesce(p_limit, 50);
  v_query text := nullif(btrim(p_query), '');
  v_cursor_at timestamptz;
  v_cursor_id uuid;
  v_rows jsonb;
  v_next_cursor jsonb := null;
  v_summary jsonb;
  v_last jsonb;
begin
  if v_limit < 1 or v_limit > 100 then
    raise exception using errcode = '22023', message = 'p_limit must be between 1 and 100';
  end if;
  if v_query is not null and char_length(v_query) > 160 then
    raise exception using errcode = '22023', message = 'p_query exceeds 160 characters';
  end if;
  if p_actor_uid is not null and char_length(btrim(p_actor_uid)) not between 1 and 200 then
    raise exception using errcode = '22023', message = 'p_actor_uid must be 1 to 200 characters';
  end if;
  if p_lifecycle_status is not null and not (p_lifecycle_status = any (array[
    'discovered', 'research_pending', 'ready_for_review', 'contact_eligible',
    'contacted', 'response_received', 'claim_pending', 'claimed', 'converted', 'archived'
  ])) then
    raise exception using errcode = '22023', message = 'unsupported lifecycle status filter';
  end if;
  if p_outreach_status is not null and not (p_outreach_status = any (array[
    'planned', 'blocked', 'contact_attempted', 'provider_accepted', 'delivered',
    'response_received', 'failed', 'bounced', 'complained', 'unsubscribed', 'cancelled'
  ])) then
    raise exception using errcode = '22023', message = 'unsupported outreach status filter';
  end if;

  if p_cursor is not null then
    if jsonb_typeof(p_cursor) <> 'object'
       or nullif(p_cursor ->> 'updatedAt', '') is null
       or nullif(p_cursor ->> 'id', '') is null then
      raise exception using errcode = '22023', message = 'p_cursor must contain updatedAt and id';
    end if;
    v_cursor_at := (p_cursor ->> 'updatedAt')::timestamptz;
    v_cursor_id := (p_cursor ->> 'id')::uuid;
  end if;

  select jsonb_build_object(
    'totalProspects', (select count(*) from directory_crm.companies),
    'needsReview', (select count(*) from directory_crm.companies where lifecycle_status in ('discovered', 'research_pending', 'ready_for_review')),
    'verifiedActive', (select count(*) from directory_crm.companies where operational_status = 'active'),
    'inactiveOrClosed', (select count(*) from directory_crm.companies where operational_status in ('inactive', 'closed', 'dissolved')),
    'suppressed', (
      select count(distinct coalesce(s.company_id, cc.company_id))
      from directory_crm.suppressions s
      left join directory_crm.company_contacts cc on cc.id = s.contact_id
      where s.lifted_at is null and (s.expires_at is null or s.expires_at > now())
    ),
    'contacted', (select count(distinct company_id) from directory_crm.outreach_attempts where attempted_at is not null),
    'responses', (select count(*) from directory_crm.outreach_responses),
    'publishedListings', (select count(*) from directory_crm.directory_listings where lifecycle_status = 'published')
  ) into v_summary;

  select coalesce(jsonb_agg(q.item order by q.sort_at desc, q.company_id desc), '[]'::jsonb)
  into v_rows
  from (
    select
      c.id as company_id,
      c.updated_at as sort_at,
      jsonb_build_object(
        'companyId', c.id,
        'companyName', c.canonical_name,
        'lifecycleStatus', c.lifecycle_status,
        'operationalStatus', c.operational_status,
        'primaryLocation', coalesce(loc.value, 'null'::jsonb),
        'contacts', coalesce(contact_list.value, '[]'::jsonb),
        'services', coalesce(service_list.value, '[]'::jsonb),
        'lastOutreachAt', last_attempt.last_event_at,
        'outreachStatus', last_attempt.status,
        'suppressed', exists (
          select 1
          from directory_crm.suppressions s
          left join directory_crm.company_contacts sc on sc.id = s.contact_id
          where coalesce(s.company_id, sc.company_id) = c.id
            and s.lifted_at is null
            and (s.expires_at is null or s.expires_at > now())
        ) or c.do_not_contact,
        'updatedAt', c.updated_at,
        'id', c.id
      ) as item
    from directory_crm.companies c
    left join lateral (
      select jsonb_build_object(
        'locationId', l.id,
        'label', l.display_label,
        'city', l.locality,
        'region', l.region,
        'countryCode', l.country_code,
        'publicPrecision', l.public_precision
      ) as value
      from directory_crm.company_locations l
      where l.company_id = c.id
      order by l.is_primary desc, l.created_at asc
      limit 1
    ) loc on true
    left join lateral (
      select jsonb_agg(jsonb_build_object(
        'contactId', cl.id,
        'contactType', cl.contact_type,
        'value', cl.contact_value,
        'status', cl.contact_status,
        'isPrimary', cl.is_primary,
        'caslBasis', cl.casl_basis,
        'noSolicitationMarked', cl.no_solicitation_marked
      ) order by cl.is_primary desc, cl.created_at asc) as value
      from (
        select *
        from directory_crm.company_contacts contact_row
        where contact_row.company_id = c.id
        order by contact_row.is_primary desc, contact_row.created_at asc
        limit 10
      ) cl
    ) contact_list on true
    left join lateral (
      select jsonb_agg(jsonb_build_object(
        'serviceCategoryId', sl.id,
        'code', sl.code,
        'name', sl.display_name,
        'evidenceStatus', sl.evidence_status
      ) order by sl.display_name) as value
      from (
        select sc.id, sc.code, sc.display_name, csc.evidence_status
        from directory_crm.company_service_categories csc
        join directory_crm.service_categories sc on sc.id = csc.service_category_id
        where csc.company_id = c.id and csc.evidence_status <> 'rejected'
        order by sc.display_name
        limit 25
      ) sl
    ) service_list on true
    left join lateral (
      select a.status, a.last_event_at
      from directory_crm.outreach_attempts a
      where a.company_id = c.id
      order by a.last_event_at desc nulls last, a.created_at desc
      limit 1
    ) last_attempt on true
    where (p_lifecycle_status is null or c.lifecycle_status = p_lifecycle_status)
      and (p_outreach_status is null or last_attempt.status = p_outreach_status)
      and (
        v_query is null
        or c.canonical_name ilike '%' || v_query || '%'
        or coalesce(c.legal_name, '') ilike '%' || v_query || '%'
        or exists (
          select 1 from directory_crm.company_locations ql
          where ql.company_id = c.id
            and concat_ws(' ', ql.locality, ql.region, ql.country_code) ilike '%' || v_query || '%'
        )
        or exists (
          select 1
          from directory_crm.company_service_categories qcsc
          join directory_crm.service_categories qsc on qsc.id = qcsc.service_category_id
          where qcsc.company_id = c.id
            and (qsc.display_name ilike '%' || v_query || '%' or qsc.code ilike '%' || v_query || '%')
        )
      )
      and (
        v_cursor_at is null
        or (c.updated_at, c.id) < (v_cursor_at, v_cursor_id)
      )
    order by c.updated_at desc, c.id desc
    limit v_limit + 1
  ) q;

  if jsonb_array_length(v_rows) > v_limit then
    v_last := v_rows -> (v_limit - 1);
    v_next_cursor := jsonb_build_object(
      'updatedAt', v_last ->> 'updatedAt',
      'id', v_last ->> 'id'
    );
    v_rows := v_rows - v_limit;
  end if;

  return jsonb_build_object(
    'summary', v_summary,
    'prospects', v_rows,
    'nextCursor', v_next_cursor,
    'limit', v_limit
  );
end;
$function$;

create or replace function public.directory_crm_upsert_prospect(
  p_input jsonb,
  p_actor_uid text
)
returns jsonb
language plpgsql
security invoker
set search_path = pg_catalog
as $function$
declare
  v_actor text := nullif(btrim(p_actor_uid), '');
  v_request_id text := nullif(btrim(p_input ->> 'requestId'), '');
  v_company_name text := nullif(btrim(p_input ->> 'companyName'), '');
  v_normalized_name text;
  v_dedupe_key text := nullif(lower(btrim(p_input ->> 'dedupeKey')), '');
  v_explicit_company_text text := coalesce(
    nullif(btrim(p_input ->> 'companyId'), ''),
    nullif(btrim(p_input ->> 'prospectId'), '')
  );
  v_company_id uuid;
  v_existing_dedupe_key text;
  v_created boolean := false;
  v_provenance jsonb := coalesce(p_input -> 'provenance', '{}'::jsonb);
  v_source_id uuid;
  v_batch_id uuid;
  v_raw_record_id uuid;
  v_provenance_id uuid;
  v_location_id uuid;
  v_contact_id uuid;
  v_service_category_id uuid;
  v_source_key text;
  v_source_name text;
  v_source_type text;
  v_batch_key text;
  v_record_key text;
  v_observed_at timestamptz;
  v_location jsonb := p_input -> 'location';
  v_location_key text;
  v_contact jsonb;
  v_contacts jsonb := coalesce(p_input -> 'contacts', '[]'::jsonb);
  v_contact_type text;
  v_contact_value text;
  v_normalized_contact text;
  v_is_primary boolean;
  v_contact_ids jsonb := '[]'::jsonb;
  v_consent jsonb;
  v_consents jsonb := coalesce(p_input -> 'consentEvidence', '[]'::jsonb);
  v_evidence_key text;
  v_consent_contact_id uuid;
  v_service jsonb;
  v_services jsonb := coalesce(p_input -> 'services', '[]'::jsonb);
  v_service_label text;
  v_service_code text;
  v_normalized_service text;
  v_service_category_ids jsonb := '[]'::jsonb;
  v_updated_at timestamptz;
begin
  if p_input is null or jsonb_typeof(p_input) <> 'object' then
    raise exception using errcode = '22023', message = 'p_input must be a JSON object';
  end if;
  if v_actor is null or char_length(v_actor) > 200 then
    raise exception using errcode = '22023', message = 'p_actor_uid must be 1 to 200 characters';
  end if;
  if v_request_id is not null and char_length(v_request_id) > 200 then
    raise exception using errcode = '22023', message = 'requestId exceeds 200 characters';
  end if;
  if v_company_name is null or char_length(v_company_name) > 300 then
    raise exception using errcode = '22023', message = 'companyName is required and must not exceed 300 characters';
  end if;
  if jsonb_typeof(v_provenance) <> 'object' then
    raise exception using errcode = '22023', message = 'provenance must be a JSON object';
  end if;
  if jsonb_typeof(v_contacts) <> 'array' or jsonb_array_length(v_contacts) > 20 then
    raise exception using errcode = '22023', message = 'contacts must be an array with at most 20 entries';
  end if;
  if jsonb_typeof(v_services) <> 'array' or jsonb_array_length(v_services) > 100 then
    raise exception using errcode = '22023', message = 'services must be an array with at most 100 entries';
  end if;
  if jsonb_typeof(v_consents) <> 'array' or jsonb_array_length(v_consents) > 20 then
    raise exception using errcode = '22023', message = 'consentEvidence must be an array with at most 20 entries';
  end if;

  perform set_config('directory_crm.actor_external_id', v_actor, true);
  perform set_config('directory_crm.request_id', coalesce(v_request_id, ''), true);
  perform set_config('directory_crm.reason', 'Upsert sourced directory prospect', true);

  v_source_key := nullif(lower(btrim(v_provenance ->> 'sourceKey')), '');
  v_source_name := nullif(btrim(v_provenance ->> 'sourceName'), '');
  v_source_type := coalesce(nullif(lower(btrim(v_provenance ->> 'sourceType')), ''), 'manual');
  v_batch_key := coalesce(nullif(btrim(v_provenance ->> 'batchKey'), ''), 'default');
  v_record_key := nullif(btrim(v_provenance ->> 'recordKey'), '');
  v_observed_at := coalesce(nullif(v_provenance ->> 'observedAt', '')::timestamptz, now());

  if v_source_key is null or v_source_name is null or v_record_key is null then
    raise exception using errcode = '22023', message = 'provenance.sourceKey, sourceName, and recordKey are required';
  end if;

  insert into directory_crm.sources (
    source_key, name, source_type, edition_label, publication_year, source_url,
    terms_url, rights_status, reuse_notes, acquired_at
  ) values (
    v_source_key,
    v_source_name,
    v_source_type,
    nullif(btrim(v_provenance ->> 'editionLabel'), ''),
    nullif(v_provenance ->> 'publicationYear', '')::smallint,
    nullif(btrim(v_provenance ->> 'sourceUrl'), ''),
    nullif(btrim(v_provenance ->> 'termsUrl'), ''),
    coalesce(nullif(lower(btrim(v_provenance ->> 'rightsStatus')), ''), 'unknown'),
    nullif(btrim(v_provenance ->> 'reuseNotes'), ''),
    v_observed_at
  )
  on conflict (source_key) do update set
    name = excluded.name,
    source_url = coalesce(excluded.source_url, directory_crm.sources.source_url),
    terms_url = coalesce(excluded.terms_url, directory_crm.sources.terms_url),
    reuse_notes = coalesce(excluded.reuse_notes, directory_crm.sources.reuse_notes)
  returning id into v_source_id;

  insert into directory_crm.import_batches (
    source_id, batch_key, label, import_method, status, imported_by, started_at
  ) values (
    v_source_id,
    v_batch_key,
    coalesce(nullif(btrim(v_provenance ->> 'batchLabel'), ''), v_batch_key),
    coalesce(nullif(lower(btrim(v_provenance ->> 'importMethod')), ''), 'firebase_admin_callable'),
    'needs_review',
    v_actor,
    now()
  )
  on conflict (source_id, batch_key) do update set
    label = excluded.label,
    status = case
      when directory_crm.import_batches.status = 'reconciled' then directory_crm.import_batches.status
      else 'needs_review'
    end
  returning id into v_batch_id;

  insert into directory_crm.raw_source_records (
    source_id, import_batch_id, source_record_key, page_number, source_url,
    captured_at, raw_payload, raw_company_name, raw_services,
    extraction_confidence, review_status
  ) values (
    v_source_id,
    v_batch_id,
    v_record_key,
    nullif(v_provenance ->> 'pageNumber', '')::integer,
    nullif(btrim(coalesce(v_provenance ->> 'recordUrl', v_provenance ->> 'sourceUrl')), ''),
    v_observed_at,
    coalesce(v_provenance -> 'rawPayload', '{}'::jsonb),
    v_company_name,
    v_services::text,
    nullif(v_provenance ->> 'extractionConfidence', '')::numeric,
    'needs_review'
  )
  on conflict (import_batch_id, source_record_key) do update set
    page_number = coalesce(excluded.page_number, directory_crm.raw_source_records.page_number),
    source_url = coalesce(excluded.source_url, directory_crm.raw_source_records.source_url),
    captured_at = greatest(directory_crm.raw_source_records.captured_at, excluded.captured_at),
    raw_payload = excluded.raw_payload,
    raw_company_name = excluded.raw_company_name,
    raw_services = excluded.raw_services,
    extraction_confidence = coalesce(excluded.extraction_confidence, directory_crm.raw_source_records.extraction_confidence)
  returning id into v_raw_record_id;

  v_normalized_name := lower(regexp_replace(v_company_name, '\s+', ' ', 'g'));

  if v_explicit_company_text is not null then
    v_company_id := v_explicit_company_text::uuid;
    select c.dedupe_key into v_existing_dedupe_key
    from directory_crm.companies c
    where c.id = v_company_id
    for update;
    if not found then
      raise exception using errcode = 'P0002', message = 'companyId/prospectId does not exist';
    end if;
    if v_dedupe_key is not null and v_dedupe_key <> v_existing_dedupe_key then
      raise exception using errcode = '23514', message = 'dedupeKey conflicts with the explicit company identity';
    end if;

    update directory_crm.companies set
      canonical_name = v_company_name,
      normalized_name = v_normalized_name,
      legal_name = coalesce(nullif(btrim(p_input ->> 'legalName'), ''), legal_name),
      website_url = coalesce(nullif(btrim(p_input ->> 'websiteUrl'), ''), website_url),
      description = coalesce(nullif(btrim(p_input ->> 'description'), ''), description),
      operational_status = coalesce(nullif(lower(btrim(p_input ->> 'operationalStatus')), ''), operational_status),
      last_seen_at = greatest(last_seen_at, v_observed_at)
    where id = v_company_id
    returning updated_at into v_updated_at;
  else
    if v_dedupe_key is null then
      raise exception using errcode = '22023', message = 'dedupeKey is required when companyId/prospectId is absent';
    end if;

    insert into directory_crm.companies (
      dedupe_key, canonical_name, normalized_name, legal_name, website_url,
      description, operational_status, first_seen_at, last_seen_at
    ) values (
      v_dedupe_key,
      v_company_name,
      v_normalized_name,
      nullif(btrim(p_input ->> 'legalName'), ''),
      nullif(btrim(p_input ->> 'websiteUrl'), ''),
      nullif(btrim(p_input ->> 'description'), ''),
      coalesce(nullif(lower(btrim(p_input ->> 'operationalStatus')), ''), 'unverified'),
      v_observed_at,
      v_observed_at
    )
    on conflict (dedupe_key) do update set
      canonical_name = excluded.canonical_name,
      normalized_name = excluded.normalized_name,
      legal_name = coalesce(excluded.legal_name, directory_crm.companies.legal_name),
      website_url = coalesce(excluded.website_url, directory_crm.companies.website_url),
      description = coalesce(excluded.description, directory_crm.companies.description),
      operational_status = excluded.operational_status,
      last_seen_at = greatest(directory_crm.companies.last_seen_at, excluded.last_seen_at)
    returning id, (xmax = 0), updated_at into v_company_id, v_created, v_updated_at;
  end if;

  insert into directory_crm.company_source_links (
    company_id, source_id, import_batch_id, raw_source_record_id,
    match_method, match_confidence, field_evidence, observed_at
  ) values (
    v_company_id,
    v_source_id,
    v_batch_id,
    v_raw_record_id,
    coalesce(nullif(lower(btrim(v_provenance ->> 'matchMethod')), ''), 'manual'),
    nullif(v_provenance ->> 'matchConfidence', '')::numeric,
    coalesce(v_provenance -> 'fieldEvidence', '{}'::jsonb),
    v_observed_at
  )
  on conflict (company_id, raw_source_record_id) do update set
    match_method = excluded.match_method,
    match_confidence = coalesce(excluded.match_confidence, directory_crm.company_source_links.match_confidence),
    field_evidence = excluded.field_evidence,
    observed_at = greatest(directory_crm.company_source_links.observed_at, excluded.observed_at)
  returning id into v_provenance_id;

  if v_location is not null and jsonb_typeof(v_location) = 'object' then
    v_location_key := nullif(lower(btrim(v_location ->> 'locationKey')), '');
    if v_location_key is null then
      v_location_key := nullif(lower(concat_ws('|',
        nullif(btrim(coalesce(v_location ->> 'city', v_location ->> 'locality')), ''),
        nullif(btrim(v_location ->> 'region'), ''),
        nullif(upper(btrim(v_location ->> 'countryCode')), '')
      )), '');
    end if;
    if v_location_key is not null then
      if coalesce((v_location ->> 'isPrimary')::boolean, true) then
        update directory_crm.company_locations
        set is_primary = false
        where company_id = v_company_id and is_primary;
      end if;
      insert into directory_crm.company_locations (
        company_id, location_key, location_type, display_label, address_line_1,
        address_line_2, locality, region, postal_code, country_code, latitude,
        longitude, public_precision, is_primary, verification_status,
        source_record_id, first_seen_at, last_seen_at
      ) values (
        v_company_id,
        v_location_key,
        coalesce(nullif(lower(btrim(v_location ->> 'locationType')), ''), 'business'),
        nullif(btrim(v_location ->> 'displayLabel'), ''),
        nullif(btrim(v_location ->> 'addressLine1'), ''),
        nullif(btrim(v_location ->> 'addressLine2'), ''),
        nullif(btrim(coalesce(v_location ->> 'city', v_location ->> 'locality')), ''),
        nullif(btrim(v_location ->> 'region'), ''),
        nullif(btrim(v_location ->> 'postalCode'), ''),
        nullif(upper(btrim(v_location ->> 'countryCode')), ''),
        nullif(v_location ->> 'latitude', '')::numeric,
        nullif(v_location ->> 'longitude', '')::numeric,
        coalesce(nullif(lower(btrim(v_location ->> 'publicPrecision')), ''), 'none'),
        coalesce((v_location ->> 'isPrimary')::boolean, true),
        'source_observed',
        v_raw_record_id,
        v_observed_at,
        v_observed_at
      )
      on conflict (company_id, location_key) do update set
        display_label = coalesce(excluded.display_label, directory_crm.company_locations.display_label),
        address_line_1 = coalesce(excluded.address_line_1, directory_crm.company_locations.address_line_1),
        address_line_2 = coalesce(excluded.address_line_2, directory_crm.company_locations.address_line_2),
        locality = coalesce(excluded.locality, directory_crm.company_locations.locality),
        region = coalesce(excluded.region, directory_crm.company_locations.region),
        postal_code = coalesce(excluded.postal_code, directory_crm.company_locations.postal_code),
        country_code = coalesce(excluded.country_code, directory_crm.company_locations.country_code),
        latitude = coalesce(excluded.latitude, directory_crm.company_locations.latitude),
        longitude = coalesce(excluded.longitude, directory_crm.company_locations.longitude),
        public_precision = excluded.public_precision,
        is_primary = excluded.is_primary,
        last_seen_at = greatest(directory_crm.company_locations.last_seen_at, excluded.last_seen_at)
      returning id into v_location_id;
    end if;
  elsif v_location is not null then
    raise exception using errcode = '22023', message = 'location must be a JSON object';
  end if;

  for v_contact in select value from jsonb_array_elements(v_contacts)
  loop
    if jsonb_typeof(v_contact) <> 'object' then
      raise exception using errcode = '22023', message = 'each contacts entry must be a JSON object';
    end if;
    v_contact_type := coalesce(
      nullif(lower(btrim(v_contact ->> 'contactType')), ''),
      nullif(lower(btrim(v_contact ->> 'type')), '')
    );
    v_contact_value := coalesce(
      nullif(btrim(v_contact ->> 'value'), ''),
      nullif(btrim(v_contact ->> 'contactValue'), '')
    );
    if v_contact_type is null or v_contact_value is null then
      raise exception using errcode = '22023', message = 'contactType and value are required for each contact';
    end if;
    v_normalized_contact := directory_crm.normalize_contact_value(v_contact_type, v_contact_value);
    if v_normalized_contact is null or v_normalized_contact = '' then
      raise exception using errcode = '22023', message = 'contact value normalizes to an empty value';
    end if;
    v_is_primary := coalesce((v_contact ->> 'isPrimary')::boolean, false);
    if v_is_primary then
      update directory_crm.company_contacts
      set is_primary = false
      where company_id = v_company_id and contact_type = v_contact_type and is_primary;
    end if;

    insert into directory_crm.company_contacts (
      company_id, contact_type, contact_value, normalized_value, contact_name,
      job_title, is_business_contact, is_publicly_listed, is_primary,
      contact_status, casl_basis, casl_basis_assessed_at, casl_basis_expires_at,
      evidence_url, evidence_captured_at, no_solicitation_marked,
      relevance_notes, source_record_id, first_seen_at, last_seen_at
    ) values (
      v_company_id,
      v_contact_type,
      v_contact_value,
      v_normalized_contact,
      nullif(btrim(v_contact ->> 'contactName'), ''),
      nullif(btrim(v_contact ->> 'jobTitle'), ''),
      coalesce((v_contact ->> 'isBusinessContact')::boolean, true),
      coalesce((v_contact ->> 'isPubliclyListed')::boolean, false),
      v_is_primary,
      coalesce(nullif(lower(btrim(v_contact ->> 'status')), ''), 'unverified'),
      coalesce(nullif(lower(btrim(v_contact ->> 'caslBasis')), ''), 'unknown'),
      nullif(v_contact ->> 'caslBasisAssessedAt', '')::timestamptz,
      nullif(v_contact ->> 'caslBasisExpiresAt', '')::timestamptz,
      nullif(btrim(v_contact ->> 'evidenceUrl'), ''),
      nullif(v_contact ->> 'evidenceCapturedAt', '')::timestamptz,
      coalesce((v_contact ->> 'noSolicitationMarked')::boolean, false),
      nullif(btrim(v_contact ->> 'relevanceNotes'), ''),
      v_raw_record_id,
      v_observed_at,
      v_observed_at
    )
    on conflict (company_id, contact_type, normalized_value) do update set
      contact_value = excluded.contact_value,
      contact_name = coalesce(excluded.contact_name, directory_crm.company_contacts.contact_name),
      job_title = coalesce(excluded.job_title, directory_crm.company_contacts.job_title),
      is_publicly_listed = excluded.is_publicly_listed,
      is_primary = excluded.is_primary,
      casl_basis = case
        when excluded.casl_basis = 'unknown' then directory_crm.company_contacts.casl_basis
        else excluded.casl_basis
      end,
      casl_basis_assessed_at = coalesce(excluded.casl_basis_assessed_at, directory_crm.company_contacts.casl_basis_assessed_at),
      casl_basis_expires_at = coalesce(excluded.casl_basis_expires_at, directory_crm.company_contacts.casl_basis_expires_at),
      evidence_url = coalesce(excluded.evidence_url, directory_crm.company_contacts.evidence_url),
      evidence_captured_at = coalesce(excluded.evidence_captured_at, directory_crm.company_contacts.evidence_captured_at),
      no_solicitation_marked = directory_crm.company_contacts.no_solicitation_marked or excluded.no_solicitation_marked,
      relevance_notes = coalesce(excluded.relevance_notes, directory_crm.company_contacts.relevance_notes),
      last_seen_at = greatest(directory_crm.company_contacts.last_seen_at, excluded.last_seen_at)
    returning id into v_contact_id;

    v_contact_ids := v_contact_ids || jsonb_build_array(v_contact_id);

    if coalesce((v_contact ->> 'noSolicitationMarked')::boolean, false) then
      insert into directory_crm.suppressions (
        company_id, contact_id, channel, normalized_destination, reason,
        effective_at, evidence_url
      ) values (
        v_company_id, v_contact_id, v_contact_type, v_normalized_contact,
        'no_solicitation', v_observed_at, nullif(btrim(v_contact ->> 'evidenceUrl'), '')
      )
      on conflict (channel, normalized_destination)
        where normalized_destination is not null and lifted_at is null
      do nothing;
    end if;
  end loop;

  for v_consent in select value from jsonb_array_elements(v_consents)
  loop
    if jsonb_typeof(v_consent) <> 'object' then
      raise exception using errcode = '22023', message = 'each consentEvidence entry must be a JSON object';
    end if;
    v_consent_contact_id := null;
    if nullif(v_consent ->> 'contactId', '') is not null then
      v_consent_contact_id := (v_consent ->> 'contactId')::uuid;
    elsif nullif(v_consent ->> 'contactType', '') is not null
      and nullif(v_consent ->> 'contactValue', '') is not null then
      v_contact_type := lower(btrim(v_consent ->> 'contactType'));
      v_normalized_contact := directory_crm.normalize_contact_value(
        v_contact_type,
        v_consent ->> 'contactValue'
      );
      select cc.id into v_consent_contact_id
      from directory_crm.company_contacts cc
      where cc.company_id = v_company_id
        and cc.contact_type = v_contact_type
        and cc.normalized_value = v_normalized_contact;
    end if;
    if v_consent_contact_id is not null and not exists (
      select 1 from directory_crm.company_contacts cc
      where cc.id = v_consent_contact_id and cc.company_id = v_company_id
    ) then
      raise exception using errcode = '23503', message = 'consent evidence contact does not belong to company';
    end if;

    v_evidence_key := coalesce(
      nullif(btrim(v_consent ->> 'evidenceKey'), ''),
      md5(concat_ws('|',
        v_company_id::text,
        coalesce(v_consent_contact_id::text, ''),
        coalesce(v_consent ->> 'basis', 'unknown'),
        coalesce(v_consent ->> 'evidenceCapturedAt', v_observed_at::text),
        v_raw_record_id::text
      ))
    );

    insert into directory_crm.consent_evidence (
      evidence_key, company_id, contact_id, source_record_id, basis,
      evidence_type, evidence_url, evidence_captured_at, relationship_started_at,
      relationship_ended_at, valid_from, expires_at, withdrawn_at,
      no_solicitation_observed, relevance_notes, legal_review_status, notes
    ) values (
      v_evidence_key,
      v_company_id,
      v_consent_contact_id,
      v_raw_record_id,
      coalesce(nullif(lower(btrim(v_consent ->> 'basis')), ''), 'unknown'),
      coalesce(nullif(lower(btrim(v_consent ->> 'evidenceType')), ''), 'directory_source'),
      nullif(btrim(v_consent ->> 'evidenceUrl'), ''),
      coalesce(nullif(v_consent ->> 'evidenceCapturedAt', '')::timestamptz, v_observed_at),
      nullif(v_consent ->> 'relationshipStartedAt', '')::timestamptz,
      nullif(v_consent ->> 'relationshipEndedAt', '')::timestamptz,
      nullif(v_consent ->> 'validFrom', '')::timestamptz,
      nullif(v_consent ->> 'expiresAt', '')::timestamptz,
      nullif(v_consent ->> 'withdrawnAt', '')::timestamptz,
      coalesce((v_consent ->> 'noSolicitationObserved')::boolean, false),
      nullif(btrim(v_consent ->> 'relevanceNotes'), ''),
      coalesce(nullif(lower(btrim(v_consent ->> 'legalReviewStatus')), ''), 'unreviewed'),
      nullif(btrim(v_consent ->> 'notes'), '')
    )
    on conflict (evidence_key) do update set
      evidence_url = coalesce(excluded.evidence_url, directory_crm.consent_evidence.evidence_url),
      expires_at = coalesce(excluded.expires_at, directory_crm.consent_evidence.expires_at),
      withdrawn_at = coalesce(excluded.withdrawn_at, directory_crm.consent_evidence.withdrawn_at),
      no_solicitation_observed = directory_crm.consent_evidence.no_solicitation_observed or excluded.no_solicitation_observed,
      relevance_notes = coalesce(excluded.relevance_notes, directory_crm.consent_evidence.relevance_notes),
      notes = coalesce(excluded.notes, directory_crm.consent_evidence.notes);

    if v_consent_contact_id is not null then
      update directory_crm.company_contacts set
        casl_basis = coalesce(nullif(lower(btrim(v_consent ->> 'basis')), ''), casl_basis),
        casl_basis_assessed_at = coalesce(nullif(v_consent ->> 'validFrom', '')::timestamptz, v_observed_at),
        casl_basis_expires_at = coalesce(nullif(v_consent ->> 'expiresAt', '')::timestamptz, casl_basis_expires_at),
        evidence_url = coalesce(nullif(btrim(v_consent ->> 'evidenceUrl'), ''), evidence_url),
        evidence_captured_at = coalesce(nullif(v_consent ->> 'evidenceCapturedAt', '')::timestamptz, v_observed_at),
        no_solicitation_marked = no_solicitation_marked or coalesce((v_consent ->> 'noSolicitationObserved')::boolean, false),
        relevance_notes = coalesce(nullif(btrim(v_consent ->> 'relevanceNotes'), ''), relevance_notes)
      where id = v_consent_contact_id;
    end if;
  end loop;

  for v_service in select value from jsonb_array_elements(v_services)
  loop
    v_service_label := case
      when jsonb_typeof(v_service) = 'string' then nullif(btrim(v_service #>> '{}'), '')
      when jsonb_typeof(v_service) = 'object' then coalesce(
        nullif(btrim(v_service ->> 'name'), ''),
        nullif(btrim(v_service ->> 'label'), '')
      )
      else null
    end;
    if v_service_label is null then
      raise exception using errcode = '22023', message = 'each service must be a string or object with name/label';
    end if;
    v_normalized_service := lower(regexp_replace(v_service_label, '\s+', ' ', 'g'));
    v_service_code := case when jsonb_typeof(v_service) = 'object'
      then nullif(lower(btrim(v_service ->> 'code')), '') else null end;
    v_service_category_id := null;
    if v_service_code is not null then
      select sc.id into v_service_category_id
      from directory_crm.service_categories sc
      where sc.code = v_service_code and sc.status <> 'retired';
    end if;

    insert into directory_crm.source_service_mappings (
      source_id, raw_label, normalized_label, service_category_id,
      mapping_status, confidence
    ) values (
      v_source_id,
      v_service_label,
      v_normalized_service,
      v_service_category_id,
      case when v_service_category_id is null then 'unmapped' else 'mapped' end,
      nullif(v_service ->> 'confidence', '')::numeric
    )
    on conflict (source_id, normalized_label) do update set
      raw_label = excluded.raw_label,
      service_category_id = coalesce(excluded.service_category_id, directory_crm.source_service_mappings.service_category_id),
      mapping_status = case
        when coalesce(excluded.service_category_id, directory_crm.source_service_mappings.service_category_id) is null
          then directory_crm.source_service_mappings.mapping_status
        else 'mapped'
      end,
      confidence = coalesce(excluded.confidence, directory_crm.source_service_mappings.confidence);

    if v_service_category_id is not null then
      insert into directory_crm.company_service_categories (
        company_id, service_category_id, source_link_id, evidence_status,
        first_seen_at, last_seen_at
      ) values (
        v_company_id, v_service_category_id, v_provenance_id,
        'source_observed', v_observed_at, v_observed_at
      )
      on conflict (company_id, service_category_id) do update set
        source_link_id = coalesce(directory_crm.company_service_categories.source_link_id, excluded.source_link_id),
        last_seen_at = greatest(directory_crm.company_service_categories.last_seen_at, excluded.last_seen_at);
      v_service_category_ids := v_service_category_ids || jsonb_build_array(v_service_category_id);
    end if;
  end loop;

  update directory_crm.import_batches b
  set record_count = (
    select count(*) from directory_crm.raw_source_records r where r.import_batch_id = b.id
  )
  where b.id = v_batch_id;

  select c.updated_at into v_updated_at from directory_crm.companies c where c.id = v_company_id;

  return jsonb_build_object(
    'companyId', v_company_id,
    'sourceId', v_source_id,
    'importBatchId', v_batch_id,
    'sourceRecordId', v_raw_record_id,
    'provenanceId', v_provenance_id,
    'locationId', v_location_id,
    'contactIds', v_contact_ids,
    'serviceCategoryIds', v_service_category_ids,
    'created', v_created,
    'updatedAt', v_updated_at
  );
end;
$function$;


