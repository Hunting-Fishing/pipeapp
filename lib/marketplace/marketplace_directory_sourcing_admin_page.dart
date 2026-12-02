import 'package:flutter/material.dart';

import '../core/accessibility/pipe_status_feedback.dart';
import 'marketplace_admin_access.dart';
import 'marketplace_command_client.dart';
import 'marketplace_directory_sourcing.dart';

class MarketplaceDirectorySourcingAdminPage extends StatefulWidget {
  const MarketplaceDirectorySourcingAdminPage({super.key});

  @override
  State<MarketplaceDirectorySourcingAdminPage> createState() =>
      _MarketplaceDirectorySourcingAdminPageState();
}

class _MarketplaceDirectorySourcingAdminPageState
    extends State<MarketplaceDirectorySourcingAdminPage> {
  final _commands = MarketplaceCommandClient();
  final _searchController = TextEditingController();

  MarketplaceAdministratorState _access =
      MarketplaceAdministratorState.unavailable;
  DirectorySourcingSummary _summary = const DirectorySourcingSummary.empty();
  List<DirectoryProspect> _prospects = const [];
  DirectoryProspectLifecycle? _lifecycleFilter;
  bool _checkingAccess = true;
  bool _loading = false;
  bool _saving = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _authorizeAndLoad();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _authorizeAndLoad() async {
    final access = await marketplaceAdministratorState(forceRefresh: true);
    if (!mounted) return;
    setState(() {
      _access = access;
      _checkingAccess = false;
    });
    if (access == MarketplaceAdministratorState.authorized) {
      await _load();
    }
  }

  Future<void> _load() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final response = await _commands.execute('getDirectorySourcingAdmin', {
        'query': _searchController.text.trim(),
        'lifecycleStatus': _lifecycleFilter?.value ?? '',
        'limit': 100,
      });
      final summaryRaw = response['summary'];
      final summary = summaryRaw is Map
          ? DirectorySourcingSummary.fromMap(
              Map<String, dynamic>.from(summaryRaw),
            )
          : const DirectorySourcingSummary.empty();
      if (!mounted) return;
      setState(() {
        _summary = summary;
        _prospects = directoryProspectsFromResponse(response);
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = marketplaceCommandErrorMessage(
          error,
          fallback: 'The directory sourcing workspace could not be loaded.',
        );
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _addProspect() async {
    final draft = await _showProspectDialog();
    if (draft == null || !mounted) return;
    await _runMutation(
      command: 'upsertDirectoryProspectAdmin',
      payload: draft.toPayload(),
      successMessage: '${draft.companyName.trim()} was added for review.',
    );
  }

  Future<void> _logActivity(DirectoryProspect prospect) async {
    final draft = await _showOutreachDialog(prospect);
    if (draft == null || !mounted) return;
    await _runMutation(
      command: 'recordDirectoryOutreachAdmin',
      payload: draft.toPayload(),
      successMessage: 'Activity recorded. No message was sent by Pipe Buyer.',
    );
  }

  Future<void> _updateStatus(DirectoryProspect prospect) async {
    final result = await _showStatusDialog(prospect);
    if (result == null || !mounted) return;
    await _runMutation(
      command: 'updateDirectoryProspectStatusAdmin',
      payload: {
        'companyId': prospect.id,
        'lifecycleStatus': result.lifecycle.value,
        'notes': result.notes,
      },
      successMessage: 'Company status updated to ${result.lifecycle.label}.',
    );
  }

  Future<void> _runMutation({
    required String command,
    required Map<String, Object?> payload,
    required String successMessage,
  }) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await _commands.execute(command, payload);
      if (!mounted) return;
      PipeFeedback.show(
        context,
        message: successMessage,
        tone: PipeStatusTone.success,
      );
      await _load();
    } catch (error) {
      if (!mounted) return;
      PipeFeedback.show(
        context,
        message: marketplaceCommandErrorMessage(
          error,
          fallback: 'The directory record could not be updated.',
        ),
        tone: PipeStatusTone.error,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Directory sourcing'),
        actions: [
          IconButton(
            tooltip: 'Refresh directory sourcing records',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: _access == MarketplaceAdministratorState.authorized
          ? FloatingActionButton.extended(
              onPressed: _saving ? null : _addProspect,
              icon: const Icon(Icons.add_business_outlined),
              label: const Text('Add company'),
            )
          : null,
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_checkingAccess) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_access != MarketplaceAdministratorState.authorized) {
      final message = switch (_access) {
        MarketplaceAdministratorState.signedOut =>
          'Sign in to access the directory sourcing workspace.',
        MarketplaceAdministratorState.roleMissing =>
          'This workspace requires the approved administrator role.',
        MarketplaceAdministratorState.mfaRequired => 'Complete multi-factor authentication before opening private company contact records.',
        MarketplaceAdministratorState.unavailable =>
          'Administrator access could not be verified. Refresh and try again.',
        MarketplaceAdministratorState.authorized => '',
      };
      return _AccessMessage(message: message, onRetry: _authorizeAndLoad);
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 104),
        children: [
          _PrivacyBanner(),
          const SizedBox(height: 16),
          _SummaryCards(summary: _summary),
          const SizedBox(height: 16),
          _buildFilters(),
          if (_loading) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(),
          ],
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 12),
            _ErrorCard(message: _error, onRetry: _load),
          ],
          const SizedBox(height: 12),
          if (!_loading && _error.isEmpty && _prospects.isEmpty)
            const _EmptyState()
          else
            ..._prospects.map(_buildProspectCard),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final narrow = constraints.maxWidth < 680;
            final search = TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _load(),
              decoration: InputDecoration(
                labelText: 'Search companies, services or location',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  tooltip: 'Search',
                  onPressed: _load,
                  icon: const Icon(Icons.arrow_forward),
                ),
                border: const OutlineInputBorder(),
              ),
            );
            final filter = DropdownButtonFormField<DirectoryProspectLifecycle?>(
              initialValue: _lifecycleFilter,
              decoration: const InputDecoration(
                labelText: 'Lifecycle',
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem(
                  value: null,
                  child: Text('All statuses'),
                ),
                ...DirectoryProspectLifecycle.values.map(
                  (status) => DropdownMenuItem(
                    value: status,
                    child: Text(status.label),
                  ),
                ),
              ],
              onChanged: (value) {
                setState(() => _lifecycleFilter = value);
                _load();
              },
            );
            if (narrow) {
              return Column(
                children: [search, const SizedBox(height: 12), filter],
              );
            }
            return Row(
              children: [
                Expanded(flex: 2, child: search),
                const SizedBox(width: 12),
                Expanded(child: filter),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildProspectCard(DirectoryProspect prospect) {
    final theme = Theme.of(context);
    final contact = [
      if (prospect.phone.isNotEmpty) prospect.phone,
      if (prospect.email.isNotEmpty) prospect.email,
      if (prospect.website.isNotEmpty) prospect.website,
    ].join(' • ');
    final source = [
      prospect.sourceType,
      prospect.sourceEdition,
    ].where((value) => value.isNotEmpty).join(' • ');

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: theme.colorScheme.primaryContainer,
                  foregroundColor: theme.colorScheme.onPrimaryContainer,
                  child: const Icon(Icons.business_outlined),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        prospect.companyName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (prospect.location.isNotEmpty) Text(prospect.location),
                    ],
                  ),
                ),
                _StatusChip(
                  label: prospect.suppressed
                      ? 'Suppressed'
                      : prospect.lifecycle.label,
                  warning:
                      prospect.suppressed ||
                      prospect.lifecycle == DirectoryProspectLifecycle.inactive,
                ),
              ],
            ),
            if (prospect.serviceSummary.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(prospect.serviceSummary),
            ],
            if (contact.isNotEmpty) ...[
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.lock_outline, size: 18),
                  const SizedBox(width: 8),
                  Expanded(child: Text('Private contact: $contact')),
                ],
              ),
            ],
            if (source.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Source: $source', style: theme.textTheme.bodySmall),
            ],
            if (prospect.lastOutreachEvent.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Last activity: ${prospect.lastOutreachEvent.replaceAll('_', ' ')}'
                '${prospect.lastOutreachAt.isEmpty ? '' : ' • ${prospect.lastOutreachAt}'}',
                style: theme.textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _saving || prospect.suppressed
                      ? null
                      : () => _logActivity(prospect),
                  icon: const Icon(Icons.playlist_add_check),
                  label: const Text('Log activity'),
                ),
                TextButton.icon(
                  onPressed: _saving ? null : () => _updateStatus(prospect),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Update status'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<DirectoryProspectDraft?> _showProspectDialog() async {
    final company = TextEditingController();
    final phone = TextEditingController();
    final email = TextEditingController();
    final website = TextEditingController();
    final city = TextEditingController();
    final region = TextEditingController();
    final country = TextEditingController(text: 'CA');
    final services = TextEditingController();
    final sourceUrl = TextEditingController();
    final sourcePage = TextEditingController();
    final edition = TextEditingController();
    final consentBasis = TextEditingController();
    final evidenceUrl = TextEditingController();
    final notes = TextEditingController();
    final formKey = GlobalKey<FormState>();
    var sourceType = 'website';
    var noSolicitationNotice = false;
    String validationMessage = '';

    final result = await showDialog<DirectoryProspectDraft>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add company source record'),
          content: SizedBox(
            width: 680,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'This creates a private research record only. It does not publish a listing or contact the company.',
                    ),
                    const SizedBox(height: 16),
                    _DialogField(
                      controller: company,
                      label: 'Company name *',
                      maxLength: 160,
                    ),
                    _DialogField(controller: services, label: 'Services'),
                    Row(
                      children: [
                        Expanded(
                          child: _DialogField(controller: city, label: 'City'),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _DialogField(
                            controller: region,
                            label: 'Province or state',
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 100,
                          child: _DialogField(
                            controller: country,
                            label: 'Country',
                            maxLength: 2,
                          ),
                        ),
                      ],
                    ),
                    _DialogField(controller: phone, label: 'Business phone'),
                    _DialogField(
                      controller: email,
                      label: 'Business email',
                      keyboardType: TextInputType.emailAddress,
                    ),
                    _DialogField(
                      controller: website,
                      label: 'Company website',
                      keyboardType: TextInputType.url,
                    ),
                    const Divider(height: 28),
                    DropdownButtonFormField<String>(
                      initialValue: sourceType,
                      decoration: const InputDecoration(
                        labelText: 'Source type *',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'website',
                          child: Text('Website'),
                        ),
                        DropdownMenuItem(
                          value: 'printed_directory',
                          child: Text('Printed directory'),
                        ),
                        DropdownMenuItem(
                          value: 'licensed_export',
                          child: Text('Licensed export'),
                        ),
                        DropdownMenuItem(
                          value: 'company_submission',
                          child: Text('Company submission'),
                        ),
                        DropdownMenuItem(
                          value: 'manual_research',
                          child: Text('Manual research'),
                        ),
                      ],
                      onChanged: (value) => setDialogState(
                        () => sourceType = value ?? sourceType,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _DialogField(
                      controller: sourceUrl,
                      label: 'Source URL',
                      keyboardType: TextInputType.url,
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: _DialogField(
                            controller: sourcePage,
                            label: 'Page or record reference',
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _DialogField(
                            controller: edition,
                            label: 'Edition or year',
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 28),
                    _DialogField(
                      controller: consentBasis,
                      label: 'Contact basis / business relevance',
                      maxLines: 2,
                    ),
                    _DialogField(
                      controller: evidenceUrl,
                      label: 'Consent or publication evidence URL',
                      keyboardType: TextInputType.url,
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: noSolicitationNotice,
                      onChanged: (value) => setDialogState(
                        () => noSolicitationNotice = value ?? false,
                      ),
                      title: const Text(
                        'Source shows a no-solicitation notice',
                      ),
                      subtitle: const Text(
                        'This blocks outreach eligibility until reviewed.',
                      ),
                    ),
                    _DialogField(
                      controller: notes,
                      label: 'Research notes',
                      maxLines: 3,
                    ),
                    if (validationMessage.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          validationMessage,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final draft = DirectoryProspectDraft(
                  companyName: company.text,
                  sourceType: sourceType,
                  phone: phone.text,
                  email: email.text,
                  website: website.text,
                  city: city.text,
                  region: region.text,
                  countryCode: country.text,
                  serviceSummary: services.text,
                  sourceUrl: sourceUrl.text,
                  sourcePage: sourcePage.text,
                  sourceEdition: edition.text,
                  notes: notes.text,
                  consentBasis: consentBasis.text,
                  consentEvidenceUrl: evidenceUrl.text,
                  consentObservedAt: DateTime.now().toUtc().toIso8601String(),
                  noSolicitationNotice: noSolicitationNotice,
                );
                final validation = draft.validate();
                if (validation != null) {
                  setDialogState(() => validationMessage = validation);
                  return;
                }
                Navigator.pop(dialogContext, draft);
              },
              child: const Text('Save private record'),
            ),
          ],
        ),
      ),
    );

    for (final controller in [
      company,
      phone,
      email,
      website,
      city,
      region,
      country,
      services,
      sourceUrl,
      sourcePage,
      edition,
      consentBasis,
      evidenceUrl,
      notes,
    ]) {
      controller.dispose();
    }
    return result;
  }

  Future<DirectoryOutreachLogDraft?> _showOutreachDialog(
    DirectoryProspect prospect,
  ) async {
    var eventType = DirectoryOutreachEventType.planned;
    var channel = DirectoryOutreachChannel.email;
    final notes = TextEditingController();

    final result = await showDialog<DirectoryOutreachLogDraft>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Log activity • ${prospect.companyName}'),
          content: SizedBox(
            width: 520,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'Logging records an activity that already happened or is planned. This control never sends an email, text, or form.',
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<DirectoryOutreachEventType>(
                  initialValue: eventType,
                  decoration: const InputDecoration(
                    labelText: 'Activity',
                    border: OutlineInputBorder(),
                  ),
                  items: DirectoryOutreachEventType.values
                      .map(
                        (value) => DropdownMenuItem(
                          value: value,
                          child: Text(value.label),
                        ),
                      )
                      .toList(),
                  onChanged: (value) =>
                      setDialogState(() => eventType = value ?? eventType),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<DirectoryOutreachChannel>(
                  initialValue: channel,
                  decoration: const InputDecoration(
                    labelText: 'Channel',
                    border: OutlineInputBorder(),
                  ),
                  items: DirectoryOutreachChannel.values
                      .map(
                        (value) => DropdownMenuItem(
                          value: value,
                          child: Text(value.label),
                        ),
                      )
                      .toList(),
                  onChanged: (value) =>
                      setDialogState(() => channel = value ?? channel),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notes,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Notes',
                    hintText: 'Outcome, response, next step, or evidence',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(
                dialogContext,
                DirectoryOutreachLogDraft(
                  companyId: prospect.id,
                  eventType: eventType,
                  channel: channel,
                  occurredAt: DateTime.now(),
                  notes: notes.text,
                ),
              ),
              child: const Text('Record activity'),
            ),
          ],
        ),
      ),
    );
    notes.dispose();
    return result;
  }

  Future<_StatusUpdate?> _showStatusDialog(DirectoryProspect prospect) async {
    var lifecycle = prospect.lifecycle;
    final notes = TextEditingController();
    final result = await showDialog<_StatusUpdate>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Update ${prospect.companyName}'),
          content: SizedBox(
            width: 480,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<DirectoryProspectLifecycle>(
                  initialValue: lifecycle,
                  decoration: const InputDecoration(
                    labelText: 'Lifecycle status',
                    border: OutlineInputBorder(),
                  ),
                  items: DirectoryProspectLifecycle.values
                      .map(
                        (value) => DropdownMenuItem(
                          value: value,
                          child: Text(value.label),
                        ),
                      )
                      .toList(),
                  onChanged: (value) =>
                      setDialogState(() => lifecycle = value ?? lifecycle),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notes,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Reason or evidence',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(
                dialogContext,
                _StatusUpdate(lifecycle, notes.text.trim()),
              ),
              child: const Text('Save status'),
            ),
          ],
        ),
      ),
    );
    notes.dispose();
    return result;
  }
}

class _StatusUpdate {
  const _StatusUpdate(this.lifecycle, this.notes);

  final DirectoryProspectLifecycle lifecycle;
  final String notes;
}

class _PrivacyBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.shield_outlined, color: colors.onPrimaryContainer),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Private prospect and outreach record',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 4),
                Text(
                  'Imported contacts never become public listings. Publishing requires a verified company claim and approval. Email automation is disabled; every contact event here is recordkeeping only.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryCards extends StatelessWidget {
  const _SummaryCards({required this.summary});

  final DirectorySourcingSummary summary;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        _SummaryCard(label: 'Companies', value: summary.total),
        _SummaryCard(label: 'Needs review', value: summary.needsReview),
        _SummaryCard(label: 'Contacted', value: summary.contacted),
        _SummaryCard(label: 'Responses', value: summary.responded),
        _SummaryCard(label: 'Claimed', value: summary.claimed),
        _SummaryCard(label: 'Suppressed', value: summary.suppressed),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 150,
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$value',
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              Text(label),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.warning});

  final String label;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: warning ? colors.errorContainer : colors.secondaryContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: warning
              ? colors.onErrorContainer
              : colors.onSecondaryContainer,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _DialogField extends StatelessWidget {
  const _DialogField({
    required this.controller,
    required this.label,
    this.maxLines = 1,
    this.maxLength,
    this.keyboardType,
  });

  final TextEditingController controller;
  final String label;
  final int maxLines;
  final int? maxLength;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        maxLength: maxLength,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.errorContainer,
      child: ListTile(
        leading: const Icon(Icons.error_outline),
        title: Text(message),
        trailing: TextButton(onPressed: onRetry, child: const Text('Retry')),
      ),
    );
  }
}

class _AccessMessage extends StatelessWidget {
  const _AccessMessage({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.admin_panel_settings_outlined, size: 48),
              const SizedBox(height: 16),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(Icons.manage_search, size: 44),
            SizedBox(height: 12),
            Text(
              'No private company records match these filters.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
