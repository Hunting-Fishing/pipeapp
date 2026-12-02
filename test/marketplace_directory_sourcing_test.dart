import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_app/marketplace/marketplace_directory_sourcing.dart';

void main() {
  group('directory prospect parsing', () {
    test('accepts snake-case server fields without exposing invalid rows', () {
      final values = directoryProspectsFromResponse({
        'prospects': [
          {
            'id': 'company-1',
            'company_name': 'Example Energy Services',
            'lifecycle_status': 'ready_for_review',
            'phone': '+1 555 0100',
            'email': 'info@example.test',
            'city': 'Calgary',
            'region': 'AB',
            'country_code': 'CA',
            'service_summary': 'Pipeline inspection',
            'source_type': 'printed_directory',
            'source_edition': '2015-2016',
          },
          {'id': '', 'company_name': 'Missing identifier'},
        ],
      });

      expect(values, hasLength(1));
      expect(values.single.companyName, 'Example Energy Services');
      expect(values.single.location, 'Calgary, AB, CA');
      expect(
        values.single.lifecycle,
        DirectoryProspectLifecycle.readyForReview,
      );
    });

    test('summary accepts camel- and snake-case counts', () {
      final summary = DirectorySourcingSummary.fromMap(const {
        'total': 1146,
        'needs_review': 19,
        'contacted': 12,
        'responded': 3,
        'claimed': 2,
        'suppressed': 1,
      });

      expect(summary.total, 1146);
      expect(summary.needsReview, 19);
      expect(summary.suppressed, 1);
    });
  });

  group('private sourcing inputs', () {
    test('requires a company name and valid source URL', () {
      expect(
        const DirectoryProspectDraft(
          companyName: '',
          sourceType: 'website',
        ).validate(),
        'Company name is required.',
      );
      expect(
        const DirectoryProspectDraft(
          companyName: 'Example',
          sourceType: 'website',
          sourceUrl: 'not-a-url',
        ).validate(),
        'Source URL must be a complete web address.',
      );
    });

    test('normalizes values and retains provenance and consent evidence', () {
      final payload = const DirectoryProspectDraft(
        companyName: ' Example Energy ',
        sourceType: 'printed_directory',
        email: ' info@example.test ',
        countryCode: 'ca',
        sourcePage: '417',
        sourceEdition: '2015-2016',
        consentBasis: 'Relevant to the published business role',
        noSolicitationNotice: true,
      ).toPayload();

      expect(payload['companyName'], 'Example Energy');
      expect(payload['countryCode'], 'CA');
      expect(payload['sourcePage'], '417');
      expect(payload['noSolicitationNotice'], isTrue);
      expect(payload, isNot(contains('publish')));
    });

    test('activity payload records an event and does not request delivery', () {
      final payload = DirectoryOutreachLogDraft(
        companyId: 'company-1',
        eventType: DirectoryOutreachEventType.responseReceived,
        channel: DirectoryOutreachChannel.email,
        occurredAt: DateTime.utc(2026, 10, 18, 1, 2, 3),
        notes: 'Asked for details next week.',
      ).toPayload();

      expect(payload['eventType'], 'response_received');
      expect(payload['occurredAt'], '2026-10-18T01:02:03.000Z');
      expect(payload, isNot(contains('send')));
      expect(payload, isNot(contains('recipient')));
    });
  });
}
