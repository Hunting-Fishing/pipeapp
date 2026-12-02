enum DirectoryProspectLifecycle {
  research,
  readyForReview,
  outreachEligible,
  contacted,
  responded,
  claimed,
  inactive,
  duplicate,
  suppressed,
}

extension DirectoryProspectLifecycleValue on DirectoryProspectLifecycle {
  String get value => switch (this) {
    DirectoryProspectLifecycle.research => 'research',
    DirectoryProspectLifecycle.readyForReview => 'ready_for_review',
    DirectoryProspectLifecycle.outreachEligible => 'outreach_eligible',
    DirectoryProspectLifecycle.contacted => 'contacted',
    DirectoryProspectLifecycle.responded => 'responded',
    DirectoryProspectLifecycle.claimed => 'claimed',
    DirectoryProspectLifecycle.inactive => 'inactive',
    DirectoryProspectLifecycle.duplicate => 'duplicate',
    DirectoryProspectLifecycle.suppressed => 'suppressed',
  };

  String get label => switch (this) {
    DirectoryProspectLifecycle.research => 'Research',
    DirectoryProspectLifecycle.readyForReview => 'Ready for review',
    DirectoryProspectLifecycle.outreachEligible => 'Outreach eligible',
    DirectoryProspectLifecycle.contacted => 'Contacted',
    DirectoryProspectLifecycle.responded => 'Responded',
    DirectoryProspectLifecycle.claimed => 'Claimed',
    DirectoryProspectLifecycle.inactive => 'Inactive',
    DirectoryProspectLifecycle.duplicate => 'Duplicate',
    DirectoryProspectLifecycle.suppressed => 'Suppressed',
  };

  static DirectoryProspectLifecycle fromValue(Object? raw) {
    final value = '$raw'.trim().toLowerCase();
    return DirectoryProspectLifecycle.values.firstWhere(
      (item) => item.value == value,
      orElse: () => DirectoryProspectLifecycle.research,
    );
  }
}

enum DirectoryOutreachEventType {
  planned,
  attempted,
  delivered,
  responseReceived,
  bounced,
  complaint,
  optedOut,
}

extension DirectoryOutreachEventTypeValue on DirectoryOutreachEventType {
  String get value => switch (this) {
    DirectoryOutreachEventType.planned => 'planned',
    DirectoryOutreachEventType.attempted => 'attempted',
    DirectoryOutreachEventType.delivered => 'delivered',
    DirectoryOutreachEventType.responseReceived => 'response_received',
    DirectoryOutreachEventType.bounced => 'bounced',
    DirectoryOutreachEventType.complaint => 'complaint',
    DirectoryOutreachEventType.optedOut => 'opted_out',
  };

  String get label => switch (this) {
    DirectoryOutreachEventType.planned => 'Planned',
    DirectoryOutreachEventType.attempted => 'Attempted',
    DirectoryOutreachEventType.delivered => 'Delivered',
    DirectoryOutreachEventType.responseReceived => 'Response received',
    DirectoryOutreachEventType.bounced => 'Bounced',
    DirectoryOutreachEventType.complaint => 'Complaint',
    DirectoryOutreachEventType.optedOut => 'Opted out',
  };
}

enum DirectoryOutreachChannel { email, phone, webForm, mail, inApp }

extension DirectoryOutreachChannelValue on DirectoryOutreachChannel {
  String get value => switch (this) {
    DirectoryOutreachChannel.email => 'email',
    DirectoryOutreachChannel.phone => 'phone',
    DirectoryOutreachChannel.webForm => 'web_form',
    DirectoryOutreachChannel.mail => 'mail',
    DirectoryOutreachChannel.inApp => 'in_app',
  };

  String get label => switch (this) {
    DirectoryOutreachChannel.email => 'Email',
    DirectoryOutreachChannel.phone => 'Phone',
    DirectoryOutreachChannel.webForm => 'Web form',
    DirectoryOutreachChannel.mail => 'Mail',
    DirectoryOutreachChannel.inApp => 'In-app',
  };
}

String _mapString(Map<String, dynamic> values, String camel, String snake) =>
    '${values[camel] ?? values[snake] ?? ''}'.trim();

int _mapInt(Map<String, dynamic> values, String camel, String snake) {
  final raw = values[camel] ?? values[snake];
  if (raw is num) return raw.toInt();
  return int.tryParse('$raw') ?? 0;
}

bool _mapBool(Map<String, dynamic> values, String camel, String snake) {
  final raw = values[camel] ?? values[snake];
  return raw == true || '$raw'.toLowerCase() == 'true';
}

class DirectorySourcingSummary {
  const DirectorySourcingSummary({
    required this.total,
    required this.needsReview,
    required this.contacted,
    required this.responded,
    required this.claimed,
    required this.suppressed,
  });

  const DirectorySourcingSummary.empty()
    : total = 0,
      needsReview = 0,
      contacted = 0,
      responded = 0,
      claimed = 0,
      suppressed = 0;

  factory DirectorySourcingSummary.fromMap(Map<String, dynamic> values) =>
      DirectorySourcingSummary(
        total: _mapInt(values, 'total', 'total'),
        needsReview: _mapInt(values, 'needsReview', 'needs_review'),
        contacted: _mapInt(values, 'contacted', 'contacted'),
        responded: _mapInt(values, 'responded', 'responded'),
        claimed: _mapInt(values, 'claimed', 'claimed'),
        suppressed: _mapInt(values, 'suppressed', 'suppressed'),
      );

  final int total;
  final int needsReview;
  final int contacted;
  final int responded;
  final int claimed;
  final int suppressed;
}

class DirectoryProspect {
  const DirectoryProspect({
    required this.id,
    required this.companyName,
    required this.lifecycle,
    this.phone = '',
    this.email = '',
    this.website = '',
    this.city = '',
    this.region = '',
    this.countryCode = '',
    this.serviceSummary = '',
    this.sourceType = '',
    this.sourceUrl = '',
    this.sourceEdition = '',
    this.lastOutreachAt = '',
    this.lastOutreachEvent = '',
    this.suppressed = false,
  });

  factory DirectoryProspect.fromMap(Map<String, dynamic> values) =>
      DirectoryProspect(
        id: _mapString(values, 'id', 'id'),
        companyName: _mapString(values, 'companyName', 'company_name'),
        lifecycle: DirectoryProspectLifecycleValue.fromValue(
          values['lifecycleStatus'] ?? values['lifecycle_status'],
        ),
        phone: _mapString(values, 'phone', 'phone'),
        email: _mapString(values, 'email', 'email'),
        website: _mapString(values, 'website', 'website'),
        city: _mapString(values, 'city', 'city'),
        region: _mapString(values, 'region', 'region'),
        countryCode: _mapString(values, 'countryCode', 'country_code'),
        serviceSummary: _mapString(values, 'serviceSummary', 'service_summary'),
        sourceType: _mapString(values, 'sourceType', 'source_type'),
        sourceUrl: _mapString(values, 'sourceUrl', 'source_url'),
        sourceEdition: _mapString(values, 'sourceEdition', 'source_edition'),
        lastOutreachAt: _mapString(
          values,
          'lastOutreachAt',
          'last_outreach_at',
        ),
        lastOutreachEvent: _mapString(
          values,
          'lastOutreachEvent',
          'last_outreach_event',
        ),
        suppressed: _mapBool(values, 'suppressed', 'suppressed'),
      );

  final String id;
  final String companyName;
  final DirectoryProspectLifecycle lifecycle;
  final String phone;
  final String email;
  final String website;
  final String city;
  final String region;
  final String countryCode;
  final String serviceSummary;
  final String sourceType;
  final String sourceUrl;
  final String sourceEdition;
  final String lastOutreachAt;
  final String lastOutreachEvent;
  final bool suppressed;

  String get location => [
    city,
    region,
    countryCode,
  ].where((part) => part.trim().isNotEmpty).join(', ');
}

class DirectoryProspectDraft {
  const DirectoryProspectDraft({
    required this.companyName,
    required this.sourceType,
    this.phone = '',
    this.email = '',
    this.website = '',
    this.city = '',
    this.region = '',
    this.countryCode = '',
    this.serviceSummary = '',
    this.sourceUrl = '',
    this.sourcePage = '',
    this.sourceEdition = '',
    this.notes = '',
    this.consentBasis = '',
    this.consentEvidenceUrl = '',
    this.consentObservedAt = '',
    this.noSolicitationNotice = false,
  });

  final String companyName;
  final String sourceType;
  final String phone;
  final String email;
  final String website;
  final String city;
  final String region;
  final String countryCode;
  final String serviceSummary;
  final String sourceUrl;
  final String sourcePage;
  final String sourceEdition;
  final String notes;
  final String consentBasis;
  final String consentEvidenceUrl;
  final String consentObservedAt;
  final bool noSolicitationNotice;

  String? validate() {
    if (companyName.trim().isEmpty) return 'Company name is required.';
    if (companyName.trim().length > 160) {
      return 'Company name must be 160 characters or fewer.';
    }
    if (sourceType.trim().isEmpty) return 'Source type is required.';
    if (email.trim().isNotEmpty && !email.contains('@')) {
      return 'Enter a valid email address or leave it blank.';
    }
    if (sourceUrl.trim().isNotEmpty) {
      final uri = Uri.tryParse(sourceUrl.trim());
      if (uri == null || !uri.hasScheme || !uri.hasAuthority) {
        return 'Source URL must be a complete web address.';
      }
    }
    return null;
  }

  Map<String, Object?> toPayload() => {
    'companyName': companyName.trim(),
    'phone': phone.trim(),
    'email': email.trim(),
    'website': website.trim(),
    'city': city.trim(),
    'region': region.trim(),
    'countryCode': countryCode.trim().toUpperCase(),
    'serviceSummary': serviceSummary.trim(),
    'sourceType': sourceType.trim(),
    'sourceUrl': sourceUrl.trim(),
    'sourcePage': sourcePage.trim(),
    'sourceEdition': sourceEdition.trim(),
    'notes': notes.trim(),
    'consentBasis': consentBasis.trim(),
    'consentEvidenceUrl': consentEvidenceUrl.trim(),
    'consentObservedAt': consentObservedAt.trim(),
    'noSolicitationNotice': noSolicitationNotice,
  };
}

class DirectoryOutreachLogDraft {
  const DirectoryOutreachLogDraft({
    required this.companyId,
    required this.eventType,
    required this.channel,
    required this.occurredAt,
    this.notes = '',
  });

  final String companyId;
  final DirectoryOutreachEventType eventType;
  final DirectoryOutreachChannel channel;
  final DateTime occurredAt;
  final String notes;

  Map<String, Object?> toPayload() => {
    'companyId': companyId,
    'eventType': eventType.value,
    'channel': channel.value,
    'occurredAt': occurredAt.toUtc().toIso8601String(),
    'notes': notes.trim(),
  };
}

List<DirectoryProspect> directoryProspectsFromResponse(
  Map<String, dynamic> response,
) {
  final raw = response['prospects'] ?? response['items'];
  if (raw is! List) return const [];
  return raw
      .whereType<Map>()
      .map((item) => DirectoryProspect.fromMap(Map<String, dynamic>.from(item)))
      .where((item) => item.id.isNotEmpty && item.companyName.isNotEmpty)
      .toList(growable: false);
}
