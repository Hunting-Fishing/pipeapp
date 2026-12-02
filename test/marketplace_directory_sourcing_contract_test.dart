import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final page = File(
    'lib/marketplace/marketplace_directory_sourcing_admin_page.dart',
  ).readAsStringSync();
  final nav = File('lib/flutter_flow/nav/nav.dart').readAsStringSync();
  final dashboard = File('lib/marketplace/marketplace_admin_dashboard.dart')
      .readAsStringSync();

  test('directory sourcing is admin-routed and linked from the dashboard', () {
    expect(nav, contains("path: '/admin/directory-sourcing'"));
    expect(nav, contains('requireAuth: true'));
    expect(dashboard, contains('MarketplaceDirectorySourcingAdminPage'));
    expect(page, contains('marketplaceAdministratorState(forceRefresh: true)'));
  });

  test('the client is recordkeeping-only and warns against publication', () {
    expect(page, contains('This control never sends an email, text, or form.'));
    expect(page, contains('Imported contacts never become public listings.'));
    expect(page, contains("'recordDirectoryOutreachAdmin'"));
    expect(page, isNot(contains("'sendDirectoryEmailAdmin'")));
    expect(page, isNot(contains('Send email')));
  });
}
